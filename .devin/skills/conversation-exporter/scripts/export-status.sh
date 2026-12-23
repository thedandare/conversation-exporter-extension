#!/usr/bin/env bash
# Diagnostics: host health + page-access/tab status via /comando.
# Env: CONVERSATION_EXPORTER_URL, CONVERSATION_EXPORTER_TOKEN
set -o pipefail

BASE="${CONVERSATION_EXPORTER_URL:-http://127.0.0.1:8765}"
TOKEN="${CONVERSATION_EXPORTER_TOKEN:-}"
AUTH=()
[ -n "$TOKEN" ] && AUTH=(-H "X-Token: $TOKEN")

echo "== GET /health =="
curl -sS "${AUTH[@]}" "$BASE/health"; echo

echo "== POST /comando {tipo: status} =="
curl -sS "${AUTH[@]}" -X POST "$BASE/comando" \
  -H 'Content-Type: application/json' -d '{"tipo": "status"}'; echo

echo "== POST /comando {tipo: ping} =="
curl -sS "${AUTH[@]}" -X POST "$BASE/comando" \
  -H 'Content-Type: application/json' -d '{"tipo": "ping"}'; echo
