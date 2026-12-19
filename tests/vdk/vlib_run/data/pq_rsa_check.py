# pq_rsa_check.py BINARY : makes a DSA vector (openssl parameters, signature computed here), runs the test binary, then checks its RSA key, PSS signature and OAEP ciphertext with Python arithmetic.
import base64, hashlib, random, subprocess, sys, tempfile, math

def der_ints(data):
    def read(at):
        tag = data[at]; n = data[at + 1]; at += 2
        if n & 0x80:
            k = n & 0x7F; n = int.from_bytes(data[at:at + k], "big"); at += k
        return tag, data[at:at + n], at + n
    _, body, _ = read(0)
    data_all, out, at = body, [], 0
    while at < len(data_all):
        tag = data_all[at]; n = data_all[at + 1]; at += 2
        if n & 0x80:
            k = n & 0x7F; n = int.from_bytes(data_all[at:at + k], "big"); at += k
        out.append(int.from_bytes(data_all[at:at + n], "big")); at += n
    return out

def mgf1(seed, n):
    out = b""
    for i in range((n + 31) // 32):
        out += hashlib.sha256(seed + i.to_bytes(4, "big")).digest()
    return out[:n]

xor = lambda a, b: bytes(x ^ y for x, y in zip(a, b))

with tempfile.TemporaryDirectory() as d:
    subprocess.run(["openssl", "genpkey", "-genparam", "-algorithm", "DSA", "-pkeyopt", "dsa_paramgen_bits:2048", "-pkeyopt", "dsa_paramgen_q_bits:256", "-outform", "DER", "-out", d + "/param.der"], check=True, capture_output=True)
    pem = open(d + "/param.der").read().split("-----")[2]  # genparam writes PEM whatever -outform says
    p, q, g = der_ints(base64.b64decode(pem))[:3]
    assert p.bit_length() == 2048 and q.bit_length() == 256, (p.bit_length(), q.bit_length())
    x = random.randrange(1, q); y = pow(g, x, p)
    digest = hashlib.sha256(b"dsa message").digest()
    k = random.randrange(1, q); r = pow(g, k, p) % q
    s = pow(k, -1, q) * (int.from_bytes(digest, "big") + x * r) % q
    open(d + "/dsa.bin", "wb").write(p.to_bytes(256, "big") + q.to_bytes(32, "big") + g.to_bytes(256, "big") + y.to_bytes(256, "big") + digest + r.to_bytes(32, "big") + s.to_bytes(32, "big"))
    run = subprocess.run([sys.argv[1]], cwd=d, timeout=300)
    assert run.returncode == 0, ("exit", run.returncode)
    raw = open(d + "/rsa.bin", "rb").read()

at = 0
def take(n):
    global at
    at += n
    return raw[at - n:at]
n, dd = int.from_bytes(take(256), "big"), int.from_bytes(take(256), "big")
p, q = int.from_bytes(take(128), "big"), int.from_bytes(take(128), "big")
sig, digest, ct = take(256), take(32), take(256)
def prime(v):
    for _ in range(40):
        a = random.randrange(2, v - 1)
        if pow(a, v - 1, v) != 1: return False
    return True
assert p != q and p * q == n and n.bit_length() == 2048 and prime(p) and prime(q)
assert 65537 * dd % math.lcm(p - 1, q - 1) == 1
em = pow(int.from_bytes(sig, "big"), 65537, n).to_bytes(256, "big")
assert em[-1] == 0xBC
masked, h = em[:223], em[223:255]
db = bytearray(xor(masked, mgf1(h, 223))); db[0] &= 0x7F
assert db[:190] == bytes(190) and db[190] == 1
assert hashlib.sha256(bytes(8) + digest + bytes(db[191:])).digest() == h
em = pow(int.from_bytes(ct, "big"), dd, n).to_bytes(256, "big")
seed = xor(em[1:33], mgf1(em[33:], 32)); db = xor(em[33:], mgf1(seed, 223))
assert em[0] == 0 and db[:32] == hashlib.sha256(b"lbl").digest() and db[32:].lstrip(b"\x00") == b"\x01attack at dawn"
print("pq_rsa: key, PSS, OAEP and DSA agree with Python arithmetic")
