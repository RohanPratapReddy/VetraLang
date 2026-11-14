#!/usr/bin/env python3
"""Merge derivatives.csv + derivatives-domains.csv + derivatives-regex.csv + derivatives-regex-sets.csv
into one table, derivatives-unified.csv (one row per catalog entry, keyed by pid_hex).
Run from the grad folder: python3 tools/derivatives_unify.py"""
import csv, collections, sys
G = sys.argv[1] if len(sys.argv) > 1 else '.'
rd = lambda n: list(csv.DictReader(open(f'{G}/{n}', encoding='utf-8', newline='')))
cat = rd('derivatives.csv'); dom = {r['domain']: r for r in rd('derivatives-domains.csv')}
rx = {r['pid_hex']: r for r in rd('derivatives-regex.csv')}
sets = collections.defaultdict(lambda: collections.defaultdict(list))   # pid -> kind -> ["set_id#index"]
for r in rd('derivatives-regex-sets.csv'):
    for p in r['pids'].split():
        sets[p][r['kind']].append(f"{r['set_id']}#{r['index']}")
dcols = ['name', 'first_block', 'blocks', 'capacity', 'assigned', 'free']
rcols = ['pattern_kind', 'confidence', 'head', 'arity', 'flat_regex', 'flat_chain', 'text_regex', 'name_regex', 'sample', 'selftests']
skinds = ['flat', 'chain', 'text', 'name', 'name-weak']
out = ['pid_hex', 'pid', 'word32_hex', 'bank', 'block', 'in_overflow', 'domain', 'ordinal', 'part_no', 'part', 'chapter_no', 'chapter',
       'group_no', 'group', 'kind', 'expression', 'derivative', 'key32', 'source_line'] + \
      ['domain_' + c for c in dcols] + rcols + ['set_' + k.replace('-', '_') for k in skinds]
miss = 0
with open(f'{G}/derivatives-unified.csv', 'w', encoding='utf-8', newline='') as f:
    w = csv.writer(f, lineterminator='\n'); w.writerow(out)
    for c in cat:
        pid = int(c['pid']); word = int(c['word32_hex'], 16); d = dom[c['domain']]; x = rx.get(c['pid_hex'])
        if x is None: miss += 1; x = {k: '' for k in rcols}
        row = [c['pid_hex'], c['pid'], c['word32_hex'], word >> 16, pid >> 8, int(0xF000 <= pid <= 0xF7FF), c['domain'], c['ordinal'],
               c['part_no'], c['part'], c['chapter_no'], c['chapter'], c['group_no'], c['group'], c['kind'], c['expression'],
               c['derivative'], c['key32'], c['source_line']]
        row += [d[k] for k in dcols] + [x[k] for k in rcols]
        row += [' '.join(sets[c['pid_hex']].get(k, [])) for k in skinds]
        w.writerow(row)
print('rows', len(cat), 'missing regex rows', miss, 'columns', len(out))
