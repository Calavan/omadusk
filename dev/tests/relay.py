"""Let Hyprland run inside Sway: pass everything on, but ask for xdg_wm_base 5, not 6."""
import array, os, socket, sys
from threading import Thread

OLD, NEW = (b"\x0c\0\0\0xdg_wm_base\0" + bytes([v, 0, 0, 0]) for v in (6, 5))


def pump(a, b, change):
    try:
        while True:
            data, extra, _, _ = a.recvmsg(65536, socket.CMSG_SPACE(4 * 64))
            if not data:
                break
            fds = array.array("i")
            for level, kind, body in extra:
                if level == socket.SOL_SOCKET and kind == socket.SCM_RIGHTS:
                    fds.frombytes(body[: len(body) - len(body) % 4])
            if change:
                data = data.replace(OLD, NEW)
            sent = b.sendmsg([data], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, fds)] if fds else [])
            b.sendall(data[sent:])
            for fd in fds:
                os.close(fd)
    except OSError:
        pass
    for s in (a, b):
        try:
            s.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass


listen, upstream = sys.argv[1:3]
server = socket.socket(socket.AF_UNIX)
server.bind(listen)
server.listen()
while True:
    client, _ = server.accept()
    up = socket.socket(socket.AF_UNIX)
    up.connect(upstream)
    Thread(target=pump, args=(client, up, True), daemon=True).start()
    Thread(target=pump, args=(up, client, False), daemon=True).start()
