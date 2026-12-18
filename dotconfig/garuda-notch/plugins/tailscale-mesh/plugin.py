#!/usr/bin/env python3
import json
import os
import shutil
import subprocess
import sys


def get_status():
    if not shutil.which("tailscale"):
        return None
    try:
        res = subprocess.run(
            ["tailscale", "status", "--json"],
            capture_output=True,
            text=True,
            timeout=2,
        )
        if res.returncode != 0:
            return None
        return json.loads(res.stdout)
    except Exception:
        return None


def pill_mode(data):
    if not data:
        print(json.dumps({"visible": False}))
        return
    state = data.get("BackendState", "")
    if state != "Running":
        print(json.dumps({
            "text": "TS Off",
            "icon": "wifi",
            "color": "#f38ba8",
            "tooltip": f"Tailscale: {state}",
            "visible": True,
        }))
        return
    peers = data.get("Peer") or {}
    online = sum(1 for p in peers.values() if p.get("Online"))
    exit_node = bool(data.get("ExitNodeStatus"))
    text = "TS Exit" if exit_node else f"TS · {online}↑"
    color = "#cba6f7" if exit_node else "#94e2d5"
    print(json.dumps({
        "text": text,
        "icon": "wifi",
        "color": color,
        "tooltip": f"Tailscale Running ({online} peers online)",
        "visible": True,
    }))


def click_mode(data):
    if not data:
        print("Tailscale not installed")
        return
    state = data.get("BackendState", "Stopped")
    self_ips = (data.get("Self") or {}).get("TailscaleIPs") or []
    ip = self_ips[0] if self_ips else "no-ip"
    peers = data.get("Peer") or {}
    online = sum(1 for p in peers.values() if p.get("Online"))
    print(f"Tailscale {state}: {ip} ({online} online)")


def launcher_mode(data, query):
    if not data:
        print(json.dumps([{
            "title": "Tailscale not running or not installed",
            "subtitle": "Run: sudo tailscale up",
            "badge": "TS",
            "color": "#f38ba8",
            "copy": "sudo tailscale up",
        }]))
        return

    q = query.strip().lower()
    ssh_mode = q.startswith("ssh ")
    if ssh_mode:
        q = q[4:].strip()

    term = os.environ.get("TERMINAL", "kitty")
    nodes = []
    self_node = data.get("Self")
    if self_node:
        nodes.append((self_node, True))
    for p in (data.get("Peer") or {}).values():
        nodes.append((p, False))

    items = []
    for n, is_self in nodes:
        name = (n.get("HostName") or "device").strip()
        os_name = n.get("OS") or ""
        ips = n.get("TailscaleIPs") or []
        ip4 = next((i for i in ips if "." in i), ips[0] if ips else "")
        online = True if is_self else bool(n.get("Online"))
        if q and q not in name.lower() and q not in ip4.lower() and q not in os_name.lower():
            continue
        badge = "★" if is_self else ("●" if online else "○")
        color = "#a6e3a1" if online else "#6c7086"
        sub = f"{ip4} · {os_name}" + (" (this device)" if is_self else (" · online" if online else " · offline"))
        entry = {
            "title": name,
            "subtitle": sub,
            "badge": badge,
            "color": color,
        }
        if ssh_mode and not is_self and ip4:
            entry["exec"] = f"{term} -e ssh {ip4}"
            entry["subtitle"] = f"SSH -> {ip4} ({os_name})"
        else:
            entry["copy"] = ip4
        items.append(entry)

    items.sort(key=lambda x: (0 if x["badge"] == "●" else 1 if x["badge"] == "★" else 2, x["title"].lower()))
    print(json.dumps(items[:16]))


def main():
    data = get_status()
    if "--click" in sys.argv:
        click_mode(data)
    elif "GARUDA_NOTCH_QUERY" in os.environ:
        launcher_mode(data, os.environ.get("GARUDA_NOTCH_QUERY", ""))
    else:
        pill_mode(data)


if __name__ == "__main__":
    main()
