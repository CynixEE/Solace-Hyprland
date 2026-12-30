#!/bin/bash
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

if [ "$1" = "area" ]; then
  area=$(slurp) || exit 0   # Esc cancels
  grim -g "$area" "$file" || exit 1
else
  grim "$file" || exit 1
fi

wl-copy < "$file"
notify-send -a Screenshot -i "$file" "Screenshot taken 📸" "Saved and copied to clipboard"
