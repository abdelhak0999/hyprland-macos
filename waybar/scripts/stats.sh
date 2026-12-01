#!/usr/bin/env bash
# One microchip icon on the bar; CPU / RAM / temperature / disk in its tooltip.
# The icon turns orange (class "hot") when CPU > 90% or temperature > 80°C.

read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
sleep 0.4
read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat
busy=$(( (u2+n2+s2+q2+sq2+st2) - (u1+n1+s1+q1+sq1+st1) ))
idle=$(( (i2+w2) - (i1+w1) ))
cpu=$(( (busy + idle) > 0 ? 100 * busy / (busy + idle) : 0 ))

read -r mem_used mem_total < <(free -m | awk '/^Mem:/{print $3, $2}')
mem=$(awk -v u="$mem_used" -v t="$mem_total" 'BEGIN{printf "%.1f / %.0f GB", u/1024, t/1024}')

temp="?"
for z in /sys/class/thermal/thermal_zone*; do
    if [ "$(cat "$z/type" 2>/dev/null)" = "x86_pkg_temp" ]; then
        temp=$(( $(cat "$z/temp") / 1000 )); break
    fi
done

disk=$(df -h / | awk 'NR==2{print $3 " / " $2 " (" $5 ")"}')

class=""
if [ "$cpu" -gt 90 ] || { [ "$temp" != "?" ] && [ "$temp" -gt 80 ]; }; then class="hot"; fi

tooltip=$(printf 'CPU    %s%%\nRAM    %s\nTemp   %s°C\nDisk   %s\n\nClick: btop' "$cpu" "$mem" "$temp" "$disk")
jq -cn --arg text $'' --arg tooltip "$tooltip" --arg class "$class" \
    '{text: $text, tooltip: $tooltip, class: $class}'
