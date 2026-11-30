{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.flake.modules) darwin homeManager;
in
{
  flake.darwinConfigurations.aarch64-public = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      darwin.overlays
      darwin.nix-settings
      darwin.darwin-settings
      darwin.homebrew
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
            homeManager.zsh
            homeManager.direnv
            homeManager.git
            homeManager.tmux
            homeManager.ghostty
            homeManager.rex
            homeManager.wallpaper
            homeManager.awsume
            homeManager.awsuse
            homeManager.agents
            homeManager.ssh
          ];
        };
      }

      { nixpkgs.hostPlatform = "aarch64-darwin"; }
      { nix.linux-builder.enable = lib.mkForce false; }
    ];
  };
}
