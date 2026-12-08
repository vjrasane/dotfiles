#!/usr/bin/env bash
set -u

IFS= read -r old_task
IFS= read -r new_task
printf '%s\n' "$new_task"

[ -n "${LINEAR_API_TOKEN:-}" ] || exit 0
command -v jq >/dev/null 2>&1 || exit 0
command -v curl >/dev/null 2>&1 || exit 0

identifier=$(printf '%s' "$new_task" | jq -r '.linearidentifier // ""')
[ -n "$identifier" ] || exit 0

old_status=$(printf '%s' "$old_task" | jq -r '.status // ""')
new_status=$(printf '%s' "$new_task" | jq -r '.status // ""')
old_start=$(printf '%s' "$old_task" | jq -r '.start // ""')
new_start=$(printf '%s' "$new_task" | jq -r '.start // ""')

api() {
	curl -fsS https://api.linear.app/graphql \
		-H "Authorization: $LINEAR_API_TOKEN" \
		-H "Content-Type: application/json" \
		--data "$1"
}

set_linear_state() {
	local type="$1" preferred="$2" query state_id mutation
	query=$(jq -n --arg id "$identifier" --arg t "$type" \
		'{query:"query($id:String!,$t:String!){issue(id:$id){team{states(filter:{type:{eq:$t}}){nodes{id name position}}}}}",variables:{id:$id,t:$t}}')
	state_id=$(api "$query" 2>/dev/null | jq -r --arg p "$preferred" '
		(.data.issue.team.states.nodes // []) as $n
		| (($n | map(select(.name == $p)) | .[0]) // ($n | sort_by(.position) | .[0]))
		| .id // empty' 2>/dev/null) || return 1
	[ -n "$state_id" ] || return 1
	mutation=$(jq -n --arg id "$identifier" --arg s "$state_id" \
		'{query:"mutation($id:String!,$s:String!){issueUpdate(id:$id,input:{stateId:$s}){success}}",variables:{id:$id,s:$s}}')
	[ "$(api "$mutation" 2>/dev/null | jq -r '.data.issueUpdate.success // false' 2>/dev/null)" = "true" ]
}

unassign_if_neutral() {
	local query type mutation
	query=$(jq -n --arg id "$identifier" \
		'{query:"query($id:String!){issue(id:$id){state{type}}}",variables:{id:$id}}')
	type=$(api "$query" 2>/dev/null | jq -r '.data.issue.state.type // ""' 2>/dev/null) || return 1
	case "$type" in
	backlog | unstarted) ;;
	*) return 1 ;;
	esac
	mutation=$(jq -n --arg id "$identifier" \
		'{query:"mutation($id:String!){issueUpdate(id:$id,input:{assigneeId:null}){success}}",variables:{id:$id}}')
	[ "$(api "$mutation" 2>/dev/null | jq -r '.data.issueUpdate.success // false' 2>/dev/null)" = "true" ]
}

if [ "$new_status" = "deleted" ] && [ "$old_status" != "deleted" ]; then
	unassign_if_neutral && printf 'Linear: %s unassigned (disregarded locally)\n' "$identifier"
elif [ "$new_status" = "completed" ] && [ "$old_status" != "completed" ]; then
	set_linear_state completed "Done" && printf 'Linear: %s marked Done\n' "$identifier"
elif [ -n "$new_start" ] && [ -z "$old_start" ]; then
	set_linear_state started "In Progress" && printf 'Linear: %s marked In Progress\n' "$identifier"
elif [ -z "$new_start" ] && [ -n "$old_start" ]; then
	set_linear_state unstarted "Todo" && printf 'Linear: %s marked Todo\n' "$identifier"
fi

exit 0
