#!/bin/bash
[ -f "${XDG_RUNTIME_DIR:-/tmp}/gamemode-on" ] && { notify-send -a GameMode -r 9912 -i applications-games "Game mode is ON" "Press Super+G before changing the wallpaper"; exit 0; }
dir="$HOME/Pictures/wallpapers"
thumbs="$HOME/.cache/wallthumbs"
mkdir -p "$thumbs"

choice=$(for f in "$dir"/*; do
  [ -f "$f" ] || continue
  t="$thumbs/${f##*/}.png"
  [ -f "$t" ] || magick -define jpeg:size=640x360 "$f[0]" -thumbnail 320x180^ -gravity center -extent 320x180 "$t"
  printf '%s\0icon\x1f%s\n' "${f##*/}" "$t"
done | rofi -dmenu -i -p "$(printf '\uf03e ')" -show-icons -theme-str 'window { width: 1000px; } listview { columns: 4; lines: 1; flow: horizontal; } element { orientation: vertical; } element-icon { size: 130px; squared: false; } element-text { horizontal-align: 0.5; }')

[ -z "$choice" ] && exit 0
hyprctl hyprpaper wallpaper ", $dir/$choice, cover"
printf 'splash = false\nwallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n' "$dir/$choice" > ~/.config/hypr/hyprpaper.conf
~/.config/hypr/colors.sh "$dir/$choice"
notify-send -a Wallpaper -r 9910 -i "$thumbs/$choice.png" "Wallpaper changed" "Looking good! You picked ${choice%.*}"
