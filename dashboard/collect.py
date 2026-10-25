#!/usr/bin/env python3
"""Collecteur du dashboard SOC : lecture seule, aucune action. Écrit dashboard/data.json toutes les 5 s (ou une fois avec --once).
Sources : log nginx, API locale CrowdSec (via cscli), journal des décisions IA (webhook), tests de régression, évaluation A/B/C."""
import glob, json, os, subprocess, sys, time, urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "dashboard" / "data.json"
errors = {}


def sh(*cmd, timeout=8):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout


def safe(name, fn, default):
    try:
        return fn()
    except Exception as e:
        errors[name] = str(e)[:120]
        return default


def token():
    for l in open(ROOT / "infra" / ".env"):
        if l.startswith("N8N_WEBHOOK_TOKEN="):
            return l.split("=", 1)[1].strip()
    return ""


_JC = {"t": 0.0, "v": []}


def journal():
    """Le journal n'est relu que toutes les 30 s (chaque lecture crée une exécution n8n)."""
    if _JC["v"] and time.time() - _JC["t"] < 30:
        return _JC["v"]
    v = _journal_fetch()
    _JC.update(t=time.time(), v=v)
    return v


def _journal_fetch():
    req = urllib.request.Request("http://127.0.0.1:5678/webhook/ai-decisions", headers={"X-SOC-Token": token()})
    d = json.loads(urllib.request.urlopen(req, timeout=8).read().decode())
    d = d.get("decisions", []) if isinstance(d, dict) else d
    keep = ("ts", "attacker_ip", "source", "rule_id", "decision", "model_decision", "severity", "confidence", "mitre_technique",
            "guardrails", "ai_ok", "grounded", "block_status", "summary", "cost_usd")
    out = []
    for e in d[:200]:
        r = {k: e.get(k) for k in keep}
        r["th"] = str((e.get("thehive") or {}).get("status") or "")
        r["cti"] = [l[:160] for l in str(e.get("facts_sent", "")).splitlines() if "CTI" in l][:1]
        ua = [l for l in str(e.get("facts_sent", "")).splitlines() if "User-Agent" in l]
        r["ua"] = ua[0].split(" : ", 1)[-1].split(" ; ")[0].rsplit(" ×", 1)[0].strip(" .")[:80] if ua else ""
        out.append(r)
    return out


def traffic(n=3000):
    lines = open(ROOT / "data/nginx-logs/access.json", errors="replace").read().splitlines()[-n:]
    per = {}
    for l in lines:
        try:
            e = json.loads(l)
        except Exception:
            continue
        ip = e.get("remote_addr")
        p = per.setdefault(ip, {"requests": 0, "status": Counter(), "ua": Counter(), "paths": Counter(), "first": e["time"], "last": e["time"]})
        p["requests"] += 1
        p["status"][str(e.get("status"))] += 1
        p["ua"][str(e.get("ua"))[:80]] += 1
        p["paths"][f"{e.get('method')} {str(e.get('uri'))[:80]}"] += 1
        p["last"] = e["time"]
    return {ip: {"requests": p["requests"], "status": dict(p["status"].most_common(6)), "user_agents": list(dict(p["ua"].most_common(3))),
                 "top_paths": list(dict(p["paths"].most_common(5))), "first_seen": p["first"], "last_seen": p["last"]} for ip, p in per.items()}


def bans():
    block = [l.split()[0] for l in sh("docker", "exec", "proxy", "cat", "/etc/nginx/blocklist.conf").splitlines() if l.strip()]
    local = [l.split(",")[2].replace("Ip:", "") for l in sh("docker", "exec", "crowdsec", "cscli", "decisions", "list", "-o", "raw").splitlines()[1:] if l.count(",") > 3]
    return {"proxy_blocklist": block, "crowdsec_local": local}


CORE = ["proxy", "dvwa", "crowdsec", "clamav", "n8n", "isolator", "socket-proxy", "thehive", "thehive-cassandra",
        "thehive-elasticsearch", "wazuh-wazuh.manager-1", "wazuh-wazuh.indexer-1", "wazuh-wazuh.dashboard-1"]
OPTIONAL = ["kali"]


def docker_status():
    st = {}
    for l in sh("docker", "ps", "-a", "--format", "{{.Names}}|{{.Status}}").splitlines():
        n, s = l.split("|", 1)
        st[n] = s
    return st


def services():
    st = docker_status()
    return {n: st.get(n, "absent") for n in CORE}


def services_opt():
    st = docker_status()
    return {n: st[n] for n in OPTIONAL if n in st}


def agents():
    t = sh("docker", "exec", "wazuh-wazuh.manager-1", "/var/ossec/bin/agent_control", "-l")
    import re
    lst = [{"id": m[0], "name": m[1].strip(), "status": m[2].strip()}
           for m in re.findall(r"ID: (\d+), Name: ([^,]+), IP: [^,]+, (.+)", t)]
    return {"active": t.count("Active"), "total": t.count("ID:"), "list": lst}


def regression():
    files = sorted(glob.glob(str(ROOT / "docs/test-runs/run-*.json")))
    if not files:
        return None
    d = json.load(open(files[-1]))
    rows = d["results"]
    rs = [(r["id"], r["metrics"]["resp_s"]) for r in rows if r["status"] == "PASS" and r.get("metrics", {}).get("resp_s") is not None and r["id"] != "crowdsec-link"]
    vals = sorted(v for _, v in rs)
    resp = {"n": len(vals), "min": vals[0], "max": vals[-1], "median": vals[len(vals) // 2]} if vals else None
    bm = next((r.get("metrics", {}) for r in rows if r["id"] == "benign-traffic" and r["status"] == "PASS"), {})
    fp = {"requests": bm["requests"], "alerts": bm.get("fp_alerts", 0), "blocked": bm.get("fp_blocked", 0)} if "requests" in bm else None
    lm = next((r.get("metrics", {}) for r in rows if r["id"] == "log-completeness" and r["status"] == "PASS"), {})
    lg = {"sent": lm["logs_sent"], "nginx": lm["logs_nginx"], "siem": lm["logs_siem"]} if "logs_sent" in lm else None
    nm = next((r.get("metrics", {}) for r in rows if r["id"] == "notify-delay" and r["status"] == "PASS"), {})
    nd = {"n": nm["notify_n"], "median": nm["notify_median_s"], "max": nm["notify_max_s"], "skipped": nm.get("notify_skipped", 0)} if "notify_n" in nm else None
    return {"resp": resp, "fp": fp, "logs": lg, "notify": nd, "run": d["run"], "pass": sum(r["status"] == "PASS" for r in rows), "fail": sum(r["status"] == "FAIL" for r in rows),
            "skip": sum(r["status"] == "SKIP" for r in rows),
            "tests": [{**{k: r[k] for k in ("id", "scenario", "mitre", "status", "duration")}, "metrics": r.get("metrics", {})} for r in rows]}


def ab():
    for f in reversed(sorted(glob.glob(str(ROOT / "tests/ai/results/ab_*.json")))):
        d = json.load(open(f))
        if len(d["rows"]) >= 16:
            return {"run": d["run"], "summary": d["summary"], "cases": len(d["rows"])}
    return None


def collect():
    j = safe("journal", journal, [])
    dec = Counter(e["decision"] for e in j if e.get("decision"))
    return {"generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "services": safe("services", services, {}), "services_optional": safe("services_optional", services_opt, {}), "agents": safe("agents", agents, {}),
            "bans": safe("bans", bans, {}), "regression": safe("regression", regression, None), "ab": safe("ab", ab, None), "haiku": safe("haiku", haiku_ab, None),
            "journal": j, "decisions_by_type": dict(dec),
            "ai_fallbacks": sum(1 for e in j if e.get("ai_ok") is False), "ai_cost_usd": round(sum(e.get("cost_usd") or 0 for e in j), 4),
            "traffic": safe("traffic", traffic, {}), "errors": dict(errors)}


def haiku_ab():
    """Dernier passage Haiku le plus complet (variante D du banc de mesure)."""
    best = None
    for f in sorted(glob.glob(str(ROOT / "tests/ai/results/haiku_ab_*.json"))):
        d = json.load(open(f))
        if best is None or len(d.get("rows", [])) >= len(best.get("rows", [])):
            best = d
    if not best:
        return None
    s = best["summary"]
    return {"run": best["run"], "cases": len(best["rows"]), "conform": s["C"]["décision conforme"], "raw": s["B"]["décision conforme"]}


def write():
    errors.clear()
    data = collect()
    tmp = OUT.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False))
    os.replace(tmp, OUT)
    return data


if __name__ == "__main__":
    if "--once" in sys.argv:
        d = write()
        print("écrit", OUT, "|", OUT.stat().st_size, "octets | sources en erreur :", d["errors"] or "aucune")
    else:
        while True:
            write()
            time.sleep(5)
