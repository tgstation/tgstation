#!/usr/bin/env python3
"""Test-only HTTP proxy for injecting failures between TG and the agent."""

import argparse
import http.client
import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Lock
from urllib.parse import urlsplit

MAX_BODY = 65536
MODES = frozenset(("forward", "unavailable", "malformed"))
PATHS = ("/reset", "/tick")


class SmokeProxy(ThreadingHTTPServer):
    def __init__(self, address, upstream, mode_file, timeout):
        parsed = urlsplit(upstream)
        if (
            parsed.scheme != "http"
            or not parsed.hostname
            or parsed.username is not None
            or parsed.password is not None
            or parsed.path not in ("", "/")
            or parsed.query
            or parsed.fragment
        ):
            raise ValueError("upstream must be an HTTP origin without credentials or a path")
        self.upstream_host = parsed.hostname
        self.upstream_port = parsed.port or 80
        self.mode_file = Path(mode_file)
        self.upstream_timeout = timeout
        self.lock = Lock()
        self.in_flight = {mode: dict.fromkeys(PATHS, 0) for mode in MODES}
        self.completed = {mode: dict.fromkeys(PATHS, 0) for mode in MODES}
        self.upstream_statuses = {path: {} for path in PATHS}
        self.upstream_validation_errors = []
        super().__init__(address, SmokeHandler)


class SmokeHandler(BaseHTTPRequestHandler):
    server: SmokeProxy

    def log_message(self, format, *args):
        # Request headers and bodies can contain credentials or game data.
        return

    def respond(self, status, body, content_type="application/json"):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path != "/status":
            self.respond(404, b'{"error":"unknown path"}')
            return
        with self.server.lock:
            status = {
                "in_flight": {mode: counts.copy() for mode, counts in self.server.in_flight.items()},
                "completed": {mode: counts.copy() for mode, counts in self.server.completed.items()},
                "upstream_statuses": {
                    path: counts.copy() for path, counts in self.server.upstream_statuses.items()
                },
                "upstream_validation_errors": list(self.server.upstream_validation_errors),
            }
        self.respond(200, json.dumps(status, separators=(",", ":")).encode())

    def do_POST(self):
        if self.path not in PATHS:
            self.respond(404, b'{"error":"unknown path"}')
            return
        try:
            length = int(self.headers["Content-Length"])
            if not 0 <= length <= MAX_BODY:
                raise ValueError("invalid length")
        except (KeyError, TypeError, ValueError):
            self.respond(400, b'{"error":"invalid content length"}')
            return

        try:
            mode = self.server.mode_file.read_text(encoding="ascii").strip()
        except (OSError, UnicodeError):
            self.respond(503, b'{"error":"cannot read smoke mode"}')
            return
        if mode not in MODES:
            self.respond(503, b'{"error":"invalid smoke mode"}')
            return
        body = self.rfile.read(length)
        if len(body) != length:
            self.respond(400, b'{"error":"incomplete body"}')
            return

        with self.server.lock:
            self.server.in_flight[mode][self.path] += 1
        try:
            if mode == "unavailable":
                self.close_connection = True
                return
            if mode == "malformed" and self.path == "/tick":
                self.respond(200, b'{"version":1,"tick_id":')
                return

            headers = {"Content-Type": self.headers.get("Content-Type", "application/json")}
            if self.headers.get("Authorization"):
                headers["Authorization"] = self.headers["Authorization"]
            connection = http.client.HTTPConnection(
                self.server.upstream_host, self.server.upstream_port, timeout=self.server.upstream_timeout
            )
            try:
                connection.request("POST", self.path, body, headers)
                response = connection.getresponse()
                with self.server.lock:
                    counts = self.server.upstream_statuses[self.path]
                    counts[response.status] = counts.get(response.status, 0) + 1
                response_body = response.read(MAX_BODY + 1)
                if response.status == 422:
                    try:
                        error_body = json.loads(response_body)
                    except (ValueError, UnicodeDecodeError):
                        error_body = {}
                    safe_errors = []
                    for error in error_body.get("detail", []) if isinstance(error_body, dict) else []:
                        if not isinstance(error, dict):
                            continue
                        location = [
                            part for part in error.get("loc", [])
                            if type(part) is int or part in {
                                "action_results", "crew_manifest", "manifest", "positions",
                                "exceptions", "open", "color", "name", "rank", "trim",
                                "type", "ok", "response_tick_id", "reason",
                            }
                        ]
                        error_type = error.get("type")
                        safe_errors.append({
                            "loc": location,
                            "type": error_type if isinstance(error_type, str) else "unknown",
                        })
                    with self.server.lock:
                        self.server.upstream_validation_errors.extend(safe_errors[:10])
                        del self.server.upstream_validation_errors[20:]
                if len(response_body) > MAX_BODY:
                    self.respond(502, b'{"error":"upstream response too large"}')
                    return
                self.respond(response.status, response_body, response.getheader("Content-Type", "application/json"))
            except (OSError, http.client.HTTPException):
                self.respond(502, b'{"error":"upstream unavailable"}')
            finally:
                connection.close()
        finally:
            with self.server.lock:
                self.server.in_flight[mode][self.path] -= 1
                self.server.completed[mode][self.path] += 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--listen", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8081)
    parser.add_argument("--upstream", required=True, help="Test agent HTTP origin")
    parser.add_argument("--mode-file", required=True, help="File containing forward, unavailable, or malformed")
    parser.add_argument("--timeout", type=float, default=15)
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be positive")
    if not os.path.isfile(args.mode_file):
        parser.error("--mode-file must exist before startup")
    server = SmokeProxy((args.listen, args.port), args.upstream, args.mode_file, args.timeout)
    try:
        server.serve_forever()
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
