#!/usr/bin/env bash
set -euo pipefail

: "${LINEAR_API_TOKEN:?LINEAR_API_TOKEN not set}"

api() {
	curl -fsS https://api.linear.app/graphql \
		-H "Authorization: $LINEAR_API_TOKEN" \
		-H "Content-Type: application/json" \
		--data "$1"
}

check_errors() {
	local errors
	errors=$(jq -r 'if .errors then (.errors | map(.message) | join("; ")) else empty end' <<<"$1")
	if [ -n "$errors" ]; then
		echo "Linear API error: $errors" >&2
		exit 1
	fi
}

read_query='{"query":"query { viewer { id } issues(filter: { creator: { isMe: { eq: true } }, assignee: { null: true }, state: { type: { nin: [\"completed\", \"canceled\"] } } }) { nodes { id identifier title children { nodes { id } } } } }"}'

response=$(api "$read_query")
check_errors "$response"

viewer_id=$(jq -r '.data.viewer.id' <<<"$response")
leaves=$(jq -c '[.data.issues.nodes[] | select((.children.nodes | length) == 0)]' <<<"$response")
count=$(jq 'length' <<<"$leaves")

if [ "$count" -eq 0 ]; then
	echo "No unassigned leaf tickets created by you."
	exit 0
fi

echo "$count unassigned leaf ticket(s) created by you."

jq -c '.[]' <<<"$leaves" | while IFS= read -r issue; do
	id=$(jq -r '.id' <<<"$issue")
	identifier=$(jq -r '.identifier' <<<"$issue")
	title=$(jq -r '.title' <<<"$issue")

	while true; do
		read -r -p "Assign ${identifier} — ${title}  to you? [Y/n] " answer </dev/tty
		answer=${answer:-y}
		case "$answer" in
		[Yy])
			mutation=$(jq -n --arg id "$id" --arg assigneeId "$viewer_id" \
				'{query:"mutation($id:String!,$assigneeId:String!){issueUpdate(id:$id,input:{assigneeId:$assigneeId}){success}}",variables:{id:$id,assigneeId:$assigneeId}}')
			result=$(api "$mutation")
			check_errors "$result"
			if [ "$(jq -r '.data.issueUpdate.success' <<<"$result")" = "true" ]; then
				echo "  assigned ${identifier}"
			else
				echo "  failed to assign ${identifier}" >&2
			fi
			break
			;;
		[Nn])
			echo "  skipped ${identifier}"
			break
			;;
		*)
			echo "  please answer y or n"
			;;
		esac
	done
done
