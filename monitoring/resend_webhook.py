"""Receive Alertmanager webhooks and email them through the Resend API."""
import html
import json
import os
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

API_KEY = os.environ["RESEND_API_KEY"]
SENDER = f"alerts@{os.environ['FROM_DOMAIN']}"
RECIPIENT = os.environ["ALERT_TO_EMAIL"]


def render(payload):
    alerts = payload["alerts"]
    names = sorted({a["labels"].get("alertname", "unknown") for a in alerts})
    subject = f"[{payload['status'].upper()}] {', '.join(names)}"
    blocks = []
    for a in alerts:
        rows = {"status": a["status"], "startsAt": a.get("startsAt", "")}
        if a["status"] == "resolved":
            rows["endsAt"] = a.get("endsAt", "")
        rows |= a.get("annotations", {}) | a["labels"]
        blocks.append("\n".join(f"{k}: {v}" for k, v in rows.items()))
    return subject, f"<pre>{html.escape(chr(10).join(b + chr(10) for b in blocks))}</pre>"


def send(subject, body):
    request = urllib.request.Request(
        "https://api.resend.com/emails",
        data=json.dumps(
            {"from": SENDER, "to": [RECIPIENT], "subject": subject, "html": body}
        ).encode(),
        headers={
            "Authorization": f"Bearer {API_KEY}",
            "Content-Type": "application/json",
            "User-Agent": "alert-webhook",
        },
    )
    with urllib.request.urlopen(request, timeout=15) as response:
        return json.load(response).get("id")


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        try:
            raw = self.rfile.read(int(self.headers.get("Content-Length", 0)))
            subject, body = render(json.loads(raw))
        except (ValueError, KeyError, TypeError, AttributeError) as error:
            print(f"bad payload: {error!r}")
            return self.reply(400)
        try:
            print(f"sent {subject!r} id={send(subject, body)}")
            self.reply(200)
        except urllib.error.HTTPError as error:
            print(f"resend rejected {subject!r}: {error.code} {error.read()[:300]!r}")
            self.reply(502)  # Alertmanager retries on 5xx
        except OSError as error:
            print(f"resend unreachable: {error!r}")
            self.reply(502)

    def reply(self, status):
        self.send_response(status)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print("Listening on port 9876")
    ThreadingHTTPServer(("", 9876), Handler).serve_forever()
