#!/usr/bin/env python3
"""A mouse for the hidden desktop: reads "X Y WIDTH HEIGHT [click|down|up]" lines and does them.

Speaks just enough Wayland for zwlr_virtual_pointer_v1, on the display in
WAYLAND_DISPLAY, which the tests set to their own."""
import os, socket, struct, sys, time

path = os.environ["WAYLAND_DISPLAY"]
s = socket.socket(socket.AF_UNIX)
s.connect(path if path.startswith("/") else os.path.join(os.environ["XDG_RUNTIME_DIR"], path))


def send(target, op, body=b""):
    s.sendall(struct.pack("<II", target, (8 + len(body)) << 16 | op) + body)


def string(text):
    raw = text.encode() + b"\0"
    return struct.pack("<I", len(raw)) + raw.ljust((len(raw) + 3) // 4 * 4, b"\0")


send(1, 1, struct.pack("<I", 2))   # wl_display.get_registry
send(1, 0, struct.pack("<I", 3))   # wl_display.sync
data, manager = b"", None
while True:
    data += s.recv(65536)
    done = False
    while len(data) >= 8:
        target, word = struct.unpack_from("<II", data)
        size, op = word >> 16, word & 0xffff
        if len(data) < size:
            break
        body, data = data[8:size], data[size:]
        if (target, op) == (2, 0):
            name, length = struct.unpack_from("<II", body)
            if body[8:8 + length - 1] == b"zwlr_virtual_pointer_manager_v1":
                manager = name
        done = done or target == 3
    if done:
        break
assert manager is not None, "this desktop has no virtual pointers"
send(2, 0, struct.pack("<I", manager) + string("zwlr_virtual_pointer_manager_v1") + struct.pack("<II", 1, 4))
send(4, 0, struct.pack("<II", 0, 5))
now = lambda: int(time.monotonic() * 1000) & 0xffffffff
print("ready", flush=True)
for line in sys.stdin:
    x, y, width, height, *rest = line.split()
    send(5, 1, struct.pack("<IIIII", now(), int(x), int(y), int(width), int(height)))
    send(5, 4)
    if rest:
        for down in {"click": (1, 0), "down": (1,), "up": (0,)}[rest[0]]:
            time.sleep(0.06)
            send(5, 2, struct.pack("<III", now(), 0x110, down))
            send(5, 4)
    print("done", flush=True)
