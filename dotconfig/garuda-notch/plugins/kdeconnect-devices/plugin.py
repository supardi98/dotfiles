#!/usr/bin/env python3
import json
import os
import re
import shutil
import subprocess
import sys


def list_devices():
    if not shutil.which("kdeconnect-cli"):
        return None
    try:
        res = subprocess.run(
            ["kdeconnect-cli", "-a"],
            capture_output=True,
            text=True,
            timeout=2,
        )
        devices = []
        for line in res.stdout.splitlines():
            m = re.match(r"^- (.+?):\s+([a-zA-Z0-9_-]+)\s+\((.+)\)$", line.strip())
            if m:
                devices.append({
                    "name": m.group(1).strip(),
                    "id": m.group(2).strip(),
                    "state": m.group(3).strip(),
                })
        return devices
    except Exception:
        return []


def get_battery(dev_id):
    qdbus = shutil.which("qdbus6") or shutil.which("qdbus")
    if not qdbus:
        return None
    try:
        res = subprocess.run(
            [qdbus, "org.kde.kdeconnect", f"/modules/kdeconnect/devices/{dev_id}/battery", "org.kde.kdeconnect.device.battery.charge"],
            capture_output=True,
            text=True,
            timeout=1,
        )
        val = int(res.stdout.strip())
        return val if 0 <= val <= 100 else None
    except Exception:
        return None


def pill_mode(devices):
    if not devices:
        print(json.dumps({"visible": False}))
        return
    for d in devices:
        bat = get_battery(d["id"])
        if bat is not None and bat < 20:
            print(json.dumps({
                "text": f"{d['name']} {bat}%",
                "icon": "battery",
                "color": "#f38ba8",
                "tooltip": f"Low battery on {d['name']}: {bat}%",
                "visible": True,
            }))
            return
    print(json.dumps({"visible": False}))


def launcher_mode(devices, query):
    if devices is None:
        print(json.dumps([{
            "title": "kdeconnect-cli not installed",
            "subtitle": "Install kdeconnect to sync phone & laptops",
            "badge": "DEV",
            "color": "#f9e2af",
            "copy": "sudo pacman -S kdeconnect",
        }]))
        return
    q = query.strip().lower()
    items = []
    for d in devices:
        if q and q not in d["name"].lower():
            continue
        bat = get_battery(d["id"])
        bat_txt = f" · 🔋 {bat}%" if bat is not None else ""
        items.append({
            "title": f"Send Clipboard -> {d['name']}",
            "subtitle": f"{d['state']}{bat_txt}",
            "badge": "CLIP",
            "color": "#89b4fa",
            "exec": f"kdeconnect-cli -d {d['id']} --send-clipboard",
        })
        items.append({
            "title": f"Ring / Ping -> {d['name']}",
            "subtitle": f"Find {d['name']} ({d['id']})",
            "badge": "RING",
            "color": "#a6e3a1",
            "exec": f"kdeconnect-cli -d {d['id']} --ring",
        })
    if not items:
        items.append({
            "title": "No reachable KDE Connect devices",
            "subtitle": "Open KDE Connect on your phone / other PC",
            "badge": "DEV",
            "color": "#9e9689",
            "copy": "kdeconnect-cli -l",
        })
    print(json.dumps(items[:16]))


def main():
    devices = list_devices()
    if "GARUDA_NOTCH_QUERY" in os.environ:
        launcher_mode(devices, os.environ.get("GARUDA_NOTCH_QUERY", ""))
    else:
        pill_mode(devices)


if __name__ == "__main__":
    main()
