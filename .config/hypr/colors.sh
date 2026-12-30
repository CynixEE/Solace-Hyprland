#!/bin/bash
cache="$HOME/.cache/wallcolors"
mkdir -p "$cache"
saved="$cache/${1##*/}"

# work out the color only the first time
if [ ! -s "$saved" ]; then
  color=$(magick -define jpeg:size=200x200 "$1[0]" -sample 100x100 -alpha off -colors 10 -depth 8 -format %c histogram:info:- |
    sort -rn | grep -oE '#[0-9A-F]{6}' |
    while read -r c; do
      r=$((16#${c:1:2})); g=$((16#${c:3:2})); b=$((16#${c:5:2}))
      max=$r; (( g > max )) && max=$g; (( b > max )) && max=$b
      min=$r; (( g < min )) && min=$g; (( b < min )) && min=$b
      if (( max > 110 && (max - min) * 100 / max > 40 )); then echo "$c"; break; fi
    done)
  echo "${color:-#89b4fa}" > "$saved"
fi

matugen color hex "$(cat "$saved")" --type scheme-fidelity
