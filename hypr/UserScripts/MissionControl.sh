#!/usr/bin/env bash
# macOS Mission Control: workspace overview (hyprexpo plugin) when it's loaded,
# otherwise fall back to App Exposé (pyprland "expose").
if hyprctl plugin list 2>/dev/null | grep -q hyprexpo; then
    hyprctl dispatch hyprexpo:expo toggle >/dev/null
else
    "$HOME/.config/hypr/UserScripts/AppExpose.sh"
fi
