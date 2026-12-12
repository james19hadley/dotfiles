#!/usr/bin/env bash
set -euo pipefail

# Configure passwordless LUKS unlock on omarchy-2 using the existing 128GB LUKSKEY USB drive.
# Preserves /mykey.key on the USB drive (reuses it as an additional LUKS slot) and falls back
# to the normal Plymouth passphrase prompt if the USB drive is unplugged.

if (( EUID != 0 )); then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

LUKS_DEV="/dev/disk/by-partuuid/169e7d0c-fa92-4044-ac08-556d31153ee7"
USB_UUID="15a91e51-926d-477f-8fd5-b3d19ff8f2ba"
USB_DEV="/dev/disk/by-uuid/$USB_UUID"
KEY_REL_PATH="/mykey.key"

if [[ ! -b "$LUKS_DEV" ]]; then
  echo "ERROR: LUKS partition $LUKS_DEV not found. Are you running this on omarchy-2?" >&2
  exit 1
fi

if [[ ! -b "$USB_DEV" ]]; then
  echo "ERROR: USB drive with UUID=$USB_UUID (label LUKSKEY) is not plugged in." >&2
  exit 1
fi

MNT_TEMP=""
cleanup() {
  if [[ -n "$MNT_TEMP" ]]; then
    umount "$MNT_TEMP" 2>/dev/null || true
    rmdir "$MNT_TEMP" 2>/dev/null || true
  fi
}
trap cleanup EXIT

MNT_EXISTING="$(findmnt -rn -o TARGET "$USB_DEV" | head -n 1 || true)"
if [[ -n "$MNT_EXISTING" ]]; then
  KEY_PATH="${MNT_EXISTING}${KEY_REL_PATH}"
else
  MNT_TEMP="$(mktemp -d /tmp/lukskey.XXXXXX)"
  mount -o ro "$USB_DEV" "$MNT_TEMP"
  KEY_PATH="${MNT_TEMP}${KEY_REL_PATH}"
fi

if [[ ! -f "$KEY_PATH" ]]; then
  echo "ERROR: Keyfile not found at $KEY_PATH" >&2
  exit 1
fi

echo "==> Checking whether $KEY_PATH already unlocks $LUKS_DEV..."
if cryptsetup open --test-passphrase --key-file "$KEY_PATH" "$LUKS_DEV" 2>/dev/null; then
  echo "    Keyfile is already enrolled in LUKS."
else
  echo "==> Enrolling $KEY_PATH as an additional LUKS keyslot on $LUKS_DEV..."
  echo "    (Enter your existing LUKS passphrase once when prompted.)"
  cryptsetup luksAddKey "$LUKS_DEV" "$KEY_PATH"
fi

echo "==> Adding ext4 + USB storage modules to initramfs..."
cat > /etc/mkinitcpio.conf.d/luks_usb_key.conf <<'EOF'
# Required by the encrypt hook to mount the ext4 LUKSKEY USB drive at early boot
MODULES+=(ext4 usb_storage uas)
EOF

echo "==> Configuring Limine kernel cmdline cryptkey=..."
cat > /etc/limine-entry-tool.d/luks-key.conf <<EOF
# Auto-unlock root LUKS via LUKSKEY USB drive; falls back to passphrase if unplugged
KERNEL_CMDLINE[default]+=" cryptkey=UUID=${USB_UUID}:ext4:${KEY_REL_PATH} rootdelay=5"
EOF

echo "==> Rebuilding UKI and Limine boot entries..."
limine-update

echo "==> Done! On the next reboot, omarchy-2 will unlock automatically while the LUKSKEY USB is plugged in."
echo "    If the USB drive is unplugged, it will wait ~5s and fall back to the normal passphrase prompt."
