#!/bin/bash
pidof hyprlock >/dev/null && exit 0
wall=$(sed -n 's/^ *path = //p' ~/.config/hypr/hyprpaper.conf)
color=$(sed -n 's/^@define-color blue #\([0-9a-fA-F]\{6\}\).*/\1/p' ~/.config/waybar/colors.css)
color=${color:-89b4fa}

cat > ~/.cache/hyprlock.conf << EOF
animations {
    enabled = true
    bezier = linear, 1, 1, 0, 0
    animation = fade, 1, 3, linear
}
background {
    path = $wall
    color = rgb(1e1e2e)
    blur_passes = 0
}
label {
    text = \$TIME12
    color = rgb($color)
    font_size = 64
    font_family = JetBrainsMono Nerd Font Bold
    position = 0, 100
    halign = center
    valign = center
}
input-field {
    size = 280, 48
    position = 0, -40
    halign = center
    valign = center
    outline_thickness = 2
    outer_color = rgb($color)
    inner_color = rgb(1e1e2e)
    font_color = rgb(cdd6f4)
    placeholder_text = Password...
    fade_on_empty = false
}
EOF

exec hyprlock -c ~/.cache/hyprlock.conf
