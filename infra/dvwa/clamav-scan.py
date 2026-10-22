#!/usr/bin/env python3
"""Scan ClamAV des fichiers d'upload nouveaux/modifiés (lancé par l'agent Wazuh, commande planifiée).
Sortie : une ligne "FOUND <chemin> <signature>" par fichier infecté (une seule fois), "ERROR ..." si clamd est injoignable."""
import json, os, socket, struct

SCAN_DIR = "/var/www/html/hackable/uploads"
STATE = "/tmp/soc-clamav-state.json"
CLAMD = (os.environ.get("CLAMD_HOST", "clamav"), 3310)
MAX_BYTES = 20 * 1024 * 1024   # clamd refuse > StreamMaxLength (25 Mo par défaut)

def instream(path):
    with socket.create_connection(CLAMD, timeout=10) as s, open(path, "rb") as f:
        s.settimeout(30)
        s.sendall(b"zINSTREAM\0")
        while True:
            data = f.read(65536)
            if not data:
                break
            s.sendall(struct.pack(">I", len(data)) + data)
        s.sendall(struct.pack(">I", 0))
        reply = b""
        while not reply.endswith(b"\0"):
            part = s.recv(4096)
            if not part:
                break
            reply += part
    return reply.rstrip(b"\0").decode(errors="replace").strip()

def load():
    try:
        with open(STATE) as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {}

def main():
    state, seen, err = load(), {}, None
    for root, _dirs, files in os.walk(SCAN_DIR, followlinks=False):
        for name in files:
            path = os.path.join(root, name)
            try:
                st = os.lstat(path)
                sig = "{}:{}".format(st.st_mtime_ns, st.st_size)
                if state.get(path) == sig:
                    seen[path] = sig
                    continue
                if st.st_size > MAX_BYTES:
                    seen[path] = sig
                    print("ERROR fichier trop gros pour le scan: {}".format(path), flush=True)
                    continue
                reply = instream(path)
            except FileNotFoundError:
                continue
            except OSError as exc:
                err = str(exc)
                continue
            seen[path] = sig
            if reply.endswith("FOUND"):
                print("FOUND {} {}".format(path, reply.split(":", 1)[-1].replace("FOUND", "").strip()), flush=True)
            elif not reply.endswith("OK"):
                print("ERROR reponse clamd inattendue pour {}: {}".format(path, reply), flush=True)
    if err and not state.get("_err"):
        print("ERROR clamd injoignable: {}".format(err), flush=True)
    seen["_err"] = bool(err)
    try:
        with open(STATE, "w") as fh:
            json.dump(seen, fh)
    except OSError:
        pass

if __name__ == "__main__":
    main()
