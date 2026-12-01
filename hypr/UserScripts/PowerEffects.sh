#!/usr/bin/env bash
# Keep animations smooth all the time; on battery only lighten the effects:
# blur 3 -> 2 passes and no shadows. Restores full effects on AC.
# Started from UserConfigs/Startup_Apps.conf. Checks the charger every 10 s.

AC=/sys/class/power_supply/ADP1/online
last=""

apply() {
    if [ "$1" = 1 ]; then
        hyprctl --batch "keyword decoration:blur:passes 3; keyword decoration:shadow:enabled 1" >/dev/null
    else
        hyprctl --batch "keyword decoration:blur:passes 2; keyword decoration:shadow:enabled 0" >/dev/null
    fi
}

while true; do
    state=$(cat "$AC" 2>/dev/null || echo 1)
    if [ "$state" != "$last" ]; then
        apply "$state"
        last=$state
    elif [ "$state" = 0 ] && [ "$(hyprctl getoption decoration:shadow:enabled | awk 'NR==1{print $2}')" = 1 ]; then
        # On battery but a config reload brought full effects back — lighten again.
        apply 0
    fi
    sleep 10
done
