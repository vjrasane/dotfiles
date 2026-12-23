{
  dotfiles,
  homeDir,
  ...
}:
{
  xdg.configFile."ansible/.keep".text = "";

  age.secrets.shell-secrets = {
    file = "${dotfiles}/secrets/secrets.zsh.age";
    path = "${homeDir}/.secrets.d/00-common.zsh";
  };

  age.secrets.restic-profiles = {
    file = "${dotfiles}/secrets/restic-profiles.yaml.age";
    path = "${homeDir}/.config/resticprofile/profiles.yaml";
  };

  xdg.configFile."resticprofile/excludes.txt".text = ''
    .cache
    **/node_modules
    **/.devenv
    **/.venv
    **/.tox
    **/.git
    **/.jj
    **/__pycache__
    **/.cargo
    **/.next
    $HOME/.local
    $HOME/.npm
    $HOME/go
    $HOME/.config
    $HOME/tmp
    *.tmp
  '';

  age.secrets.oci-api-key = {
    file = "${dotfiles}/secrets/oci_api_key.pem.age";
    path = "${homeDir}/.oci/oci_api_key.pem";
  };

  age.secrets.kimi-code-config = {
    file = "${dotfiles}/secrets/kimi-code-config.toml.age";
    path = "${homeDir}/.kimi-code/config.toml";
  };

  age.secrets.kimi-code-verda-config = {
    file = "${dotfiles}/secrets/kimi-code-verda-config.toml.age";
    path = "${homeDir}/.kimi-code-verda/config.toml";
  };
}
