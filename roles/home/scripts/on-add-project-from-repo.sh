#!/usr/bin/env bash
set -u

IFS= read -r task

if [ "$(printf '%s' "$task" | jq -r 'if (.project // "") == "" then "no" else "yes" end' 2>/dev/null || echo yes)" = "yes" ]; then
	printf '%s\n' "$task"
	exit 0
fi

project=""
if url=$(git config --get remote.origin.url 2>/dev/null) && [ -n "$url" ]; then
	project=$(basename -- "${url%.git}")
fi

if [ -n "$project" ]; then
	printf '%s' "$task" | jq -c --arg p "$project" '.project = $p'
	printf 'Project set to %s\n' "$project"
else
	printf '%s\n' "$task"
fi

exit 0
