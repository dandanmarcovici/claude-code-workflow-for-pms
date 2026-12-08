#!/usr/bin/env bash
# Waits for Codex to finish reviewing a PR's current HEAD, emits exactly one
# line, then exits.
#
# Written to be the `command` of Claude Code's Monitor tool: stdout lines become
# chat notifications, so this stays silent while Codex is thinking and speaks
# once — either because Codex finished, or because the deadline passed. It never
# ends silently: a quiet exit would be indistinguishable from "still waiting".
#
# The point is that nobody has to sit refreshing the PR page. You tag Codex, arm
# this, and go do something else; Claude gets pinged when there is something to
# reconcile and can run /peer-review right then.
#
#   Usage: .claude/scripts/wait-for-codex.sh <pr-number> [timeout-minutes]
#
# "Done" means done with the commit at the PR's HEAD, not "Codex said
# something". Two traps this avoids, both seen in practice:
#   - Codex posts its summary comment the moment it STARTS ("Running"), then
#     edits that same comment when it finishes. Any comment from Codex is not
#     an answer.
#   - Because the summary is edited in place, its created_at stays at the first
#     round. Filtering by time misses every later round.
#
# So the check is tied to the HEAD sha, through two signals:
#   - the summary comment carries a machine-readable state
#     (<!-- codex-review-state:v1 {...} -->) with the commit_sha it reviewed,
#     its status and whether it found anything: done when commit_sha is HEAD
#     and status is "completed";
#   - a review from Codex whose commit_id is HEAD (inline findings), in case
#     the summary is slow to update.
# A push while waiting moves HEAD, so the wait follows the newest commit.
#
# Codex typically answers in about three minutes, occasionally past four, hence
# 30s polling and a 15min default deadline.
#
# Requires the `gh` CLI, and must run from inside the repo — {owner}/{repo}
# resolves from the git remote.
set -uo pipefail

PR="${1:?usage: wait-for-codex.sh <pr-number> [timeout-minutes]}"
TIMEOUT_MIN="${2:-15}"

BOT="chatgpt-codex"
DEADLINE=$(( $(date +%s) + TIMEOUT_MIN * 60 ))

# Prints "clean" or "findings" if Codex finished reviewing $1 (a full sha),
# nothing if not yet. Returns non-zero only when GitHub could not be read, so
# the caller can tell "not yet" apart from "could not read the PR".
codex_state() {
  local head="$1" state review
  state=$(gh api "repos/{owner}/{repo}/issues/$PR/comments?per_page=100" --jq "
    [.[] | select(.user.login|startswith(\"$BOT\"))
         | .body | capture(\"codex-review-state:v1 (?<j>\\\\{.*\\\\}) -->\")?
         | .j | fromjson | .code_review
         | select(.commit_sha == \"$head\" and .status == \"completed\")]
    | last | if . == null then \"\" elif .has_any_findings then \"findings\" else \"clean\" end" \
    2>/dev/null) || return 1
  if [ -n "$state" ]; then printf '%s' "$state"; return 0; fi
  review=$(gh api "repos/{owner}/{repo}/pulls/$PR/reviews?per_page=100" --jq "
    [.[] | select(.user.login|startswith(\"$BOT\")) | select(.commit_id == \"$head\")]
    | if length > 0 then \"findings\" else \"\" end" 2>/dev/null) || return 1
  printf '%s' "$review"
  return 0
}

first_pass=1
while :; do
  head=$(gh api "repos/{owner}/{repo}/pulls/$PR" --jq .head.sha 2>/dev/null)
  if [ -n "$head" ] && result=$(codex_state "$head"); then
    case "$result" in
      clean)    echo "CODEX DONE on PR #$PR at ${head:0:7}: no findings. Nothing to reconcile."; exit 0 ;;
      findings) echo "CODEX DONE on PR #$PR at ${head:0:7}: findings posted. Run /peer-review $PR."; exit 0 ;;
    esac
  elif [ "$first_pass" = 1 ]; then
    # Fail fast on a typo'd PR number instead of reporting "no answer from
    # Codex" a quarter of an hour later, which would blame the wrong thing.
    # Only on the first pass: after that, a failed call is a transient blip.
    echo "CANNOT READ PR #$PR — GitHub rejected the query. Check the PR number, and that gh is authenticated for this repo."
    exit 1
  fi
  first_pass=0

  if [ "$(date +%s)" -ge "$DEADLINE" ]; then
    echo "NO ANSWER FROM CODEX on PR #$PR at ${head:0:7} after ${TIMEOUT_MIN}min. Check that the '@codex review' comment was actually posted; if it was, it is just running long."
    exit 0
  fi

  sleep 30
done
