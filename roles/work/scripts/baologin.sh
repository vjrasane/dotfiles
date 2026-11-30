#!/bin/sh
# put the following 4 lines in your .bashrc
unset VAULT_CACERT # just in case
export VAULT_SKIP_VERIFY=1
export VAULT_ADDR="https://vault.verda.internal"
VAULT_TOKEN="$(bao login -method=oidc --token-only)"
export VAULT_TOKEN
echo "$VAULT_TOKEN" >~/.vault-token # share among terminal sessions

if [ -z "$VAULT_TOKEN" ]; then
	echo ERROR
fi
