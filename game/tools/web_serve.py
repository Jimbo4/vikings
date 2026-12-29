"""Serve a folder on one address, asking browsers to check for a newer build.

Usage: python3 -I game/tools/web_serve.py ADDRESS PORT FOLDER
"""
import functools
import http.server
import sys


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def list_directory(self, path):
        self.send_error(404)


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    address, port, folder = sys.argv[1:]
    handler = functools.partial(Handler, directory=folder)
    try:
        http.server.ThreadingHTTPServer((address, int(port)), handler).serve_forever()
    except KeyboardInterrupt:
        pass
