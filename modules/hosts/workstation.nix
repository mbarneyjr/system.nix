{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
in
{
  flake.modules.nixos.workstation = {
    imports = [
      nixos.overlays
      nixos.nix-settings
      nixos.user
      nixos.fonts
      nixos.hyprland
      nixos.generic-hardware
      nixos.disk-layout
      inputs.home-manager.nixosModules.home-manager
    ];

    time.timeZone = "America/Indianapolis";
    services.xserver.xkb.layout = "us";
    console.useXkbConfig = true;
    nixpkgs.overlays = [
      (final: prev: {
        claude-code = prev.claude-code.overrideAttrs { doInstallCheck = false; };
      })
    ];

    networking.hostName = inputs.nixpkgs.lib.mkDefault "";
    networking.networkmanager.enable = true;
    zramSwap.enable = true;
    services.speechd.enable = false;

    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;
    home-manager.users.${config.user.name} = {
      imports = [
        homeManager.user
        homeManager.packages
        homeManager.zsh
        homeManager.direnv
        homeManager.git
        homeManager.tmux
        homeManager.ghostty
        homeManager.hyprland
        homeManager.helium
        homeManager.quickshell
        homeManager.dark-text
        homeManager.awsume
        homeManager.awsuse
        homeManager.agents
        homeManager.ssh
        homeManager.npm
      ];
    };
  };

  flake.nixosConfigurations.workstation-aarch64 = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.flake.modules.nixos.workstation
      { nixpkgs.hostPlatform = "aarch64-linux"; }
    ];
  };

  flake.nixosConfigurations.workstation-x86_64 = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.flake.modules.nixos.workstation
      { nixpkgs.hostPlatform = "x86_64-linux"; }
    ];
  };
}
