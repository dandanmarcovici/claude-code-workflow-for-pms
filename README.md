# claude-code-workflow-for-pms

*A structured, end-to-end development workflow for building real software with Claude Code, run by a non-developer PM.*

## What this is

This is the actual process I use to design, build, review, and ship features in a production app, running Claude Code as the primary driver. I'm a PM, not a developer, so everything here exists to catch mistakes automatically, without me having to read code or catch them myself.

PMs are increasingly becoming builders themselves: shipping prototypes, testing ideas, building real features. This workflow gives that work the same structure a developer already has by instinct, not a replacement for one.

It's extracted directly from a real, live project: a Next.js app I've been building end-to-end through Claude Code sessions, iterated and corrected repeatedly as things broke, turned out to be overkill, or just never got used.

## The flow

```
explore
    ↓
visual-explore      (UI features only)
    ↓
Plan Mode           (native, the real due-diligence step, ends with a Proof section
    ↓                and what the change does to the architecture map)
execute             (verifies against the plan's Proof, shows evidence,
    ↓                updates the architecture map when components or flows change)
    ↓
/code-review        (native, every session before pushing)
    ↓
push, open PR
    ↓
@codex review       (comment, every time)
    ↓
Codex watch         (Monitor pings Claude when Codex answers, ~3min)
    ↓
peer-review         (optional, reconciles findings before merging)
    ↓
merge
```

Full sequence, including the one-time design-brief and architecture-map bootstraps and the optional deep-review escalation, is in the `dev-workflow` skill — `.claude/skills/dev-workflow/SKILL.md`, readable directly on GitHub.

## What's inside

**`.claude/skills/`**: `dev-workflow` (the full sequence, when each step runs and when it's skippable, and the reasoning behind each decision — read it directly for the human-readable reference) plus one skill per step.

| Skill | What it does | When to use it |
|---|---|---|
| `dev-workflow` | The full sequence and rules — auto-invoked at the start of feature/bug work, or run `/dev-workflow` directly | Loads automatically; that's the point |
| `explore` | Reads the codebase, asks clarifying questions, surfaces ambiguity, no code written yet | Before every feature or fix |
| `design-brief` | Discovery session that produces `docs/design-guidelines.md`: aesthetic direction, typography, palette, layout patterns | Once per product, or a deliberate direction change, not per screen |
| `architecture-map` | Draws `docs/architecture.html`, a living, interactive map of the system: components, connections, journeys you step through, status per part, key decisions. Plan Mode says what each change does to it, `execute` keeps it current | Once per project, when it has more than one moving part |
| `visual-explore` | Iterates on UI directly in Claude Design before any code, extracts a `ui-spec-[feature].md` for the build to follow | New screens or structural layout changes |
| `execute` | Implements the plan step by step, loading the design guidelines and ui-spec where they exist, then verifies against the plan's Proof and shows the evidence before reporting done, and updates the architecture map when the change touches components or flows | After Plan Mode's plan is approved |
| `peer-review` | Fetches real PR review comments, verifies each against the actual code, decides what's worth fixing | Opt-in, once a PR has real findings to reconcile |
| `create-issue` | Fast-captures a bug or idea to your backlog mid-flow, 2-3 questions max | Whenever something surfaces while you're heads-down on something else |

**`.claude/scripts/wait-for-codex.sh`**: run as a Monitor right after tagging `@codex review`, it polls the PR and pings Claude once Codex has finished reviewing the latest commit, saying whether it found anything — so nobody sits refreshing GitHub waiting to find out. It checks the commit Codex reviewed, not whether Codex posted something: Codex posts a "Running" placeholder as soon as it starts. It stays quiet while Codex is thinking and always ends by saying something, answer or deadline.

## Requirements

- **Claude Code**, on at least a Claude Pro plan ($20/month) or API credits. It's not included in Claude's free tier. Plan Mode, `/code-review`, `/code-review ultra`, and the `design` skill (Claude Design) all come with it, nothing extra to install.
- **The `frontend-design` plugin**, Anthropic's official aesthetic-judgment plugin — used by `design-brief`, `visual-explore`, and (as a fallback) `execute`. **Not bundled with Claude Code**, unlike the rest of the list above — install it once, same as any account requirement below:
  ```
  /plugin marketplace add anthropics/claude-plugins-official
  /plugin install frontend-design@claude-plugins-official
  ```
  Without it, those three steps still run, they just lose their aesthetic-judgment pass — UI work will drift toward generic AI-default visuals.
- **A GitHub repo**, for PRs and for connecting Codex.
- **Codex**, on at least a ChatGPT Plus plan, if you want the `@codex review` step. Codex's free tier gives limited local access but excludes cloud-based GitHub code review, which is exactly what that step relies on. Comment `@codex review` on a PR without it, and nothing happens.

No Codex, no Plus plan? Drop that step. `/code-review` and `/code-review ultra` still cover you, see "Adapting this to your project" in `.claude/skills/dev-workflow/SKILL.md`.

## Setup

1. Install the `frontend-design` plugin (see Requirements above) — a one-time account-level install, same as connecting Codex.
2. Copy `.claude/skills/` into `~/.claude/skills/` (your home directory, not any one project) — that's what makes the workflow apply to every project automatically, not just the one you copied it into. Prefer to keep it project-local instead? Copy it into the project's own `.claude/skills/` instead.
3. Read "Adapting this to your project" below. A few things (where your backlog lives, whether you use Codex) need pointing at your own setup — most of that now happens through your project's own `CLAUDE.md`, not by editing the skill files.
4. Start a session and describe your first feature — `dev-workflow` should auto-invoke, or start it yourself with `/explore`.

That's the whole install. Claude Code picks up `~/.claude/skills/` automatically in every project, no build step, no package.

## The core lessons, if you read nothing else

- **Prefer Claude Code's native features over hand-rolled prompts.** A custom "plan" command and a custom "review" command both lost out to what's already native: Plan Mode and `/code-review`. Check before you build.
- **Generic process vs. project-specific facts are not the same file.** A skill should work unmodified in any project; anything project-specific (where the backlog lives, which tool you use for a step) belongs in that project's `CLAUDE.md`, not hardcoded into the skill. Mixing the two is what makes a shared workflow quietly drift per project.
- **Read the plan before the code, and the map after it.** If you don't read diffs, the plan is where you catch mistakes before they're built, and a living architecture map is where you keep a valid picture of what was built. The map only works if it's updated with every change that moves a component or a flow, by the agent, in the same PR as the code. A stale map is worse than none, because it's trusted.
- **Don't build process artifacts nobody reads.** A changelog, a progress-percentage checklist on plan files: both got cut here because nobody, including me, ever read them live. A doc with no real reader is ceremony, not documentation.
- **Automated review triggers aren't reliable: verify, don't hope.** GitHub's "review on PR open" integrations can silently not fire. Make the trigger an explicit step instead of an assumption.
- **A design system is a bootstrap step, not a per-screen ritual.** Run the discovery session once, then extend it incrementally.
- **Grow the workflow gradually; a guide isn't a rule.** When Anthropic's AI-native SDLC playbook came out, I went through it item by item instead of adopting it whole, and only a few things made the cut (verifying before "done", a Proof section in every plan). The rest, like extra files and automatic blocks, can wait for a real problem, since restricting the model too early can shut down things it already does well.
- **Match review effort to change size.** Defaulting every review to maximum effort is expensive and, past a point, buries the real findings in noise.

## Companion repos

- [`pm-second-brain`](https://github.com/dandanmarcovici/pm-second-brain): the context system this workflow's product decisions live inside.
- [`claude-skills-for-pms`](https://github.com/dandanmarcovici/claude-skills-for-pms): general-purpose PM skills, frameworks, and templates. This repo is the dev-specific counterpart.

## License

MIT

---

Daniel Marcovici, PM.
