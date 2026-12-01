#!/usr/bin/env bash
# macOS minimise (yellow button / Super+M): park the window in special:minimized.
# Bring it back like on a Mac: click the app in the Dock, pick it in Alt+Tab or Super+A.
# (MinimizeRestore.py puts it back on your current desktop when it's selected.)
if [ -n "$1" ]; then
    hyprctl dispatch movetoworkspacesilent "special:minimized,address:$1" >/dev/null
else
    hyprctl dispatch movetoworkspacesilent special:minimized >/dev/null
fi
