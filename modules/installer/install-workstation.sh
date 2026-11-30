rev=$(cat /etc/installer/system-rev)
platform="$(uname -m)-linux"

available_features=()
detected_features=()

# check if the machine has an nvidia card
available_features+=(nvidia)
for device in /sys/bus/pci/devices/*; do
  [[ "$(<"${device}/vendor")" == "0x10de" ]] || continue # NVIDIA
  [[ "$(<"${device}/class")" == 0x03* ]] || continue     # display devices
  if (($(<"${device}/device") >= 0x1e00)); then          # device supports latest nvidia drivers
    detected_features+=(nvidia)
  fi
  break
done

# check if the machine is a vm
available_features+=(vm)
virtualization=$(systemd-detect-virt --vm || true)
if [[ "${virtualization}" == "qemu" || "${virtualization}" == "kvm" ]]; then
  detected_features+=(vm)
fi

printf '\033c'
gum style --border double --padding "0 2" "system.nix installer" "rev ${rev}"

while true; do
  hostname=$(gum input --header "Hostname" --placeholder "thinkpad")
  [[ "${hostname}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] && break
  gum style --foreground 1 "Use lowercase letters, digits, and hyphens only."
done

while true; do
  password=$(gum input --password --header "Password")
  confirm=$(gum input --password --header "Confirm password")
  [[ -n "${password}" && "${password}" == "${confirm}" ]] && break
  gum style --foreground 1 "Passwords do not match."
done

selection=$(gum choose --no-limit \
  --header "Additional Modules" \
  --cursor-prefix "[ ] " \
  --unselected-prefix "[ ] " \
  --selected-prefix "[x] " \
  --selected "$(IFS=, && printf '%s' "${detected_features[*]}")" \
  "${available_features[@]}")
mapfile -t features < <(printf '%s' "${selection}")

iso_source=$(findmnt -no SOURCE /iso)
iso_device=$(lsblk -no PKNAME "${iso_source}" 2>/dev/null | head -1)
[[ -z "${iso_device}" ]] && iso_device=$(basename "${iso_source}")
mapfile -t disk_names < <(lsblk -dnbo NAME,SIZE,RM,TYPE | awk -v iso="${iso_device}" '$3 == 0 && $4 == "disk" && $1 != iso' | sort -k2 -n -r | awk '{ print $1 }')
if ((${#disk_names[@]} == 0)); then
  gum style --foreground 1 "No internal disk found."
  exit 1
fi
disk_choices=()
for disk_name in "${disk_names[@]}"; do
  disk_choices+=("$(lsblk -dno PATH,SIZE,MODEL "/dev/${disk_name}" | tr -s ' ')")
done
disk_choice=$(gum choose --select-if-one --header "Disk to erase" "${disk_choices[@]}")
disk=${disk_choice%% *}

disk_description=$(lsblk -dno MODEL,SIZE "${disk}" | tr -s ' ')

gum style --padding "1 2" \
  "Hostname   ${hostname}" \
  "User       ${user}" \
  "Features   ${features[*]:-none}" \
  "Disk       ${disk}   ${disk_description}"

gum confirm "This erases ${disk}. Install?" || exit 1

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

host_flake=/tmp/host-flake
mkdir -p "${host_flake}"
rm -f "${host_flake}/flake.lock"
{
  cat <<FLAKE
{
  inputs.system.url = "github:mbarneyjr/system.nix";
  outputs = { system, ... }: {
    nixosConfigurations.${hostname} = system.inputs.nixpkgs.lib.nixosSystem {
      modules = [
        system.modules.nixos.workstation
FLAKE
  for feature in "${features[@]}"; do
    printf '        system.modules.nixos.%s\n' "${feature}"
  done
  cat <<FLAKE
        {
          networking.hostName = "${hostname}";
          nixpkgs.hostPlatform = "${platform}";
          system.stateVersion = "${state_version}";
        }
      ];
    };
  };
}
FLAKE
} >"${host_flake}/flake.nix"

run_step "Lock the host flake" \
  nix flake lock --offline --override-input system "path:${system_source}" "path:${host_flake}"

run_step "Build the system for ${hostname}" \
  nix build --offline --print-build-logs --no-update-lock-file \
  --out-link /tmp/system \
  "path:${host_flake}#nixosConfigurations.${hostname}.config.system.build.toplevel"
system_toplevel=$(readlink -f /tmp/system)

store_paths=/tmp/store-paths
nix-store --query --requisites "${system_toplevel}" "${system_source}" >"${store_paths}"
# shellcheck disable=SC2046
nix-store --dump-db $(<"${store_paths}") >/tmp/registration

install -m 0600 /dev/null /tmp/disk-password
printf '%s' "${password}" >/tmp/disk-password

umount -R /mnt 2>/dev/null || true
cryptsetup close cryptroot 2>/dev/null || true
ln -sfn "${disk}" /dev/install-target

run_step "Erase the partition table and file system signatures of ${disk}" \
  dd if=/dev/zero of="${disk}" bs=1M count=2048 oflag=direct

run_step "Partition and encrypt ${disk}" \
  "${disko_script}"

install -d -m 1775 -g nixbld /mnt/nix/store

gum style "Copy the system to ${disk}"
# shellcheck disable=SC2016
xargs --arg-file "${store_paths}" --max-procs "$(nproc)" --max-args 1 \
  sh -c 'cp --archive --target-directory /mnt/nix/store "$1" && echo' _ 2>>"${log}" |
  pv --line-mode --size "$(wc -l <"${store_paths}")" --progress --timer --eta >/dev/null ||
  report_failure "Copy the system to ${disk}"
gum style --foreground 2 "Done: Copy the system to ${disk}"

run_step "Register the system" \
  bash -c 'nix-store --store /mnt --load-db </tmp/registration'

run_step "Install the boot loader" \
  nixos-install \
  --system "${system_toplevel}" \
  --no-root-passwd \
  --no-channel-copy \
  --option substituters "auto?trusted=1"

mkdir -p /mnt/etc/nixos
install -m 0644 "${host_flake}/flake.nix" "${host_flake}/flake.lock" /mnt/etc/nixos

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
