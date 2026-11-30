bats_require_minimum_version 1.5.0

load helper

setup() {
	setup_sandbox
	load_kubeconf
}

@test "--help exits 0 and mentions kubeconf and --status" {
	run "$KUBECONF_SCRIPT" --help
	[ "$status" -eq 0 ]
	[[ $output == *kubeconf* ]]
	[[ $output == *--status* ]]
}

@test "unknown flag exits 2 and writes nothing" {
	run "$KUBECONF_SCRIPT" --bogus
	[ "$status" -eq 2 ]
	[ ! -e "$KUBECONF_OUTPUT" ]
}

@test "kc_instances_file honors the override" {
	KUBECONF_INSTANCES=/tmp/x.json run kc_instances_file
	[ "$status" -eq 0 ]
	[ "$output" = /tmp/x.json ]
}

write_secret() {
	jq -n --arg t tok --argjson c "$(($(date +%s) - $2 * 86400))" \
		'{token: $t, created: $c, ttl_days: 90}' >"$KUBECONF_SECRET_DIR/$1.json"
}

write_inventory() {
	cat >"$KUBECONF_INSTANCES" <<'JSON'
{
  "alpha": {"url": "https://rancher.alpha.test", "clusters": {"a-one": "c-a-one", "a-two": "c-a-two"}},
  "beta": {"url": "https://rancher.beta.test", "clusters": {"b-one": "c-b-one"}}
}
JSON
}

@test "kc_save_token round-trips with secure modes" {
	rm -rf "$KUBECONF_SECRET_DIR"
	kc_save_token foo tok
	[ "$(kc_load_token foo)" = tok ]
	[ "$(stat -c %a "$(kc_secret_path foo)")" = 600 ]
	[ "$(stat -c %a "$KUBECONF_SECRET_DIR")" = 700 ]
	[ "$(jq -r .ttl_days "$(kc_secret_path foo)")" = 90 ]
}

@test "kc_load_token exits 1 when secret absent" {
	run kc_load_token nope
	[ "$status" -eq 1 ]
}

@test "token older than ttl is expired" {
	write_secret foo 100
	run kc_token_expired foo
	[ "$status" -eq 0 ]
}

@test "fresh token is not expired and has about 80 days left" {
	write_secret foo 10
	run kc_token_expired foo
	[ "$status" -eq 1 ]
	run kc_token_days_left foo
	[ "$status" -eq 0 ]
	[ "$output" -ge 79 ]
	[ "$output" -le 80 ]
}

@test "absent token is expired and has no days-left" {
	run kc_token_expired nope
	[ "$status" -eq 0 ]
	run kc_token_days_left nope
	[ "$status" -eq 1 ]
}

@test "kc_status lists instances and marks the missing token" {
	write_inventory
	write_secret alpha 10
	run "$KUBECONF_SCRIPT" --status
	[ "$status" -eq 0 ]
	[[ $output == *alpha*https://rancher.alpha.test*2* ]]
	[[ $output == *beta*https://rancher.beta.test*MISSING* ]]
	! grep -q "alpha.*MISSING" <<<"$output"
}

@test "kc_status flags expiring and expired tokens" {
	write_inventory
	write_secret alpha 85
	write_secret beta 95
	run kc_status
	[[ $output == *alpha*⚠* ]]
	[[ $output == *beta*EXPIRED* ]]
}

write_secret_with_days_left() {
	jq -n --argjson c "$(($(date +%s) - (90 - $2) * 86400 + 3600))" \
		'{token: "tok", created: $c, ttl_days: 90}' >"$KUBECONF_SECRET_DIR/$1.json"
}

@test "token with exactly 0 days left is expired" {
	write_inventory
	write_secret_with_days_left alpha 0
	run kc_token_days_left alpha
	[ "$output" = 0 ]
	run kc_token_expired alpha
	[ "$status" -eq 0 ]
	run kc_status
	[[ $output == *alpha*EXPIRED* ]]
}

@test "token with exactly 7 days left shows the warning marker" {
	write_inventory
	write_secret_with_days_left alpha 7
	run kc_status
	[[ $output == *alpha*7d*⚠* ]]
}

@test "token with 8 days left shows no warning marker" {
	write_inventory
	write_secret_with_days_left alpha 8
	run kc_status
	[[ $output == *alpha*8d* ]]
	! grep -q "alpha.*⚠" <<<"$output"
}

@test "kc_validate_token echoes 200 and succeeds on 2xx" {
	export FAKE_CURL_CODE=200
	run kc_validate_token http://r tok
	[ "$status" -eq 0 ]
	[ "$output" = 200 ]
}

@test "kc_validate_token echoes 401 and fails on non-2xx" {
	export FAKE_CURL_CODE=401
	run kc_validate_token http://r tok
	[ "$status" -ne 0 ]
	[ "$output" = 401 ]
}

@test "kc_prompt_token stores and echoes the token" {
	run --separate-stderr kc_prompt_token foo http://r <<<"tok"
	[ "$status" -eq 0 ]
	[ "$output" = tok ]
	[ "$(kc_load_token foo)" = tok ]
}

@test "kc_prompt_token rejects empty input and stores nothing" {
	run kc_prompt_token foo http://r <<<""
	[ "$status" -eq 1 ]
	[ ! -e "$KUBECONF_SECRET_DIR/foo.json" ]
}

write_build_inventory() {
	cat >"$KUBECONF_INSTANCES" <<'JSON'
{
  "ukn1": {"url": "https://rancher.ukn1.test", "clusters": {"provisioning-prod-ukn1": "c-provisioning-prod-ukn1"}},
  "verdaedge": {"url": "https://rancher.edge.test", "clusters": {"edge-a": "c-edge-a", "edge-b": "c-edge-b"}}
}
JSON
}

@test "kc_build_entries emits one cluster, user and context for a single-cluster instance" {
	write_build_inventory
	run kc_build_entries ukn1 TOK
	[ "$status" -eq 0 ]
	[ "$(yq '.clusters | length' <<<"$output")" -eq 1 ]
	[ "$(yq '.clusters[0].name' <<<"$output")" = provisioning-prod-ukn1 ]
	[ "$(yq '.clusters[0].cluster.server' <<<"$output")" = https://rancher.ukn1.test/k8s/clusters/c-provisioning-prod-ukn1 ]
	[ "$(yq '.users | length' <<<"$output")" -eq 1 ]
	[ "$(yq '.users[0].name' <<<"$output")" = provisioning-prod-ukn1 ]
	[ "$(yq '.users[0].user.token' <<<"$output")" = TOK ]
	[ "$(yq '.contexts | length' <<<"$output")" -eq 1 ]
	[ "$(yq '.contexts[0].name' <<<"$output")" = provisioning-prod-ukn1 ]
	[ "$(yq '.contexts[0].context.cluster' <<<"$output")" = provisioning-prod-ukn1 ]
	[ "$(yq '.contexts[0].context.user' <<<"$output")" = provisioning-prod-ukn1 ]
}

@test "kc_build_entries emits two of each for a two-cluster instance" {
	write_build_inventory
	run kc_build_entries verdaedge TOK
	[ "$status" -eq 0 ]
	[ "$(yq '.clusters | length' <<<"$output")" -eq 2 ]
	[ "$(yq '.users | length' <<<"$output")" -eq 2 ]
	[ "$(yq '.contexts | length' <<<"$output")" -eq 2 ]
	[ "$(yq '.clusters[] | select(.name == "edge-a") | .cluster.server' <<<"$output")" = https://rancher.edge.test/k8s/clusters/c-edge-a ]
	[ "$(yq '.clusters[] | select(.name == "edge-b") | .cluster.server' <<<"$output")" = https://rancher.edge.test/k8s/clusters/c-edge-b ]
	[ "$(yq '.users[] | select(.name == "edge-b") | .user.token' <<<"$output")" = TOK ]
	[ "$(yq '.contexts[] | select(.name == "edge-b") | .context.cluster' <<<"$output")" = edge-b ]
	[ "$(yq '.contexts[] | select(.name == "edge-b") | .context.user' <<<"$output")" = edge-b ]
	[ "$(yq '.clusters[0].name != .clusters[1].name' <<<"$output")" = true ]
}
