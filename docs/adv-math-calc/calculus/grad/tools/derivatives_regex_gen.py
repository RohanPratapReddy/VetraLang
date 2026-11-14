"""regex patterns for every entry of derivatives.csv, following gradient-shadow-tree-engine.md (flat-line + text + name patterns)"""
import re,csv,sys,json,collections,random,hashlib
G='/root/projects/Vetra/docs/adv-math-calc/calculus/grad/'
rows=list(csv.DictReader(open(G+'derivatives.csv',encoding='utf-8',newline='')))
# ------------------------------------------------------------------ tokenizer / parser
TOK=re.compile(r"""\s*(?:
 (?P<num>\d+\.\d*(?:[eE][+-]?\d+)?|\d+(?:[eE][+-]?\d+)?|\.\d+)
|(?P<id>[A-Za-z_][A-Za-z0-9_]*(?:_\([^()]*\))?(?:(?:\.|::)[A-Za-z_][A-Za-z0-9_]*)*'*)
|(?P<op>\*\*|//|->|<=|>=|==|!=|[-+*/%^=<>,()\[\]])
)""",re.X)
class Fail(Exception): pass
def tokenize(s):
    pos=0; out=[]
    s=s.strip()
    while pos<len(s):
        m=TOK.match(s,pos)
        if not m or m.end()==pos: raise Fail('char')
        pos=m.end()
        k=m.lastgroup; out.append((k,m.group(k)))
    return out
class P:
    def __init__(s,t): s.t=t; s.i=0
    def peek(s): return s.t[s.i] if s.i<len(s.t) else (None,None)
    def eat(s,v=None):
        k,x=s.peek()
        if k is None or (v is not None and x!=v): raise Fail('expect')
        s.i+=1; return k,x
    def top(s):
        l=s.expr(0)
        k,x=s.peek()
        if x in ('=','==','->'):
            s.eat(); r=s.expr(0); l=('eq',l,r)
            k,x=s.peek()
        if k is not None: raise Fail('leftover')
        return l
    PREC={'+':1,'-':1,'*':2,'/':2,'//':2,'%':2}
    def expr(s,minp):
        l=s.unary()
        while True:
            k,x=s.peek()
            if k=='op' and x in s.PREC and s.PREC[x]>=minp+1 or (k=='op' and x in s.PREC and minp==0):
                p=s.PREC[x]
                if p<minp: break
                s.eat(); r=s.expr(p)
                l=('bin',x,l,r)
            else: break
        return l
    def unary(s):
        k,x=s.peek()
        if k=='op' and x in '+-': s.eat(); return ('neg',s.unary()) if x=='-' else s.unary()
        return s.power()
    def power(s):
        b=s.postfix()
        k,x=s.peek()
        if k=='op' and x in ('**','^'):
            s.eat(); e=s.unary(); return ('bin','**',b,e)
        return b
    def postfix(s):
        k,x=s.peek()
        if k=='num': s.eat(); return ('num',x)
        if k=='id':
            s.eat(); node=('id',x)
            k2,x2=s.peek()
            if k2=='op' and x2=='(':
                s.eat(); args=[]
                if s.peek()[1]!=')':
                    while True:
                        args.append(s.expr(0))
                        if s.peek()[1]==',': s.eat(); continue
                        break
                s.eat(')'); node=('call',x,args)
            return node
        if k=='op' and x=='(':
            s.eat(); e=s.expr(0)
            if s.peek()[1]==',':   # tuple
                items=[e]
                while s.peek()[1]==',': s.eat(); items.append(s.expr(0))
                s.eat(')'); return ('tuple',items)
            s.eat(')'); return ('paren',e)
        raise Fail('atom')
def parse(s):
    t=tokenize(s)
    if not t: raise Fail('empty')
    return P(t).top()
def strip_paren(n):
    while n[0]=='paren': n=n[1]
    return n
# ------------------------------------------------------------------ helpers
STOP=set('of the a an in on for to and with by at as is from wrt via rule formula theorem equation identity law method case form general using when where if then or not no its it per vs over under between into'.split())
CONSTS={'a','b','c','d','e','h','k','m','n','p','q','r','alpha','beta','gamma','delta','lambda','mu','nu','sigma','tau','omega','rho','pi','eps','epsilon','kappa','xi','zeta','theta','phi','psi','l','s'}
OPNAME={'+':'add','-':'sub','*':'mul','/':'div','//':'idiv','%':'mod','**':'pow','^':'pow'}
def ident_last(n): return re.split(r'(?:\.|::)',n)[-1]
def rx_escape(s): return re.escape(s).replace(r'\ ',' ')
ATOM=r"(?:[A-Za-z_][A-Za-z0-9_.]*'*(?:\([^()]*\))?|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|\([^()]*\))"
ARG=r"(?:[^(),]|\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\))+"
def numval(t):
    try: return float(t)
    except: return None
def child_class(n,prev=None):
    """flat-line class regex for a leaf child; returns None for non-leaf"""
    n=strip_paren(n)
    if n[0]=='num':
        v=numval(n[1])
        if v==0: return 'C0'
        if v==1: return 'C1'
        if v==2: return 'C2'
        if v==3: return 'C3'
        if v==0.5: return 'Chalf'
        return r'C[0-9a-z._]*'
    if n[0]=='id': return r'(?:X|P|U|M|T|D|C[0-9a-z._]*)'
    return None
# ------------------------------------------------------------------ flat chain (bottom-up transitions)
def flat_chain(tree,tag):
    """bottom-up transitions: returns (chain[(state,regex,line)], final_regex, final_line, head, arity)"""
    chain=[]; counter=[0]
    def node_line(n):
        if n[0]=='call': return 'call:'+ident_last(n[1]),n[2]
        if n[0]=='bin': return OPNAME[n[1]],[n[2],n[3]]
        if n[0]=='neg': return 'neg',[n[1]]
        if n[0]=='tuple': return 'tuple',n[1]
        return None
    def go(n,final):
        n=strip_paren(n); nl=node_line(n)
        if nl is None: return None
        head,kids=nl; parts=[]; texts=[]; prev=None
        for k in kids:
            kk=strip_paren(k); sig=json.dumps(kk)
            if prev is not None and sig==prev and kk[0] in ('id','call','bin','neg'):
                parts.append('='); texts.append('='); continue
            prev=sig
            c=child_class(kk)
            if c is not None:
                parts.append(c)
                if kk[0]=='num': texts.append({0:'C0',1:'C1',2:'C2',3:'C3',0.5:'Chalf'}.get(numval(kk[1]),'C'))
                else: texts.append('X')
            else:
                st=go(kk,False)
                if st is None: return None
                parts.append(st); texts.append(st)
        rx=r'^(?:#\d+ )?'+re.escape(head)+'/'+str(len(kids))+''.join(' '+p for p in parts)+'$'
        line=head+'/'+str(len(kids))+''.join(' '+t for t in texts)
        if final: return rx,line,head,len(kids)
        counter[0]+=1; state='F%s_%d'%(tag,counter[0])
        chain.append((state,rx,line))
        return state
    r=go(tree,True)
    if r is None: return None
    rx,line,head,ar=r
    return chain,rx,line,head,ar
# ------------------------------------------------------------------ text regex from tree
def text_rx(n,top=True):
    n=strip_paren(n); k=n[0]
    if k=='num':
        return r'\b'+re.escape(n[1])+r'\b'
    if k=='id':
        return ATOM
    if k=='call':
        name=n[1]
        nm=r'\b'+rx_escape(name)+r'\s*\(' if '.' not in name and '::' not in name else r'\b(?:[A-Za-z_][A-Za-z0-9_]*(?:\.|::))*'+rx_escape(ident_last(name))+r'\s*\('
        args=[]
        for a in n[2]:
            aa=strip_paren(a)
            if aa[0] in ('id',): args.append(r'\s*'+ARG+r'\s*')
            elif aa[0]=='num': args.append(r'\s*'+text_rx(aa,False)+r'\s*')
            else: args.append(r'\s*'+text_rx(aa,False)+r'\s*')
        return nm+','.join(args)+r'\)'
    if k=='bin':
        op=n[1]; ops=r'\*\*|\^' if op in('**','^') else re.escape(op)
        return r'\(?\s*'+text_rx(n[2],False)+r'\s*\)?\s*(?:'+ops+r')\s*\(?\s*'+text_rx(n[3],False)+r'\s*\)?'
    if k=='neg': return r'-\s*'+text_rx(n[1],False)
    if k=='tuple': return r'\(\s*'+r'\s*,\s*'.join(text_rx(x,False) for x in n[1])+r'\s*\)'
    return ATOM
# ------------------------------------------------------------------ name regex
def words_of(s):
    s=re.sub(r"[’']s\b",'',s)
    ws=re.findall(r"[A-Za-zÀ-ɏ][A-Za-z0-9À-ɏ]*",s)
    return ws
def name_rx(phrase,max_words=6):
    ws=[w for w in words_of(phrase)]
    sig=[w for w in ws if len(w)>=2 and w.lower() not in STOP]
    if not sig: sig=[w for w in ws if len(w)>=1][:3]
    sig=sig[:max_words]
    if not sig: return None,[]
    body=r'[\s_\-.:]*'.join(re.escape(w.lower())+(r's?' if len(w)>3 and not w.lower().endswith('s') else '') for w in sig)
    return r'(?i)\b'+body+r'\b',sig
def sample_name(sig,style):
    if style==0: return ' '.join(sig)
    if style==1: return '_'.join(w.lower() for w in sig)
    return '-'.join(w.upper() for w in sig)
# ------------------------------------------------------------------ instantiate samples
def render(n):
    n=strip_paren(n); k=n[0]
    if k in('num','id'): return n[1]
    if k=='call': return n[1]+'('+', '.join(render(a) for a in n[2])+')'
    if k=='bin': return render(n[2])+' '+n[1]+' '+render(n[3])
    if k=='neg': return '-'+render(n[1])
    if k=='tuple': return '('+', '.join(render(x) for x in n[1])+')'
    if k=='eq': return render(n[1])+' = '+render(n[2])
    return ''
def rename(n,m):
    n=strip_paren(n); k=n[0]
    if k=='id':
        base=n[1]
        return ('id',m.setdefault(base,'v%d'%(len(m)+1)))
    if k=='num': return n
    if k=='call': return ('call',n[1],[rename(a,m) for a in n[2]])
    if k=='bin': return ('bin',n[1],rename(n[2],m),rename(n[3],m))
    if k=='neg': return ('neg',rename(n[1],m))
    if k=='tuple': return ('tuple',[rename(x,m) for x in n[1]])
    return n
def flat_sample(tree):
    """node lines bottom-up with the same class assignment (leaf ids -> X)"""
    lines=[]; cnt=[0]
    def go(n):
        n=strip_paren(n)
        if n[0]=='call': head='call:'+ident_last(n[1]); kids=n[2]
        elif n[0]=='bin': head=OPNAME[n[1]]; kids=[n[2],n[3]]
        elif n[0]=='neg': head='neg'; kids=[n[1]]
        elif n[0]=='tuple': head='tuple'; kids=n[1]
        else: return None
        parts=[]; prev=None
        for kd in kids:
            kk=strip_paren(kd); sig=json.dumps(kk)
            if prev is not None and sig==prev and kk[0] in('id','call','bin','neg'): parts.append('='); continue
            prev=sig
            if kk[0]=='num':
                v=numval(kk[1]); parts.append({0:'C0',1:'C1',2:'C2',3:'C3',0.5:'Chalf'}.get(v,'C'))
            elif kk[0]=='id': parts.append('X')
            else:
                st=go(kk); parts.append(st)
        cnt[0]+=1; st='F%d'%cnt[0]
        lines.append((st,head+'/'+str(len(kids))+''.join(' '+p for p in parts)))
        return st
    go(tree); return lines

# ================================================================== main
HYG=re.compile(r'\(\?[=!<]|\\[1-9]|\(\?>|[*+?}]\+')
def hygiene(rx):
    if rx is None: return True
    if HYG.search(rx): return False
    if len(rx)>3000: return False
    try: re.compile(rx)
    except re.error: return False
    return True
def classify_entry(r):
    e=r['expression'].strip()
    info=dict(kind=r['kind'],pattern_kind='name',head='',arity='',flat='',chain='',text='',name='',sample='',conf='weak',tests=[])
    tree=None; phrase=e
    # registry-name form "Name: formula" or rule "Name: lhs"
    m=re.match(r"^([A-Za-z_][\w.:]*(?: \([^)]*\))?|[A-Za-z][^:]{1,70}?):\s+(.*)$",e)
    qual=None
    body=e
    if m and r['kind'] in ('Rule','Row'):
        nm,rest=m.group(1),m.group(2)
        if re.fullmatch(r'[A-Za-z_][\w.]*',nm) or r['kind']=='Rule' or len(nm.split())<=6:
            qual=nm; body=rest
    # try the formula parse on the body (and on the whole expression)
    for cand in ([body] if qual else [])+[e]:
        try:
            t=parse(cand)
            tt=strip_paren(t)
            if tt[0]=='eq':
                lhs=strip_paren(tt[1])
                if lhs[0] in ('call','bin','neg'): tree=lhs
                elif lhs[0]=='id': tree=None; info['eq_lhs']=lhs[1]; tree=strip_paren(tt[2]) if strip_paren(tt[2])[0] in('call','bin') else None
                else: tree=None
            elif tt[0] in ('call','bin','neg','tuple'): tree=tt
            elif tt[0]=='id': tree=None; info['sym']=tt[1]
            if tree is not None or 'sym' in info or 'eq_lhs' in info: break
        except Fail:
            continue
        except RecursionError:
            continue
    embedded=False
    if tree is None and 'sym' not in info and 'eq_lhs' not in info:
        best=None
        for m_ in re.finditer(r"([A-Za-z_][\w.]*)\(",e):
            nm_=m_.group(1)
            if len(ident_last(nm_))<2 or nm_.lower() in STOP: continue
            depth=0; end=None
            for j in range(m_.end()-1,len(e)):
                if e[j]=='(': depth+=1
                elif e[j]==')':
                    depth-=1
                    if depth==0: end=j+1; break
            if end is None: continue
            try:
                t_=strip_paren(parse(e[m_.start():end]))
            except (Fail,RecursionError): continue
            if t_[0]=='call' and (best is None or end-m_.start()>best[1]-best[0]): best=(m_.start(),end,t_)
        if best: tree=best[2]; embedded=True
    name_src=qual if qual else e
    nrx,sig=name_rx(name_src)
    info['name']=nrx or ''
    pid=r['pid_hex'][2:]
    if tree is not None:
        ch=flat_chain(tree,pid)
        if ch:
            chain,frx,fline,head,ar=ch
            info['head']=head; info['arity']=ar; info['flat']=frx; info['fline']=fline; info['chain_lines']=[(st,ln) for st,rx,ln in chain]
            info['chain']=' ; '.join('%s=%s'%(st,rx) for st,rx,_ in chain)
            info['pattern_kind']='formula-call' if head.startswith('call:') else ('formula-operator' if head!='tuple' else 'formula-tuple')
            if chain: info['pattern_kind']='formula-composite'
            if embedded: info['pattern_kind']='formula-embedded'
            try: trx=text_rx(tree)
            except RecursionError: trx=''
            if len(trx)>2500: trx=''
            info['text']=trx
            info['sample']=render(tree)
            # tests
            ok=True
            lines=[(st,rx,ln) for st,rx,ln in chain]
            for st,rx,ln in lines:
                if not re.search(rx,ln): ok=False
            if not re.search(frx,fline): ok=False
            for st,rx,ln in lines:
                v=ln.replace(' X',' P')
                if not re.search(rx,v): ok=False
            if not re.search(frx,fline.replace(' X',' U')): ok=False
            info['tests'].append('flat:'+('ok' if ok else 'FAIL'))
            if trx:
                ok2=bool(re.search(trx,info['sample']))
                m2={}
                var=render(rename(tree,m2))
                ok3=bool(re.search(trx,var))
                info['tests'].append('text:'+('ok' if ok2 else 'FAIL'))
                info['tests'].append('variant:'+('ok' if ok3 else 'FAIL'))
            heads=head.split(':')[-1]
            info['conf']='strong' if ((head.startswith('call:') and len(heads)>=3) or chain) and not embedded else 'medium'
        else:
            tree=None
    if tree is None:
        # name-only (descriptive, symbol, or unparsable)
        info['pattern_kind']='name'
        if qual and re.fullmatch(r'[A-Za-z_][\w.:]*',qual): info['pattern_kind']='registry-name'
        if 'sym' in info: info['pattern_kind']='symbol'
        if nrx:
            joined=' '.join(sig)
            smp=[sample_name(sig,i) for i in (0,1,2)]
            okn=all(re.search(nrx,x) for x in smp)
            info['sample']=smp[0]
            info['tests'].append('name:'+('ok' if okn else 'FAIL'))
            nchars=len(''.join(sig))
            info['conf']='strong' if (len(sig)>=3 or nchars>=14) else ('medium' if len(sig)>=2 or nchars>=7 else 'weak')
        else:
            info['conf']='none'; info['tests'].append('name:none')
        info['text']=nrx or ''
    else:
        if nrx and (qual is not None):
            pass
    return info
def main():
    out=[]; stats=collections.Counter(); fails=[]
    for r in rows:
        info=classify_entry(r)
        for k in ('flat','text','name'):
            if not hygiene(info[k] or None): info['tests'].append(k+':HYGIENE'); fails.append((r['pid_hex'],k))
        out.append((r,info)); stats[info['pattern_kind']]+=1
        for t in info['tests']:
            if t.endswith('FAIL') or t.endswith('HYGIENE'): fails.append((r['pid_hex'],t))
    return out,stats,fails


# ---------------------------------------------------------------- Vetra dialect validator (regex-rules.md)
ALLOWED_ESC=set('aftnr0xUdDwWsShHvVNRXpPAzZbBGQE')
def vetra_dialect_check(rx):
    """returns list of violations of the Vetra default (linear, FSA-only) dialect"""
    v=[]
    if rx is None or rx=='': return v
    if len(rx.encode('utf-8'))>1048576: v.append('RGX-LIM-01 length')
    # escapes (RGX-ESC-09/10/11): backslash + ASCII letter/digit must be in the table; backslash + ASCII punctuation/space is a literal
    i=0; depth=0; maxdepth=0; incls=False
    while i<len(rx):
        c=rx[i]
        if c=='\\':
            if i+1>=len(rx): v.append('RGX-ESC dangling backslash'); break
            d=rx[i+1]
            if d.isalnum() and d.isascii():
                if d not in ALLOWED_ESC: v.append('RGX-ESC-09 bad escape \\'+d)
                if d in '123456789': v.append('RGX-ESC-13 back-reference (RM)')
                if incls and d in 'bBAzZGQE': v.append('RGX-ESC-09 assertion in class')
            elif not d.isascii(): v.append('RGX-ESC-10 backslash before non-ASCII')
            i+=2; continue
        if incls:
            if c=='[' : v.append('RGX-CLS nested class / set operation')
            if rx[i:i+2] in ('&&','--','~~'): v.append('RGX-CLS set operator '+rx[i:i+2])
            if c==']': incls=False
            i+=1; continue
        if c=='[':
            incls=True; i+=1
            if i<len(rx) and rx[i]=='^': i+=1
            if i<len(rx) and rx[i]==']': i+=1   # leading ] literal
            continue
        if c=='(':
            depth+=1; maxdepth=max(maxdepth,depth)
            if rx[i:i+3] in ('(?=','(?!'): v.append('RGX-SUP look-ahead (RM)')
            if rx[i:i+4] in ('(?<=','(?<!'): v.append('RGX-SUP look-behind (RM)')
            if rx[i:i+3]=='(?>': v.append('RGX-SUP atomic group (RM)')
            if rx[i:i+3]=='(?(' or rx[i:i+3]=='(?R' or rx[i:i+2]=='(*' or rx[i:i+3]=='(?|': v.append('RGX-SUP NS construct')
            if rx[i:i+4]=='(?P=' : v.append('RGX-SUP back-reference (RM)')
        elif c==')': depth-=1
        elif c in '*+?}' and i+1<len(rx) and rx[i+1]=='+' : v.append('RGX-SUP possessive quantifier (RM)')
        i+=1
    if maxdepth>250: v.append('RGX-LIM-02 nest_limit')
    if incls: v.append('RGX-SYNTAX unterminated class')
    if depth!=0: v.append('RGX-SYNTAX unbalanced parentheses')
    # counted repetition bounds (RGX-LIM-04) are not used; flag any as info
    for m in re.finditer(r'\{(\d+)(?:,(\d*))?\}',rx):
        if int(m.group(1))>1000: v.append('RGX-CNT large counted repetition')
    # inline flag groups other than (?i) are not generated
    for m in re.finditer(r'\(\?([a-zA-Z-]+)[:)]',rx):
        if m.group(1) not in ('i',): v.append('flag group (?'+m.group(1)+')')
    return v
def finalize():
    out,stats,fails=main()
    # dialect check
    viol=collections.Counter(); badrows=[]
    for r,i in out:
        for k in ('flat','text','name'):
            vv=vetra_dialect_check(i[k] or None)
            if vv:
                badrows.append((r['pid_hex'],k,vv[:2]));
                for x in vv: viol[x]+=1
    return out,stats,fails,viol,badrows
if __name__=='__main__':
    out,stats,fails,viol,badrows=finalize()
    print(stats); print('selftest fails',len(fails)); print('dialect violations',dict(viol),len(badrows)); print(badrows[:5])
