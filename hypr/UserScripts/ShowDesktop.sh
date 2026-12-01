#!/usr/bin/env bash
# macOS "Show Desktop": move this workspace's windows out of the way.
# Run again to bring them back to the workspace they came from.
STATE="${XDG_RUNTIME_DIR:-/tmp}/hypr-showdesktop.ws"

if [ -f "$STATE" ]; then
    ws=$(cat "$STATE")
    rm -f "$STATE"
    cmds=$(hyprctl clients -j | jq -r --arg ws "$ws" \
        '.[] | select(.workspace.name == "special:desktop") | "dispatch movetoworkspacesilent \($ws),address:\(.address);"')
else
    ws=$(hyprctl activeworkspace -j | jq -r .id)
    cmds=$(hyprctl clients -j | jq -r --argjson ws "$ws" \
        '.[] | select(.workspace.id == $ws) | "dispatch movetoworkspacesilent special:desktop,address:\(.address);"')
    [ -n "$cmds" ] && echo "$ws" > "$STATE"
fi

[ -n "$cmds" ] && hyprctl --batch "$cmds" >/dev/null
exit 0
