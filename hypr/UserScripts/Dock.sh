#!/usr/bin/env bash
# macOS-style dock (nwg-dock-hyprland): one auto-hiding dock per monitor.
# Style: ~/.config/nwg-dock-hyprland/style.css   Pinned apps: ~/.cache/nwg-dock-pinned
# A lock makes simultaneous calls (login + Appearance.sh) run one after another,
# so we always end up with exactly one dock per monitor.

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/macos-dock.lock"
flock 9

pkill -f '^/home/[^ ]*/\.local/bin/nwg-dock-hyprland' 2>/dev/null
for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -f '^/home/[^ ]*/\.local/bin/nwg-dock-hyprland' >/dev/null || break
    sleep 0.1
done

for out in $(hyprctl -j monitors | jq -r '.[].name'); do
    "$HOME/.local/bin/nwg-dock-hyprland" -m -o "$out" -d -hd 0 \
        -i 46 -mb 8 -p bottom -nolauncher -iw "special:exposed" \
        -g "kitty-dropterm about-this-computer" >/dev/null 2>&1 9>&- &
done
disown -a
sleep 0.5   # let them start before releasing the lock
