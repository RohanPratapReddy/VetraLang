# a hub-ipc daemon for sd_hubipc_test: a Unix socket at the path given as argument; replies kind 2 with "<plane>:" + the payload reversed, kind 3 for the plane "bad".
import socket, struct, sys, os, threading
path = sys.argv[1]
try: os.unlink(path)
except OSError: pass
srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); srv.bind(path); srv.listen(4)
def serve(c):
    while True:
        h = c.recv(4)
        if len(h) < 4: return
        n = struct.unpack('>I', h)[0]; body = b''
        while len(body) < n: body += c.recv(n - len(body))
        pl = body[2:2 + body[1]]; data = body[2 + body[1]:]
        out = (b'\x03' + b'refused') if pl == b'bad' else (b'\x02' + pl + b':' + data[::-1])
        c.sendall(struct.pack('>I', len(out)) + out)
while True:
    c, _ = srv.accept(); threading.Thread(target=serve, args=(c,), daemon=True).start()
