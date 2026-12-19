# a DNS over TCP server for sd_dns_test: three ports stand for the internal, public and egress resolvers and answer the same names with different addresses.
# usage: python3 -I mock_dns.py   (listens on 127.0.0.1 15353 15354 15355 until killed)
import socketserver, struct, threading
def name(n): return b''.join(bytes([len(l)])+l.encode() for l in n.split('.'))+b'\0'
def rr(t, ttl, rdata): return b'\xc0\x0c'+struct.pack('>HHIH',t,1,ttl,len(rdata))+rdata
def parse_q(m):
    i=12; labels=[]
    while m[i]:
        labels.append(m[i+1:i+1+m[i]].decode()); i+=1+m[i]
    return '.'.join(labels), struct.unpack('>H',m[i+1:i+3])[0], i+5
def make_handler(tag):
    class H(socketserver.BaseRequestHandler):
        def handle(self):
            raw=b''
            while len(raw)<2: raw+=self.request.recv(2-len(raw))
            n=struct.unpack('>H',raw[:2])[0]; m=b''
            while len(m)<n: m+=self.request.recv(n-len(m))
            qn,qt,end=parse_q(m)
            ans=[]; rcode=0
            if qn=='alias.example.com' and qt==1: ans=[rr(5,30,name('svc.swarm.internal'))]
            elif qn=='svc.swarm.internal' and qt==1: ans=[rr(1,60,bytes([10,0,0,tag]))]
            elif qn.endswith('.swarm.internal') and qt==1: ans=[rr(1,60,bytes([10,0,0,tag]))]
            elif qn.endswith('example.org') and qt==1: ans=[rr(1,60,bytes([10,0,0,tag]))]
            elif qn=='text.example.org' and qt==16: ans=[rr(16,5,b'\x05hello')]
            else: rcode=3
            resp=m[:2]+struct.pack('>HHHHH',0x8180|rcode,1,len(ans),0,0)+m[12:end]+b''.join(ans)
            self.request.sendall(struct.pack('>H',len(resp))+resp)
    return H
class S(socketserver.ThreadingTCPServer): allow_reuse_address=True; daemon_threads=True
for port,tag in ((15353,1),(15354,2),(15355,3)):
    s=S(('127.0.0.1',port),make_handler(tag)); threading.Thread(target=s.serve_forever,daemon=True).start()
threading.Event().wait()
