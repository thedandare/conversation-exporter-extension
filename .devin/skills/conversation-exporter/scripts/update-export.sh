#!/usr/bin/env bash
# Refresh the conversation export file (~/chat_<chatName>) via the host.
# Usage: update-export.sh [formato] [extra-json-fields]
#   update-export.sh                      # md, name from page title
#   update-export.sh json                 # formato=json
#   update-export.sh md '{"nomeDoChat":"Muse","rolar":false}'
# Env: CONVERSATION_EXPORTER_URL, CONVERSATION_EXPORTER_TOKEN
set -o pipefail

BASE="${CONVERSATION_EXPORTER_URL:-http://127.0.0.1:8765}"
TOKEN="${CONVERSATION_EXPORTER_TOKEN:-}"
AUTH=()
[ -n "$TOKEN" ] && AUTH=(-H "X-Token: $TOKEN")

formato="${1:-md}"
extra="${2:-{}}"

if command -v jq >/dev/null 2>&1; then
  jq -n --arg f "$formato" --argjson e "$extra" '{formato: $f} + $e' |
    curl -sS "${AUTH[@]}" -X POST "$BASE/atualizar-exportacao" \
      -H 'Content-Type: application/json' --data-binary @-
else
  curl -sS "${AUTH[@]}" -X POST "$BASE/atualizar-exportacao" \
    -H 'Content-Type: application/json' \
    -d "{\"formato\": \"$formato\"}"
fi
echo
