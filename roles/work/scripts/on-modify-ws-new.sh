#!/usr/bin/env bash
set -u

IFS= read -r old_task
IFS= read -r new_task
printf '%s\n' "$new_task"

command -v jq >/dev/null 2>&1 || exit 0

old_start=$(printf '%s' "$old_task" | jq -r '.start // ""')
new_start=$(printf '%s' "$new_task" | jq -r '.start // ""')
[ -n "$new_start" ] && [ -z "$old_start" ] || exit 0

printf '%s' "$new_task" | jq -e '(.tags // []) | any(. == "ws" or . == "workspace")' >/dev/null 2>&1 || exit 0

name=$(printf '%s' "$new_task" | jq -r '
	[.linearidentifier, (.lineartitle // .description)]
	| map(select(. != null and . != ""))
	| join(" ")')
[ -n "$name" ] || exit 0

ws_new=$(command -v ws-new 2>/dev/null) || ws_new="$HOME/.local/bin/ws-new"
[ -x "$ws_new" ] || exit 0

"$ws_new" "$name" >&2 || true
exit 0
