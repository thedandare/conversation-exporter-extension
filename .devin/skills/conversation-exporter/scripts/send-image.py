#!/usr/bin/env python3
"""Send one image (and optional text) to a chat via Conversation Exporter.

Examples:
  python send-image.py questao.png --url-contains chatgpt.com/c/<id>
  python send-image.py questao.png --texto "Próxima questão" --tab-id 123
"""

import argparse
import base64
import json
import mimetypes
import os
import pathlib
import sys
import urllib.error
import urllib.request

MAX_BASE64_LENGTH = 700_000


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("imagem", type=pathlib.Path)
    parser.add_argument("--texto", default="")
    parser.add_argument("--url-contains", default="")
    parser.add_argument("--tab-id", type=int)
    parser.add_argument(
        "--url",
        default=os.environ.get(
            "CONVERSATION_EXPORTER_URL", "http://127.0.0.1:8765"
        ),
    )
    args = parser.parse_args()

    if not args.imagem.is_file():
        parser.error(f"imagem não encontrada: {args.imagem}")

    encoded = base64.b64encode(args.imagem.read_bytes()).decode("ascii")
    if len(encoded) > MAX_BASE64_LENGTH:
        parser.error(
            "imagem grande demais pro canal Native Messaging "
            f"({len(encoded)} caracteres base64; teto {MAX_BASE64_LENGTH}). "
            "Reduza/comprima a imagem."
        )

    payload = {
        "texto": args.texto,
        "imagemBase64": encoded,
        "imagemNome": args.imagem.name,
        "imagemTipo": mimetypes.guess_type(args.imagem.name)[0] or "image/png",
    }
    if args.url_contains:
        payload["urlContains"] = args.url_contains
    if args.tab_id is not None:
        payload["tabId"] = args.tab_id

    headers = {"Content-Type": "application/json"}
    token = os.environ.get("CONVERSATION_EXPORTER_TOKEN", "")
    if token:
        headers["X-Token"] = token

    request = urllib.request.Request(
        args.url.rstrip("/") + "/enviar-no-chat",
        data=json.dumps(payload).encode("utf-8"),
        headers=headers,
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=75) as response:
            body = response.read().decode("utf-8", errors="replace")
            print(body)
            return 0 if json.loads(body).get("ok") else 1
    except urllib.error.HTTPError as error:
        print(error.read().decode("utf-8", errors="replace"), file=sys.stderr)
        return 1
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as error:
        print(f"falha ao chamar o endpoint local: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
