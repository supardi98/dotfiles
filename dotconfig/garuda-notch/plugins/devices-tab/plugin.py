#!/usr/bin/env python3
import json
import os
import shutil
import subprocess


def main():
    items = []
    if shutil.which("tailscale"):
        try:
            res = subprocess.run(["tailscale", "status", "--json"], capture_output=True, text=True, timeout=2)
            if res.returncode == 0:
                data = json.loads(res.stdout)
                for p in (data.get("Peer") or {}).values():
                    name = (p.get("HostName") or "device").strip()
                    ips = p.get("TailscaleIPs") or []
                    ip4 = next((i for i in ips if "." in i), "")
                    online = bool(p.get("Online"))
                    if ip4:
                        items.append({
                            "title": name,
                            "subtitle": f"{ip4} · {p.get('OS', '')}",
                            "badge": "●" if online else "○",
                            "color": "#a6e3a1" if online else "#6c7086",
                            "copy": ip4,
                        })
        except Exception:
            pass

    items.sort(key=lambda x: (0 if x["badge"] == "●" else 1, x["title"].lower()))
    print(json.dumps({
        "title": "Mesh Devices",
        "subtitle": f"{len(items)} Tailscale nodes (click to copy IP)",
        "items": items[:16],
    }))


if __name__ == "__main__":
    main()
