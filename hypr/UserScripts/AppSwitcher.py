#!/usr/bin/env python3
"""macOS Cmd+Tab-style app switcher (bound to Alt+Tab).

Hold Alt, tap Tab to move along the row of app icons (most recent first,
the previous app pre-selected), release Alt to switch to it.
One icon per app; switching focuses that app's most recently used window.
"""
import configparser
import glob
import json
import os
import subprocess
import sys

THEME = os.path.expanduser("~/.config/rofi/app-switcher.rasi")
DESKTOP_DIRS = [
    os.path.expanduser("~/.local/share/applications"),
    "/usr/share/applications",
    "/var/lib/snapd/desktop/applications",
    "/var/lib/flatpak/exports/share/applications",
]
OVERRIDES = {  # class -> (name, icon)
    "kitty": ("Terminal", "kitty"),
    "org.gnome.nautilus": ("Files", "org.gnome.Nautilus"),
    "code": ("VS Code", None),
    "org.telegram.desktop": ("Telegram", None),
    "brave-browser": ("Brave", None),
}


def desktop_index():
    idx = {}
    for d in DESKTOP_DIRS:
        for path in glob.glob(os.path.join(d, "*.desktop")):
            cp = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                cp.read(path, encoding="utf-8")
                e = cp["Desktop Entry"]
            except Exception:
                continue
            info = (e.get("Name"), e.get("Icon"))
            stem = os.path.basename(path)[:-8].lower()
            for key in (stem, stem.split("_")[-1], (e.get("StartupWMClass") or "").lower()):
                if key:
                    idx.setdefault(key, info)
    return idx


def main():
    if subprocess.run(["pkill", "-x", "rofi"]).returncode == 0:
        return
    clients = json.loads(subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout)
    # include minimised windows (picking one restores it, see MinimizeRestore.py); skip other hidden workspaces
    clients = [c for c in clients if c.get("mapped") and (not c["workspace"]["name"].startswith("special")
               or c["workspace"]["name"] == "special:minimized")]
    clients.sort(key=lambda c: c.get("focusHistoryID", 999))

    idx = desktop_index()
    apps, seen = [], set()
    for c in clients:
        cls = c["class"] or c["initialClass"]
        if not cls or cls.lower() in seen:
            continue
        seen.add(cls.lower())
        name, icon = idx.get(cls.lower(), (None, None))
        o_name, o_icon = OVERRIDES.get(cls.lower(), (None, None))
        name = o_name or name or cls.split(".")[-1].title()
        icon = o_icon or icon or cls.lower()
        apps.append((c["address"], name, icon))

    if not apps:
        return
    rows = "".join(f"{name}\0icon\x1f{icon}\n" for _, name, icon in apps)
    sel = "1" if len(apps) > 1 else "0"
    res = subprocess.run(
        ["rofi", "-dmenu", "-theme", THEME, "-format", "i", "-selected-row", sel,
         "-theme-str", f"window {{ width: {len(apps) * 110 + 30}px; }} listview {{ lines: {len(apps)}; }}",
         "-kb-cancel", "Escape,Alt+Escape",
         "-kb-row-down", "Alt+Tab,Right,Down",
         "-kb-row-up", "Alt+ISO_Left_Tab,Alt+Shift+Tab,Left,Up",
         "-kb-accept-entry", "!Alt_L,!Alt+Alt_L,Return",
         "-kb-mode-next", "", "-kb-mode-previous", "", "-kb-element-next", "", "-kb-element-prev", "",
         "-kb-move-front", "", "-kb-remove-to-eol", "", "-kb-row-left", "", "-kb-row-right", "",
         "-kb-move-char-back", "", "-kb-move-char-forward", ""],
        input=rows, capture_output=True, text=True)
    out = res.stdout.strip()
    if out.isdigit() and int(out) < len(apps):
        subprocess.run(["hyprctl", "dispatch", "focuswindow", f"address:{apps[int(out)][0]}"], capture_output=True)


if __name__ == "__main__":
    sys.exit(main())
