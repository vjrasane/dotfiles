{ config, ... }:
{
  programs.taskwarrior.dataLocation = "${config.sync.root}/home/tasks";

  xdg.dataFile."task/hooks/on-add.project-from-repo" = {
    source = ./scripts/on-add-project-from-repo.sh;
    executable = true;
  };
}
