#!/bin/bash
conf="$HOME/.config/hypr/hyprpaper.conf"
current=$(sed -n 's/^ *path = //p' "$conf")

img=$(find "$HOME/Pictures/wallpapers" -maxdepth 1 -type f | grep -vxF "$current" | shuf -n 1)
[ -z "$img" ] && exit 0

hyprctl hyprpaper wallpaper ", $img, cover"
printf 'splash = false\nwallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n' "$img" > "$conf"
~/.config/hypr/colors.sh "$img"
name=${img##*/}
notify-send -a Wallpaper -r 9910 -i "$HOME/.cache/wallthumbs/$name.png" "Surprise! 🎲" "Fate picked ${name%.*} for you"
