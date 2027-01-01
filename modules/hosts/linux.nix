flakeArguments@{ inputs, ... }:
let
  inherit (flakeArguments.config.flake.modules) nixos homeManager;
in
{
  config.flake.modules.nixos.linux =
    { pkgs, ... }:
    {
      imports = [
        nixos.overlays
        nixos.nix-settings
        nixos.user
        nixos.fonts
        nixos.hyprland
        nixos.generic-hardware
        nixos.plymouth
        nixos.disk-layout
        inputs.home-manager.nixosModules.home-manager
      ];

      services.automatic-timezoned.enable = true;
      services.xserver.xkb.layout = "us";
      services.xserver.xkb.options = "caps:escape";
      console.useXkbConfig = true;
      nixpkgs.overlays = [
        (_final: prev: {
          claude-code = prev.claude-code.overrideAttrs { doInstallCheck = false; };
        })
      ];

      networking.networkmanager.enable = true;
      services.tailscale.enable = true;
      services.tailscale.useRoutingFeatures = "client";
      services.tailscale.openFirewall = true;
      services.resolved.enable = true;
      networking.firewall.trustedInterfaces = [ "tailscale0" ];
      services.tailscale.extraSetFlags = [ "--operator=${flakeArguments.config.user.name}" ];
      zramSwap.enable = true;
      hardware.bluetooth.enable = true;
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "bluetooth-low-energy" ''
          case "$1" in
            status)
              if ${pkgs.util-linux}/bin/script -qec "${pkgs.bluez}/bin/btmgmt info" /dev/null | grep -m1 'current settings' | grep -qw le; then
                echo on
              else
                echo off
              fi
              ;;
            on | off)
              ${pkgs.util-linux}/bin/script -qec "${pkgs.bluez}/bin/btmgmt power off" /dev/null
              ${pkgs.util-linux}/bin/script -qec "${pkgs.bluez}/bin/btmgmt le $1" /dev/null
              ${pkgs.util-linux}/bin/script -qec "${pkgs.bluez}/bin/btmgmt power on" /dev/null
              ;;
            *)
              exit 2
              ;;
          esac
        '')
      ];
      security.sudo.extraRules = [
        {
          users = [ flakeArguments.config.user.name ];
          commands = [
            {
              command = "/run/current-system/sw/bin/bluetooth-low-energy";
              options = [ "NOPASSWD" ];
            }
          ];
        }
      ];
      services.fwupd.enable = true;
      services.hardware.bolt.enable = true;
      services.power-profiles-daemon.enable = true;
      services.upower.enable = true;
      services.upower.criticalPowerAction = "PowerOff";
      services.speechd.enable = false;
      programs.steam.enable = pkgs.stdenv.hostPlatform.isx86_64;

      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.users.${flakeArguments.config.user.name} = {
        imports = [
          homeManager.user
          homeManager.packages
          homeManager.pythonTools
          homeManager.zsh
          homeManager.direnv
          homeManager.git
          homeManager.tmux
          homeManager.ghostty
          homeManager.hyprland
          homeManager.helium
          homeManager.hex
          homeManager.quickshell
          homeManager.dark-text
          homeManager.awsuse
          homeManager.agents
          homeManager.ssh
          homeManager.npm
          homeManager.gifbar
          homeManager.pods
          homeManager.system-repository
        ];
        services.tailscale-systray.enable = true;
        services.tailscale-systray.theme = "dark:nobg";
      };
    };

  config.flake.modules.nixos.linux-reference =
    { config, ... }:
    {
      imports = [ nixos.linux ];
      system.stateVersion = config.system.nixos.release;
    };

  config.flake.nixosConfigurations =
    builtins.mapAttrs
      (_name: modules: inputs.nixpkgs.lib.nixosSystem { modules = [ nixos.linux-reference ] ++ modules; })
      {
        aarch64 = [ { nixpkgs.hostPlatform = "aarch64-linux"; } ];
        aarch64-vm = [
          nixos.vm
          { nixpkgs.hostPlatform = "aarch64-linux"; }
        ];
        aarch64-nvidia = [
          nixos.nvidia
          { nixpkgs.hostPlatform = "aarch64-linux"; }
        ];
        x86_64 = [ { nixpkgs.hostPlatform = "x86_64-linux"; } ];
        x86_64-vm = [
          nixos.vm
          { nixpkgs.hostPlatform = "x86_64-linux"; }
        ];
        x86_64-nvidia = [
          nixos.nvidia
          { nixpkgs.hostPlatform = "x86_64-linux"; }
        ];
      };
}
