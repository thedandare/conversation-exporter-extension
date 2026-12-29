---
name: conversation-exporter
description: Use the Conversation Exporter Chrome extension's local HTTP API (127.0.0.1:8765) to send messages into the chat page and export/update conversation files on demand. Use when the user asks to message a chat from the terminal, refresh an exported conversation, monitor a chat export, or automate the extension via curl, tmux, or Dart.
---

# Conversation Exporter

Drive the Conversation Exporter Chrome extension (v2.2.0) from scripts. A Dart
Native Messaging host (`native-host/bin/host.dart`) bridges HTTP requests to the
extension's service worker, which runs the command in the chat tab.

```text
Your script ──POST 127.0.0.1:8765──▶ Dart host ──stdin/stdout──▶ extension ──▶ chat tab
```

## Prerequisites

All of these must be true before any command works:

1. Chromium browser open with the extension loaded (`chrome://extensions`).
2. Dart host installed (`native-host/install/install-*.sh|ps1`) so the browser can launch it.
3. Page access granted once from the popup: **Permitir comando externo nas páginas**.
4. For anything beyond a quick test, a token configured — see Security below.

The host only runs while the extension is connected; it is not a standalone daemon.

## Health check

```bash
curl http://127.0.0.1:8765/health
# {"ok":true,"host":"dart","pendentes":0}
```

`pendentes` is the number of queued commands. Add `-H "X-Token: $TOKEN"` when a
token is configured (see Security).

## Endpoints

| Method and route | Description |
| --- | --- |
| `GET /health` | Host status: `{"ok":true,"host":"dart","pendentes":N}` |
| `POST /enviar-no-chat` | Send a message into the chat input and click send |
| `POST /atualizar-exportacao` | Export the conversation to `~/chat_<chatName>` |
| `POST /exportar-conversa` | Alias for `/atualizar-exportacao` |
| `POST /comando` | Generic dispatch: `{"tipo": "..."}` plus `ping` and `status` |

Timeouts: 20 s for normal commands, 60 s for image sends, 120 s for exports (auto-scroll can be slow).
Errors return `ok:false` with a `reason` field.

### Send a chat message

Accepts a JSON body or a plain-text body.

```bash
curl -X POST http://127.0.0.1:8765/enviar-no-chat \
     -H 'Content-Type: application/json' \
     -d '{"texto": "Hello from the terminal!"}'

curl -X POST http://127.0.0.1:8765/enviar-no-chat -d 'plain text message'
```

An image can ride along (text optional) as base64. The extension pastes it
into the composer, falling back to the file input and drag-and-drop, and only
sends after an attachment preview appears:

```bash
python3 - <<'PY' | curl -X POST http://127.0.0.1:8765/enviar-no-chat \
     -H 'Content-Type: application/json' --data-binary @-
import base64, json, pathlib
p = pathlib.Path('questao.png')
print(json.dumps({
    'imagemBase64': base64.b64encode(p.read_bytes()).decode(),
    'imagemNome': p.name,
    'imagemTipo': 'image/png',
    'urlContains': 'chatgpt.com/c/<conversation-id>',
}))
PY
```

Native Messaging caps host-to-extension messages at 1 MB, so keep the base64
payload under ~700k characters (roughly a 525 KB image); larger images get
HTTP 413 and should be reduced/compressed first.

Success response:

```json
{"tipo":"resultado","id":"...","ok":true,"via":"botão de enviar","tabId":123,"titulo":"Muse","url":"https://..."}
```

`via` says how the message was sent (send button, form submit, or Enter); image sends also return `"anexo":true` and name the attach path in `via`.

### Update the export file

Each chat exports to a fixed file: `/home/<user>/chat_<chatName>` (Linux/macOS).
The name derives from the page title — accents stripped, spaces → underscores —
unless `nomeDoChat` overrides it. First export creates it; later exports
overwrite it. No timestamp or extension in the filename.

```bash
# Defaults: Markdown format, name from page title, auto-scroll on
curl -X POST http://127.0.0.1:8765/atualizar-exportacao

curl -X POST http://127.0.0.1:8765/atualizar-exportacao \
     -H 'Content-Type: application/json' \
     -d '{"formato": "json", "urlContains": "muse", "rolar": false}'
```

Request fields (all optional):

| Field | Values |
| --- | --- |
| `formato` | `md`/`markdown`, `json`, `txt`/`texto`/`text` (default `md`) |
| `nomeDoChat` or `nome` | Override the derived chat name |
| `urlContains` or `tabId` | Target a specific tab |
| `rolar` or `autoScroll` | `false` to skip auto-scroll (default on) |

Success response includes `arquivo` (exact path written), `mensagens` (count),
`metodo` (extraction method), `nomeDoChat`, `bytes`, `tabId`, `titulo`, `url`.

> Filename collisions: two chat titles that sanitize to the same name share one
> file. Use `nomeDoChat` to keep files distinct or stable across title changes.

### Generic command and tab selection

```bash
curl -X POST http://127.0.0.1:8765/comando -d '{"tipo": "ping"}'
curl -X POST http://127.0.0.1:8765/comando -d '{"tipo": "status"}'
curl -X POST http://127.0.0.1:8765/comando \
     -d '{"tipo": "enviar-no-chat", "texto": "hi", "tabId": 123}'
```

`status` returns `permissaoPaginas` (page-access granted?) and `abas` (open
HTTP/HTTPS tabs with `tabId`, `titulo`, `url`, `ativa`). By default commands
target the active tab or the most recent chat-looking tab; override with
`urlContains` (substring of URL) or `tabId`.

## Security

The endpoint binds `127.0.0.1` only, but **any local process can reach it**.
Without a token, any local process can post messages as the user. Configure a
token for anything beyond a quick test:

```bash
openssl rand -hex 24 > native-host/build/token.txt   # mode 600 on Flatpak/Snap
# rerun the host installer, reload the extension
export TOKEN=<the secret>
curl http://127.0.0.1:8765/health -H "X-Token: $TOKEN"
```

Every request then needs `-H "X-Token: $TOKEN"`. Missing/invalid → HTTP 401
`{"ok":false,"reason":"Token ausente ou inválido (header X-Token)."}`.

Notes:
- `token.txt` is gitignored; never commit it.
- Manual host launch also accepts `--token`/`HOST_TOKEN` and `--port`/`PORT` (default 8765).
- Exports can only write to `~/chat_<name>` — no path injection via the API.
- The host logs command type/id/status to stderr only; never conversation content.

## Bundled scripts

Runnable helpers in `scripts/` (this skill's directory). The `.sh` files need
bash (Git Bash or WSL on Windows); the Dart file needs the Dart SDK.

| Script | Purpose |
| --- | --- |
| `scripts/send-message.sh` | POST a chat message; JSON-escapes input via `jq` (falls back to plain text) |
| `scripts/send-image.py` | POST one image (optional text) as base64; targets a tab with `--url-contains`/`--tab-id` |
| `scripts/update-export.sh` | POST an export refresh; pass `formato`, `nome`, `urlContains`, `tabId`, `rolar` |
| `scripts/export-status.sh` | `GET /health` + `POST /comando {"tipo":"status"}` diagnostics |
| `scripts/chat-input.sh` | tmux popup prompt → `enviar-no-chat` (from the README workflow) |
| `scripts/tmux.conf.snippet` | Ready-to-paste tmux bindings (refresh key, message popup, no-prefix key) |
| `scripts/dart-client.dart` | Dart `HttpClient` examples for `enviar-no-chat` and `atualizar-exportacao` |

All scripts honor `CONVERSATION_EXPORTER_URL` (default `http://127.0.0.1:8765`)
and `CONVERSATION_EXPORTER_TOKEN`.

## tmux workflow

Monitor the export live (follows file replacement):

```bash
tail -n +1 -F ~/chat_Muse
```

Refresh on a key press — see `scripts/tmux.conf.snippet`. For a detached
session, drive panes with `send-keys`/`capture-pane`; popups and prefix bindings
need an attached client. Add `-H "X-Token: $TOKEN"` to curl calls when a token
is set.

## Troubleshooting

- **"Host Dart não conectado" in popup** — installer didn't finish or
  `native-host/build/` moved; rerun the installer and reload the extension.
- **`Specified native messaging host not found`** — rerun installer *without*
  sudo as the browser's user; check extension ID `nndpbiaghphiifikbankebnejmnkbkpe`;
  Flatpak/Snap need the manifest inside the sandboxed config dir.
- **curl can't connect on 8765** — host runs only while the extension is
  connected; browser must be open with the extension loaded.
- **Permission error on a command** — grant page access from the popup
  (**Permitir comando externo nas páginas**).
- **401 responses** — token missing/wrong; set `X-Token` header.
- **Logs** — host writes to stderr; extension service-worker console is at
  `chrome://extensions` → service worker → inspect.

## Limitations

- No `chrome://` pages or Chrome Web Store.
- Only messages the page has loaded export; scroll up manually first for old
  messages (or rely on `rolar` auto-scroll).
- Speaker detection is heuristic; unidentified speakers export as
  `Desconhecido` (MD/TXT) or `"unknown"` (JSON).
- Commands fail without an open browser + loaded extension + page access.
