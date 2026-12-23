#!/usr/bin/env bash
# Send a message into the chat page via the Conversation Exporter host.
# Usage: send-message.sh "message text" [tabId|url-substring]
# Env: CONVERSATION_EXPORTER_URL (default http://127.0.0.1:8765),
#      CONVERSATION_EXPORTER_TOKEN
set -o pipefail

BASE="${CONVERSATION_EXPORTER_URL:-http://127.0.0.1:8765}"
TOKEN="${CONVERSATION_EXPORTER_TOKEN:-}"
AUTH=()
[ -n "$TOKEN" ] && AUTH=(-H "X-Token: $TOKEN")

texto="${1:?usage: send-message.sh <message> [tabId|urlContains]}"
target="${2:-}"

if command -v jq >/dev/null 2>&1; then
  if [ -n "$target" ]; then
    jq -n --arg t "$texto" --arg s "$target" \
      '{texto: $t} + (if ($s|test("^[0-9]+$")) then {tabId: ($s|tonumber)} else {urlContains: $s} end)' |
      curl -sS "${AUTH[@]}" -X POST "$BASE/enviar-no-chat" \
        -H 'Content-Type: application/json' --data-binary @-
  else
    jq -n --arg t "$texto" '{texto: $t}' |
      curl -sS "${AUTH[@]}" -X POST "$BASE/enviar-no-chat" \
        -H 'Content-Type: application/json' --data-binary @-
  fi
else
  # Fallback: plain-text body (endpoint accepts it). Quotes/$ are NOT escaped.
  curl -sS "${AUTH[@]}" -X POST "$BASE/enviar-no-chat" \
    -H 'Content-Type: text/plain' --data-binary "$texto"
fi
echo
