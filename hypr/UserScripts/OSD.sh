#!/usr/bin/env bash
# Volume / brightness keys: macOS-style overlay via swayosd when installed,
# otherwise JaKooLit's original scripts (notification style).
#   OSD.sh vol-up | vol-down | mute | mic-mute | bright-up | bright-down
S="$HOME/.config/hypr/scripts"
if command -v swayosd-client >/dev/null && pgrep -x swayosd-server >/dev/null; then
    case "$1" in
        vol-up)      swayosd-client --output-volume raise ;;
        vol-down)    swayosd-client --output-volume lower ;;
        mute)        swayosd-client --output-volume mute-toggle ;;
        mic-mute)    swayosd-client --input-volume mute-toggle ;;
        bright-up)   swayosd-client --brightness raise ;;
        bright-down) swayosd-client --brightness lower ;;
    esac
else
    case "$1" in
        vol-up)      "$S/Volume.sh" --inc ;;
        vol-down)    "$S/Volume.sh" --dec ;;
        mute)        "$S/Volume.sh" --toggle ;;
        mic-mute)    "$S/Volume.sh" --toggle-mic ;;
        bright-up)   "$S/Brightness.sh" --inc ;;
        bright-down) "$S/Brightness.sh" --dec ;;
    esac
fi
