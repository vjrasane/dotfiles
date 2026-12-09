---
name: explain-issue
description: Produce a step-by-step walkthrough of how a code issue arises, built from short sentences alternating with exact code excerpts (file:line), ending with an optional fix as a git diff. Use when a terse review comment, debugger output, stack trace, or bug report names a problem but the fix isn't obvious and you need to see the chain of cause through the code. Also invoked by review-mr for must-fix findings on request.
allowed-tools: Task, Read, Grep, Glob, Bash
---

# Explain Issue

Turn a one-line problem statement into a traceable walkthrough: how the issue
arises, step by step, with the real code at each step, then an optional fix.

## When to use

- A review comment or debugger result states a problem too tersely to act on.
- A stack trace or failing test points at a symptom, not the cause.
- Invoked by `review-mr` for a must-fix finding the user wants expanded.

## Procedure

1. **Capture the issue.** The problem statement (the comment, trace, or finding)
   and any `file:line` it references. If none is given, ask for it — don't guess.

2. **Dispatch a subagent** (`general-purpose`) to trace and write the walkthrough.
   It reads the code; the main thread stays clean. Embed in its prompt:
   - The verbatim issue statement and any referenced `file:line`.
   - The repo root.
   - The **Output contract** below, verbatim.

3. **Relay** the subagent's walkthrough to the user unchanged. Do not summarize or
   collapse the sentence/code rhythm.

## Output contract

The walkthrough MUST follow this shape. Pass it to the subagent as its spec.

- **Rhythm.** One or two short sentences, then a code block. Repeat. No paragraph
  longer than two sentences. Never two prose blocks in a row — each claim is
  followed by the code that shows it.
- **Excerpts.** Every code block is preceded by its exact location as `path:line`
  (or `path:start-end`). Read the file to get real line numbers; never invent
  them. Tag the fence with the language. Show only the lines that matter.
- **Causal order.** Start at the entry point, then each step where control or
  state moves toward the fault, ending on the exact line where it breaks. The
  reader should be able to follow the data from first touch to failure.
- **Root cause.** Close the explanation with a single sentence naming the cause.
- **Fix (optional).** Only when a clear fix exists. One sentence naming the
  change, then a ` ```diff ` block in unified git format — correct `---`/`+++`
  headers and `@@` hunks, or minimal `-`/`+` lines against the shown excerpt. If
  the right fix is genuinely unclear, say so instead of guessing.

### Shape to imitate

> The request handler trusts `user_id` straight from the query string.
> ```python
> # api/handlers.py:42
> user_id = request.args["user_id"]
> ```
> It's passed to the loader without an ownership check.
> ```python
> # api/handlers.py:48
> record = Record.get(user_id)
> ```
> `Record.get` does a raw lookup by primary key, no scoping to the caller.
> ```python
> # models/record.py:17
> return db.query(f"SELECT * FROM records WHERE id = {id}")
> ```
> Root cause: any authenticated user can read any record by changing `user_id`.
>
> Scope the lookup to the authenticated principal.
> ```diff
> --- a/api/handlers.py
> +++ b/api/handlers.py
> @@ -45,4 +45,4 @@
> -    record = Record.get(user_id)
> +    record = Record.get(user_id, owner=request.principal)
> ```

## Notes

- Keep the trace to the path that actually produces the fault; skip unrelated code.
- Diffs are illustrative unless the user asks to apply them. This skill explains;
  it doesn't edit.
