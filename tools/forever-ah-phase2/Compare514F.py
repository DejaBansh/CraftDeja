# SPDX-License-Identifier: MIT
"""Compare extracted packages with the independent rational E enumerator."""
from pathlib import Path
from fractions import Fraction
from itertools import combinations_with_replacement
from statistics import mean
import random
import runpy
import sys

phase, base, out = sys.argv[1:]
base, out = Path(base), Path(out)
seed = 5142409
sys.argv = [__file__, str(out), "inputs", str(seed)]
oracle = runpy.run_path(str(Path(__file__).with_name("Economic514E.py")))

def rows(folder, name):
    return [s.split() for s in (folder / (name + ".txt")).read_text().splitlines()]

def generate():
    rng = random.Random(seed)
    template = list(map(int, rows(base / "reference", "inputs")[3193]))
    assert template[:7] == [3193, 6, 7, 75, 165, 5, -1]
    with (out / "inputs.txt").open("w", encoding="ascii") as fp:
        for i in range(600):
            family = (0, 2, 3)[i % 3]
            n, cap, wallet, rank, records = oracle["make"](family)
            print(i, family, n, cap, wallet, len(records), rank, *sum(records, ()), file=fp)
        for i in range(48):
            fields = template[7:]
            recipes = [fields[j:j+15] for j in range(0,len(fields),15)]
            wallet = 165
            if i>=12:
                wallet = [130, 135, 165, 195][i % 4]
                recipes[4][0] += i % 7 - 3
                recipes[4][6] += i % 5 - 2
            # Reassign IDs and input order, including the formerly learned recipes.
            rng.shuffle(recipes)
            print(i+600, 6, 7, 75, wallet, 5, -1, *sum(recipes, []), file=fp)

def compare(folder, previous, extra=False):
    data = rows(folder, "inputs")
    assert data == rows(previous, "inputs")
    old = rows(previous, "before" if extra else "E")
    new = rows(folder, "E")
    assert len(data)==len(old)==len(new)==(648 if extra else 3200)
    for begin,end in ([(0,600),(600,648)] if extra else [(0,3200)]):
        missing, gains, losses, gaps, change = [], [], [], [], []
        for i in range(begin,end):
            x, y = old[i],new[i]
            key,f,n,cap,wallet,count,rank,*fields=map(int,data[i])
            assert int(x[0])==int(y[0])==key==i
            if f==5:
                assert x[2]==y[2]=="?"
                missing.append(i)
                continue
            records = [tuple(fields[j:j+15]) for j in range(0,len(fields),15)]
            def score(s):
                return oracle["evaluate"](s,f,records,rank,wallet)
            paths = [(1,2)] if f==3 else combinations_with_replacement(range(1,count+1),n)
            best = min(map(score,paths))
            a,b = [score(tuple(map(int,z[1]))) for z in (x,y)]
            for result, z in ((a,x),(b,y)):
                assert len(z[1])==n and (f!=3 or z[1]=="12")
                assert all(abs(result[k]-Fraction(z[j]))<1e-7 for k,j in [(1,2),(5,3),(4,4),(3,5)])
                assert Fraction(z[11])==max(0,result[5]-wallet)
            assert b[0]==best[0] and b[1]>=best[1]
            assert y[10]=="1" or b[:2]==best[:2]
            gaps.append(b[1]-best[1])
            if b[1]!=best[1]:
                print("gap",i,"route",y[1],"gap_K",float(gaps[-1]),"E1",x[1],"capital",y[3])
            if a[0]!=b[0]:
                (losses if b[0] else gains).append(i)
            else:
                change.append(float(b[1]-a[1]))
                if change[-1]:
                    print("changed",i,x[1],y[1],"delta_K",change[-1])
        print(folder.name,begin,end,"open",len(missing),"same",change.count(0),
              "improved",sum(v<0 for v in change),"worse",sum(v>0 for v in change),
              "onlyF",gains,"onlyE1",losses,"mean_delta",mean(change),"max_abs",max(map(abs,change)),
              "minima",gaps.count(0),"/",len(gaps),"mean_gap",float(mean(gaps)),"max_gap",float(max(gaps)))

if phase=="generate":
    generate()
else:
    for name in ("reference","validation"):
        compare(out.parent/name,base/name)
    compare(out,out,True)
