{
  description = "Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    krew2nix = {
      url = "github:eigengrau/krew2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ghostty = {
      url = "github:ghostty-org/ghostty";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      agenix,
      krew2nix,
      ghostty,
      ...
    }:
    let
      lib = nixpkgs.lib;
      hostsDir = ./hosts;
      hostNames = lib.attrNames (lib.filterAttrs (_: t: t == "directory") (builtins.readDir hostsDir));
      mkHomeConfig =
        host:
        let
          meta = import ("${hostsDir}/${host}/meta.nix");
          inherit (meta) username system;
          pkgs = nixpkgs.legacyPackages.${system};
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit username host ghostty;
            agenix-cli = agenix.packages.${system}.default;
            kubectl = krew2nix.packages.${system}.kubectl;
            homeDir = "/home/${username}";
            dotfiles = "/home/${username}/dotfiles";
          };
          modules = [
            agenix.homeManagerModules.default
            ./home.nix
            (hostsDir + "/${host}/home.nix")
          ];
        };
    in
    {
      homeConfigurations = lib.listToAttrs (
        map (
          host:
          lib.nameValuePair "${(import (hostsDir + "/${host}/meta.nix")).username}@${host}" (
            mkHomeConfig host
          )
        ) hostNames
      );

      keys =
        let
          k = import ./keys.nix;
        in
        {
          inherit (k)
            age
            master
            pubKeys
            encryptionKeys
            keysForRole
            ;
        };

    };
}
