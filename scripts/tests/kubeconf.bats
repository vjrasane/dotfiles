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

write_merge_inventory() {
	cat >"$KUBECONF_INSTANCES" <<'JSON'
{
  "ukn1": {"url": "https://rancher.ukn1.test", "clusters": {"provisioning-prod-ukn1": "c-provisioning-prod-ukn1"}},
  "verdaedge": {"url": "https://rancher.edge.test", "clusters": {"edge-a": "c-edge-a", "edge-b": "c-edge-b"}}
}
JSON
	kc_save_token ukn1 FRESH
	kc_save_token verdaedge EDGETOK
}

seed_output() {
	cat >"$KUBECONF_OUTPUT" <<YAML
apiVersion: v1
kind: Config
current-context: ${1:-docker003-f3}
clusters:
  - name: docker003-f3
    cluster:
      server: https://docker003.test:6443
      certificate-authority-data: Q0EtRE9DS0VS
  - name: provision-f
    cluster:
      server: https://provision.test:6443
      certificate-authority-data: Q0EtUFJPVg==
  - name: provisioning-prod-ukn1
    cluster:
      server: https://stale.test/k8s/clusters/c-old
users:
  - name: docker003-f3
    user:
      client-certificate-data: Q0VSVC1ET0NLRVI=
      client-key-data: S0VZLURPQ0tFUg==
  - name: provision-f
    user:
      client-certificate-data: Q0VSVC1QUk9W
      client-key-data: S0VZLVBST1Y=
  - name: provisioning-prod-ukn1
    user:
      token: STALE
contexts:
  - name: docker003-f3
    context: {cluster: docker003-f3, user: docker003-f3}
  - name: provision-f
    context: {cluster: provision-f, user: provision-f}
  - name: provisioning-prod-ukn1
    context: {cluster: provisioning-prod-ukn1, user: provisioning-prod-ukn1}
YAML
}

@test "kc_managed_names echoes inventory cluster keys for the given instances" {
	write_merge_inventory
	run kc_managed_names ukn1 verdaedge
	[ "$status" -eq 0 ]
	[ "$output" = $'provisioning-prod-ukn1\nedge-a\nedge-b' ]
}

@test "kc_write_merged preserves unmanaged cert contexts byte-for-byte and refreshes the managed one" {
	write_merge_inventory
	seed_output
	before=$(yq -o=json -I=0 '[(.clusters[], .users[], .contexts[]) | select(.name == "docker003-f3" or .name == "provision-f")]' "$KUBECONF_OUTPUT")
	kc_write_merged ukn1
	after=$(yq -o=json -I=0 '[(.clusters[], .users[], .contexts[]) | select(.name == "docker003-f3" or .name == "provision-f")]' "$KUBECONF_OUTPUT")
	[ "$before" = "$after" ]
	[ "$(yq '.clusters[] | select(.name == "provisioning-prod-ukn1") | .cluster.server' "$KUBECONF_OUTPUT")" = https://rancher.ukn1.test/k8s/clusters/c-provisioning-prod-ukn1 ]
	[ "$(yq '.users[] | select(.name == "provisioning-prod-ukn1") | .user.token' "$KUBECONF_OUTPUT")" = FRESH ]
	[ "$(yq '.clusters | length' "$KUBECONF_OUTPUT")" -eq 3 ]
	[ "$(yq '.users | length' "$KUBECONF_OUTPUT")" -eq 3 ]
	[ "$(yq '.contexts | length' "$KUBECONF_OUTPUT")" -eq 3 ]
	[ "$(yq '[.contexts[].name] | contains(["edge-a"])' "$KUBECONF_OUTPUT")" = false ]
}

@test "kc_write_merged keeps an unmanaged current-context" {
	write_merge_inventory
	seed_output docker003-f3
	kc_write_merged ukn1
	[ "$(yq '.current-context' "$KUBECONF_OUTPUT")" = docker003-f3 ]
}

@test "kc_write_merged keeps a managed current-context that still exists" {
	write_merge_inventory
	seed_output provisioning-prod-ukn1
	kc_write_merged ukn1
	[ "$(yq '.current-context' "$KUBECONF_OUTPUT")" = provisioning-prod-ukn1 ]
}

@test "kc_write_merged writes the file mode 600" {
	write_merge_inventory
	seed_output
	chmod 644 "$KUBECONF_OUTPUT"
	kc_write_merged ukn1
	[ "$(stat -c %a "$KUBECONF_OUTPUT")" = 600 ]
}

@test "kc_write_merged creates a skeleton when output is absent" {
	write_merge_inventory
	mkdir -p "$(dirname "$KUBECONF_OUTPUT")"
	kc_write_merged verdaedge
	[ "$(yq '.apiVersion' "$KUBECONF_OUTPUT")" = v1 ]
	[ "$(yq '.kind' "$KUBECONF_OUTPUT")" = Config ]
	[ "$(yq '.contexts | length' "$KUBECONF_OUTPUT")" -eq 2 ]
	[ "$(stat -c %a "$KUBECONF_OUTPUT")" = 600 ]
}

@test "kc_write_merged leaves the output untouched when a token is missing" {
	write_merge_inventory
	seed_output
	rm "$KUBECONF_SECRET_DIR/ukn1.json"
	cp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/orig"
	run kc_write_merged ukn1
	[ "$status" -ne 0 ]
	cmp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/orig"
}

@test "kc_write_merged fails and leaves a corrupt output byte-identical" {
	write_merge_inventory
	printf 'clusters: [unclosed\n  - : :\n' >"$KUBECONF_OUTPUT"
	cp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/corrupt"
	if kc_write_merged ukn1; then status=0; else status=$?; fi
	[ "$status" -ne 0 ]
	cmp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/corrupt"
}

@test "kc_write_merged treats an empty output file as absent" {
	write_merge_inventory
	: >"$KUBECONF_OUTPUT"
	kc_write_merged ukn1
	[ "$(yq '.contexts | length' "$KUBECONF_OUTPUT")" -eq 1 ]
}

@test "kc_instance_of resolves an instance name" {
	write_merge_inventory
	run kc_instance_of ukn1
	[ "$status" -eq 0 ]
	[ "$output" = ukn1 ]
}

@test "kc_instance_of resolves a context name to its owning instance" {
	write_merge_inventory
	run kc_instance_of edge-b
	[ "$status" -eq 0 ]
	[ "$output" = verdaedge ]
}

@test "kc_instance_of exits 1 for an unknown name" {
	write_merge_inventory
	run kc_instance_of nope
	[ "$status" -eq 1 ]
}

@test "kubeconf <instance> writes only that instance and keeps unmanaged cert contexts" {
	write_merge_inventory
	seed_output
	export FAKE_CURL_CODE=200
	run "$KUBECONF_SCRIPT" ukn1
	[ "$status" -eq 0 ]
	[ "$(yq '.users[] | select(.name == "provisioning-prod-ukn1") | .user.token' "$KUBECONF_OUTPUT")" = FRESH ]
	[ "$(yq '[.contexts[].name] | contains(["edge-a"])' "$KUBECONF_OUTPUT")" = false ]
	[ "$(yq '.users[] | select(.name == "docker003-f3") | .user.client-certificate-data' "$KUBECONF_OUTPUT")" = Q0VSVC1ET0NLRVI= ]
	[ "$(yq '.contexts | length' "$KUBECONF_OUTPUT")" -eq 3 ]
}

@test "kubeconf with no args refreshes every instance in one write" {
	write_merge_inventory
	seed_output
	export FAKE_CURL_CODE=200
	run "$KUBECONF_SCRIPT"
	[ "$status" -eq 0 ]
	[ "$(yq '.contexts | length' "$KUBECONF_OUTPUT")" -eq 5 ]
	[ "$(yq '.users[] | select(.name == "edge-b") | .user.token' "$KUBECONF_OUTPUT")" = EDGETOK ]
}

@test "kubeconf <context> refreshes the owning instance" {
	write_merge_inventory
	export FAKE_CURL_CODE=200
	run "$KUBECONF_SCRIPT" edge-a
	[ "$status" -eq 0 ]
	[ "$(yq '.contexts | length' "$KUBECONF_OUTPUT")" -eq 2 ]
}

@test "non-auth failure fails the refresh and leaves existing contexts unchanged" {
	write_merge_inventory
	seed_output
	cp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/orig"
	export FAKE_CURL_CODE=500
	run kc_refresh_instance ukn1
	[ "$status" -ne 0 ]
	run "$KUBECONF_SCRIPT" ukn1
	[ "$status" -ne 0 ]
	cmp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/orig"
}

@test "refresh-all writes the healthy instance and exits nonzero when another fails" {
	write_merge_inventory
	seed_output
	mkdir -p "$BATS_TEST_TMPDIR/bin"
	cat >"$BATS_TEST_TMPDIR/bin/curl" <<'SH'
#!/usr/bin/env bash
case "$*" in
*rancher.edge.test*) printf 500 ;;
*) printf 200 ;;
esac
SH
	chmod +x "$BATS_TEST_TMPDIR/bin/curl"
	PATH="$BATS_TEST_TMPDIR/bin:$PATH" run "$KUBECONF_SCRIPT"
	[ "$status" -ne 0 ]
	[ "$(yq '.users[] | select(.name == "provisioning-prod-ukn1") | .user.token' "$KUBECONF_OUTPUT")" = FRESH ]
	[ "$(yq '[.contexts[].name] | contains(["edge-a"])' "$KUBECONF_OUTPUT")" = false ]
}

@test "401 prompts once for a new token and retries" {
	write_merge_inventory
	mkdir -p "$BATS_TEST_TMPDIR/bin"
	cat >"$BATS_TEST_TMPDIR/bin/curl" <<'SH'
#!/usr/bin/env bash
case "$*$(cat)" in
*NEWTOK*) printf 200 ;;
*) printf 401 ;;
esac
SH
	chmod +x "$BATS_TEST_TMPDIR/bin/curl"
	PATH="$BATS_TEST_TMPDIR/bin:$PATH" run "$KUBECONF_SCRIPT" ukn1 <<<NEWTOK
	[ "$status" -eq 0 ]
	[ "$(yq '.users[0].user.token' "$KUBECONF_OUTPUT")" = NEWTOK ]
}

@test "--login forces a prompt even with a valid token" {
	write_merge_inventory
	export FAKE_CURL_CODE=200
	run "$KUBECONF_SCRIPT" --login ukn1 <<<LOGINTOK
	[ "$status" -eq 0 ]
	[ "$(kc_load_token ukn1)" = LOGINTOK ]
	[ "$(yq '.users[0].user.token' "$KUBECONF_OUTPUT")" = LOGINTOK ]
}

@test "kubeconf with an unknown name exits nonzero and leaves output unchanged" {
	write_merge_inventory
	seed_output
	cp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/orig"
	run "$KUBECONF_SCRIPT" nope
	[ "$status" -ne 0 ]
	cmp "$KUBECONF_OUTPUT" "$BATS_TEST_TMPDIR/orig"
}
