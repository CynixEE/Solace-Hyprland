#!/bin/bash
sink=@DEFAULT_AUDIO_SINK@
case $1 in
  up)   wpctl set-mute $sink 0; wpctl set-volume -l 1 $sink 5%+ ;;
  down) wpctl set-mute $sink 0; wpctl set-volume $sink 5%- ;;
  mute) wpctl set-mute $sink toggle ;;
esac

# only one copy draws the popup; it keeps going until it shows the latest level
exec 9> "${XDG_RUNTIME_DIR:-/tmp}/volume-popup.lock"
flock -n 9 || exit 0

device=$(LC_ALL=C wpctl inspect $sink | sed -n 's/.*node\.description = "\(.*\)"/\1/p')
shown=""
while state=$(LC_ALL=C wpctl get-volume $sink) && [ "$state" != "$shown" ]; do
  shown=$state
  num=${state#Volume: }; num=${num%% *}
  vol=$((10#${num/./}))   # 0.45 -> 45

  if [[ $state == *MUTED* ]]; then
    icon=audio-volume-muted; title="Muted"
  else
    title="Volume $vol%"
    if   (( vol < 34 )); then icon=audio-volume-low
    elif (( vol < 67 )); then icon=audio-volume-medium
    else icon=audio-volume-high; fi
  fi

  # same id (-r), so one popup updates instead of stacking
  notify-send -a Volume -r 9911 -i "$icon" -h int:value:$vol "$title" "$device"
done
