{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.flake) nixosConfigurations;

  flakeSources =
    input: [ input.outPath ] ++ lib.concatMap flakeSources (lib.attrValues (input.inputs or { }));

  systemDependencies = system: [
    system.config.system.build.toplevel
    system.config.system.build.toplevel.inputDerivation
    system.config.system.build.etc.inputDerivation
    (system.config.system.build.initialRamdisk.overrideAttrs { unsafeDiscardReferences.out = false; })
    .inputDerivation
    system.config.system.modulesTree.inputDerivation
    system.config.system.path.inputDerivation
    system.config.environment.etc.hosts.source.inputDerivation
    system.config.environment.etc."dbus-1".source.inputDerivation
    system.config.environment.etc."systemd/system".source.inputDerivation
    system.config.environment.etc."systemd/user".source.inputDerivation
    system.config.environment.etc."udev/hwdb.bin".source.inputDerivation
    system.config.environment.etc."udev/rules.d".source.inputDerivation
  ];
in
{
  flake.modules.nixos.installer =
    { pkgs, modulesPath, ... }:
    let
      arch = pkgs.stdenv.hostPlatform.uname.processor;
      workstation = nixosConfigurations."workstation-${arch}";

      installWorkstation = pkgs.writeShellApplication {
        name = "install-workstation";
        runtimeInputs = [
          pkgs.bash
          pkgs.coreutils
          pkgs.findutils
          pkgs.pciutils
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
          user="${config.user.name}"
          state_version="${workstation.config.system.nixos.release}"
          system_source="${inputs.self.outPath}"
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

      environment.etc."installer/system-rev".text = inputs.self.rev or inputs.self.dirtyRev or "dirty";

      system.extraDependencies = flakeSources inputs.self ++ [
        pkgs.stdenv
        pkgs.stdenvNoCC
        pkgs.lndir
      ];

      environment.systemPackages = [ installWorkstation ];

      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];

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
      { system.extraDependencies = systemDependencies nixosConfigurations.workstation-aarch64; }
      { system.extraDependencies = systemDependencies nixosConfigurations.workstation-aarch64-vm; }
      { nixpkgs.hostPlatform = "aarch64-linux"; }
    ];
  };

  flake.nixosConfigurations.installer-x86_64 = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.flake.modules.nixos.installer
      { system.extraDependencies = systemDependencies nixosConfigurations.workstation-x86_64; }
      { system.extraDependencies = systemDependencies nixosConfigurations.workstation-x86_64-vm; }
      { system.extraDependencies = systemDependencies nixosConfigurations.workstation-x86_64-nvidia; }
      { nixpkgs.hostPlatform = "x86_64-linux"; }
    ];
  };

  flake.packages.aarch64-darwin.installer-iso =
    nixosConfigurations.installer-aarch64.config.system.build.isoImage;
  flake.packages.aarch64-linux.installer-iso =
    nixosConfigurations.installer-aarch64.config.system.build.isoImage;
  flake.packages.x86_64-linux.installer-iso =
    nixosConfigurations.installer-x86_64.config.system.build.isoImage;
}
