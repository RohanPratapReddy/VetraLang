import struct, sys
def num(v):
    if -107 <= v <= 107: return bytes([v+139])
    if 108 <= v <= 1131: v-=108; return bytes([247+(v>>8), v&255])
    if -1131 <= v <= -108: v=-v-108; return bytes([251+(v>>8), v&255])
    return b'\x1c'+struct.pack('>h',v)
def cs(*items):
    out=b''
    for it in items:
        out+= num(it) if isinstance(it,int) else it
    return out
OP=dict(hstem=1,vstem=3,vmoveto=4,rlineto=5,hlineto=6,vlineto=7,rrcurveto=8,callsubr=10,ret=11,endchar=14,hstemhm=18,hintmask=19,rmoveto=21,hmoveto=22,vstemhm=23,rcurveline=24,rlinecurve=25,vvcurveto=26,hhcurveto=27,callgsubr=29,vhcurveto=30,hvcurveto=31)
def o(n): return bytes([OP[n]])
def esc(b): return bytes([12,b])
def index(items):
    if not items: return struct.pack('>H',0)
    offs=[1]
    for it in items: offs.append(offs[-1]+len(it))
    osz=1 if offs[-1]<256 else 2
    out=struct.pack('>HB',len(items),osz)
    for x in offs: out+= bytes([x]) if osz==1 else struct.pack('>H',x)
    return out+b''.join(items)
def dictnum(v): return b'\x1d'+struct.pack('>i',v)
# local subr 0: draws a small notch with relative lines (callsubr bias 107: index 0 is operand -107)
lsubr=[cs(10,0,'rl' and o('rlineto'),o('ret')) if False else cs(20,0,o('rlineto'),o('ret'))]
gsubr=[cs(0,30,o('rlineto'),o('ret'))]
glyphs={}
glyphs[0]=cs(o('endchar'))                                   # .notdef
# 'A' gid1: a plain square with width 700 given and hints with hintmask
glyphs[1]=cs(700-500, 0,100,o('hstemhm'), 100,100,o('vstemhm') if False else b'', )  # placeholder replaced below
glyphs[1]=cs(200, 0,100,o('hstemhm'), 100,100,o('hintmask'),b'\xc0', 100,100,o('rmoveto'), 500,o('hlineto'), 500,o('vlineto'), -500,o('hlineto'), o('endchar'))
# 'B' gid2: circle by four rrcurvetos (center 500,400 r 300), width 1000 = default so no width operand
glyphs[2]=cs(800,400,o('rmoveto'), 0,166,-134,134,-166,0,o('rrcurveto'), -166,0,-134,-134,0,-166,o('rrcurveto'), 0,-166,134,-134,166,0,o('rrcurveto'), 166,0,134,134,0,166,o('rrcurveto'), o('endchar'))
# 'C' gid3: shapes with hhcurveto/vvcurveto/hvcurveto/vhcurveto and a local and a global subroutine call (notch lines are drawn inside the contour)
glyphs[3]=cs(100,100,o('rmoveto'), 400,o('hlineto'), 100,50,100,100,o('hhcurveto'), 100,100,50,100,o('vvcurveto'), -100,o('callsubr') if False else b'', -300,o('hlineto'), 50,100,100,100,o('hvcurveto'), 0-107,o('callsubr'), 0-107,o('callgsubr'), o('endchar'))
# 'D' gid4: flex (12 35), and a rlinecurve/rcurveline mix
glyphs[4]=cs(100,0,o('rmoveto'), 300,0,o('rlineto') if False else b'', 100,100, 100,50, 100,-50, 100,-50, 100,50, 100,100, 50,esc(35), 0,500,o('rlineto'), -600,0,o('rlineto'), o('endchar'))
names=[b'']
cmap_chars=[ord('A'),ord('B'),ord('C'),ord('D')]
upem=1000
charstrings=index([glyphs[i] for i in range(5)])
gs=index(gsubr)
ls=index(lsubr)
# private dict: defaultWidthX 0 (20), nominalWidthX 500 (21), Subrs offset 19 relative to private
def private(subrs_off):
    return dictnum(0)+bytes([20])+dictnum(500)+bytes([21])+dictnum(subrs_off)+bytes([19])
priv_len=len(private(0))
header=bytes([1,0,4,1])
namei=index([b'TestCFF'])
stringi=index([])
# top dict: CharStrings(17) and Private(18: size offset); offsets absolute from CFF start; fixed width ints so size is known
def top(cs_off,priv_off):
    return dictnum(cs_off)+bytes([17])+dictnum(priv_len)+dictnum(priv_off)+bytes([18])
top_len=len(index([top(0,0)]))
base=len(header)+len(namei)+top_len+len(stringi)+len(gs)
priv_off=base
cs_off=priv_off+priv_len+len(ls)
if len(sys.argv)>2 and sys.argv[2]=='cid':
    # layout: header, name, top, string, gsubr, fdselect(format 3: glyphs 0-2 -> fd0, 3-4 -> fd1), fdarray, private0(+ls), private1(+ls), charstrings
    def topc(cs_off,fda,fds): return dictnum(391)+dictnum(392)+dictnum(0)+bytes([12,30])+dictnum(cs_off)+bytes([17])+dictnum(fda)+bytes([12,36])+dictnum(fds)+bytes([12,37])
    tl=len(index([topc(0,0,0)]))
    fdsel=struct.pack('>BH',3,2)+struct.pack('>HB',0,0)+struct.pack('>HB',3,1)+struct.pack('>H',5)
    def fdict(psize,poff): return dictnum(psize)+dictnum(poff)+bytes([18])
    fdlen=len(index([fdict(0,0),fdict(0,0)]))
    pos=len(header)+len(namei)+tl+len(stringi)+len(gs)
    fds_off=pos; fda_off=fds_off+len(fdsel)
    p0=fda_off+fdlen
    p1=p0+priv_len+len(ls)
    cso=p1+priv_len+len(ls)
    cff=header+namei+index([topc(cso,fda_off,fds_off)])+stringi+gs+fdsel+index([fdict(priv_len,p0),fdict(priv_len,p1)])+private(priv_len)+ls+private(priv_len)+ls+charstrings
else:
    cff=header+namei+index([top(cs_off,priv_off)])+stringi+gs+private(priv_len)+ls+charstrings
# sfnt tables
def tbl_head():
    return struct.pack('>IIIIHHqqhhhhHHhhh',0x00010000,0x00010000,0,0x5F0F3CF5,0,upem,0,0,0,-200,1000,900,0,8,2,0,0)
def tbl_hhea(n): return struct.pack('>IhhhHhhhhhhhhhhhH',0x00010000,800,-200,0,1000,0,0,1000,1,0,0,0,0,0,0,0,n)
def tbl_maxp(n): return struct.pack('>IH',0x00005000,n)
def tbl_hmtx(): return b''.join(struct.pack('>Hh',w,0) for w in [500,700,1000,1000,1000])
def tbl_cmap():
    segs=[(c,c,(1+i-c)&0xFFFF) for i,c in enumerate(cmap_chars)]+[(0xFFFF,0xFFFF,1)]
    n=len(segs)
    sub=struct.pack('>HHHHHHH',4,16+8*n,0,2*n,0,0,0)
    sub=struct.pack('>HHHHHHH',4,0,0,2*n,2*(1<<(n.bit_length()-1)),n.bit_length()-1,2*n-2*(1<<(n.bit_length()-1)))
    body=b''.join(struct.pack('>H',s[1]) for s in segs)+b'\0\0'+b''.join(struct.pack('>H',s[0]) for s in segs)+b''.join(struct.pack('>H',s[2]) for s in segs)+b''.join(b'\0\0' for s in segs)
    sub=sub[:2]+struct.pack('>H',len(sub)+len(body))+sub[4:]
    return struct.pack('>HH',0,1)+struct.pack('>HHI',3,1,12)+sub+body
def tbl_os2():
    return struct.pack('>HhHHHhhhhhhhhhhh',3,500,400,5,0,0,0,0,0,0,0,0,0,0,0,0)+bytes(10)+bytes(4*4)+b'    '+struct.pack('>HHHhhhHH',0,65,68,800,-200,0,1000,200)+bytes(8)+struct.pack('>hhHHH',500,700,0,0,0)
tables={b'CFF ':cff,b'cmap':tbl_cmap(),b'head':tbl_head(),b'hhea':tbl_hhea(5),b'hmtx':tbl_hmtx(),b'maxp':tbl_maxp(5)}
tags=sorted(tables)
n=len(tags)
out=struct.pack('>4sHHHH',b'OTTO',n,128,3,n*16-128 if n*16>128 else 0)
off=12+16*n
body=b''
dirent=b''
for t in tags:
    d=tables[t]
    pad=(-len(d))%4
    dirent+=struct.pack('>4sIII',t,0,off+len(body),len(d))
    body+=d+bytes(pad)
open(sys.argv[1],'wb').write(out+dirent+body)
