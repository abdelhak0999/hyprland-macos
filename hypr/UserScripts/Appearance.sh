#!/usr/bin/env bash
# macOS-style Appearance: Light / Dark / Auto for the whole desktop.
#
#   Appearance.sh light | dark   set that mode (turns Auto off)
#   Appearance.sh toggle         switch to the opposite of what's showing (turns Auto off)
#   Appearance.sh auto           Auto: light 07:00–19:00, dark otherwise
#   Appearance.sh daemon         background loop for Auto (started at login)
#   Appearance.sh status         print mode and what's applied
#
# Changes together: GTK 3/4 apps, icons, Qt (Kvantum), terminal (kitty), menu bar,
# dock, launcher menus, notification centre, window title bars/borders, and — if the
# wallpaper is one of ~/Pictures/wallpapers/Dynamic-Wallpapers — the wallpaper.

C="$HOME/.config"
MODE_FILE="$C/appearance-mode"            # auto | light | dark
APPLIED_FILE="$HOME/.cache/appearance-applied"
DYN="$HOME/Pictures/wallpapers/Dynamic-Wallpapers"
LIGHT_FROM=7    # 07:00
DARK_FROM=19    # 19:00

mode()    { cat "$MODE_FILE" 2>/dev/null || echo auto; }
applied() { cat "$APPLIED_FILE" 2>/dev/null || echo none; }
by_time() { h=$((10#$(date +%H))); [ "$h" -ge $LIGHT_FROM ] && [ "$h" -lt $DARK_FROM ] && echo light || echo dark; }

swap_wallpaper() {   # $1 = light|dark
    local want=$1 dir out cur base norm f
    dir="$DYN/$( [ "$want" = light ] && echo Light || echo Dark )"
    [ -d "$dir" ] || return 0
    swww query 2>/dev/null | while IFS= read -r line; do
        out=${line%%:*}; out=${out#: }
        cur=${line##*image: }
        case "$cur" in "$DYN"/Light/*|"$DYN"/Dark/*) ;; *) continue ;; esac
        norm=$(basename "$cur" | tr 'A-Z' 'a-z' | sed -E 's/(light|dark)//g; s/[-_ ]//g')
        for f in "$dir"/*; do
            base=$(basename "$f" | tr 'A-Z' 'a-z' | sed -E 's/(light|dark)//g; s/[-_ ]//g')
            if [ "$base" = "$norm" ] && [ "$f" != "$cur" ]; then
                swww img -o "$out" "$f" --transition-type fade --transition-duration 2 >/dev/null 2>&1
                # keep lock screen / launcher in sync if they used the dynamic one
                case "$(readlink "$C/rofi/.current_wallpaper")" in "$DYN"/*) ln -sfn "$f" "$C/rofi/.current_wallpaper" ;; esac
            fi
        done
    done
}

dock_dots() {   # $1 = colour for the running-app dot
    local I="$HOME/.local/share/nwg-dock-hyprland/images" c=$1
    [ -d "$I" ] || return 0
    for n in task-single task-multiple; do
        printf '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="8" viewBox="0 0 64 8"><circle cx="32" cy="4" r="2.4" fill="%s" fill-opacity="0.85"/></svg>\n' "$c" > "$I/$n.svg"
        printf '<svg xmlns="http://www.w3.org/2000/svg" width="8" height="64" viewBox="0 0 8 64"><circle cx="4" cy="32" r="2.4" fill="%s" fill-opacity="0.85"/></svg>\n' "$c" > "$I/$n-vertical.svg"
    done
}

apply() {   # $1 = light|dark
    local m=$1 T Ic K
    if [ "$m" = light ]; then T=WhiteSur-Light; Ic=WhiteSur-light; K=WhiteSur; else T=WhiteSur-Dark; Ic=WhiteSur-dark; K=WhiteSurDark; fi

    # GTK + icons (+ portal colour-scheme, which Brave/Electron/libadwaita follow)
    gsettings set org.gnome.desktop.interface color-scheme "prefer-$m"
    gsettings set org.gnome.desktop.interface gtk-theme "$T"
    gsettings set org.gnome.desktop.interface icon-theme "$Ic"
    for f in "$C/gtk-3.0/settings.ini" "$C/gtk-4.0/settings.ini"; do
        sed -i -e "s/^gtk-theme-name=.*/gtk-theme-name=$T/" -e "s/^gtk-icon-theme-name=.*/gtk-icon-theme-name=$Ic/" "$f"
    done
    printf '/* macOS look: WhiteSur for GTK4/libadwaita apps (%s; set by Appearance.sh) */\n@import url("gtk-whitesur-%s.css");\n' "$m" "$m" \
        | tee "$C/gtk-4.0/gtk.css" > "$C/gtk-4.0/gtk-dark.css"

    # Qt
    sed -i "s/^theme=.*/theme=$K/" "$C/Kvantum/kvantum.kvconfig"
    sed -i "s/^icon_theme=.*/icon_theme=$Ic/" "$C/qt6ct/qt6ct.conf"

    # Our own components: point each "current" link at the right palette
    ln -sfn "$m.css"            "$C/waybar/style/appearance/current.css"
    ln -sfn "$m.css"            "$C/nwg-dock-hyprland/appearance/current.css"
    ln -sfn "$m.css"            "$C/swaync/appearance/current.css"
    ln -sfn "colors-$m.rasi"    "$C/rofi/colors.rasi"
    ln -sfn "theme-$m.conf"     "$C/kitty/current-theme.conf"
    ln -sfn "$m.conf"           "$C/hypr/UserConfigs/appearance/current.conf"
    dock_dots "$( [ "$m" = light ] && echo '#1d1d1f' || echo '#ffffff' )"

    # Reload what's running
    hyprctl reload >/dev/null
    pkill -SIGUSR2 -x waybar          # reload Waybar style
    swaync-client -rs >/dev/null 2>&1 # reload notification centre CSS
    pkill -USR1 -x kitty              # reload terminal colours
    [ -x "$C/hypr/UserScripts/Dock.sh" ] && pgrep -f '\.local/bin/nwg-dock-hyprland' >/dev/null && "$C/hypr/UserScripts/Dock.sh"

    swap_wallpaper "$m"
    mkdir -p "$(dirname "$APPLIED_FILE")"; echo "$m" > "$APPLIED_FILE"
}

case "$1" in
    light|dark) echo "$1" > "$MODE_FILE"; apply "$1" ;;
    toggle)     m=$( [ "$(applied)" = light ] && echo dark || echo light ); echo "$m" > "$MODE_FILE"; apply "$m" ;;
    auto)       echo auto > "$MODE_FILE"; apply "$(by_time)" ;;
    daemon)
        # apply once at login so everything is consistent, then follow the clock in Auto
        m=$(mode); [ "$m" = auto ] && m=$(by_time); apply "$m"
        while sleep 60; do
            [ "$(mode)" = auto ] || continue
            want=$(by_time); [ "$want" != "$(applied)" ] && apply "$want"
        done ;;
    status)     echo "mode: $(mode)   showing: $(applied)   (auto would show: $(by_time))" ;;
    *)          sed -n '2,13p' "$0"; exit 1 ;;
esac
