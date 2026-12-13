hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Display Settings
-- hl.bind("F8", hl.dsp.exec_cmd("nwg-displays"), {description = "Launches Display Settings"})
-- hl.bind("SUPER+P", hl.dsp.exec_cmd("nwg-displays"), {description = "Launches Display Settings"})
hl.unbind("SUPER + P")
hl.bind("SUPER + P", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/project-display-toggle.sh"), {description = "Displays: Switch display mode"})
hl.bind("F8", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/project-display-toggle.sh"), {description = "Displays: Switch display mode"})
hl.bind("SUPER + ALT + P", hl.dsp.window.pin(), {description = "Window: Pin"})

hl.bind("Caps_Lock", hl.dsp.exec_cmd('qs -c "$qsConfig" ipc call osdVolume lockKey capslock'),
    {release = true, non_consuming = true, ignore_mods = true, description = "Show Caps Lock state"})
hl.unbind("Num_Lock")
hl.bind("Num_Lock", hl.dsp.exec_cmd('qs -c "$qsConfig" ipc call osdVolume lockKey numlock'),
    {release = true, non_consuming = true, ignore_mods = true, description = "Show Num Lock state"})
