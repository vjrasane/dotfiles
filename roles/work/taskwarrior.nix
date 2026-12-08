{ pkgs, ... }:
{
  programs.taskwarrior = {
    enable = true;
    config = {
      confirmation = false;
      uda.reviewed.type = "date";
      uda.reviewed.label = "Reviewed";
      report._reviewed.description = "Tasksh review report.  Adjust the filter to your needs.";
      report._reviewed.columns = "uuid";
      report._reviewed.sort = "reviewed+,modified+";
      report._reviewed.filter = "( reviewed.none: or reviewed.before:now-1week ) and ( +PENDING or +WAITING )";
    };
  };

  home.packages = [
    pkgs.tasksh
    pkgs.python3Packages.bugwarrior
  ];

  programs.zsh.shellAliases = {
    bwp = "bugwarrior pull";
    tq = "tasksh";
  };

  programs.zsh.initContent = ''
    tws() { command task "$1" export | ws-new; }
  '';

  home.file.".local/bin/linear-claim" = {
    source = ./scripts/linear-claim.sh;
    executable = true;
  };

  xdg.dataFile."task/hooks/on-modify.linear-sync" = {
    source = ./scripts/on-modify-linear-sync.sh;
    executable = true;
  };

  xdg.dataFile."task/hooks/on-modify.ws-new" = {
    source = ./scripts/on-modify-ws-new.sh;
    executable = true;
  };

  xdg.configFile."bugwarrior/bugwarrior.toml".text = ''
    [general]
    targets = ["linear"]
    taskrc = "~/.config/task/taskrc"

    [linear]
    service = "linear"
    api_token = "@oracle:eval:printenv LINEAR_API_TOKEN"
    only_if_assigned = "ville@datacrunch.io"
    status_types = ["backlog", "unstarted", "started"]
    import_labels_as_tags = true
  '';
}
