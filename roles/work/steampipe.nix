{ pkgs, lib, ... }:
let
  instances = import ../../modules/kube-instances.nix;
  contexts = lib.concatMap (inst: builtins.attrNames inst.clusters) (builtins.attrValues instances);

  connName = ctx: "k8s_" + builtins.replaceStrings [ "provisioning-" "-" ] [ "" "_" ] ctx;
  connBlock = ctx: ''
    connection "${connName ctx}" {
      plugin                 = "kubernetes"
      config_context         = "${ctx}"
      custom_resource_tables = ["*"] # narrow to your CRD groups, e.g. ["*.datacrunch.io"], for fewer tables
    }
  '';
  config = lib.concatStringsSep "\n" (map connBlock contexts) + ''

    connection "k8s" {
      plugin      = "kubernetes"
      type        = "aggregator"
      connections = [ ${lib.concatMapStringsSep ", " (ctx: ''"${connName ctx}"'') contexts} ]
    }
  '';

  # The kubernetes plugin is not in nixpkgs, so build it from source like the
  # packaged steampipe plugins do. Pinned to v1.6.0: v1.7.0+ require Go >= 1.26,
  # and nixpkgs only ships go_1_26 = 1.26rc1, which go.mod rejects. Revisit when
  # nixpkgs carries a stable Go 1.26.
  steampipePluginKubernetes = pkgs.buildGoModule rec {
    pname = "steampipe-plugin-kubernetes";
    version = "1.6.0";
    src = pkgs.fetchFromGitHub {
      owner = "turbot";
      repo = "steampipe-plugin-kubernetes";
      tag = "v${version}";
      hash = "sha256-BJLR03FuqP6UdQbfIlg/Axqn0NXKUbV61bkp6CL4Nsk=";
    };
    vendorHash = "sha256-0PMsvfnEGRwDIG8SkqHEOFUjfdFElhKLcSv0yA5fMrk=";
    doCheck = false;
    ldflags = [
      "-s"
      "-w"
    ];
    installPhase = ''
      runHook preInstall
      install -Dm555 "$GOPATH/bin/steampipe-plugin-kubernetes" \
        "$out/steampipe-plugin-kubernetes.plugin"
      runHook postInstall
    '';
  };
in
{
  home.packages = [ pkgs.steampipe ];

  programs.zsh.shellAliases.sq = "steampipe query";

  home.file.".steampipe/config/kubernetes.spc".text = config;

  home.file.".steampipe/plugins/hub.steampipe.io/plugins/turbot/kubernetes@latest/steampipe-plugin-kubernetes.plugin".source =
    "${steampipePluginKubernetes}/steampipe-plugin-kubernetes.plugin";
}
