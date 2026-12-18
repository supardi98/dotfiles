#!/usr/bin/env python3
import json
import os
import shutil
import subprocess
import sys
from urllib.parse import unquote


def resolve_local_path(payload: str) -> str:
    p = payload.strip()
    if p.startswith("file://"):
        p = unquote(p[7:])
    return p


def list_menu():
    kind = os.environ.get("GARUDA_SHELF_KIND", "")
    payload = os.environ.get("GARUDA_SHELF_PAYLOAD", "")
    path = resolve_local_path(payload)
    if kind != "file" and not os.path.isfile(path):
        print("[]")
        return
    if not os.path.isfile(path) or not shutil.which("tailscale"):
        print("[]")
        return
    try:
        raw = subprocess.check_output(
            ["tailscale", "status", "--json"],
            stderr=subprocess.DEVNULL,
            timeout=2,
            text=True,
        )
        data = json.loads(raw)
        peers = (data.get("Peer") or {}).values()
        actions = []
        for peer in peers:
            if not peer.get("Online"):
                continue
            host = (peer.get("HostName") or peer.get("DNSName", "").split(".")[0]).strip()
            if not host:
                continue
            actions.append({
                "action_id": f"send:{host}",
                "label": f"Taildrop → {host}",
                "icon": "wifi",
                "color": "#89b4fa",
            })
        actions.sort(key=lambda a: a["label"].lower())
        print(json.dumps(actions[:8]))
    except Exception:
        print("[]")


def run_action(action_id: str, payload: str):
    if not action_id.startswith("send:"):
        return
    host = action_id[5:].strip()
    path = resolve_local_path(payload)
    if not os.path.isfile(path):
        print("File tidak ditemukan")
        return
    name = os.path.basename(path)
    notch = shutil.which("garuda-notch") or os.path.expanduser("~/.local/bin/garuda-notch")
    helper = (
        "import shutil, subprocess, sys; "
        "notch, path, host, name = sys.argv[1:5]; "
        "subprocess.run([notch, '--progress', '35', '--label', f'Taildrop → {host}: {name}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); "
        "r = subprocess.run(['tailscale', 'file', 'cp', path, f'{host}:'], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True); "
        "msg = f'Terkirim ke {host}' if r.returncode == 0 else f'Gagal: {(r.stderr or \"\").strip()[:40]}'; "
        "col = '#a6e3a1' if r.returncode == 0 else '#f38ba8'; "
        "ico = 'check' if r.returncode == 0 else 'close'; "
        "subprocess.run([notch, '--osd', msg, '--icon', ico, '--color', col], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)"
    )
    subprocess.Popen(
        [sys.executable, "-c", helper, notch, path, host, name],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    print(f"Mengirim {name} ke {host}...")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--menu":
        list_menu()
    elif len(sys.argv) > 2:
        run_action(sys.argv[1], sys.argv[2])
