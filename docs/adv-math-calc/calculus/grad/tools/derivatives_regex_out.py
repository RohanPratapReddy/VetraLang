import csv,re,random,collections,os,sys,json
import rxgen
from rxgen import finalize,vetra_dialect_check
G=rxgen.G
out,stats,fails,viol,badrows=finalize()
assert not fails and not badrows
rec=[]  # (row,info)
for r,i in out: rec.append((r,i))
N=len(rec)

import re as _re
_exp={}
for _r in csv.DictReader(open(G+'derivatives.csv',encoding='utf-8')): _exp[_r['pid_hex']]=_r['expression']
def _lit(t):
    toks=t.split(); o=[]
    for tk in toks:
        o.append(''.join('\\'+c if c in '[]().*+?{}|^$\\/-' else c for c in tk))
    return '\\s*'.join(o)
for _r,_i in rec:
    if _i['conf']=='none':
        t=_exp[_r['pid_hex']].strip(); rx=_lit(t)
        assert not vetra_dialect_check(rx),(t,rx)
        assert _re.search(rx,t),(t,rx)
        _i['name']=rx; _i['sample']=t; _i['conf']='medium'; _i['pattern_kind']='literal'; _i['tests']=['literal:ok']
# ---------------------------------------------------------------- per-entry csv
with open(G+'derivatives-regex.csv','w',encoding='utf-8',newline='') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow(['pid_hex','ordinal','domain','kind','pattern_kind','confidence','head','arity','flat_regex','flat_chain','text_regex','name_regex','sample','selftests'])
    for r,i in rec:
        w.writerow([r['pid_hex'],r['ordinal'],r['domain'],r['kind'],i['pattern_kind'],i['conf'],i['head'],i['arity'],i['flat'],i['chain'],
                    i['text'] if i['pattern_kind'].startswith('formula') else '', i['name'],i['sample'],' '.join(i['tests'])])
# ---------------------------------------------------------------- pattern sets
sets=collections.defaultdict(lambda: collections.defaultdict(list))   # kind -> regex -> [(pid,to)]
for r,i in rec:
    pid=r['pid_hex']
    if i['flat']: sets['flat'][i['flat']].append(pid)
    if i['chain']:
        for part in i['chain'].split(' ; '):
            st,rx=part.split('=',1); sets['chain'][(st,rx)].append(pid)
    if i['pattern_kind'].startswith('formula') and i['text']: sets['text'][i['text']].append(pid)
    if i['name']:
        sets['name-weak' if i['conf']=='weak' else 'name'][i['name']].append(pid)
CAP=4000
rows_sets=[]; shard_info={}
for kind in ('flat','chain','text','name','name-weak'):
    items=sorted(sets[kind].items(),key=lambda kv:(kv[0] if isinstance(kv[0],str) else kv[0][1],kv[1][0]))
    for n,(rx,pids) in enumerate(items):
        shard=n//CAP+1; idx=n%CAP
        sid=f'{kind}-{shard:02d}'
        if kind=='chain': to,rx_=rx; 
        else: to='K'+pids[0][2:] if len(pids)==1 else 'K*'; rx_=rx
        rows_sets.append((sid,kind,idx,to,rx_,' '.join(pids)))
        shard_info[sid]=shard_info.get(sid,0)+1
with open(G+'derivatives-regex-sets.csv','w',encoding='utf-8',newline='') as f:
    w=csv.writer(f,lineterminator='\n'); w.writerow(['set_id','kind','index','to_class','regex','pids'])
    w.writerows(rows_sets)
# ---------------------------------------------------------------- stats
kinds=collections.Counter(i['pattern_kind'] for _,i in rec)
conf=collections.Counter(i['conf'] for _,i in rec)
by_dom=collections.defaultdict(collections.Counter)
for r,i in rec: by_dom[r['domain']][i['pattern_kind'].split('-')[0]]+=1
uniq={k:len(v) for k,v in sets.items()}
shared={k:sum(1 for v in sets[k].values() if len(v)>1) for k in ('flat','text','name')}
# ambiguity: final flat lines vs unique flat regexes of the same head/arity
pool=collections.defaultdict(list)
for rx in sets['flat']:
    m=re.match(r'^\^\(\?:#\\d\+ \)\?(.*?)/(\d+)',rx)
    pool[(m.group(1).replace('\\','') ,m.group(2))].append(re.compile(rx))
rnd=random.Random(5); samp=[(r,i) for r,i in rec if i.get('fline')]
rnd.shuffle(samp); dist=collections.Counter(); tested=0
for r,i in samp[:4000]:
    line=i['fline']; head=i['head']; ar=str(i['arity'])
    cand=pool.get((head,ar),[])
    c=sum(1 for p in cand if p.search(line))
    dist[min(c,6)]+=1; tested+=1
amb_mean=sum(k*v for k,v in dist.items())/max(1,tested)
with open('/tmp/rx_stats.json','w') as f: json.dump(dict(N=N,kinds=kinds,conf=conf,uniq=uniq,shared=shared,shard_info=shard_info,dist=dist,tested=tested,amb_mean=amb_mean,by_dom={k:dict(v) for k,v in by_dom.items()}),f)
print('entries',N); print(kinds); print(conf); print('unique regexes',uniq,'shared',shared)
print('shards',dict(shard_info)); print('ambiguity dist',sorted(dist.items()),'mean',round(amb_mean,2),'tested',tested)
