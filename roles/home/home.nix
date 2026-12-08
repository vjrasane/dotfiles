{
  config,
  dotfiles,
  ...
}:
{
  imports = [ ./taskwarrior.nix ];

  sync.roles = [
    "common"
    "home"
  ];

  age.secrets.home-shell = {
    file = "${dotfiles}/roles/home/secrets/shell.age";
    path = "${config.home.homeDirectory}/.secrets.d/10-home.zsh";
  };
}
