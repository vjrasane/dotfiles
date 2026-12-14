{
  config,
  pkgs,
  lib,
  ...
}:
let
  bugwarrior = pkgs.python3Packages.bugwarrior;
  binPath = lib.makeBinPath [
    config.programs.taskwarrior.package
    bugwarrior
    pkgs.curl
    pkgs.jq
    pkgs.coreutils
    pkgs.gnugrep
  ];
  workSecret = "${config.home.homeDirectory}/.secrets.d/10-work.zsh";
in
{
  programs.taskwarrior = {
    dataLocation = "${config.sync.root}/work/tasks";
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
    bugwarrior
  ];

  programs.zsh.shellAliases = {
    bwp = "bugwarrior pull && task import-v2 rc.hooks=0";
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

  systemd.user.services.bugwarrior-pull = {
    Unit.Description = "Pull Linear issues into taskwarrior via bugwarrior";
    Service = {
      Type = "oneshot";
      Environment = [ "PATH=${binPath}" ];
      ExecStart = "${pkgs.zsh}/bin/zsh -c 'source ${workSecret} && bugwarrior pull && task import-v2 rc.hooks=0'";
    };
  };

  systemd.user.timers.bugwarrior-pull = {
    Unit.Description = "Hourly bugwarrior pull";
    Timer = {
      OnCalendar = "hourly";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
