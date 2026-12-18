# SPDX-License-Identifier: MIT
"""Same public synthetic trainer input for both zip generations. No live data."""
import csv, math, sys, subprocess, statistics as stats
from pathlib import Path
lua,old,new,output=sys.argv[1:]
out=Path(output)
out.mkdir()
def measures(xs):
    a=sorted(xs)
    return [len(a),stats.median(a),a[math.ceil(.95*len(a))-1],a[math.ceil(.99*len(a))-1],max(a)]
print("Model event metric n median p95 p99 max (ms)")
base=None
for title,folder,build in [("H",old,"71427"),("H1",new,"71427"),("H1",new,"71542")]:
    p=out/(title+"-"+build)
    with Path(str(p)+".log").open("wb") as log:
        for mode in ("seed","teacher"):
            subprocess.run([lua,"tools/forever-ah-phase2/Verify514H.lua",folder,str(p),"deDE",mode,"100","2","-",build],stdout=log,check=True)
    records=list(csv.DictReader(Path(str(p)+".tsv").open(),delimiter="\t"))[3:]
    assert len(records)==300 and all(int(row["timers"])==int(row["AH"])==0 for row in records)
    key=[tuple(r[k] for k in ("runs","event","route","alternate","unlocked","fee","expansion")) for r in records]
    if base is None:base=key
    assert key==base
    for event in ("TRAINER_SHOW","TRAINER_UPDATE","TRAINER_CLOSED"):
        group=[r for r in records if r["event"]==event]
        assert len(group)==100
        for metric in ("end_ms","solver_ms"):
            print(title,build,event,metric,*measures([float(r[metric]) for r in group]))
        if event=="TRAINER_UPDATE":
            assert not any(int(row["runs"]) for row in group)
            continue
        blocks=[[float(i) for i in row["durations"].split(",")] for row in group]
        print(title,build,event,"all_blocks",*measures(sum(blocks,[])))
        print(title,build,event,"longest_per_plan",*measures([max(x) for x in blocks]))
    print("post-GC KiB",measures([int(row["after_gc"]) for row in records]))
