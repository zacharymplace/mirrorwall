import json
import os
import sys
import threading
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qsl

DECOY_ID = os.environ.get("DECOY_ID")
DECOY_TITLE = os.environ.get("DECOY_TITLE", DECOY_ID or "unknown")
DECOY_PORT = int(os.environ.get("DECOY_PORT", "8080"))
DECOY_LOG_PATH = Path(os.environ.get("DECOY_LOG_PATH", "/data/access.jsonl"))

MAX_BODY_BYTES = 1_000_000
log_lock = threading.Lock()

if not DECOY_ID:
    print("DECOY_ID is required", file=sys.stderr)
    sys.exit(1)

PAGE_PATH = Path(__file__).resolve().parent / "pages" / f"{DECOY_ID}.html"
PAGE_BODY = PAGE_PATH.read_bytes()

DECOY_LOG_PATH.parent.mkdir(parents=True, exist_ok=True)


def log_event(handler, method, form_fields):
    event = {
        "ts": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "decoy_id": DECOY_ID,
        "decoy_title": DECOY_TITLE,
        "method": method,
        "path": handler.path,
        "source_ip": handler.client_address[0],
        "user_agent": handler.headers.get("User-Agent"),
        "form_fields": form_fields,
    }
    line = json.dumps(event) + "\n"
    with log_lock:
        with DECOY_LOG_PATH.open("a") as f:
            f.write(line)
            f.flush()


class DecoyHandler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass

    def do_GET(self):
        log_event(self, "GET", None)
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(PAGE_BODY)))
        self.end_headers()
        self.wfile.write(PAGE_BODY)

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        length = min(length, MAX_BODY_BYTES)
        raw_body = self.rfile.read(length) if length else b""

        form_fields = None
        content_type = self.headers.get("Content-Type", "")
        if "application/x-www-form-urlencoded" in content_type:
            form_fields = dict(parse_qsl(raw_body.decode("utf-8", errors="replace")))
        elif raw_body:
            form_fields = {"raw": raw_body.decode("utf-8", errors="replace")[:2000]}

        log_event(self, "POST", form_fields)

        body = b"Invalid username or password."
        self.send_response(401)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def main():
    server = ThreadingHTTPServer(("0.0.0.0", DECOY_PORT), DecoyHandler)
    print(f"honey-service {DECOY_ID} listening on :{DECOY_PORT}, logging to {DECOY_LOG_PATH}")
    server.serve_forever()


if __name__ == "__main__":
    main()
