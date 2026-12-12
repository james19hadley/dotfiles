#!/usr/bin/env bash
set -euo pipefail

if (( EUID != 0 )); then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Installing Limine PCIe ASPM / Port PM config..."
install -Dm644 "$SCRIPT_DIR/etc/limine-entry-tool.d/pcie-aspm.conf" \
  /etc/limine-entry-tool.d/pcie-aspm.conf

echo "==> Installing NVIDIA modprobe drop-in (99-nvidia-magnus-one.conf)..."
cat > /etc/modprobe.d/nvidia.conf <<'EOF'
options nvidia_drm modeset=1 fbdev=1
EOF
install -Dm644 "$SCRIPT_DIR/etc/modprobe.d/99-nvidia-magnus-one.conf" \
  /etc/modprobe.d/99-nvidia-magnus-one.conf

echo "==> Installing udev PCIe PM / D3cold / ASPM rule..."
install -Dm644 "$SCRIPT_DIR/etc/udev/rules.d/80-nvidia-pcie-pm.rules" \
  /etc/udev/rules.d/80-nvidia-pcie-pm.rules
udevadm control --reload-rules

echo "==> Installing systemd NVIDIA power-limit service..."
install -Dm644 "$SCRIPT_DIR/etc/systemd/system/nvidia-power-limit.service" \
  /etc/systemd/system/nvidia-power-limit.service
systemctl daemon-reload
systemctl disable nvidia-gpu-stabilize.service 2>/dev/null || true
systemctl enable nvidia-persistenced.service nvidia-power-limit.service

echo "==> Rebuilding UKI and Limine boot entries..."
limine-update

echo "==> Done! Reboot to apply all kernel/modprobe changes."
