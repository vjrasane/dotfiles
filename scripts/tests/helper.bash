KUBECONF_SCRIPT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)/kubeconf"

setup_sandbox() {
	export HOME="${BATS_TEST_TMPDIR}/home"
	mkdir -p "$HOME"
	export KUBECONF_INSTANCES="${BATS_TEST_TMPDIR}/instances.json"
	export KUBECONF_SECRET_DIR="${BATS_TEST_TMPDIR}/secrets"
	export KUBECONF_OUTPUT="${BATS_TEST_TMPDIR}/kube-config"
	mkdir -p "$KUBECONF_SECRET_DIR"
	PATH="${BATS_TEST_DIRNAME}/bin:${PATH}"
}

load_kubeconf() {
	# shellcheck source=/dev/null
	source "$KUBECONF_SCRIPT"
}
