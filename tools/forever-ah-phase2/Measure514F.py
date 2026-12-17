# SPDX-License-Identifier: MIT
"""Group VerifyPerformance514F.lua traces. Raw output and groupings stay local."""
import sys
import math
import csv
from pathlib import Path
from statistics import median, mean

dest = Path(sys.argv[1])
labels = ("complete", "abort", "limited", "exp", "active_ms", "wall_ms", "after_job_ms",
          "journal_ms", "api_ms", "projection_ms", "policy_ms", "items", "timer", "log_bytes",
          "gc_start_kib", "heap_kib", "gc_end_kib")

def summarize(key, rows):
    blocks = sorted(x for r in rows for x in r[-1])
    fields = [sum(v)/len(rows) if i>=13 else sum(v) for i,v in enumerate(zip(*(r[:-1] for r in rows)))]
    return [*key,len(rows),*map(lambda n:round(n,2),fields),len(blocks),median(blocks),
            blocks[math.ceil(.95*len(blocks))-1],blocks[math.ceil(.99*len(blocks))-1],max(blocks)]

data={}
with (dest/'PERFORMANCE.tsv').open('w',newline='') as fp:
    writer=csv.writer(fp,delimiter='\t',lineterminator='\n')
    writer.writerow(['version','skill','gap','mode','runs',*labels,'blocks','p50','p95','p99','max'])
    for version,source in zip(('E1','F'),sys.argv[2:],strict=True):
        groups={}
        slow=[]
        for line in Path(source).read_text(encoding="utf-8-sig").splitlines():
            if not line.startswith("F\t"):
                continue
            _,skill,gap,mode,rep,status,*tail=line.split("\t")
            series=list(map(int,tail[-2].split(',')))
            rec=[int(status=="complete"),int(status not in ("complete","rank","gap","limited")), *map(int,tail[:-2]),series]
            assert len(rec)==len(labels)+1 and rec[3]<=1600
            key=skill,gap,mode
            groups.setdefault(key,[]).append(rec)
            if max(series)>=5:
                slow.append((max(series), *key,rep,tail[-1]))
        assert len(groups)==140 and all(len(r)==3 for r in groups.values())
        data[version]=groups
        all_rows=[]
        for k,r in groups.items():
            writer.writerow(summarize((version,*k),r))
            all_rows.extend(r)
        for k,idx in [('10',1),('25',1),('50',1),('100',1),('profit',2)]:
            writer.writerow(summarize((version,'all',k,'subset'),[r for key,g in groups.items() if key[idx]==k for r in g]))
        total=summarize((version,'all','all','all'),all_rows)
        writer.writerow(total)
        print(*total)
        with (dest/('SLOW-'+version+'.tsv')).open('w') as f:
            for rec in sorted(slow,reverse=True):
                print(*rec,file=f,sep='\t')
        print('>=5ms blocks in',len(slow),'runs, >=30ms',sum(s[0]>=30 for s in slow))
        for t in sorted(slow,reverse=True)[:3]:
            print(*t[:5],t[5][:81])
assert data['E1'].keys()==data['F'].keys()
deltas=[]
for k,rows in data['F'].items():
    deltas.append((median(r[4] for r in rows)-median(r[4] for r in data['E1'][k]),k))
print('group delta median',median(t[0] for t in deltas),'max 3',sorted(deltas)[-3:])
