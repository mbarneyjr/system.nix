rev=$(cat /etc/installer/system-rev)
system_url=$(cat /etc/installer/system-url)
platform="$(uname -m)-linux"

printf '\033c'
gum style --border double --padding "0 2" "system.nix installer" "rev ${rev}" "${platform}"

if [[ -n "${INSTALLER_ANSWERS:-}" ]]; then
  # shellcheck disable=SC1090
  source "${INSTALLER_ANSWERS}"
else
  while true; do
    hostname=$(gum input --header "Hostname" --placeholder "thinkpad")
    [[ "${hostname}" =~ ^[a-z0-9-]+$ ]] && break
    gum style --foreground 1 "Use lowercase letters, digits, and hyphens only."
  done

  while true; do
    password=$(gum input --password --header "Password")
    confirm=$(gum input --password --header "Confirm password")
    [[ -n "${password}" && "${password}" == "${confirm}" ]] && break
    gum style --foreground 1 "Passwords do not match."
  done

  iso_source=$(findmnt -no SOURCE /iso)
  iso_device=$(lsblk -no PKNAME "${iso_source}" 2>/dev/null | head -1)
  [[ -z "${iso_device}" ]] && iso_device=$(basename "${iso_source}")
  disk=$(lsblk -dnbo NAME,SIZE,RM,TYPE | awk -v iso="${iso_device}" '$3 == 0 && $4 == "disk" && $1 != iso' | sort -k2 -n -r | head -1 | awk '{ print "/dev/" $1 }')
  if [[ -z "${disk}" ]]; then
    gum style --foreground 1 "No internal disk found."
    exit 1
  fi
fi

disk_description=$(lsblk -dno MODEL,SIZE "${disk}" | tr -s ' ')

gum style --padding "1 2" \
  "Hostname   ${hostname}" \
  "User       ${user}" \
  "Disk       ${disk}   ${disk_description}"

if [[ -z "${INSTALLER_ANSWERS:-}" ]]; then
  gum confirm "This erases ${disk}. Install?" || exit 1
fi

install -m 0600 /dev/null /tmp/disk-password
printf '%s' "${password}" >/tmp/disk-password

log=/tmp/install.log
: >"${log}"

report_failure() {
  gum style --foreground 1 "Failed: $1"
  tail -n 30 "${log}"
  gum style "Complete log: ${log}"
  exit 1
}

run_step() {
  local title="$1"
  shift
  # shellcheck disable=SC2016
  if gum spin --title "${title}" -- bash -c 'log="$1"; shift; "$@" >>"${log}" 2>&1' _ "${log}" "$@"; then
    gum style --foreground 2 "Done: ${title}"
  else
    report_failure "${title}"
  fi
}

umount -R /mnt 2>/dev/null || true
cryptsetup close cryptroot 2>/dev/null || true
ln -sfn "${disk}" /dev/install-target

run_step "Clear the start of ${disk}" \
  dd if=/dev/zero of="${disk}" bs=1M count=2048 oflag=direct

run_step "Partition and encrypt ${disk}" \
  "${disko_script}"

install -d -m 1775 -g nixbld /mnt/nix/store

gum style "Copy the system to ${disk}"
# shellcheck disable=SC2016
xargs --arg-file "${system_closure}/store-paths" --max-procs "$(nproc)" --max-args 1 \
  sh -c 'cp --archive --target-directory /mnt/nix/store "$1" && echo' _ 2>>"${log}" |
  pv --line-mode --size "$(wc -l <"${system_closure}/store-paths")" --progress --timer --eta >/dev/null ||
  report_failure "Copy the system to ${disk}"
gum style --foreground 2 "Done: Copy the system to ${disk}"

# shellcheck disable=SC2016
run_step "Register the system" \
  bash -c 'nix-store --store /mnt --load-db <"$1"' _ "${system_closure}/registration"

run_step "Install the boot loader" \
  nixos-install \
  --system "${system_toplevel}" \
  --no-root-passwd \
  --no-channel-copy \
  --option substituters "auto?trusted=1"

printf '%s\n' "${hostname}" >/mnt/etc/hostname

mkdir -p /mnt/etc/nixos
cat >/mnt/etc/nixos/flake.nix <<EOF
{
  inputs.system.url = "${system_url}";
  outputs = { system, ... }: {
    nixosConfigurations.${hostname} = system.inputs.nixpkgs.lib.nixosSystem {
      modules = [
        system.modules.nixos.workstation
        { nixpkgs.hostPlatform = "${platform}"; }
      ];
    };
  };
}
EOF
cp /etc/installer/host-flake.lock /mnt/etc/nixos/flake.lock

printf '%s:%s\n' "${user}" "${password}" |
  nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/chpasswd >>"${log}" 2>&1 ||
  report_failure "Set the user password"
gum style --foreground 2 "Done: Set the user password"

shred -u /tmp/disk-password
umount -R /mnt
cryptsetup close cryptroot
sync

gum style --padding "1 2" "Installed ${hostname}. Remove the USB stick and press Enter to reboot."
read -r
echo b >/proc/sysrq-trigger
