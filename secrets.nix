let
  keys = import ./keys.nix;

  scope =
    dir: publicKeys:
    map (f: {
      name = "${dir}/${f}";
      value = { inherit publicKeys; };
    });
in
builtins.listToAttrs (
  scope "secrets" keys.encryptionKeys [
    "secrets.zsh.age"
    "restic-profiles.yaml.age"
    "oci_api_key.pem.age"
    "kimi-code-config.toml.age"
    "kimi-code-verda-config.toml.age"
  ]
  ++ scope "roles/work/secrets" (keys.keysForRole "work") [
    "shell.age"
    "kube-instances.json.age"
  ]
  ++ scope "roles/home/secrets" (keys.keysForRole "home") [
    "shell.age"
  ]
)
