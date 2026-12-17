#!/usr/bin/env bash
# Author: Evan Wise
# Purpose: Rebuilds the installed Hyprland -git packages in dependency order,
#          installing each before the next so later builds link against it.

set -o errexit
set -o nounset

# Libraries first, then the compositor, then the apps built on the libraries.
# Packages that are not installed are skipped.
order=(
  hyprwayland-scanner-git
  hyprutils-git
  hyprlang-git
  hyprcursor-git
  hyprgraphics-git
  hyprland-protocols-git
  hyprwire-git
  aquamarine-git
  hyprtoolkit-git
  hyprland-guiutils-git
  hyprland-qt-support-git
  hyprland-qtutils-git
  hyprland-git
  xdg-desktop-portal-hyprland-git
  hyprlock-git
  hypridle-git
  hyprlauncher-git
  hyprpicker-git
  hyprpolkitagent-git
)

for pkg in "${order[@]}"; do
  if ! pacman -Qq "$pkg" &>/dev/null; then
    echo "Skipping $pkg (not installed)"
    continue
  fi
  echo "==> Rebuilding $pkg"
  paru -S --rebuild --noconfirm "$pkg"
done
