# NixOS Hardware Configuration Options

## Problem

This repository is a template for every machine. `hardware-configuration.nix` is host-specific and does not belong in the template.

Pure flake evaluation reads three things:

- the flake tree
- locked inputs
- paths that Nix fetched or built during the evaluation

Host-local data must enter as an input, or the configuration must not need it.

## Option A: the host owns the top-level flake

The repository is a library. Each host has a small flake at `/etc/nixos/flake.nix` that instantiates it.

```nix
{
  inputs.system.url = "github:mbarneyjr/system.nix";
  outputs = { system, ... }: {
    nixosConfigurations.thinkpad = system.inputs.nixpkgs.lib.nixosSystem {
      modules = [
        system.modules.nixos.workstation
        ./hardware-configuration.nix
        { networking.hostName = "thinkpad"; }
      ];
    };
  };
}
```

- The repository exports `flake.modules.nixos.*`. One aggregate module named `workstation` lists the modules a host needs.
- `nixos-generate-config --flake` writes `flake.nix` and `hardware-configuration.nix` into `/etc/nixos`.
- `nixos-rebuild switch` with no flags uses `/etc/nixos/flake.nix` when it exists.
- Nix copies `/etc/nixos` to the store as a path flake. The host does not need a git repository.
- Private inputs go in the host flake. The public repository never names them.
- The same pattern works for nix-darwin at `/etc/nix-darwin/flake.nix`.
- `nixos-sandbox` stays in the repository as the CI instantiation. Hardware config changes only the initrd, `/etc`, and the toplevel derivation, so packages hit the cache.
- Each host carries its own pin. The pin is deployment state.

Deploy a new template version on a host:

```sh
nix flake update system --flake /etc/nixos && nixos-rebuild switch
```

## Option B: inject hardware as an overridden input

The repository stays the build target. A stub input holds the default.

```nix
inputs.hardware = { url = "./modules/hosts/hardware-stub"; flake = false; };
```

The host module imports `"${inputs.hardware}/hardware-configuration.nix"` behind a `pathExists` guard. The stub builds in CI. Each host overrides the input at build time:

```sh
nixos-rebuild switch --flake ~/system.nix#thinkpad --override-input hardware /etc/nixos/hardware
```

- `--override-input` implies `--no-write-lock-file`. The lock file in the repository does not change.
- `nixos-rebuild` passes `--override-input` through to Nix.
- A registry variant points `nix.registry.hardware` at the host path and uses an indirect input reference. Every build then re-locks the input in memory, and a committed lock shows one host's hash. The flag is cleaner.

## Option C: remove the need for the file

Every value that `nixos-generate-config` emits has a generic replacement:

- Filesystems: use labels or partition labels instead of UUIDs. Disko enforces the layout at install time and emits `by-partlabel` mounts. The device path matters only during install, and `disko --argstr device /dev/nvme0n1` supplies it.
- Initrd modules: set `hardware.enableAllHardware = true`. The NixOS installer uses the same option. It adds the storage, USB, and virtual machine modules and enables redistributable firmware. Add thunderbolt, vmd, usb_storage, and rtsx_pci_sdmmc, which the option does not include.
- `kvm-intel` and `kvm-amd`: both modules carry CPU modalias tables and autoload. Omit them.
- Microcode: enable both vendors. The kernel applies only the matching blob.
- `hostPlatform`: one output per architecture.

The per-host remainder is a hostname, an install-time disk device, and an optional `nixos-hardware` profile. Options A and C compose. The host flake shrinks to a hostname.

## Orthogonal: nixos-facter

`nixos-facter` replaces `nixos-generate-config` with a JSON report. `nixos-facter-modules` consumes the report. It covers GPU and firmware. It does not cover filesystems. The report is host data and enters through Option A or B.

## Rejected approaches

- `builtins.getFlake` on an unlocked host path. Pure mode rejects it.
- A literal `/nix/store/...-hardware.nix` import. Pure evaluation allows only paths it fetched or built in that evaluation.
- An impure derivation that runs `nixos-generate-config` at build time, then import-from-derivation. The sandbox hides `/sys`, and unknown output paths defeat the evaluation cache.
- A `path:` input committed to the lock. The narHash differs per host, so the lock churns on every host.
- An orphan git branch or submodule per host. The host data lands in the repository.
- `nix-build` through flake-compat or npins with pinned hashes. Reproducible, but equivalent to Option A without the flake.

## Recommendation

Use Option A. The repository is a template and each host is an instance. Apply Option C so the per-host instance is a few lines. Use Option B only to keep `build.sh` and the repository as the build target with the least change.
