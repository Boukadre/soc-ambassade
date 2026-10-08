#!/usr/bin/env python3
"""Appelle Gemini avec la même requête de triage que le test Ollama."""
import json, sys, time, urllib.request, urllib.error

MODEL = sys.argv[1] if len(sys.argv) > 1 else "gemini-2.5-flash"

def read_env(path=".env"):
    env = {}
    for line in open(path):
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            env[k] = v.strip().strip('"').strip("'")
    return env

def upper_types(n):
    if isinstance(n, dict):
        return {k: (v.upper() if k == "type" and isinstance(v, str) else upper_types(v)) for k, v in n.items()}
    if isinstance(n, list):
        return [upper_types(x) for x in n]
    return n

key = read_env().get("GEMINI_API_KEY") or sys.exit("GEMINI_API_KEY absente de .env")
src = json.load(open("tests/ai/sample-request.json"))
system = next(m["content"] for m in src["messages"] if m["role"] == "system")
user = next(m["content"] for m in src["messages"] if m["role"] == "user")
body = {
    "systemInstruction": {"parts": [{"text": system}]},
    "contents": [{"role": "user", "parts": [{"text": user}]}],
    "generationConfig": {
        "temperature": 0,
        "maxOutputTokens": 1024,
        "responseMimeType": "application/json",
        "responseSchema": upper_types(src["format"]),
        "thinkingConfig": {"thinkingBudget": 0},
    },
}
url = f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent"
req = urllib.request.Request(url, json.dumps(body).encode(),
                             {"Content-Type": "application/json", "x-goog-api-key": key})
t0 = time.time()
try:
    resp = json.load(urllib.request.urlopen(req, timeout=60))
except urllib.error.HTTPError as e:
    sys.exit(f"HTTP {e.code}: {e.read().decode()[:600]}")
c = resp["candidates"][0]
print("".join(p.get("text", "") for p in c["content"]["parts"]))
u = resp.get("usageMetadata", {})
print(f"\nmodèle={MODEL} durée={time.time()-t0:.1f}s fin={c.get('finishReason')} "
      f"tokens entrée={u.get('promptTokenCount')} sortie={u.get('candidatesTokenCount')} "
      f"réflexion={u.get('thoughtsTokenCount', 0)}")