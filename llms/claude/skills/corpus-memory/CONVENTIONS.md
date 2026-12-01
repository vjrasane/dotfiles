# Corpus conventions

Human-owned and version-controlled (lives in dotfiles, not in the corpus). Agents follow this; agents do not edit it. The corpus is agent-written memory; these are the few invariants that keep it findable and rot-free. Anything not constrained here is free — the agent decides what to record and how to word it.

**Principle.** Impose convention only on what retrieval (grep now, an index MCP later) cannot recover on its own; leave everything else free. Content, wording, and emphasis are the agent's call.

## What and where

- Record durable facts — decisions, systems, people, procedures, preferences, corrections. Skip the transient and the task-local.
- Route each note to the active corpus dir whose description best fits; use the catch-all when none fits. Never write outside an active corpus dir.
- One topic per file. Before creating, `rg` for an existing note on the topic and update it in place (bump `updated`) rather than duplicate.

## Note shape (the thin envelope)

The frontmatter/tags/relations envelope is exactly what a future indexing MCP consumes, so keeping it is what makes the corpus forward-compatible without reformatting.

- Frontmatter: `title` (entity + scope, e.g. `Ceph (fin03)`), `type: note`, `tags: [...]`, `updated: YYYY-MM-DD`.
- Observations: `- [category] atomic fact #tag` — one fact per line (categories are freeform: fact, config, access, query, gotcha, open, decision, contact, …).
- Relations: `- relation_type [[Other Note Title]]` — link liberally; a link to a note that does not exist yet is fine, it resolves when that note is created.

## Structure

- **Hub/overview notes** that synthesize cross-cutting knowledge grep can't assemble (e.g. `datacenters.md`) are good — create one when the synthesis itself is the value.
- **Never create index or listing files** (a per-directory README that lists its files). Grep and the index MCP already derive those; a hand-maintained listing only rots.
- **Directory nesting is cosmetic** for retrieval — the title's scope suffix already disambiguates a topic across scopes. Directories exist to make write-targeting unambiguous, not for browsing; don't invest in deep hierarchy.

## Evolution

This is approach A: grep over plaintext markdown. It is forward-compatible with approach B (an indexing MCP over the same files) — keep the format discipline and the MCP rebuilds navigation; the hand-maintained hub notes survive the transition as ordinary notes.
