{ config, inputs, ... }:
let
  inherit (config.flake.modules) darwin homeManager;
in
{
  config.flake.darwinConfigurations.aarch64 = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      darwin.overlays
      darwin.nix-settings
      darwin.darwin-settings
      darwin.aerospace
      darwin.sketchybar
      darwin.fonts
      darwin.user

      inputs.home-manager.darwinModules.home-manager
      {
        services.sketchybar.enable = false;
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
            homeManager.rex
            homeManager.hex
            homeManager.wallpaper
            homeManager.awsuse
            homeManager.agents
            homeManager.text-to-speech
            homeManager.ssh
            homeManager.npm
            homeManager.helium
            homeManager.gifbar
            homeManager.docker
          ];
        };
      }

      (
        { pkgs, ... }:
        {
          programs._1password-gui.enable = true;
          environment.systemPackages = [
            pkgs.discord
            pkgs.ghostty-bin
            pkgs.keybase
            pkgs.obsidian
            pkgs.proton-vpn
            pkgs.raycast
            pkgs.slack
            pkgs.utm
            pkgs.zoom-us
            inputs.self.packages.aarch64-darwin.rex
            inputs.self.packages.aarch64-darwin.spotify-app
            inputs.self.packages.aarch64-darwin.tailscale-app
            inputs.self.packages.aarch64-darwin.ticktick
          ];
        }
      )

      { nixpkgs.hostPlatform = "aarch64-darwin"; }
    ];
  };
}
