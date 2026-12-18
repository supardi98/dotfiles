#!/usr/bin/env python3
import base64
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from urllib.parse import unquote


def resolve_local_path(payload: str) -> str:
    p = payload.strip()
    if p.startswith("file://"):
        p = unquote(p[7:])
    return p


def get_online_peers():
    if not shutil.which("tailscale"):
        return []
    try:
        raw = subprocess.check_output(
            ["tailscale", "status", "--json"],
            stderr=subprocess.DEVNULL,
            timeout=2,
            text=True,
        )
        data = json.loads(raw)
        peers = (data.get("Peer") or {}).values()
        hosts = []
        for peer in peers:
            if not peer.get("Online"):
                continue
            host = (peer.get("HostName") or peer.get("DNSName", "").split(".")[0]).strip()
            if host:
                hosts.append(host)
        hosts.sort(key=str.lower)
        return hosts[:8]
    except Exception:
        return []


def list_menu():
    kind = os.environ.get("GARUDA_SHELF_KIND", "")
    payload = os.environ.get("GARUDA_SHELF_PAYLOAD", "")
    path = resolve_local_path(payload)
    can_send = (
        os.path.isfile(path)
        or (kind == "image" and payload.startswith("data:image/"))
        or (kind == "text" and bool(payload.strip()))
    )
    if not can_send:
        print("[]")
        return
    actions = [
        {
            "action_id": f"send:{host}",
            "label": f"Taildrop → {host}",
            "icon": "wifi",
            "color": "#89b4fa",
        }
        for host in get_online_peers()
    ]
    print(json.dumps(actions))


def materialize_payload(kind: str, payload: str):
    path = resolve_local_path(payload)
    if os.path.isfile(path):
        return path, False
    if kind == "image" and payload.startswith("data:image/") and "," in payload:
        hdr, b64 = payload.split(",", 1)
        ext = "png"
        if "jpeg" in hdr or "jpg" in hdr:
            ext = "jpg"
        elif "webp" in hdr:
            ext = "webp"
        fd, tmp = tempfile.mkstemp(prefix="shelf-img-", suffix=f".{ext}")
        with os.fdopen(fd, "wb") as f:
            f.write(base64.b64decode(b64))
        return tmp, True
    if kind == "text" and payload.strip():
        fd, tmp = tempfile.mkstemp(prefix=f"shelf-text-{int(time.time())}-", suffix=".txt")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(payload)
        return tmp, True
    return "", False


def run_action(action_id: str, payload: str):
    if not action_id.startswith("send:"):
        return
    host = action_id[5:].strip()
    kind = os.environ.get("GARUDA_SHELF_KIND", "")
    path, is_temp = materialize_payload(kind, payload)
    if not path or not os.path.isfile(path):
        print("Konten tidak bisa dikirim")
        return
    name = os.path.basename(path)
    notch = shutil.which("garuda-notch") or os.path.expanduser("~/.local/bin/garuda-notch")
    helper = (
        "import os, subprocess, sys; "
        "notch, path, host, name, is_temp = sys.argv[1:6]; "
        "subprocess.run([notch, '--progress', '35', '--label', f'Taildrop → {host}: {name}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); "
        "r = subprocess.run(['tailscale', 'file', 'cp', path, f'{host}:'], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True); "
        "is_temp == '1' and os.path.exists(path) and os.remove(path); "
        "msg = f'Terkirim ke {host}' if r.returncode == 0 else f'Gagal: {(r.stderr or \"\").strip()[:40]}'; "
        "col = '#a6e3a1' if r.returncode == 0 else '#f38ba8'; "
        "ico = 'check' if r.returncode == 0 else 'close'; "
        "subprocess.run([notch, '--osd', msg, '--icon', ico, '--color', col], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)"
    )
    subprocess.Popen(
        [sys.executable, "-c", helper, notch, path, host, name, "1" if is_temp else "0"],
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
