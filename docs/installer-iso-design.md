# Installer ISO Design

## Goal

A bootable USB image installs the workstation configuration on a new machine with no network. The image boots to a text form. The form asks for a hostname and a password. After one confirmation the installer partitions the largest internal disk, installs the system, and reboots.

The username is fixed. It comes from `config.user.name` in this repository. The timezone and the keyboard layout are declared in the template. A host flake can override either one.

This design builds on Options A and C in `nixos-hardware-configuration-options.md`.

## Prerequisites in this repository

- Add `disko` as a flake input. It follows `nixpkgs`.
- Add `flake.modules.nixos.generic-hardware`. It holds the vendor-neutral hardware settings from Option C: `hardware.enableAllHardware`, both microcode packages, `networking.useDHCP`.
- Add `flake.modules.nixos.disk-layout`. It holds the disko layout below.
- Add `flake.modules.nixos.workstation`. It imports every module that `nixos-sandbox` imports today, except `utm-vm`, plus `generic-hardware`, `disk-layout`, and the home-manager block. `nixos-sandbox` keeps the QEMU guest profile and `utm-vm` instead of `disk-layout`.
- The `workstation` aggregate declares `time.timeZone`, `services.xserver.xkb.layout`, `console.useXkbConfig = true`, `networking.networkmanager.enable = true`, and `zramSwap.enable = true`.
- The Hyprland module reads `input:kb_layout` from `services.xserver.xkb.layout`.
- The `workstation` aggregate logs the fixed user in without a prompt, through `services.greetd` with an autologin session. The LUKS passphrase at boot is the only password typed.
- The `workstation` aggregate sets `networking.hostName = ""`. NixOS then does not manage `/etc/hostname`, and systemd reads the hostname from that file at boot.
- The zsh module defines a shell alias `update-system-flake` that runs `nix flake update system --flake /etc/nixos`.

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

At boot the initrd asks for the LUKS passphrase. The session then logs in without a second prompt. TPM unlock through `systemd-cryptenroll` is out of scope, because it needs Secure Boot to be meaningful.

## Install-time inputs

| Input | Destination | Mechanism |
|---|---|---|
| hostname | `/etc/hostname` | runtime, a plain file |
| disk device | `/dev/install-target` | runtime, a symbolic link |
| architecture | `nixpkgs.hostPlatform` | host flake, from `uname -m` |
| password | LUKS key slot and `/etc/shadow` | runtime, never in the Nix store |

No install-time input changes the closure. The ISO build makes the workstation toplevel and the disko script one time. The installer does not evaluate or build anything. It runs the prebuilt disko script and copies the prebuilt toplevel.

Keep this property. An option that takes an install-time value changes the toplevel, and the installer then must evaluate and rebuild on the target. Nix does not substitute a derivation that sets `allowSubstitutes = false`, so such a rebuild also builds most of the configuration files and wrappers again, with their build inputs.

## Host flake

The installer writes this flake to `/mnt/etc/nixos` after install. The system uses it for each later `nixos-rebuild`. It evaluates to the same toplevel that the ISO holds.

```nix
{
  inputs.system.url = "github:mbarneyjr/system.nix/<rev>";
  outputs = { system, ... }: {
    nixosConfigurations.<hostname> = system.inputs.nixpkgs.lib.nixosSystem {
      modules = [
        system.modules.nixos.workstation
        { nixpkgs.hostPlatform = "<arch>"; }
      ];
    };
  };
}
```

The installer writes `flake.lock` next to it. The ISO build derives this lock from the repository lock: every node is copied, and the root gains one `system` node locked to the ISO's own revision and narHash. A release ISO requires a clean git tree, because `self.rev` must exist. A dirty tree gives a `path:` input, which is for a local test only.

The `nixosConfigurations.<hostname>` name must be the hostname in `/etc/hostname`, because `nixos-rebuild` selects the configuration by the current hostname.

## ISO store

The installer script contains the store paths of the workstation toplevel, the disko script, and a `closureInfo` derivation. The `closureInfo` roots are the workstation toplevel and the repository source. It holds the list of store paths in that closure and a registration file for `nix-store --load-db`. The ISO closure therefore includes the toplevel, the disko script, the repository source, and their runtime closures. The ISO does not carry build inputs or the sources of the flake inputs.

The installer copies the repository source to the installed store, so the `path:` input of a local test ISO resolves after install. The first `nixos-rebuild` fetches the other flake inputs from the network.

## ISO configuration

`flake.modules.nixos.installer` holds the ISO configuration in `modules/installer/default.nix`. `flake.nixosConfigurations.installer-x86_64` and `installer-aarch64` import it together with `installation-cd-minimal.nix`. `flake.packages.<arch>.installer-iso` exposes `config.system.build.isoImage`.

- `isoImage.squashfsCompression = "zstd -Xcompression-level 19"`. The high level makes the ISO build slower and the image smaller. The install then reads less data from the USB stick.
- `boot.loader.timeout = lib.mkForce 0`. In UEFI mode the ISO starts its default entry with no boot menu. In legacy BIOS mode a value of 0 makes the menu wait for a key. The installed system supports UEFI only, so a menu that waits shows that the machine started in the wrong mode.
- `boot.consoleLogLevel = 3` and the kernel parameters `quiet`, `systemd.show_status=false`, `rd.systemd.show_status=false`, and `udev.log_level=3`. The ISO boot shows no kernel or service status lines. The installer script clears the screen before it draws the form. To see the boot messages for a diagnosis, run `journalctl -b` in the shell on tty1.
- `environment.systemPackages` holds `gum` and the installer script.
- `nix.settings` holds the cache and trusted keys from `nix-settings.nix`, for use after install.
- `users.users.nixos.openssh.authorizedKeys.keys` holds the user's SSH key for remote debugging.
- `networking.networkmanager.enable = true`.
- `systemd.services.installer` runs the installer script on `/dev/tty1`. It conflicts with `getty@tty1.service` and uses `StandardInput = "tty"`, `TTYPath = "/dev/tty1"`, `TTYReset = true`, `SendSIGHUP = true`, and `Type = "idle"`. An interactive shell ignores `SIGTERM`, so without `SendSIGHUP` a reboot waits 90 seconds for the shell on tty1. When the script exits without an install, it starts a shell on the same terminal.
- `/etc/installer/host-flake.lock` holds the derived lock file.
- `/etc/installer/system-rev` holds the repository revision.

The ISO is public. It embeds only the public workstation closure. Private inputs arrive through the host flake after install.

## Orchestration

No external tool drives the install. The chain is:

1. CI builds the ISO and publishes it.
2. The systemd unit in the ISO configuration owns tty1 and runs the script after boot.
3. `install-workstation` sequences every tool, handles errors, and cleans up.

`install-workstation` is a shell script packaged with `writeShellApplication`. It lives at `modules/installer/install-workstation.sh`.

## Installer script

1. Print a header with the repository revision, the architecture, and the build date.
2. Read the hostname with `gum input`. Accept `[a-z0-9-]` only.
3. Read the password twice with `gum input --password`. Reject a mismatch.
4. Select the largest disk where `lsblk` reports `TYPE=disk` and `RM=0`, and which does not back `/iso`.
5. Show a summary and the disk that the installer erases. Ask for confirmation with `gum confirm`.
6. Write the password to `/tmp/disk-password` with mode 0600.
7. Release the disk from an earlier run, then write zeros to its first 2 GiB. disko formats a partition only when `blkid` finds no filesystem on it, so a signature from an older layout at the same offset makes disko skip the format. Both new partitions start in the first 2 GiB.
8. Point `/dev/install-target` at the selected disk.
9. Run the prebuilt disko script. It erases, formats, and mounts the disk at `/mnt`.
10. Copy each store path in the `closureInfo` list to `/mnt/nix/store` with `cp --archive`, with one `cp` process for each CPU. Each `cp` that completes prints one line, and `pv --line-mode` draws the progress bar from those lines. Then load the registration file with `nix-store --store /mnt --load-db`. Do not use `nix copy` here. It handles one path at a time, and it packs each path into an archive and calculates a hash. The file copy skips the hash check, which is acceptable because the source is the read-only store of the ISO. `nix-store --store /mnt --verify --check-contents` checks the result when a diagnosis needs it.
11. Run `nixos-install --system <toplevel> --no-root-passwd --no-channel-copy --option substituters "auto?trusted=1"`. The option limits substitution to the ISO store, which prevents network timeouts. Do not pass an empty list. `nixos-install` puts this option after its own `--extra-substituters`, so an empty list removes the ISO store too. The system is already on the disk at this step, so `nixos-install` only installs the boot loader.
12. Write the hostname to `/mnt/etc/hostname`.
13. Write `flake.nix` and `flake.lock` to `/mnt/etc/nixos`.
14. Set the user password with `nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/chpasswd`. The password comes through standard input. The full path is necessary, because `nixos-enter` keeps the `PATH` of the live system, and those store paths do not exist on the installed disk.
15. Run `shred -u /tmp/disk-password`.
16. Unmount `/mnt`, close the LUKS device, and run `sync`.
17. Ask the user to remove the USB stick and press Enter, then write `b` to `/proc/sysrq-trigger`. The live system runs from the USB stick, so a program such as `reboot` cannot load after the stick is gone. The write to `/proc/sysrq-trigger` is a shell builtin and needs no file from the stick. The kernel restarts the machine immediately, which is safe because the installed disk is already unmounted.

Each step that prints much output runs behind a `gum spin` line, and its output goes to `/tmp/install.log`. The screen shows one line for each completed step. The system copy shows a progress bar from `pv`, with the elapsed time and the estimated time that remains. The bar counts completed store paths, not bytes, so it moves unevenly when a large path is in progress. When a step fails, the script prints the last 30 lines of the log and the log path, stops, and starts a shell on tty1.

An environment variable `INSTALLER_ANSWERS` names a file with the hostname, the password, and the disk. When it is set, the script skips the form. The VM test uses this mode.

## Install experience

1. Download the ISO and write it to a USB stick:

```sh
curl -O https://nix.barney.dev/installer-x86_64.iso
sudo dd if=installer-x86_64.iso of=/dev/rdiskN bs=4m status=progress
```

2. Boot the machine from USB. The boot menu has one entry.
3. tty1 shows the form:

```
system.nix installer   rev 3f1a9c2   x86_64-linux   2026-11-12

Hostname
> thinkpad

Password
> ••••••••••
Confirm password
> ••••••••••

Hostname   thinkpad
User       mbarney
Disk       /dev/nvme0n1   Samsung SSD 990 PRO 2TB   1.8T

This erases /dev/nvme0n1. Install?  [Yes]  No
```

4. The install shows one line for each step and a progress bar for the system copy. The system copy is the longest step, and its time depends on USB speed.
5. The script prints `Installed thinkpad. Remove the USB stick and press Enter to reboot.`
6. On first boot systemd-boot starts and the initrd asks for the LUKS passphrase. The session starts without a login prompt.
7. Join WiFi, then move the host to the latest template:

```sh
update-system-flake && nixos-rebuild switch
```

`update-system-flake` is the alias for `nix flake update system --flake /etc/nixos`.

## Verification

`checks.<arch>.installer-offline` is a NixOS VM test modeled on the disko-install test:

1. Boot one machine from the ISO with a blank virtual disk and no network.
2. Run `install-workstation` with `INSTALLER_ANSWERS`.
3. Reboot the machine from the virtual disk and unlock LUKS with the test password.
4. Assert the hostname and a running session for the user.

This test is the only proof that the ISO store holds the complete closure and that the installed system boots.

## CI and distribution

- Add `ubuntu-latest` and `ubuntu-24.04-arm` jobs. Each builds `workstation`, pushes it to the cache, builds `installer-iso`, runs `installer-offline`, and publishes the ISO.
- `ubuntu-latest` has about 14 GB of free disk. The closure, the squashfs, and the ISO may not fit together. Add a step that removes preinstalled tooling, or use a larger runner.
- The ISO goes to the cache bucket with the role that `upload-cache` already assumes:

```sh
aws s3 cp result/iso/*.iso s3://nix.barney.dev/installer-x86_64.iso --cache-control no-cache
sha256sum result/iso/*.iso | aws s3 cp - s3://nix.barney.dev/installer-x86_64.iso.sha256
```

- The bucket serves through CloudFront. `Cache-Control: no-cache` on the ISO object prevents a stale download after a new build.
- One key per architecture holds the latest ISO. An S3 PUT replaces the object atomically.
- The bucket has versioning enabled. A lifecycle rule expires old versions of the ISO keys after a set number of days.
- GitHub release assets cap at 2 GiB per file, so the bucket is the only publish target.
- The ISO snapshots one revision. Hosts update from the cache, not from the ISO.

## Out of scope

- TPM or FIDO unlock for LUKS.
- Secure Boot.
- `nixos-facter` reports. The host flake can gain one later without a change to the installer.
- A variable username.
- Timezone or keyboard layout in the form.
