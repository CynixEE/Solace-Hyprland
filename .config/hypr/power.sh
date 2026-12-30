#!/bin/bash
choice=$(printf '%b\n' '\uf023  Lock' '\uf08b  Logout' '\uf021  Reboot' '\uf011  Shutdown' |
  rofi -dmenu -i -theme-str 'window { width: 240px; } mainbox { children: [ listview ]; } listview { lines: 4; }')

case $choice in
  *Lock)     ~/.config/hypr/lock.sh ;;
  *Logout)   hyprctl dispatch 'hl.dsp.exit()' ;;
  *Reboot)   systemctl reboot ;;
  *Shutdown) systemctl poweroff ;;
esac
