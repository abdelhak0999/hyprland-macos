#!/usr/bin/env bash
# App Exposé (Super+A): grid of every open window (icon + title), pick one to jump to it.
# rofi's window mode only focuses windows — it never moves them, unlike pyprland's
# "expose", which could leave windows stranded in a hidden workspace.
pkill -x rofi && exit 0   # press again to close
exec rofi -show window -modi window -theme "$HOME/.config/rofi/expose.rasi"
