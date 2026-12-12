# Zotac ZBOX Magnus One (`omarchy-2`) Hardware Fixes

System-level configs for the Zotac ZBOX Magnus One (`ZBOX-ECM73070C`, RTX 3070 GA104).

## GPU `Xid 79: GPU has fallen off the bus` Fix

Root cause: marginal PCIe `lane 5` (`LaneErrStat: LaneErr at lane: 5`) causing `x16 -> x4` link collapse under PCIe Gen3 (8.0 GT/s) link retraining and BIOS-enabled ASPM L0s/L1 (previously left active by `pcie_aspm=off`).

Applied configs:
- `etc/limine-entry-tool.d/pcie-aspm.conf` — switches to `pcie_aspm.policy=performance pcie_port_pm=off` so Linux takes ACPI `_OSC` control and actively disables ASPM L0s/L1 and root port PM.
- `etc/modprobe.d/99-nvidia-magnus-one.conf` — disables RTD3 (`NVreg_DynamicPowerManagement=0x00`) and caps PCIe speed to Gen2 5.0 GT/s (`RMPcieLinkSpeed=0x29`). Kept in a `99-*` drop-in so Omarchy updates will not overwrite it.
- `etc/udev/rules.d/80-nvidia-pcie-pm.rules` — keeps `00:01.0`, `01:00.0`, and `01:00.1` out of runtime PM, D3cold, and ASPM/ClockPM.
- `etc/systemd/system/nvidia-power-limit.service` — keeps power limit at 165W and clock range 210–1650 MHz.

Apply (or re-apply after reinstall/upgrade):
```bash
sudo ~/dotfiles/hosts/magnus-one/apply.sh
```

## Passwordless LUKS Boot via USB Key (`LUKSKEY`)

Enrolls `/mykey.key` from the plugged-in 128 GB `LUKSKEY` ext4 USB drive (`UUID=15a91e51-926d-477f-8fd5-b3d19ff8f2ba`) as an additional LUKS keyslot and configures `cryptkey=` + `ext4/usb_storage/uas` in initramfs:
```bash
sudo ~/dotfiles/hosts/magnus-one/setup-usb-lukskey.sh
```
Falls back cleanly to the normal LUKS passphrase prompt if the USB drive is unplugged.
