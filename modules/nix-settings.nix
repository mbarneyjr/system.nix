{ config, inputs, ... }:
let
  username = config.user.name;
  nixSettings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    substituters = [
      "https://cache.nixos.org/"
      "https://nix.barney.dev/"
    ];
    trusted-public-keys = [
      "nix.barney.dev-1:Wz6Nj2M/3PogEKI4/SRIdUm83QlC6zZN/0CCTS9oJ2o="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];
    trusted-users = [
      "root"
      username
    ];
  };
in
{
  config.flake.modules.darwin.nix-settings =
    { lib, ... }:
    {
      system.stateVersion = 6;
      nix.checkConfig = true;
      nix.registry.nixpkgs.flake = inputs.nixpkgs;
      nix.linux-builder.enable = true;
      nix.linux-builder.ephemeral = true;
      nix.linux-builder.config.virtualisation.qemu.options = [ "-machine gic-version=max" ];
      nix.linux-builder.config.virtualisation.diskSize = lib.mkForce 61440;
      nix.linux-builder.config.virtualisation.memorySize = lib.mkForce 8192;
      nix.linux-builder.config.virtualisation.cores = 6;
      nix.linux-builder.maxJobs = 4;
      nix.linux-builder.systems = [
        "aarch64-linux"
        "x86_64-linux"
        "i686-linux"
      ];
      nix.linux-builder.config.boot.binfmt.emulatedSystems = [
        "x86_64-linux"
        "i686-linux"
      ];
      nix.linux-builder.config.boot.binfmt.registrations.i686-linux.magicOrExtension =
        lib.mkForce ''\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x03\x00'';
      nix.gc = {
        automatic = true;
        interval = [
          {
            Hour = 0;
          }
        ];
        options = "--delete-older-than 14d";
      };
      nix.optimise = {
        automatic = true;
        interval = [
          {
            Hour = 0;
          }
        ];
      };
      nix.settings = nixSettings;
    };

  config.flake.modules.nixos.nix-settings = {
    nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    nix.gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 14d";
    };
    nix.optimise.automatic = true;
    nix.settings = nixSettings;
  };
}
