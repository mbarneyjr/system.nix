{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
in
{
  flake.modules.nixos.workstation =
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

      time.timeZone = "America/Indianapolis";
      services.xserver.xkb.layout = "us";
      services.xserver.xkb.options = "caps:escape";
      console.useXkbConfig = true;
      nixpkgs.overlays = [
        (final: prev: {
          claude-code = prev.claude-code.overrideAttrs { doInstallCheck = false; };
        })
      ];

      networking.networkmanager.enable = true;
      services.tailscale.enable = true;
      services.tailscale.useRoutingFeatures = "client";
      services.tailscale.openFirewall = true;
      services.resolved.enable = true;
      networking.firewall.trustedInterfaces = [ "tailscale0" ];
      services.tailscale.extraSetFlags = [ "--operator=${config.user.name}" ];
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
          users = [ config.user.name ];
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
      home-manager.users.${config.user.name} = {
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
          homeManager.awsume
          homeManager.awsuse
          homeManager.agents
          homeManager.ssh
          homeManager.npm
          homeManager.gifbar
          homeManager.pods
          homeManager.system-repository
        ];
        services.tailscale-systray.enable = true;
      };
    };

  flake.modules.nixos.workstation-reference =
    { config, ... }:
    {
      imports = [ nixos.workstation ];
      system.stateVersion = config.system.nixos.release;
    };

  flake.nixosConfigurations =
    builtins.mapAttrs
      (
        name: modules:
        inputs.nixpkgs.lib.nixosSystem { modules = [ nixos.workstation-reference ] ++ modules; }
      )
      {
        workstation-aarch64 = [ { nixpkgs.hostPlatform = "aarch64-linux"; } ];
        workstation-aarch64-vm = [
          nixos.vm
          { nixpkgs.hostPlatform = "aarch64-linux"; }
        ];
        workstation-aarch64-nvidia = [
          nixos.nvidia
          { nixpkgs.hostPlatform = "aarch64-linux"; }
        ];
        workstation-x86_64 = [ { nixpkgs.hostPlatform = "x86_64-linux"; } ];
        workstation-x86_64-vm = [
          nixos.vm
          { nixpkgs.hostPlatform = "x86_64-linux"; }
        ];
        workstation-x86_64-nvidia = [
          nixos.nvidia
          { nixpkgs.hostPlatform = "x86_64-linux"; }
        ];
      };
}
