#!/usr/bin/env bash
# macOS-style "Apple menu" for the menu bar logo.
THEME="$HOME/.config/rofi/menu-dropdown.rasi"

pkill -x rofi && exit 0   # click again to close

menu() { rofi -dmenu -i -no-custom -theme "$THEME" ${1:+-mesg "$1"}; }

confirm() {   # $1 = question; succeeds only on the first entry
    [ "$(printf '%s\nCancel\n' "$2" | menu "$1")" = "$2" ]
}

# "system-menu.sh appearance|shortcuts" opens that sub-menu directly (used by System Settings)
case "$1" in
    appearance) choice="Appearance…" ;;
    shortcuts)  choice="Keyboard Shortcuts…" ;;
    *) choice=$(printf '%s\n' \
    "About This Computer" \
    "System Settings…" \
    "Appearance…" \
    "Keyboard Shortcuts…" \
    "Force Quit…" \
    "Sleep" \
    "Restart…" \
    "Shut Down…" \
    "Lock Screen" \
    "Log Out $USER…" | menu) ;;
esac

case "$choice" in
    "About This Computer")
        kitty --class about-this-computer --title "About This Computer" \
            sh -c 'fastfetch; printf "\n  Press any key to close"; read -rsn1' ;;
    "System Settings…")
        "$HOME/.config/hypr/UserScripts/SystemSettings.sh" ;;
    "Appearance…")
        cur=$(cat "$HOME/.config/appearance-mode" 2>/dev/null || echo auto)
        mark() { [ "$cur" = "$1" ] && echo "✓  $2" || echo "     $2"; }
        pick=$(printf '%s\n' "$(mark light Light)" "$(mark dark Dark)" "$(mark auto 'Auto (light 7:00–19:00)')" | menu "Appearance")
        case "$pick" in
            *Light) "$HOME/.config/hypr/UserScripts/Appearance.sh" light ;;
            *Dark)  "$HOME/.config/hypr/UserScripts/Appearance.sh" dark ;;
            *Auto*) "$HOME/.config/hypr/UserScripts/Appearance.sh" auto ;;
        esac ;;
    "Keyboard Shortcuts…")
        printf '%s\n' \
            "Super + Space        Spotlight (search apps)" \
            "Alt + Tab            Switch apps (hold Alt)" \
            "Super + Tab          Mission Control" \
            "Super + A            App Exposé (all windows)" \
            "Super + Q            Close window" \
            "Super + M            Minimise (restore: Dock, Alt+Tab)" \
            "Super + C / V        Copy / paste in Terminal" \
            "Super+Ctrl+Shift+3   Screenshot: whole screen" \
            "Super+Ctrl+Shift+4   Screenshot: area" \
            "Super+Ctrl+Shift+5   Screenshot: area + annotate" \
            "Ctrl + Alt + L       Lock screen" \
            "Ctrl + Alt + P       Power menu" \
            "Super + Alt + V      Clipboard history" \
            "4 fingers ↑ / ↓      Mission Control / Show Desktop" \
            "3 fingers ← →        Switch desktop" \
            "Corner ↙ / ↘         Mission Control / Show Desktop" \
            "Space (in Files)     Quick Look" \
            "Super + H            All Hyprland shortcuts" \
          | rofi -dmenu -i -no-custom -theme "$THEME" -mesg "Keyboard Shortcuts" \
              -theme-str 'window { width: 520px; location: center; anchor: center; x-offset: 0; y-offset: 0; } listview { lines: 18; } * { font: "JetBrainsMono Nerd Font 11"; }' >/dev/null ;;
    "Force Quit…")
        notify-send -a "Force Quit" "Click the window to force quit" "Press Escape to cancel"
        hyprctl kill >/dev/null ;;
    "Sleep")
        systemctl suspend ;;
    "Restart…")
        confirm "Are you sure you want to restart your computer now?" "Restart" && systemctl reboot ;;
    "Shut Down…")
        confirm "Are you sure you want to shut down your computer now?" "Shut Down" && systemctl poweroff ;;
    "Lock Screen")
        loginctl lock-session ;;
    "Log Out $USER…")
        confirm "Are you sure you want to quit all applications and log out now?" "Log Out" && hyprctl dispatch exit ;;
esac
