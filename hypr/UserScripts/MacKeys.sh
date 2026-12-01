#!/usr/bin/env bash
# macOS-style Super+C / Super+V.
#   copy-or-code : in a terminal copies (Ctrl+Shift+C); anywhere else opens VS Code (the old Super+C)
#   paste        : in a terminal pastes with Ctrl+Shift+V; anywhere else Ctrl+V
read -r cls addr < <(hyprctl activewindow -j | jq -r '"\(.class) \(.address)"')
is_term=false
case "$cls" in kitty|kitty-dropterm|Alacritty|foot|org.wezfurlong.wezterm|com.mitchellh.ghostty) is_term=true ;; esac

case "$1" in
    copy-or-code)
        if $is_term; then
            hyprctl dispatch sendshortcut "CTRL SHIFT, C, address:$addr" >/dev/null
        else
            code
        fi ;;
    paste)
        if $is_term; then
            hyprctl dispatch sendshortcut "CTRL SHIFT, V, address:$addr" >/dev/null
        else
            hyprctl dispatch sendshortcut "CTRL, V, address:$addr" >/dev/null
        fi ;;
esac
