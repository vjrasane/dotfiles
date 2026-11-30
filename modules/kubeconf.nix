{ pkgs, dotfiles, ... }:
{
  home.packages = with pkgs; [
    yq-go
    jq
    curl
  ];

  home.file.".local/bin/kubeconf" = {
    source = "${dotfiles}/scripts/kubeconf";
    executable = true;
  };

  xdg.configFile."kubeconf/instances.json".text = builtins.toJSON instances;
}
