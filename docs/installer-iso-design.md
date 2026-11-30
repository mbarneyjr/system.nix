# Installer ISO Design

## Goal

A bootable USB image installs the workstation configuration on a new machine with no network. The image boots to a text form. The form asks for a hostname and a password. It also asks which features the machine needs. After one confirmation the installer builds the host configuration from the ISO store, partitions the largest internal disk, installs the system, and reboots.

The username is fixed. It comes from `config.user.name` in this repository. The timezone and the keyboard layout are declared in the `workstation` module. A host flake can override either one.

This design builds on Options A and C in `nixos-hardware-configuration-options.md`.

## Modules

- `flake.modules.nixos.generic-hardware` holds the vendor-neutral hardware settings from Option C.
- `flake.modules.nixos.disk-layout` holds the disko layout below.
- `flake.modules.nixos.workstation` is the aggregate that every host imports. It imports `generic-hardware`, `disk-layout`, and the home-manager block.
- The `workstation` aggregate enables services that are harmless on every machine: Bluetooth, `fwupd`, `bolt`, `upower`, and `power-profiles-daemon`.
- The `workstation` aggregate enables Steam on x86_64. Steam has no aarch64 build.
- The `workstation` aggregate does not set `system.stateVersion` or `networking.hostName`. The host flake sets them.
- The feature modules are `nvidia` and `vm`. A host flake imports `nvidia` when the machine has an NVIDIA GPU. It imports `vm` when the machine is a QEMU virtual machine.
- The zsh module defines a shell alias `update-system-flake` that runs `sudo nix flake update system --flake /etc/nixos`.

## Hostname

The host flake sets `networking.hostName`. NixOS writes `/etc/hostname` from it. To change the hostname, edit `/etc/nixos/flake.nix` and run `nixos-rebuild`.

The hostname is part of the system closure, so each install builds a small set of derivations that contain it. Refer to "Install-time inputs".

## Reference configurations

`modules/hosts/workstation.nix` declares the reference configurations. The ISO store holds them. CI builds `workstation-aarch64` and `workstation-x86_64`.

| Configuration | Features |
|---|---|
| `workstation-aarch64` | none |
| `workstation-x86_64` | none |
| `workstation-aarch64-vm` | `vm` |
| `workstation-x86_64-vm` | `vm` |
| `workstation-x86_64-nvidia` | `nvidia` |

Together the reference configurations must contain the packages of every feature, and of every combination that needs a package of its own. Steam with the NVIDIA driver needs the 32-bit driver libraries, and `workstation-x86_64-nvidia` contains them. `nvidia` together with `vm` needs no package of its own, so it has no reference configuration.

A reference configuration uses the default hostname, `nixos`. A host flake that imports the same modules evaluates to a system that is different only in the hostname.

## Disk layout

GPT with two partitions. Mounts use partition labels, so the device path matters only during install. The device is a fixed symbolic link, `/dev/install-target`. The installer points the link at the selected disk, so one prebuilt disko script works for every disk.

```nix
disko.devices.disk.main = {
  type = "disk";
  device = lib.mkDefault "/dev/install-target";
  content = {
    type = "gpt";
    partitions = {
      ESP = {
        size = "1G";
        type = "EF00";
        content = {
          type = "filesystem";
          format = "vfat";
          mountpoint = "/boot";
          mountOptions = [ "umask=0077" ];
        };
      };
      luks = {
        size = "100%";
        content = {
          type = "luks";
          name = "cryptroot";
          passwordFile = "/tmp/disk-password";
          settings.allowDiscards = true;
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
};
```

## Password

The form takes one password. The installer uses it twice:

- disko reads it from `passwordFile` and writes it into the LUKS key slot.
- `chpasswd` sets it as the user password.

Nothing links the two afterward. `passwd` does not change the LUKS key slot. `cryptsetup luksChangeKey` changes the disk passphrase. The password exists only in tmpfs on the live system and never enters the Nix store.

## Install-time inputs

| Input | Destination | Mechanism |
|---|---|---|
| hostname | `networking.hostName` and the host flake attribute name | host flake |
| features | `modules` list | host flake |
| architecture | `nixpkgs.hostPlatform` | host flake, from `uname -m` |
| release | `system.stateVersion` | host flake, from the ISO |
| disk device | `/dev/install-target` | runtime, a symbolic link |
| password | LUKS key slot and `/etc/shadow` | runtime, never in the Nix store |

The installer evaluates the host flake and builds its toplevel in the store of the live system, before it changes the disk. The build uses `--offline`. It compiles nothing. It builds only the derivations that contain the hostname: `/etc/hostname`, `/etc/hosts`, `/etc`, the hostname file in the initrd, the initrd, the activation script, the boot specification, and the toplevel. For `nvidia` together with `vm`, it also builds the derivations that link the two features into one system, such as the system path and the systemd units.

Build in the store of the live system, not in `/mnt`. The target store is empty, and Nix does not substitute a derivation that sets `allowSubstitutes = false`.

## Features

The form asks one yes/no question for each feature. The installer sets the default answer from the hardware that it detects.

| Feature | Question shown | Default answer is yes |
|---|---|---|
| `nvidia` | x86_64 | an NVIDIA display device with a PCI device ID of `0x1e00` or higher |
| `vm` | all architectures | `systemd-detect-virt --vm` reports `qemu` or `kvm` |

`nvidia` uses the current driver with the open kernel modules, which support Turing and newer GPUs. An older GPU uses `nouveau` and needs no feature.

`vm` enables the QEMU guest agent and the SPICE agent. It also starts user services that copy the clipboard between Wayland and X11, because the SPICE agent reads only the X11 clipboard. The SPICE parts have an effect only when the virtual machine has a SPICE display. Display dimensions are specific to one virtual machine and belong in its host flake.

Put a setting in the `workstation` aggregate, not in a feature, when it is harmless on every machine.

To add a feature:

1. Add the module.
2. Add a question and a variable for it to `install-workstation.sh`. Add the module to the host flake that the script writes when the answer is yes.
3. Add a reference configuration for the feature to `modules/hosts/workstation.nix`, and for each combination that needs a package of its own.
4. Add each new reference configuration to the `installer-<arch>` configuration in `modules/installer/default.nix`.

## Host flake

The installer writes this flake to `/tmp/host-flake`, builds from it, and copies it to `/mnt/etc/nixos` after install. The system uses it for each later `nixos-rebuild`.

```nix
{
  inputs.system.url = "github:mbarneyjr/system.nix";
  outputs = { system, ... }: {
    nixosConfigurations.<hostname> = system.inputs.nixpkgs.lib.nixosSystem {
      modules = [
        system.modules.nixos.workstation
        system.modules.nixos.nvidia
        system.modules.nixos.vm
        {
          networking.hostName = "<hostname>";
          nixpkgs.hostPlatform = "<arch>";
          system.stateVersion = "<release>";
        }
      ];
    };
  };
}
```

Each feature line is present only when the answer to its question is yes.

Nix writes `flake.lock` during the install:

```sh
nix flake lock --offline --override-input system path:<repository source in the ISO store> path:/tmp/host-flake
```

The lock pins `system` to the repository source in the store, and takes every other input from the lock file of this repository. Its `original` entry still names GitHub, so `nix flake update system` moves the host to the latest revision. Use the `path:` form. A `github:` reference with a revision and a hash makes Nix download the archive.

The installer copies the repository source to the installed store, because the lock refers to it.

The `nixosConfigurations.<hostname>` name must be the same as `networking.hostName`, because `nixos-rebuild` selects the configuration by the current hostname.

## ISO store

`system.extraDependencies` of the installer configuration puts these items on the ISO:

- The source of every flake input, for the offline evaluation.
- The toplevel of each reference configuration, for the packages of every feature.
- The `inputDerivation` of each derivation that the install-time build can produce: the toplevel, `etc`, the initrd, the module tree, the system path, `/etc/hosts`, the systemd units, the D-Bus configuration, and the udev rules. An `inputDerivation` refers to all build inputs of a derivation. The initrd sets `unsafeDiscardReferences`, which also removes the references from its `inputDerivation`, so the installer configuration turns that attribute off for it.
- `stdenv`, `stdenvNoCC`, and `lndir`, for the small text derivations such as `/etc/hostname`.

The activation script has no `inputDerivation` entry. Its text names each of its build inputs, so the toplevel of the reference configuration refers to them.

A nixpkgs update can add a build input that this list does not cover. The install then stops at the build step, before it changes the disk. Test an install with each feature, and with both, after a nixpkgs update.

## ISO configuration

`flake.modules.nixos.installer` holds the ISO configuration in `modules/installer/default.nix`. `flake.nixosConfigurations.installer-x86_64` and `installer-aarch64` import it. `flake.packages.<arch>.installer-iso` exposes `config.system.build.isoImage`.

- `isoImage.squashfsCompression = "zstd -Xcompression-level 19"`. The high level makes the ISO build slower and the image smaller. The install then reads less data from the USB stick.
- `boot.loader.timeout = lib.mkForce 0`. In UEFI mode the ISO starts its default entry with no boot menu. In legacy BIOS mode a value of 0 makes the menu wait for a key. The installed system supports UEFI only, so a menu that waits shows that the machine started in the wrong mode.
- `boot.consoleLogLevel = 3` and the quiet kernel parameters. The ISO boot shows no kernel or service status lines. To see the boot messages for a diagnosis, run `journalctl -b` in the shell on tty1.
- `nix.settings.experimental-features` enables `nix-command` and `flakes` for the install-time build.
- `users.users.nixos.openssh.authorizedKeys.keys` holds the user's SSH key for remote debugging.
- `systemd.services.installer` runs the installer script on `/dev/tty1`. It conflicts with `getty@tty1.service`. An interactive shell ignores `SIGTERM`, so without `SendSIGHUP` a reboot waits 90 seconds for the shell on tty1. When the script exits without an install, it starts a shell on the same terminal.
- `/etc/installer/system-rev` holds the repository revision.

The ISO is public. It embeds only the public workstation closure. Private inputs arrive through the host flake after install.

## Installer script

`install-workstation` is a shell script packaged with `writeShellApplication`. It lives at `modules/installer/install-workstation.sh`.

1. Detect the NVIDIA GPU and the virtualization.
2. Read the hostname with `gum input`. Accept lowercase letters, digits, and hyphens only.
3. Read the password twice with `gum input --password`. Reject a mismatch.
4. Ask one question for each feature with `gum confirm`. The detection result sets the default answer. Show the `nvidia` question on x86_64 only.
5. Select the largest disk where `lsblk` reports `TYPE=disk` and `RM=0`, and which does not back `/iso`.
6. Show a summary and the disk that the installer erases. Ask for confirmation with `gum confirm`.
7. Write `flake.nix` to `/tmp/host-flake`, create `flake.lock` with `nix flake lock`, then build the toplevel with `nix build --offline`. A failure here leaves the disk unchanged.
8. Write the closure of the toplevel and of the repository source to a list, and its registration to a file with `nix-store --dump-db`.
9. Write the password to `/tmp/disk-password` with mode 0600.
10. Release the disk from an earlier run, then write zeros to its first 2 GiB. disko formats a partition only when `blkid` finds no filesystem on it, so a signature from an older layout at the same offset makes disko skip the format. Both new partitions start in the first 2 GiB.
11. Point `/dev/install-target` at the selected disk.
12. Run the prebuilt disko script. It erases, formats, and mounts the disk at `/mnt`.
13. Copy each store path in the list to `/mnt/nix/store` with `cp --archive`, with one `cp` process for each CPU. `pv --line-mode` draws the progress bar. Then load the registration file with `nix-store --store /mnt --load-db`. Do not use `nix copy` here. It handles one path at a time, and it packs each path into an archive and calculates a hash.
14. Run `nixos-install --system <toplevel> --no-root-passwd --no-channel-copy --option substituters "auto?trusted=1"`. The option limits substitution to the live store, which prevents network timeouts. Do not pass an empty list. `nixos-install` puts this option after its own `--extra-substituters`, so an empty list removes the live store too. The system is already on the disk at this step, so `nixos-install` only installs the boot loader.
15. Copy `flake.nix` and `flake.lock` to `/mnt/etc/nixos`.
16. Set the user password with `nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/chpasswd`. The full path is necessary, because `nixos-enter` keeps the `PATH` of the live system, and those store paths do not exist on the installed disk.
17. Run `shred -u /tmp/disk-password`.
18. Unmount `/mnt`, close the LUKS device, and run `sync`.
19. Ask the user to remove the USB stick and press Enter, then write `b` to `/proc/sysrq-trigger`. The live system runs from the USB stick, so a program such as `reboot` cannot load after the stick is gone. The write is a shell builtin and needs no file from the stick.

Each step that prints much output runs behind a `gum spin` line, and its output goes to `/tmp/install.log`. When a step fails, the script prints the last 30 lines of the log and the log path, stops, and starts a shell on tty1.

An environment variable `INSTALLER_ANSWERS` names a file that sets `hostname`, `password`, and `disk`. The file can also set `nvidia=true` and `vm=true`. The default for each is `false`. When the variable is set, the script skips the form.

## After install

1. On first boot systemd-boot starts and the initrd asks for the LUKS passphrase.
2. Join WiFi, then move the host to the latest revision of this repository:

```sh
update-system-flake && sudo nixos-rebuild switch
```

## Out of scope

- TPM or FIDO unlock for LUKS.
- Secure Boot.
- `nixos-facter` reports. The host flake can gain one later without a change to the installer.
- A variable username.
- Timezone or keyboard layout in the form.
