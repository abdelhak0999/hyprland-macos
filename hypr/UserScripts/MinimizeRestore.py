#!/usr/bin/env python3
"""Restore minimised windows the macOS way.

Windows minimised with the yellow button / Super+M live in special:minimized.
When one of them gets focus (Dock click, Alt+Tab, Super+A, a notification...),
move it back to the desktop you're looking at and close the hidden overlay.
Listens to Hyprland's event socket; started at login from Startup_Apps.conf.
"""
import json
import os
import socket
import subprocess
import time

SPECIAL = "special:minimized"


def hypr(*args):
    return subprocess.run(["hyprctl", *args], capture_output=True, text=True).stdout


def hypr_json(what):
    try:
        return json.loads(hypr(what, "-j"))
    except Exception:
        return []


# Clicking a minimised window can make Hyprland briefly focus *another* minimised
# window first. So we don't react to individual focus events: we wait until focus
# has settled for a moment, then restore whatever window ended up focused.
SETTLE = 0.15


def restore(address):
    clients = {c["address"]: c for c in hypr_json("clients")}
    c = clients.get(address)
    if not c or c["workspace"]["name"] != SPECIAL:
        return
    monitors = hypr_json("monitors")
    mon = next((m for m in monitors if m.get("focused")), monitors[0] if monitors else None)
    if not mon:
        return
    target = mon["activeWorkspace"]["id"]
    batch = []
    # hide the minimised area first, so no other minimised window can take focus
    for m in monitors:
        if m.get("specialWorkspace", {}).get("name") == SPECIAL:
            batch += [f"dispatch focusmonitor {m['name']}",
                      f"dispatch togglespecialworkspace {SPECIAL.split(':', 1)[1]}"]
    # bring the chosen window to the desktop you're on, then focus it
    batch += [f"dispatch focusmonitor {mon['name']}",
              f"dispatch movetoworkspacesilent {target},address:{address}",
              f"dispatch focuswindow address:{address}"]
    hypr("--batch", "; ".join(batch))


def settled():
    """Focus has been quiet for SETTLE seconds: restore the focused window if minimised."""
    try:
        a = json.loads(hypr("activewindow", "-j") or "{}")
    except Exception:
        return
    if a.get("workspace", {}).get("name") == SPECIAL:
        restore(a["address"])


def main():
    path = os.path.join(os.environ["XDG_RUNTIME_DIR"], "hypr",
                        os.environ["HYPRLAND_INSTANCE_SIGNATURE"], ".socket2.sock")
    while True:
        try:
            s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s.connect(path)
            s.settimeout(0.05)
            buf, due = b"", None
            while True:
                try:
                    chunk = s.recv(4096)
                    if not chunk:
                        break
                    buf += chunk
                    while b"\n" in buf:
                        line, buf = buf.split(b"\n", 1)
                        if line.startswith(b"activewindowv2>>"):
                            due = time.monotonic() + SETTLE
                except socket.timeout:
                    pass
                if due is not None and time.monotonic() >= due:
                    due = None
                    settled()
        except (ConnectionError, FileNotFoundError, OSError):
            time.sleep(2)   # Hyprland restarting / socket not ready yet


if __name__ == "__main__":
    main()
