#!/usr/bin/env python3
"""D-023: plays the first moves of the web build in Chrome, as a phone with touches.

  game/tools/web.sh build && qa/web_touch.py OUT_FOLDER [--game FOLDER]

Saves a picture after each step, prints the frame rate and the browser console.
The pictures must be looked at: the script cannot see inside the game. Everything
stays on this computer. Needs Python 3.9 and Google Chrome, nothing else."""
import argparse
import base64
import json
import os
import socket
import struct
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SITE_PORT, DEBUG_PORT = 8067, 9333
WIDTH, HEIGHT = 432, 936
# Step -> touches in pixels of that screen, and seconds to wait at the end.
STEPS = [("start", [], 0), ("lookout_aimed", [(43, 830), (312, 232)], 0), ("built_and_wave", [(328, 858), (355, 758)], 2.5),
         ("fast_tower_panel", [(351, 20), (312, 232)], 0), ("paused", [(200, 520), (406, 20)], 0), ("resumed", [(406, 20)], 9)]
FRAME_RATE = """new Promise(done => { let frames = 0; const start = performance.now(); (function next() {
  frames++; performance.now() - start < 2000 ? requestAnimationFrame(next) : done(frames / 2); })(); })"""


class Page:
    """Chrome DevTools protocol over a bare WebSocket."""

    def __init__(self, url):
        self.link = socket.create_connection(("127.0.0.1", DEBUG_PORT))
        key = base64.b64encode(os.urandom(16)).decode()
        self.link.sendall((f"GET {url.split(str(DEBUG_PORT), 1)[1]} HTTP/1.1\r\nHost: 127.0.0.1:{DEBUG_PORT}\r\nUpgrade: websocket\r\n"
                           f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
        self.stream = self.link.makefile("rb")
        while self.stream.readline().strip():
            pass
        self.count = 0
        self.console = []

    def _receive(self):
        data = b""
        while True:
            head = self.stream.read(2)
            size = head[1] & 127
            if size > 125:
                size = struct.unpack(">H" if size == 126 else ">Q", self.stream.read(2 if size == 126 else 8))[0]
            data += self.stream.read(size)
            if head[0] & 128:
                return json.loads(data)

    def call(self, method, **params):
        self.count += 1
        body = json.dumps({"id": self.count, "method": method, "params": params}).encode()
        mask = os.urandom(4)
        size = bytes([128 | len(body)]) if len(body) < 126 else bytes([254]) + struct.pack(">H", len(body))
        self.link.sendall(b"\x81" + size + mask + bytes(c ^ mask[i % 4] for i, c in enumerate(body)))
        while True:
            answer = self._receive()
            if answer.get("id") == self.count:
                return answer.get("result", answer)
            if answer.get("method") in ("Runtime.consoleAPICalled", "Runtime.exceptionThrown", "Log.entryAdded"):
                self.console.append(json.dumps(answer["params"])[:240])

    def touch(self, x, y):
        self.call("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y}])
        time.sleep(0.08)
        self.call("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])
        time.sleep(0.35)


def find_page():
    for _ in range(50):
        try:
            tabs = json.load(urllib.request.urlopen(f"http://127.0.0.1:{DEBUG_PORT}/json"))
            return next(tab for tab in tabs if tab["type"] == "page")["webSocketDebuggerUrl"]
        except (OSError, StopIteration):
            time.sleep(0.2)
    sys.exit("Chrome did not start")


def play(out):
    page = Page(find_page())
    for area in ("Runtime", "Log", "Page"):
        page.call(f"{area}.enable")
    page.call("Emulation.setDeviceMetricsOverride", width=WIDTH, height=HEIGHT, deviceScaleFactor=1, mobile=True)
    page.call("Emulation.setTouchEmulationEnabled", enabled=True)
    page.call("Page.navigate", url=f"http://127.0.0.1:{SITE_PORT}/")
    time.sleep(9)
    for number, (name, touches, wait) in enumerate(STEPS, 1):
        for x, y in touches:
            page.touch(x, y)
        time.sleep(wait)
        (out / f"web_{number}_{name}.png").write_bytes(base64.b64decode(page.call("Page.captureScreenshot")["data"]))
    rate = page.call("Runtime.evaluate", expression=FRAME_RATE, awaitPromise=True)["result"].get("value")
    print(f"{rate} frames per second, {len(page.console)} console lines")
    print("\n".join(page.console))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out", type=Path)
    parser.add_argument("--game", type=Path, default=Path(__file__).resolve().parent.parent / "game")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    quiet = {"stdout": subprocess.DEVNULL, "stderr": subprocess.DEVNULL}
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) if sys.version_info >= (3, 10) else tempfile.TemporaryDirectory() as profile:
        started = [subprocess.Popen([sys.executable, "-I", str(options.game / "tools/web_serve.py"), "127.0.0.1", str(SITE_PORT),
                                     str(options.game / "build/web")], **quiet),
                   subprocess.Popen([CHROME, "--headless=new", f"--remote-debugging-port={DEBUG_PORT}", f"--user-data-dir={profile}",
                                     "--no-first-run", "--use-angle=metal", "about:blank"], **quiet)]
        try:
            play(options.out)
        finally:
            for process in started:
                process.terminate()
                process.wait()
            time.sleep(1)


if __name__ == "__main__":
    main()
