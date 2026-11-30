{
  config,
  inputs,
  lib,
  ...
}:
let
  self = inputs.self;
  username = config.user.name;

  systemRev = self.rev or self.dirtyRev or "dirty";

  systemLocked =
    if self ? rev then
      {
        type = "github";
        owner = "mbarneyjr";
        repo = "system.nix";
        rev = self.rev;
        narHash = self.narHash;
        lastModified = self.lastModified;
      }
    else
      {
        type = "path";
        path = self.outPath;
        narHash = self.narHash;
        lastModified = self.lastModified;
      };

  systemOriginal =
    if self ? rev then
      {
        type = "github";
        owner = "mbarneyjr";
        repo = "system.nix";
      }
    else
      {
        type = "path";
        path = self.outPath;
      };

  systemUrl = if self ? rev then "github:mbarneyjr/system.nix" else "path:${self.outPath}";

  repoLock = builtins.fromJSON (builtins.readFile "${self}/flake.lock");

  prefixFollows = node: node // lib.optionalAttrs (node ? inputs) {
    inputs = lib.mapAttrs (_: value: if builtins.isList value then [ "system" ] ++ value else value) node.inputs;
  };

  hostLock = {
    version = 7;
    root = "root";
    nodes = (lib.mapAttrs (_: prefixFollows) (removeAttrs repoLock.nodes [ "root" ])) // {
      root.inputs.system = "system";
      system = {
        inputs = (prefixFollows repoLock.nodes.root).inputs;
        locked = systemLocked;
        original = systemOriginal;
      };
    };
  };
in
{
  flake.modules.nixos.installer =
    { pkgs, modulesPath, ... }:
    let
      arch = pkgs.stdenv.hostPlatform.uname.processor;
      workstation = config.flake.nixosConfigurations."workstation-${arch}";

      systemClosure = pkgs.closureInfo {
        rootPaths = [
          workstation.config.system.build.toplevel
          self.outPath
        ];
      };

      installWorkstation = pkgs.writeShellApplication {
        name = "install-workstation";
        runtimeInputs = [
          pkgs.bash
          pkgs.coreutils
          pkgs.findutils
          pkgs.pv
          pkgs.gum
          pkgs.gawk
          pkgs.util-linux
          pkgs.cryptsetup
          pkgs.systemd
          pkgs.nix
          pkgs.nixos-install
          pkgs.nixos-enter
        ];
        text = ''
          user="${username}"
          system_closure="${systemClosure}"
          system_toplevel="${workstation.config.system.build.toplevel}"
          disko_script="${workstation.config.system.build.diskoScript}"
        ''
        + builtins.readFile ./install-workstation.sh;
      };
    in
    {
      imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix" ];

      isoImage.squashfsCompression = "zstd -Xcompression-level 19";
      isoImage.forceTextMode = true;
      boot.loader.timeout = lib.mkForce 0;
      boot.consoleLogLevel = 3;
      boot.kernelParams = [
        "quiet"
        "systemd.show_status=false"
        "rd.systemd.show_status=false"
        "udev.log_level=3"
      ];

      environment.etc."installer/host-flake.lock".text = builtins.toJSON hostLock;
      environment.etc."installer/system-rev".text = systemRev;
      environment.etc."installer/system-url".text = systemUrl;

      environment.systemPackages = [
        installWorkstation
        pkgs.gum
      ];

      nix.settings = {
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
      };

      users.users.nixos.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHcRmsnP+464ZAAvD3MB1k9UerIc+gGjPODITqEBRh9v"
      ];

      systemd.services.installer = {
        description = "Workstation installer";
        wantedBy = [ "multi-user.target" ];
        after = [ "systemd-user-sessions.service" ];
        conflicts = [ "getty@tty1.service" ];
        environment.TERM = "linux";
        serviceConfig = {
          Type = "idle";
          StandardInput = "tty";
          StandardOutput = "tty";
          StandardError = "tty";
          TTYPath = "/dev/tty1";
          TTYReset = true;
          TTYVHangup = true;
          SendSIGHUP = true;
          ExecStart = pkgs.writeShellScript "installer-session" ''
            ${installWorkstation}/bin/install-workstation || echo "Installer stopped. Shell on tty1."
            exec ${pkgs.bashInteractive}/bin/bash -l
          '';
        };
      };
    };

  flake.nixosConfigurations.installer-aarch64 = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.flake.modules.nixos.installer
      { nixpkgs.hostPlatform = "aarch64-linux"; }
    ];
  };

  flake.nixosConfigurations.installer-x86_64 = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.flake.modules.nixos.installer
      { nixpkgs.hostPlatform = "x86_64-linux"; }
    ];
  };

  flake.packages.aarch64-darwin.installer-iso =
    config.flake.nixosConfigurations.installer-aarch64.config.system.build.isoImage;
  flake.packages.aarch64-linux.installer-iso =
    config.flake.nixosConfigurations.installer-aarch64.config.system.build.isoImage;
  flake.packages.x86_64-linux.installer-iso =
    config.flake.nixosConfigurations.installer-x86_64.config.system.build.isoImage;
}
