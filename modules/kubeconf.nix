{
  pkgs,
  dotfiles,
  homeDir,
  ...
}:
{
  home.packages = with pkgs; [
    yq-go
    jq
    curl
  ];

  home.file.".local/bin/kubeconf" = {
    source = ../scripts/kubeconf;
    executable = true;
  };

  age.secrets.kube-instances = {
    file = "${dotfiles}/roles/work/secrets/kube-instances.json.age";
    path = "${homeDir}/.config/kubeconf/instances.json";
  };
}
