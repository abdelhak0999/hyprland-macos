#!/usr/bin/env bash
# iOS-style power menu: one centred row of equal square glass tiles.
# Look: ~/.config/wlogout/style.css   Buttons: ~/.config/wlogout/layout
# (Replaces JaKooLit's resolution table; the original is in ~/.config git history.)

if pgrep -x wlogout >/dev/null; then
    pkill -x wlogout
    exit 0
fi

TILE=150   # must match min-width/min-height in style.css
GAP=24

read -r W H < <(hyprctl -j monitors | jq -r '.[] | select(.focused) | "\((.width / .scale) | floor) \((.height / .scale) | floor)"')
N=$(grep -c '"label"' "$HOME/.config/wlogout/layout")

ROW=$(( N * TILE + (N - 1) * GAP ))
LR=$(( (W - ROW) / 2 ))
TB=$(( (H - TILE) / 2 ))

exec wlogout --protocol layer-shell -b "$N" -c "$GAP" -r "$GAP" \
    -L "$LR" -R "$LR" -T "$TB" -B "$TB"
