---
name: architecture-map
description: Bootstrap a project's living architecture map, docs/architecture.html, an interactive page that shows how the pieces connect and how a request flows through them, so a non-developer can oversee the system without reading code. Use once per project, when docs/architecture.html doesn't exist yet and the project has more than one moving part; after that, execute keeps it current.
---

# Architecture Map

The plan is where you see what is about to be built. The map is where you see what *is* built. A PM who doesn't read diffs needs both: the plan to catch mistakes before the code, the map to keep a valid high-level picture of the system after it, and to talk about it with the agent.

`docs/architecture.html` is one self-contained page:

- **The map**: the components as boxes, the connections as labelled arrows. Planned parts are dashed, so the map also shows where the system is going.
- **Journeys**: a real flow (a request, a command, a sync) step by step. Each step lights up the boxes and arrows it touches and says in plain words what happens there, with a short real example where it helps (a command, a payload, an error message).
- **Parts and status**: one row per component: what it's for, where it lives in the code, and a chip (`Live`, `In progress`, `Planned`).
- **Key decisions**: why the system is shaped this way, in a few bullets.

Add a section only when the project needs it. One that earned its place in practice: a **"who sees what"** table (which layer can see which piece of information), for systems where observability or trust boundaries matter.

**When to run this skill:**
- **Bootstrap**: `docs/architecture.html` doesn't exist yet, and the project has more than one moving part (a frontend and a backend, an agent and its tools, a service and an outside API). A single script doesn't need a map.
- **Deliberate restructure**: the system changed shape so much that updating the map box by box would be harder than redrawing it. Rare.

Not per feature. Once the map exists, `execute` updates it whenever a change adds, removes or rewires a component or changes a flow (see "Keeping it current" below).

---

## Step 1: Read the system

Read the code and the project's `CLAUDE.md`/README before asking anything. List:
- The components: anything with its own job and its own place in the code (a service, a module, a UI, a database, an outside API, a CLI).
- The connections between them, and what crosses each one (HTTP, a file, a queue message, a function call).
- The two or three flows that matter most to the person who owns the product: what a user or an agent actually does.

## Step 2: Agree the picture with the user

Before drawing, show the user the list in plain text: components, connections, the journeys you'd pick, and what's planned but not built. Ask:
1. Is anything missing, or named differently from how they think about it?
2. Which journeys do they want to be able to step through?
3. What do they want to see at a glance that they can't today?

The page is for them, so their words win over the code's names where the two differ. Put the code path next to it in the parts table.

## Step 3: Build the page

Start from `template.html` in this skill's folder. It's a working example with fictional content. Keep its structure and interaction (the map lights up as you step through a journey) and replace the content with this project's.

- One file, no build step, no dependencies beyond a web font. It must open by double-clicking.
- Plain language first. A step's body says what happens and why it matters; the code path goes in the `where` line, not in the sentence.
- Real examples, not invented ones: an actual command, an actual error message from this system.
- If `docs/design-guidelines.md` exists, the page may borrow its palette, but it's an internal document: clarity over polish.

**Check the script before calling it done.** The journeys live in JavaScript strings, and one unescaped quote (`it's` inside `'...'`) silently breaks the whole page: the map draws, but nothing lights up. Extract the `<script>` block and run `node --check` on it (or open the page and step through every journey).

## Step 4: Hand it over

- Commit `docs/architecture.html` with the rest of the change.
- Tell the user how to open it (double-click the file), and walk them through one journey in the conversation, so the format is clear.
- Optional: if your Claude client can publish private artifacts, publish the page and **always republish the same artifact** from the same file afterwards, so the URL stays stable. Note the URL in `CLAUDE.md`.
- Add one line to the project's `CLAUDE.md` saying the map exists, where it lives, and that `execute` keeps it current.

---

## Keeping it current

This is what makes the map worth having: a stale map is worse than none, because it's trusted.

- **Plan Mode**: every plan says what changes on the map: a new box, a new arrow, a status chip moving, a journey step rewritten, or "no change to the map". The user approves the map change together with the plan.
- **`execute`**: when the change adds, removes or rewires a component or changes a flow, update the page in the same branch as the code, so the map and the code ship in the same PR. Update the "as of" line, move status chips, rewrite the journey steps the change touched. Run the script check again.
- **Done**: the report says what changed on the map, so the user can open it and look. This is the review moment: the user reads the map, not the diff.
- What decides is the effect, not the kind of change. A bug fix that changes a flow updates the map; a refactor or a copy tweak that leaves the mapped components and flows as they were doesn't touch it. Don't update it for the sake of it.
