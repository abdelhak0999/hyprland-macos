#!/usr/bin/env bash
# Current weather for the menu bar clock tooltip (macOS Notification Centre style).
# Cached for 30 min in ~/.cache/macos-weather; never blocks the bar.
#
# LOCATION: empty = wttr.in guesses from your internet connection.
# Set a city to pin it, e.g. LOCATION="Algiers" (spaces as +, e.g. "New+York").
LOCATION=""

CACHE="$HOME/.cache/macos-weather"
MAX_AGE=1800

refresh() {
    local tmp="$CACHE.tmp" out
    out=$(curl -sf --max-time 6 "https://wttr.in/${LOCATION}?format=%c|%t|%C|%l" 2>/dev/null) || return
    case "$out" in *"|"*"|"*) printf '%s\n' "$out" > "$tmp" && mv "$tmp" "$CACHE" ;; esac
}

if [ "$1" = refresh ]; then refresh; exit 0; fi

# stale or missing → refresh in the background, print what we have now
age=$(( $(date +%s) - $(stat -c %Y "$CACHE" 2>/dev/null || echo 0) ))
[ "$age" -gt "$MAX_AGE" ] && ( "$0" refresh & ) >/dev/null 2>&1

[ -s "$CACHE" ] || exit 0
IFS='|' read -r icon temp cond place < "$CACHE"
temp=${temp#+}
printf '%s  %s  %s\n%s' "$(echo "$icon" | tr -d ' ')" "$temp" "$cond" "$place"
