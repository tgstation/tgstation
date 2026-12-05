import http.client
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from fault_proxy import SmokeProxy


class UpstreamHandler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        return

    def do_POST(self):
        length = int(self.headers["Content-Length"])
        self.server.requests.append((self.path, self.headers.get("Authorization"), self.rfile.read(length)))
        self.send_response(200)
        self.send_header("Content-Length", "11")
        self.end_headers()
        self.wfile.write(b'{"ok":true}')


class FaultProxyTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.mode_file = Path(self.directory.name) / "mode"
        self.mode_file.write_text("forward", encoding="ascii")
        self.upstream = ThreadingHTTPServer(("127.0.0.1", 0), UpstreamHandler)
        self.upstream.requests = []
        self.start_server(self.upstream)
        self.proxy = SmokeProxy(
            ("127.0.0.1", 0), f"http://127.0.0.1:{self.upstream.server_port}", self.mode_file, 1
        )
        self.start_server(self.proxy)

    def start_server(self, server):
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()

        def cleanup():
            server.shutdown()
            server.server_close()
            thread.join()

        self.addCleanup(cleanup)

    def post(self, path="/tick"):
        connection = http.client.HTTPConnection("127.0.0.1", self.proxy.server_port, timeout=2)
        self.addCleanup(connection.close)
        connection.request("POST", path, b'{"tick_id":1}', {"Authorization": "Bearer test-only"})
        response = connection.getresponse()
        return response.status, response.read()

    def test_forward_preserves_request_and_response(self):
        self.assertEqual(self.post(), (200, b'{"ok":true}'))
        self.assertEqual(self.upstream.requests, [("/tick", "Bearer test-only", b'{"tick_id":1}')])

    def test_malformed_only_intercepts_ticks(self):
        self.mode_file.write_text("malformed", encoding="ascii")
        self.assertEqual(self.post(), (200, b'{"version":1,"tick_id":'))
        self.assertEqual(self.post("/reset"), (200, b'{"ok":true}'))
        self.assertEqual([request[0] for request in self.upstream.requests], ["/reset"])

    def test_unavailable_disconnects_and_forward_recovers(self):
        self.mode_file.write_text("unavailable", encoding="ascii")
        with self.assertRaises(http.client.RemoteDisconnected):
            self.post()
        self.assertEqual(self.upstream.requests, [])
        self.mode_file.write_text("forward", encoding="ascii")
        self.assertEqual(self.post(), (200, b'{"ok":true}'))

    def test_missing_or_invalid_mode_fails_closed(self):
        self.mode_file.write_text("unknown", encoding="ascii")
        self.assertEqual(self.post()[0], 503)
        self.mode_file.unlink()
        self.assertEqual(self.post()[0], 503)
        self.assertEqual(self.upstream.requests, [])

    def test_unexpected_path_is_not_forwarded(self):
        self.assertEqual(self.post("/other")[0], 404)
        self.assertEqual(self.upstream.requests, [])

    def test_upstream_connection_failure_is_reported(self):
        self.upstream.shutdown()
        self.upstream.server_close()
        self.assertEqual(self.post()[0], 502)

    def test_rejects_upstream_with_credentials_or_path(self):
        for origin in ("http://user:password@localhost", "http://localhost/tick", "https://localhost"):
            with self.subTest(origin=origin), self.assertRaises(ValueError):
                SmokeProxy(("127.0.0.1", 0), origin, self.mode_file, 1)


if __name__ == "__main__":
    unittest.main()
