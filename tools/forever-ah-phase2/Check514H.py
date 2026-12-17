# SPDX-License-Identifier: MIT
"""Summarize synthetic 5.14H evidence. Optional G reports are text, never Lua."""
from pathlib import Path
import math, csv, sys, statistics as stats, runpy, itertools, hashlib, re
from fractions import Fraction as F

root = Path(sys.argv[1])
def lines(name):
    return (root/name).read_text(encoding="utf-8-sig").splitlines()

def percent(a):
    if not a:
        return "-"
    a=sorted(a)
    return "/".join(str(round(a[math.ceil(q*len(a))-1],3)) for q in (.50,.95,.99,1))

for name in ("Measure","Focus"):
    def large(version):
        data=lines(name+"-"+version+".tsv")
        rows=[s.split("\t") for s in data if s.startswith("F\t")]
        assert len(rows)==(420 if name=="Measure" else 120)
        assert all(t[5]=="complete" and int(t[7])<=1600 for t in rows)
        assert data[-1].endswith("\t0\t0\t0")
        def col(n):
            return [int(t[n]) for t in rows]
        ds=[int(v) for t in rows for v in t[21].split(",")]
        print(name,version,"plans",len(rows),"limited",sum(col(6)),"exp",sum(col(7)),
              "active_ms",sum(col(8)),"avg",round(stats.mean(col(8)),3),"per_plan",percent(col(8)),
              "end_ms",sum(col(9)),"blocks",len(ds),percent(ds),"above8",sum(d>8 for d in ds),"at16",sum(d>=16 for d in ds),
              "item_reads",sum(col(15)),"after_GC_median_peak_KiB",stats.median(col(20)),max(col(20)),
              "busy_peak",max(col(19)),"timers=0 AH=0")
        for t in rows:
            if max(map(int,t[21].split(",")))>8:
                print("slow",t[1:5],t[22])
        return [t[:8] for t in rows]
    assert large("G")==large("H")

def teacher(version,cold):
    data=lines("Yelmak-"+version+("-teacher" if cold else "")+".tsv")
    rows=list(csv.DictReader(data,delimiter="\t"))
    rows=[t for t in rows if cold or int(t["iteration"])>0]
    assert len(rows)==(3 if cold else 300)
    for event,exp,alt in (("TRAINER_SHOW","1527","2329x2,7183x5"),("TRAINER_UPDATE","0","2329x2,7183x5"),("TRAINER_CLOSED","63","2331x1,7183x6")):
        subset=[t for t in rows if t["event"]==event]
        assert len(subset)*3==len(rows)
        assert all(t["expansion"]==exp and t["route"]=="7183x7" and t["alternate"]==alt and t["AH"]==t["timers"]=="0" for t in subset)
        ds=[int(v) for t in subset for v in t["durations"].split(",") if v]
        def col(n):
            return [float(t[n]) for t in subset]
        cols="end_ms solver_ms capture_ms projection_ms text_ms log_ms post_ms delay_ms reads cache_hits merged".split()
        print("cold" if cold else "warm",version,event,
              " ".join(n+"="+str(round(stats.mean(col(n)),3)) for n in cols),
              "runs",int(sum(col("runs"))),"blocks",len(ds),percent(ds),"solver",percent(col("solver_ms")),
              "total_active",round(sum(col("solver_ms")),3),"GC_median",stats.median(col("after_gc")),"busy_peak",max(col("busy")))
    return [[t[n] for n in "iteration event runs expansion merged route alternate unlocked fee limit".split()] for t in rows]
for cold in (False,True):
    assert teacher("G",cold)==teacher("H",cold)

for p in (F(1,2),F(3,4)):
    def win(n):
        return sum(math.comb(n,i)*p**i*(1-p)**(n-i) for i in range(7,n+1))
    for target,expect in zip((80,90,95),((17,19,21) if p==F(1,2) else (11,12,13))):
        n=next(n for n in range(7,50) if win(n)>=F(target,100))
        assert n==expect and win(n-1)<F(target,100)<=win(n)
        print("p",p,"mean",7/p,"target",target,"attempts",n,"prev",float(win(n-1)),"now",float(win(n)))

for series in ("reference","validation","fresh"):
    assert (root/series/"E.txt").read_bytes()==(root/series/"G.txt").read_bytes()
    print(series, "identical G H",len(lines(series+"/E.txt")))
    if series=="fresh":
        continue
    ids=([3103,3148,3191,3199,3193] if series=="reference" else [3077,3092,3132,3144])
    args=sys.argv
    try:
        sys.argv=["Economic514E.py",str(root/series)]
        oracle=runpy.run_path(str(Path(__file__).with_name("Economic514E.py")))
    finally:
        sys.argv=args
    for i in ids:
        key,f,n,cap,wallet,count,rank,*fields=map(int,lines(series+"/inputs.txt")[i].split())
        rows=[tuple(fields[j:j+15]) for j in range(0,len(fields),15)]
        actual=lines(series+"/E.txt")[i].split()
        assert key==i==int(actual[0]) and len(rows)==count
        def score(seq):
            return oracle["evaluate"](seq,f,rows,rank,wallet)
        got=score(tuple(map(int,actual[1])))
        best,seq=min((score(s),s) for s in itertools.combinations_with_replacement(range(1,count+1),n))
        assert abs(float(got[1])-float(actual[2]))<.001 and got[5]==int(actual[3]) and best[0]==got[0]
        if i==3193:
            assert actual[1:4]==["5555555","-590","135"]
        print(series,i,actual[1],"net",got[1],"capital",got[5],"ref","".join(map(str,seq)),best[1],best[5],
              "gap",got[1]-best[1],"delta(gross,credit)",got[3]-best[3],got[4]-best[4],"wallet",wallet,"limit",actual[10])
if len(sys.argv)>2:
    assert len(sys.argv)==4
    for i,sha in enumerate(["a1a2db40c166107cb896794dd43ca41a9a21707bb665812a32ffc7a6964e1d55","1b22937f8394356e79f54991ebda302d08f7a81dd6e9042efe306466c3ecb614"]):
        raw=Path(sys.argv[i+2]).read_bytes()
        assert hashlib.sha256(raw).hexdigest()==sha
        txt=raw.decode("utf-8-sig")
        end,=re.findall(r"\[summary\] END .*",txt)
        keys="completed measuredBlocks expansions measuredNs maxBlockNs nativeSends omitted".split()
        fields=dict(re.findall(r"(\S+)=(\d+)",end))
        vals=list(map(int,(fields[k] for k in keys)))
        assert vals==([6,19,378,23217000,1394700,0,0] if i else [18,150,2598,199441300,2651200,0,133])
        if i:
            for t in ("2.928","2.980","3.093","3.103","3.433","3.472","3.481","4.434","5.434"):
                assert t in txt
        else:
            assert "blocks | 85 | 117.7684" in txt or "blocks | 85 | 117.768399" in txt
        print("G live",i,sha,"BOM",raw.startswith(b"\xef\xbb\xbf"),"CRLF",raw.count(b"\r\n"),"LF",raw.count(b"\n"),vals)
