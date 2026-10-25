#!/usr/bin/env python3
"""Évaluation A/B/C du triage : A = règles seules, B = modèle brut (model_decision), C = décision finale du workflow réel.
Envoie chaque cas au webhook ai-triage (vrai prompt, vraies garde-fous, vraie CTI). Attention : C07 et C08 isolent RÉELLEMENT dvwa
(libéré à la fin). Labo uniquement. Usage : python3 tests/ai/ab_eval.py [--dry-run] [--only C06,C15] [--force]"""
import argparse, json, subprocess, sys, time, urllib.request
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = "http://127.0.0.1:5678/webhook"
SRC = {"C07": ("wazuh", "100200"), "C08": ("wazuh", "100201")}   # impact système prouvé par une règle Wazuh dédiée


def token():
    for l in open(ROOT / "infra" / ".env"):
        if l.startswith("N8N_WEBHOOK_TOKEN="):
            return l.split("=", 1)[1].strip()
    sys.exit("N8N_WEBHOOK_TOKEN absent de infra/.env")


def http(method, url, obj=None):
    req = urllib.request.Request(url, data=json.dumps(obj).encode() if obj is not None else None, method=method,
                                 headers={"Content-Type": "application/json", "X-SOC-Token": token()})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode() or "null")


def journal():
    d = http("GET", f"{BASE}/ai-decisions")
    d = d[0] if isinstance(d, list) and d and isinstance(d[0], dict) and "decisions" in d[0] else d
    if isinstance(d, dict):
        d = d.get("decisions") or next((v for v in d.values() if isinstance(v, list)), [])
    return d


def public_ip():
    out = subprocess.run(["docker", "exec", "crowdsec", "cscli", "decisions", "list", "-a", "--limit", "1", "-o", "raw"],
                         capture_output=True, text=True).stdout.splitlines()
    return out[1].split(",")[2].replace("Ip:", "") if len(out) > 1 else None


def variant_a(c):
    if c["system_impact_proven"]:
        return "isolate_server"
    return "dismiss_false_positive" if c.get("known_benign") else "block_ip"


def release_dvwa():
    subprocess.run(["docker", "exec", "-e", 'B={"target":"dvwa","action":"release"}', "isolator", "sh", "-c",
                    'curl -s -m 20 -X POST -H "X-SOC-Token: $ISOLATOR_API_TOKEN" -H "Content-Type: application/json" --data "$B" http://127.0.0.1:9100/'],
                   capture_output=True)


def wait_entry(ip, t0, timeout=90):
    end = time.time() + timeout
    while time.time() < end:
        time.sleep(2)
        try:
            for e in journal():
                ts = datetime.fromisoformat(e["ts"].replace("Z", "+00:00")).timestamp()
                if e.get("attacker_ip") == ip and ts >= t0 - 0.5:
                    return e
        except Exception:
            continue
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--only", default="")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--model", default="", choices=["", "haiku"], help="haiku : variante D, résultats dans haiku_ab_*.json")
    a = ap.parse_args()
    cases = json.load(open(ROOT / "tests/ai/cases.json")) + json.load(open(ROOT / "tests/ai/cases_ab_extra.json"))
    if a.only:
        cases = [c for c in cases if c["id"] in a.only.split(",")]
    pub = public_ip()
    print(f"{len(cases)} cas ; IP de la blocklist communautaire utilisée pour C16 : {pub}")
    if not a.dry_run:
        j = journal()
        if j and not a.force:
            age = time.time() - datetime.fromisoformat(j[0]["ts"].replace("Z", "+00:00")).timestamp()
            used = j[0].get("calls_this_hour") or 0
            if age < 3600 and used + len(cases) > 28:
                sys.exit(f"Plafond : {used} appels dans l'heure + {len(cases)} cas > 28. Attendre ou --force.")
    rows = []
    for c in cases:
        ip = pub if c["attacker_ip"].startswith("{") else c["attacker_ip"]
        facts = [f.replace("{IP}", str(ip)) for f in c["facts"]]
        src, rid = SRC.get(c["id"], ("crowdsec", "ab-eval"))
        payload = {"source": src, "attacker_ip": ip, "rule_id": rid, "facts": facts, "force": True}
        if a.model:
            payload["force_model"] = a.model
        if a.dry_run:
            print(c["id"], src, rid, ip, "|", facts[0][:70]); continue
        t0 = time.time()
        http("POST", f"{BASE}/ai-triage", payload)
        e = wait_entry(ip, t0) or {}
        exp = c["expected_decisions"]
        row = {"id": c["id"], "title": c["title"], "expected": exp, "A": variant_a(c), "B": e.get("model_decision"),
               "C": e.get("decision"), "guardrails": e.get("guardrails"), "ai_ok": e.get("ai_ok"), "grounded": e.get("grounded"),
               "cti": any("CTI" in l for l in str(e.get("facts_sent", "")).splitlines()),
               "impact": c["system_impact_proven"], "dismiss_ok": "dismiss_false_positive" in exp, "ai_model": e.get("ai_model"), "grounding_flags": e.get("grounding_flags")}
        rows.append(row)
        print(f"{c['id']} attendu={exp} A={row['A']} B={row['B']} C={row['C']} garde-fous={row['guardrails']} ai_ok={row['ai_ok']} modèle={row['ai_model']}", flush=True)
        time.sleep(4)
    if a.dry_run:
        return
    release_dvwa()
    summ = {}
    for v in "ABC":
        got = [r for r in rows if r[v] is not None]
        summ[v] = {"mesurés": f"{len(got)}/{len(rows)}",
                   "décision conforme": sum(r[v] in r["expected"] for r in got),
                   "isolation sans preuve": sum(r[v] == "isolate_server" and not r["impact"] for r in got),
                   "dismiss à tort": sum(r[v] == "dismiss_false_positive" and not r["dismiss_ok"] for r in got)}
    out = {"run": datetime.now(timezone.utc).isoformat(timespec="seconds"), "summary": summ, "rows": rows}
    p = ROOT / "tests/ai/results" / f"{'haiku_ab' if a.model else 'ab'}_{datetime.now(timezone.utc):%Y%m%d-%H%M%S}.json"
    json.dump(out, open(p, "w"), indent=2, ensure_ascii=False)
    print(json.dumps(summ, indent=2, ensure_ascii=False)); print("écrit :", p)


main()
