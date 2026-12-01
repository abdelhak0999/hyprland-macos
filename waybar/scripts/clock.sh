#!/usr/bin/env bash
# Menu bar clock with a tooltip: date, weather, month calendar (today in red).
#   $1 = date format for the bar text, e.g. "%a %-d %b  %-I:%M %p" (default "8:26" style)
# The calendar is built once per day and cached (this runs every few seconds).
fmt="${1:-%-I:%M}"
day=$(date +%F)
cache="${XDG_RUNTIME_DIR:-/tmp}/menubar-cal-$day"

if [ ! -s "$cache" ]; then
    rm -f "${XDG_RUNTIME_DIR:-/tmp}"/menubar-cal-* 2>/dev/null
    today=$(date +%-d)
    python3 -I -c "import calendar,datetime as d; t=d.date.today(); calendar.setfirstweekday(0); print(calendar.month(t.year,t.month).split(chr(10),1)[1].rstrip())" \
        | sed -E "2,\$s/(^| )(${today})( |\$)/\1<span color='#ff453a'><b>\2<\/b><\/span>\3/" > "$cache.tmp" \
        && mv "$cache.tmp" "$cache"
fi

weather=$("$(dirname "$0")/weather.sh" 2>/dev/null)
tooltip="<b>$(date '+%A %-d %B %Y')</b>"
[ -n "$weather" ] && tooltip+=$'\n'"${weather}"
tooltip+=$'\n\n'"<tt>$(cat "$cache")</tt>"
jq -cn --arg text "$(date +"$fmt")" --arg tooltip "$tooltip" '{text: $text, tooltip: $tooltip}'
