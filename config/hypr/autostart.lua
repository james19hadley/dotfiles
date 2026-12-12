-- Extra autostart processes
hl.on("hyprland.start", function()
  hl.exec_cmd("pkill hypridle || true")
  hl.exec_cmd("systemctl --user start omarchy-touchpad-gestures.service || true")
  hl.exec_cmd("hyprsunset || true")
end)
