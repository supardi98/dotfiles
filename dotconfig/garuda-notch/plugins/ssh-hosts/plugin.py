#!/usr/bin/env python3
import glob
import json
import os
import sys


def parse_ssh_files():
    ssh_dir = os.path.expanduser("~/.ssh")
    files = [os.path.join(ssh_dir, "config")]
    files.extend(sorted(glob.glob(os.path.join(ssh_dir, "conf.d", "*"))))
    hosts = []
    current = None

    for path in files:
        if not os.path.isfile(path):
            continue
        try:
            with open(path, "r", encoding="utf-8", errors="ignore") as f:
                for raw in f:
                    line = raw.strip()
                    if not line or line.startswith("#"):
                        continue
                    parts = line.split(None, 1)
                    if len(parts) < 2:
                        continue
                    key, val = parts[0].lower(), parts[1].strip()
                    if key == "host":
                        if current:
                            hosts.extend(current)
                        aliases = [a for a in val.split() if "*" not in a and "?" not in a]
                        current = [{"alias": a, "hostname": "", "user": "", "port": ""} for a in aliases]
                    elif current:
                        if key == "hostname":
                            for h in current:
                                h["hostname"] = val
                        elif key == "user":
                            for h in current:
                                h["user"] = val
                        elif key == "port":
                            for h in current:
                                h["port"] = val
        except OSError:
            continue

    if current:
        hosts.extend(current)
    return hosts


def main():
    q = (sys.argv[1] if len(sys.argv) > 1 else "").strip().lower()
    term = os.environ.get("TERMINAL", "kitty")
    hosts = parse_ssh_files()
    items = []

    for h in hosts:
        alias = h["alias"]
        target = h["hostname"] or alias
        user_prefix = f"{h['user']}@" if h["user"] else ""
        port_suffix = f":{h['port']}" if h["port"] and h["port"] != "22" else ""
        sub = f"{user_prefix}{target}{port_suffix}"
        if q and q not in alias.lower() and q not in sub.lower():
            continue
        items.append({
            "title": alias,
            "subtitle": sub,
            "badge": "SSH",
            "color": "#cba6f7",
            "exec": f"{term} -e ssh {alias}",
        })

    if not items and not q:
        items.append({
            "title": "No hosts in ~/.ssh/config",
            "subtitle": "Add Host entries to ~/.ssh/config",
            "badge": "SSH",
            "color": "#9e9689",
            "copy": "~/.ssh/config",
        })

    print(json.dumps(items[:16]))


if __name__ == "__main__":
    main()
