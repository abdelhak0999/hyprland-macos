#!/usr/bin/env bash
# macOS-style "System Settings" for Hyprland: only settings that actually work here,
# each opening the right tool. (GNOME's Settings app is the last entry — several of its
# panels, e.g. Displays, Mouse & Touchpad, Keyboard, only take effect on GNOME.)
# Opened by the Dock's Settings icon and the logo menu.
pkill -x rofi && exit 0

U="$HOME/.config/hypr/UserScripts"
GNOME="env XDG_CURRENT_DESKTOP=GNOME gnome-control-center"
row() { printf '%s\0icon\x1f%s\n' "$1" "$2"; }

choice=$( {
    row "Wi-Fi"                      network-wireless
    row "Bluetooth"                  bluetooth
    row "Sound"                      audio-volume-high
    row "Displays"                   video-display
    row "Battery & Power Mode"       battery
    row "Appearance (Light / Dark)"  preferences-desktop-theme
    row "Wallpaper"                  preferences-desktop-wallpaper
    row "Notifications & Focus"      preferences-system-notifications
    row "Keyboard Shortcuts"         preferences-desktop-keyboard-shortcuts
    row "Printers"                   printer
    row "Users & Accounts"           system-users
    row "Default Apps"               preferences-desktop-default-applications
    row "All GNOME Settings…"        preferences-system
} | rofi -dmenu -i -no-custom -show-icons -format s \
        -theme-str 'entry { placeholder: "System Settings"; } mode-switcher { enabled: false; } listview { lines: 13; } element-icon { size: 26px; }' )

case "$choice" in
    "Wi-Fi")                     $GNOME wifi ;;
    "Bluetooth")                 blueman-manager ;;
    "Sound")                     pavucontrol ;;
    "Displays")                  nwg-displays -m "$HOME/.config/hypr/UserConfigs/Monitors.conf" ;;
    "Battery & Power Mode")
        cur=$(powerprofilesctl get 2>/dev/null)
        mark() { [ "$cur" = "$1" ] && echo "✓  $2" || echo "     $2"; }
        pick=$(printf '%s\n' "$(mark power-saver 'Low Power')" "$(mark balanced 'Automatic (Balanced)')" "$(mark performance 'High Performance')" \
               | rofi -dmenu -i -no-custom -theme "$HOME/.config/rofi/menu-dropdown.rasi" -mesg "Energy Mode" \
                      -theme-str 'window { location: center; anchor: center; x-offset: 0; y-offset: 0; }')
        case "$pick" in
            *"Low Power")   powerprofilesctl set power-saver ;;
            *Balanced*)     powerprofilesctl set balanced ;;
            *Performance)   powerprofilesctl set performance ;;
        esac ;;
    "Appearance (Light / Dark)") "$HOME/.config/waybar/scripts/system-menu.sh" appearance ;;
    "Wallpaper")                 "$U/WallpaperSelect.sh" ;;
    "Notifications & Focus")     sleep 0.1; swaync-client -op ;;
    "Keyboard Shortcuts")        "$HOME/.config/waybar/scripts/system-menu.sh" shortcuts ;;
    "Printers")                  $GNOME printers ;;
    "Users & Accounts")          $GNOME system ;;
    "Default Apps")              $GNOME applications ;;
    "All GNOME Settings…")       $GNOME ;;
esac
