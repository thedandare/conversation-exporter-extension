#!/usr/bin/env bash
# tmux popup: prompt for a message and send it to the chat.
# Install: chmod +x chat-input.sh, then bind-key m display-popup ... (see tmux.conf.snippet)
# Env: CONVERSATION_EXPORTER_URL, CONVERSATION_EXPORTER_TOKEN, CONVERSATION_EXPORTER_TAB
set -o pipefail

BASE="${CONVERSATION_EXPORTER_URL:-http://127.0.0.1:8765}"
TOKEN="${CONVERSATION_EXPORTER_TOKEN:-}"
AUTH=()
[ -n "$TOKEN" ] && AUTH=(-H "X-Token: $TOKEN")
TARGET="${CONVERSATION_EXPORTER_TAB:-}"

read -e -p 'chat> ' texto || exit 0
[ -n "${texto// }" ] || exit 0

if command -v jq >/dev/null 2>&1; then
  if [ -n "$TARGET" ]; then
    jq -n --arg t "$texto" --arg s "$TARGET" \
      '{texto: $t} + (if ($s|test("^[0-9]+$")) then {tabId: ($s|tonumber)} else {urlContains: $s} end)' |
      curl -sS "${AUTH[@]}" -X POST "$BASE/enviar-no-chat" \
        -H 'Content-Type: application/json' --data-binary @- >/dev/null
  else
    jq -n --arg t "$texto" '{texto: $t}' |
      curl -sS "${AUTH[@]}" -X POST "$BASE/enviar-no-chat" \
        -H 'Content-Type: application/json' --data-binary @- >/dev/null
  fi
else
  curl -sS "${AUTH[@]}" -X POST "$BASE/enviar-no-chat" \
    --data-binary "$texto" >/dev/null
fi || {
  echo
  echo 'Unable to send the message. Press any key to close.'
  read -n 1 -s
}
