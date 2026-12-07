{ config, lib, ... }:
{
  flake.darwinConfigurations.aarch64-ci = config.flake.darwinConfigurations.aarch64.extendModules {
    modules = [ { nix.linux-builder.enable = lib.mkForce false; } ];
  };
}
