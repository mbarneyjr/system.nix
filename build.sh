#!/usr/bin/env bash
# shellcheck disable=SC2068

if [[ "$(uname -m)" == "x86_64" ]]; then
  ARCH="x86_64"
elif [[ "$(uname -m)" == "aarch64" ]]; then
  ARCH="aarch64"
elif [[ "$(uname -m)" == "arm64" ]]; then
  ARCH="aarch64"
else
  echo "Unsupported architecture: $(uname -m)"
  exit 1
fi

NIX_FLAGS=(
  --extra-experimental-features 'nix-command flakes'
  --extra-substituters 'https://nix.barney.dev/ https://cache.nixos.org/'
  --extra-trusted-public-keys 'nix.barney.dev-1:Wz6Nj2M/3PogEKI4/SRIdUm83QlC6zZN/0CCTS9oJ2o= cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY='
)

if [[ "$(uname)" == "Darwin" ]]; then
  echo "Building system.nix for macOS on ${ARCH}..."
  sudo -H nix run \
    "${NIX_FLAGS[@]}" \
    nix-darwin/master#darwin-rebuild -- \
    switch --flake ~/system.nix#${ARCH} ${@}
fi

if [[ "$(uname)" == "Linux" && -f /etc/NIXOS ]]; then
  if [[ ! -f /etc/nixos/flake.nix ]]; then
    echo "/etc/nixos/flake.nix does not exist. Install this machine from the installer ISO."
    exit 1
  fi

  echo "Building the host flake in /etc/nixos with ~/system.nix..."
  sudo -H nix run \
    "${NIX_FLAGS[@]}" \
    nixpkgs#nixos-rebuild -- \
    switch --flake /etc/nixos --override-input system "git+file://${HOME}/system.nix" ${@}
fi
