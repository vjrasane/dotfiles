{
  config,
  lib,
  pkgs,
  homeDir,
  ...
}:
let
  hubId = "TJ7IO3A-APGOG2Y-5DRHGM4-7CSW7FE-Y5MABCS-SIJ2JVK-QLZR3QW-R5YBOQO";
  hubAddress = "tcp://152.70.169.143:22000";

  cfg = config.sync;

  roleFolders = builtins.listToAttrs (
    map (role: {
      name = "sync-${role}";
      value = {
        path = "${cfg.root}/${role}";
        devices = [ "ocivm_a1" ];
        type = "sendreceive";
      };
    }) cfg.roles
  );
in
{
  options.sync = {
    root = lib.mkOption {
      type = lib.types.str;
      default = "${homeDir}/sync";
    };

    roles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "common" ];
    };
  };

  config = {
    home.packages = [ pkgs.syncthing ];

    services.syncthing = {
      enable = true;
      overrideDevices = true;
      overrideFolders = true;

      settings = {
        devices.ocivm_a1 = {
          id = hubId;
          addresses = [ hubAddress ];
        };

        folders = roleFolders;

        options = {
          globalAnnounceEnabled = false;
          localAnnounceEnabled = false;
          relaysEnabled = false;
        };
      };
    };
  };
}
