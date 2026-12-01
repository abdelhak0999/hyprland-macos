#!/usr/bin/env bash
# Super+S: first press "takes" the focused window (hides it in a hidden pocket).
#          Switch to any workspace, press Super+S again to drop it there.

STATE="${XDG_RUNTIME_DIR:-/tmp}/hypr-window-pocket"

if [[ -s "$STATE" ]]; then
    addr=$(cat "$STATE")
    rm -f "$STATE"
    # Make sure the window still exists
    if hyprctl clients -j | jq -e --arg a "$addr" '.[] | select(.address == $a)' >/dev/null; then
        ws=$(hyprctl activeworkspace -j | jq -r '.id')
        hyprctl --batch "dispatch movetoworkspace $ws,address:$addr ; dispatch focuswindow address:$addr" >/dev/null
        exit 0
    fi
fi

# Nothing in the pocket: take the active window
addr=$(hyprctl activewindow -j | jq -r '.address // empty')
[[ -z "$addr" || "$addr" == "null" ]] && exit 0
echo "$addr" > "$STATE"
hyprctl dispatch movetoworkspacesilent "special:pocket,address:$addr" >/dev/null
command -v notify-send >/dev/null && notify-send -t 1200 "Window taken" "Go to a workspace and press Super+S to drop it"
