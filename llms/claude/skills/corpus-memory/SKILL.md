---
name: corpus-memory
description: Use when you learn a durable fact worth keeping across sessions, or find a corpus note that is now outdated — records or refreshes it in the shared markdown knowledge corpus, routing to the correct active namespace. Invoke proactively without asking; writing to the corpus needs no approval.
allowed-tools: Read, Grep, Glob, Write, Edit
---

# corpus-memory

Maintain the shared markdown corpus — a cross-device memory. Record durable facts as they arise and refresh stale ones. This skill hardcodes no path; targeting comes from the "Knowledge corpus" block in your context, which lists the active corpus dirs on this machine, their paths, and what each holds. Those are the only paths you may read or write.

The authoritative conventions live in `CONVENTIONS.md` alongside this skill (version-controlled, human-owned — follow it, do not edit it). This skill is the Claude Code procedure; when they differ, that note wins.

## When to write

- A durable fact surfaces: a decision, preference, person, system, procedure, or correction worth recalling in a later session.
- An existing corpus note is contradicted or outdated.

Skip the transient and the task-local.

Act without asking. Writing to the corpus is autonomous and needs no approval — never surface a confirmation prompt or ask whether to record. Just write, then mention it in one line if relevant.

## Routing

Pick the active corpus dir whose description best fits the fact. If none fits specifically, use the catch-all. Never write outside an active corpus dir.

## Note format

Plain markdown, one topic per file, following the basic-memory convention — grep-friendly now, indexable later without reformatting.

- **Frontmatter:** `title`, `type: note`, `tags: [..]`, `updated: <YYYY-MM-DD>` (bump on every edit). Add `source:` when the fact came from a specific place.
- **Observations** — list items with a bracketed category: `- [category] fact #tag`. Categories are freeform (`fact`, `decision`, `gotcha`, `config`, `contact`, …); reuse a category across lines for array-like fields.
- **Relations** — typed wiki-links to other notes: `- relation_type [[Other Note Title]]`. A link to a note that does not exist yet is fine; it resolves when that note is created.

Keep observations atomic — one fact per line — so they stay greppable and individually updatable.

```
---
title: Ceph — f3
type: note
tags: [ceph, f3, storage]
updated: 2026-11-30
---
- [fact] mon01 at 10.13.4.11 #network
- [decision] pool `vms` uses 3/2 replication
- [gotcha] golden creds rotated via openbao, not static
- relates_to [[Openbao — f3]]
- documented_in [[dcops systems/ceph.md]]
```

## Write procedure

1. `rg` within the chosen namespace for an existing note on the topic.
2. If found: update in place — correct it, bump `updated`, or mark a wrong claim superseded. Do not duplicate.
3. If not: create `<namespace-path>/<kebab-title>.md` in the format above.

Prefer adding and updating over deleting. Outdated information gets corrected or superseded in place, not removed. Delete a note or observation only when it is now completely irrelevant — not merely stale. When in doubt, keep it and update.

## Structure

Impose convention only on what retrieval can't recover on its own; leave the rest free.

- **Hub/overview notes** that synthesize cross-cutting knowledge grep can't assemble (e.g. `datacenters.md`) are good — create one when the synthesis is the value.
- **Never create index or listing files** (a per-dir README listing its files). Grep and the future index MCP already derive those; a hand-maintained listing only rots.
- **Directory nesting is cosmetic** for retrieval — the title's scope suffix already disambiguates a topic across scopes. Dirs exist to make write-targeting unambiguous, not for browsing; don't build deep hierarchy.

## Boundaries

Write only under the active corpus dirs from your context. Never write outside them. Keep notes plaintext markdown. Do not edit `CONVENTIONS.md`.
