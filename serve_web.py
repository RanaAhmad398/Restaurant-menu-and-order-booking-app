"""Serves build/web at http://localhost:5210.

Plain `python -m http.server` can fail on Windows, where the registry may list
.js files as text and browsers then refuse to run them.
"""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".wasm": "application/wasm",
        ".json": "application/json",
    }

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


web = Path(__file__).resolve().parent.parent / "build" / "web"
print("MFC is at http://localhost:5210")
ThreadingHTTPServer(("127.0.0.1", 5210), partial(Handler, directory=str(web))).serve_forever()
