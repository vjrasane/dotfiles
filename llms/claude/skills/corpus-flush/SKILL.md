---
name: corpus-flush
description: Use to sweep the current conversation for durable facts and record them to the shared corpus — fired on a timer via a background fork, and invocable manually as /corpus-flush. Runs autonomously; needs no approval.
allowed-tools: Read, Grep, Glob, Write, Edit
---

# corpus-flush

Sweep this conversation for durable facts and record them to the corpus. This is the
sweep procedure; the per-fact write mechanics belong to the `corpus-memory` skill, which
this defers to for format, routing, and the write procedure (`CONVENTIONS.md` is authoritative).

## Scope

If invoked with "since `<time>`", attend to facts added to the conversation after that
point — write only the delta. Without a since, sweep the whole conversation.

## What to record

Durable facts worth recalling in a later session: decisions, preferences, people, systems,
procedures, corrections. Skip the transient and the task-local — anything scoped to the
current task that won't matter next session.

## Procedure

1. Scan the in-scope conversation for durable facts.
2. For each, follow `corpus-memory`: `rg` the fitting namespace for an existing note,
   update it in place or create one, route by namespace, prefer adding and updating over
   deleting.
3. Act without asking. Writing to the corpus is autonomous and needs no approval.
