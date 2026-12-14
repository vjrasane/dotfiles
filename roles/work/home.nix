{
  config,
  pkgs,
  dotfiles,
  lib,
  ...
}:
{
  imports = [
    ./taskwarrior.nix
    ../../modules/kubeconf.nix
  ];

  sync.roles = [
    "common"
    "home"
    "work"
  ];

  home.packages = with pkgs; [
    openbao
  ];

  programs.mcp.servers = {
    kubernetes = {
      command = "npx";
      args = [
        "-y"
        "kubernetes-mcp-server@latest"
      ];
    };
    gitlab = {
      type = "http";
      url = "https://gitlab.datacrunch.io/api/v4/mcp";
    };
    linear = {
      command = "npx";
      args = [
        "-y"
        "mcp-remote"
        "https://mcp.linear.app/mcp"
      ];
    };
    postgres = {
      command = "uvx";
      args = [
        "--overrides"
        "${config.xdg.configHome}/postgres-mcp/overrides.txt"
        "postgres-mcp@0.3.0"
        "--access-mode=restricted"
      ];
      env = {
        PGSERVICE = "prod";
        DATABASE_URI = "postgresql://";
      };
    };
  };

  xdg.configFile."postgres-mcp/overrides.txt".text = ''
    mcp<2
    pglast==7.25
  '';

  programs.git.settings."url \"git@gitlab.datacrunch.io:\"".insteadOf =
    "https://gitlab.datacrunch.io/";

  programs.ssh.extraOptionOverrides = {
    CanonicalizeHostname = "yes";
    CanonicalizeMaxDots = "0";
    CanonicalDomains = "ussw1.verda.internal ukn1.verda.internal euc1.verda.internal eun3.verda.internal";
  };

  programs.ssh.settings = {
    "provision-cicd-f3" = {
      hostname = "10.13.5.242";
    };

    "provision-cicd2-f3" = {
      hostname = "10.13.5.246";
      user = "root";
    };

    "provision-f3" = {
      user = "root";
    };

    "provision-f2" = {
      user = "root";
    };

    "provision-f" = {
      user = "root";
    };

    "aptly-f3" = {
      user = "root";
    };

    "ceph-mon01-f3" = {
      hostname = "10.13.4.11";
    };

    "ceph-mon01-f2" = {
      hostname = "10.3.4.11";
    };

    "ceph-mon01-f" = {
      hostname = "10.0.99.25";
    };

    "*-f3 !provision-f3 !salt-f3 !aptly-f3 !ceph-mon01-f3 !provision-cicd-f3" = {
      user = "root";
      proxyJump = "provision-f3";
      identityFile = "~/.ssh/provision-f3-id_rsa";
    };

    "*-f2 !provision-f2 !ceph-mon01-f2" = {
      user = "root";
      proxyJump = "provision-f2";
      identityFile = "~/.ssh/provision-f2-id_ed25519";
    };

    "*-f !provision-f !ceph-mon01-f" = {
      user = "root";
      proxyJump = "provision-f";
      identityFile = "~/.ssh/provision-f-id_rsa";
    };

    "*-ussw1" = {
      hostname = "%h.ussw1.verda.internal";
    };

    "*-euc1 !salt-euc1" = {
      user = "root";
      proxyJump = "salt-euc1";
      identityFile = "~/.ssh/id_ed25519";
    };
  };

  programs.zsh = {
    shellAliases = {
      vault = "bao";
    };
    initContent = lib.mkAfter ''
      unset VAULT_CACERT
      export VAULT_ADDR="https://vault.verda.internal"
      export VAULT_SKIP_VERIFY=true
    '';
  };

  home.file.".local/bin/baologin" = {
    source = ./scripts/baologin.sh;
    executable = true;
  };

  home.file.".local/bin/harborlogin" = {
    source = ./scripts/harborlogin.sh;
    executable = true;
  };

  age.secrets.work-shell = {
    file = "${dotfiles}/roles/work/secrets/shell.age";
    path = "${config.home.homeDirectory}/.secrets.d/10-work.zsh";
  };
}
