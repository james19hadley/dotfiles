-- Extra autostart processes
hl.on("hyprland.start", function()
  hl.exec_cmd("pkill hypridle || true")
  hl.exec_cmd("systemctl --user start omarchy-touchpad-gestures.service || true")
  hl.exec_cmd("sleep 2 && omarchy-shell -q nightlight refresh || true")
end)

o.launch_on_start("hyprsunset")
