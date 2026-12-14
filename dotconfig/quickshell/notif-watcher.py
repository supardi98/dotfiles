#!/usr/bin/env python3
import json
import re
import subprocess
import sys
from datetime import datetime

CMD = [
    "dbus-monitor",
    "--session",
    "type='method_call',interface='org.freedesktop.Notifications',member='Notify'",
]

STRING_RE = re.compile(r'^\s*string "(.*)"\s*$')


def main():
    proc = subprocess.Popen(
        CMD,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        bufsize=1,
    )
    in_notify = False
    strings = []

    for line in proc.stdout:
        if "member=Notify" in line:
            in_notify = True
            strings = []
            continue

        if not in_notify:
            continue

        m = STRING_RE.match(line)
        if m:
            strings.append(m.group(1))
            # Notify args: app_name (0), icon (1), summary (2), body (3)
            if len(strings) == 4:
                payload = {
                    "app": strings[0] or "System",
                    "summary": strings[2] or "",
                    "body": strings[3] or "",
                    "time": datetime.now().strftime("%H:%M"),
                }
                if payload["summary"] or payload["body"]:
                    print(json.dumps(payload, ensure_ascii=False), flush=True)
                in_notify = False


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
