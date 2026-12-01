#!/usr/bin/env python3
"""macOS menu bar: bold name of the focused app, e.g. "Brave Browser", "Telegram".

Listens to Hyprland's event socket (no polling) and maps the window class to the
Name= of its .desktop file. Prints one JSON line per change for Waybar.
"""
import configparser
import glob
import json
import os
import socket
import subprocess

DESKTOP_DIRS = [
    os.path.expanduser("~/.local/share/applications"),
    "/usr/share/applications",
    "/usr/local/share/applications",
    "/var/lib/snapd/desktop/applications",
    "/var/lib/flatpak/exports/share/applications",
    os.path.expanduser("~/.local/share/flatpak/exports/share/applications"),
]

# Friendlier names for apps whose .desktop Name is long or missing
OVERRIDES = {
    "kitty": "Terminal",
    "kitty-dropterm": "Terminal",
    "org.gnome.nautilus": "Files",
    "code": "VS Code",
    "org.telegram.desktop": "Telegram",
    "packettracer": "Packet Tracer",
    "brave-browser": "Brave Browser",
}


def load_names():
    names = {}
    for d in DESKTOP_DIRS:
        for path in glob.glob(os.path.join(d, "*.desktop")):
            cp = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                cp.read(path, encoding="utf-8")
                entry = cp["Desktop Entry"]
            except Exception:
                continue
            name = entry.get("Name")
            if not name:
                continue
            stem = os.path.basename(path)[: -len(".desktop")].lower()
            names.setdefault(stem, name)
            names.setdefault(stem.split("_")[-1], name)  # snap: brave_brave -> brave
            wm = entry.get("StartupWMClass")
            if wm:
                names.setdefault(wm.lower(), name)
    return names


NAMES = load_names()


def pretty(cls: str) -> str:
    if not cls:
        return "Desktop"
    key = cls.lower()
    if key in OVERRIDES:
        return OVERRIDES[key]
    if key in NAMES:
        return NAMES[key]
    last = key.split(".")[-1]
    if last in NAMES:
        return NAMES[last]
    return last.replace("-", " ").replace("_", " ").title()


def emit(cls: str) -> None:
    print(json.dumps({"text": pretty(cls), "tooltip": cls or "Desktop"}), flush=True)


def current_class() -> str:
    try:
        out = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, text=True, timeout=2).stdout
        return json.loads(out).get("class", "") if out.strip().startswith("{") else ""
    except Exception:
        return ""


def main() -> None:
    emit(current_class())
    sock_path = os.path.join(
        os.environ["XDG_RUNTIME_DIR"], "hypr", os.environ["HYPRLAND_INSTANCE_SIGNATURE"], ".socket2.sock"
    )
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(sock_path)
    buf = b""
    last = None
    while True:
        chunk = s.recv(4096)
        if not chunk:
            break
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            ev, _, data = line.decode("utf-8", "replace").partition(">>")
            if ev == "activewindow":
                cls = data.split(",", 1)[0]
                if cls != last:
                    last = cls
                    emit(cls)


if __name__ == "__main__":
    main()
