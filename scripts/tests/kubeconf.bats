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
