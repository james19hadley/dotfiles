#!/bin/bash

# Install/apply dotfiles configs to current system

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Setting up target directories..."
mkdir -p ~/.config/hypr ~/.config/waybar ~/.config/omarchy ~/.config/systemd/user ~/.local/bin ~/.local/src/omarchy-gestures

echo "==> Installing Hyprland configs..."
cp -a "$DOTFILES_DIR/config/hypr/." ~/.config/hypr/

echo "==> Installing Waybar configs..."
cp -a "$DOTFILES_DIR/config/waybar/." ~/.config/waybar/

echo "==> Installing Omarchy configs..."
cp -a "$DOTFILES_DIR/config/omarchy/." ~/.config/omarchy/

echo "==> Installing systemd user units..."
cp -a "$DOTFILES_DIR/config/systemd/user/." ~/.config/systemd/user/

echo "==> Stopping running services before file replacement..."
systemctl --user stop omarchy-touchpad-gestures.service 2>/dev/null || true

echo "==> Installing custom scripts and utilities..."
cp -a --remove-destination "$DOTFILES_DIR/bin/." ~/.local/bin/
chmod +x ~/.local/bin/omarchy-* ~/.local/bin/update-antigravity ~/.local/bin/playwright-cli 2>/dev/null || true

echo "==> Installing gestures source..."
cp -a "$DOTFILES_DIR/src/omarchy-gestures/." ~/.local/src/omarchy-gestures/

# Clean up obsolete custom display scripts removed from dotfiles
rm -f ~/.local/bin/omarchy-menu-display ~/.local/bin/omarchy-display-apply ~/.config/omarchy/display_profile ~/.config/omarchy/mirror_base 2>/dev/null || true

echo "==> Compiling gestures daemon..."
if command -v gcc >/dev/null 2>&1; then
  gcc -O2 "$DOTFILES_DIR/src/omarchy-gestures/omarchy-touchpad-gestures.c" -linput -ludev -lm -o ~/.local/bin/omarchy-touchpad-gestures 2>/dev/null || true
  chmod +x ~/.local/bin/omarchy-touchpad-gestures 2>/dev/null || true
fi

echo "==> Reloading user systemd daemon and services..."
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable --now omarchy-touchpad-gestures.service 2>/dev/null || true

echo "==> Reloading Hyprland and Omarchy shell..."
hyprctl reload 2>/dev/null || true
omarchy restart shell 2>/dev/null || true

echo "==> Dotfiles setup completed successfully!"
