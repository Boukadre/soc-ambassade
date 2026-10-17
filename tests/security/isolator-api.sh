#!/usr/bin/env bash
# Tests de l'API d'isolation (labo uniquement : isole réellement dvwa puis le restaure).
set -u
PASS=0; FAIL=0
call() { # $1=méthode $2=jeton ok|bad|none $3=corps → "corps code"
  docker exec -e M="$1" -e T="$2" -e B="$3" isolator sh -c '
    case "$T" in ok) H="X-SOC-Token: $ISOLATOR_API_TOKEN" ;; bad) H="X-SOC-Token: wrong" ;; *) H="X-Dummy: 1" ;; esac
    curl -s -m 20 -X "$M" -H "$H" -H "Content-Type: application/json" --data "$B" -w " %{http_code}" http://127.0.0.1:9100/'
}
check() { # $1=nom $2=code attendu $3=motif attendu $4=sortie
  local code=${4##* }
  if [ "$code" = "$2" ] && printf '%s' "$4" | grep -q "$3"; then echo "PASS $1"; PASS=$((PASS+1))
  else echo "FAIL $1 → $4"; FAIL=$((FAIL+1)); fi
}
proxy_code() { curl -s -o /dev/null -w '%{http_code}' -m 10 http://127.0.0.1:8080/login.php; }
trap 'call POST ok "{\"target\":\"dvwa\",\"action\":\"release\"}" >/dev/null' EXIT

check "sans jeton"         401 "invalid token"      "$(call POST none '{"target":"dvwa","action":"status"}')"
check "mauvais jeton"      401 "invalid token"      "$(call POST bad  '{"target":"dvwa","action":"status"}')"
check "methode GET"        405 "POST only"          "$(call GET  ok   '{"target":"dvwa","action":"status"}')"
check "cible interdite"    403 "target_not_allowed" "$(call POST ok   '{"target":"n8n","action":"isolate"}')"
check "action inconnue"    400 "unknown action"     "$(call POST ok   '{"target":"dvwa","action":"delete"}')"
check "etat initial"       200 '"normal"'           "$(call POST ok   '{"target":"dvwa","action":"status"}')"
check "isolation"          200 '"isolated"'         "$(call POST ok   '{"target":"dvwa","action":"isolate"}')"
sleep 6; P=$(proxy_code)
check "proxy coupe (502)"  502 "proxy"              "proxy $P"
check "isolation repetee"  200 "already_isolated"   "$(call POST ok   '{"target":"dvwa","action":"isolate"}')"
check "restauration"       200 '"released"'         "$(call POST ok   '{"target":"dvwa","action":"release"}')"
sleep 6; P=$(proxy_code)
check "proxy retabli"      200 "proxy"              "proxy $P"
check "restauration repetee" 200 "not_isolated"     "$(call POST ok   '{"target":"dvwa","action":"release"}')"

echo "Résultat : $PASS PASS, $FAIL FAIL"
[ "$FAIL" -eq 0 ]
