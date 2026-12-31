#!/bin/bash
set -eu

if [ -f /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
  . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

DOTFILES_DIR=$HOME/dotfiles

get_nix_system() {
  local arch os
  arch=$(uname -m)
  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  case "$arch" in
    arm64) arch="aarch64" ;;
    x86_64) arch="x86_64" ;;
  esac
  echo "${arch}-${os}"
}

SYSTEM=$(get_nix_system)
CURRENT_USER="$USER"

export NIX_CONFIG="extra-experimental-features = nix-command flakes
${NIX_CONFIG:-}"

if [[ "$(uname -s)" == "Darwin" ]]; then
  sudo sh -c "export USER='$CURRENT_USER' NIX_CONFIG='$NIX_CONFIG'; nix run '$DOTFILES_DIR/nix#darwin-rebuild' -- switch --flake '$DOTFILES_DIR/nix#${SYSTEM}' --impure"
else
  nix run "$DOTFILES_DIR/nix#home-manager" -- switch -b backup --flake "$DOTFILES_DIR/nix#${SYSTEM}" --impure
fi
