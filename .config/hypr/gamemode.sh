#!/bin/bash
# Super+G: press once for ON, again for OFF
state="${XDG_RUNTIME_DIR:-/tmp}/gamemode-on"
start() { hyprctl dispatch "hl.dsp.exec_cmd(\"$1\")" > /dev/null; }

if [ ! -f "$state" ]; then
  powerprofilesctl get > "$state" 2>/dev/null || echo balanced > "$state"
  powerprofilesctl set performance 2>/dev/null
  hyprctl eval 'hl.config({ animations = { enabled = false }, general = { gaps_in = 0, gaps_out = 0, border_size = 1 }, decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } } })'
  # free the CPU and RAM: bar, wallpaper, idle locker, clipboard watchers
  pkill -x waybar; pkill -x hyprpaper; pkill -x hypridle; pkill -x wl-paste
  notify-send -a GameMode -r 9912 -i applications-games "Game mode ON 🎮" "Maximum performance"
else
  powerprofilesctl set "$(cat "$state")" 2>/dev/null
  rm -f "$state"
  hyprctl reload > /dev/null
  start waybar; start hyprpaper; start hypridle
  start "wl-paste --type text --watch cliphist store"
  start "wl-paste --type image --watch cliphist store"
  notify-send -a GameMode -r 9912 -i applications-games "Game mode OFF" "Your rice is back ✨"
fi
