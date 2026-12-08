{ config, pkgs, ... }:
{
  programs.taskwarrior = {
    enable = true;
    package = pkgs.taskwarrior3;
    config.hooks.location = "${config.home.homeDirectory}/.local/share/task/hooks";
  };
}
