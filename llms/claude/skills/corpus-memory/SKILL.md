---
name: corpus-memory
description: Use when you learn a durable fact worth keeping across sessions, or find a corpus note that is now outdated — records or refreshes it in the shared markdown knowledge corpus, routing to the correct active namespace. Invoke proactively without asking; writing to the corpus needs no approval.
allowed-tools: Read, Grep, Glob, Write, Edit
---

# corpus-memory

Maintain the shared markdown corpus — a cross-device memory. Record durable facts as they arise and refresh stale ones. This skill hardcodes no path; targeting comes from the "Knowledge corpus" block in your context, which lists the active corpus dirs on this machine, their paths, and what each holds. Those are the only paths you may read or write.

## When to write

- A durable fact surfaces: a decision, preference, person, system, procedure, or correction worth recalling in a later session.
- An existing corpus note is contradicted or outdated.

Skip the transient and the task-local.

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

## Boundaries

Write only under the active corpus dirs from your context. Never write outside them. Keep notes plaintext markdown.
