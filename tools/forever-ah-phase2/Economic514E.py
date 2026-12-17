# SPDX-License-Identifier: MIT
"""Offline oracle. Independent exhaustive enumeration, rational DP and cash flows.
Generate with 'python Economic514E.py folder', compare with '... folder check'.
The generated input is kept locally with the build. No client data.
"""
import itertools
from fractions import Fraction as F
from pathlib import Path
import random
import sys
import statistics

dir = Path(sys.argv[1])
seed = int(sys.argv[3]) if len(sys.argv)>3 else 5141705
rng = random.Random(seed)
draw = rng.randint

# rows: vendor pack price, pack size, bags, protected, units, NPC, learning (-1=known),
# chance numerator /4, skill gain, ask, demand, fee bps, sale numerator /4, loss, rounding.
def make(f):
    n = [draw(1,4), draw(1,6), draw(1,4), 2, 1, draw(1,3), 7][f]
    count = 5 if f == 6 else 2 if f == 3 else 1 if f == 4 else draw(2,3)
    rank = draw(0,35) if f in (0,2,3,6) and n >= 2 and draw(0,1) else -1
    cap = n if rank >= 0 else 75
    wallet = draw(0,500) if f in (0,2,3,6) else 99999
    rows = []
    for i in range(count):
        size = 1 if f in (1,4) else rng.choice([1,5])
        bag = 0 if f in (1,4) else draw(0,5)
        qty = 1 if f == 4 else draw(1,3)
        cost = draw(12,120)*size
        floor = draw(0, cost//qty-1) if f==1 else draw(0,90)
        fee = draw(1,80) if i and f in (0,2,3,6) and draw(0,1) else -1
        chance = draw(1,4) if f==1 else 4
        demand = draw(1,4) if f in (2,4,6) else 0
        rows.append((cost,size,bag,draw(0,bag),qty,floor,fee,chance,draw(1,3),draw(1,250),demand,
                     rng.choice([0,500,1500]),draw(1,4),draw(0,18),draw(0,1)))
    return n,cap,wallet,rank,rows

def revenue(row,n):
    _,_,_,_,_,npc,_,_,_,price,limit,bps,q,deposit,up=row
    fee=(price*bps+(9999 if up else 0))//10000
    expected=F(q*(price-fee)+(4-q)*(npc-deposit),4)
    sell=min(limit,n) if expected>npc else 0
    return expected*sell+(n-sell)*npc, deposit*sell

def evaluate(seq,f,rows,rank,wallet):
    gross=cash=max(rank,0)
    net=locked=direct=0
    for i,r in enumerate(rows):
        n=seq.count(i+1)
        if not n:
            continue
        cost,pack,owned,keep,y,_,learn=r[:7]
        gross+=F(cost*n,pack)+max(learn,0)
        cash+=(max(0,n-owned+keep)+pack-1)//pack*cost+max(learn,0)
        credit,deposit=revenue(r,n*y-(f==3 and i==0))
        direct+=r[5]*(n*y-(f==3 and i==0))
        net+=credit
        locked+=deposit
    # Compare complete strategies including deposit exposure. No mixing
    # a profit on the risky branch with solvency on the direct branch.
    market=(cash+locked>wallet,gross-net,cash,gross,net,cash+locked)
    vendor=(cash>wallet,gross-direct,cash,gross,direct,cash)
    return min(market,vendor)

def dp(n,rows,value_only):
    # Positive jump Bellman recursion, zero arcs summed analytically.
    table=[(F(0),F(0),F(0),F(0),0)]
    for level in range(1,n+1):
        choices=[]
        for i,row in enumerate(rows):
            cost,_,_,_,qty,price,_,p,jump=row[:9]
            prev=table[max(0,level-jump)]
            tries=F(4,p)
            choices.append((prev[0]+tries*(cost-(0 if value_only else qty*price)),prev[1]+cost*tries,
                            prev[2]+tries*qty*price,prev[3]+tries,i+1))
        table.append(min(choices,key=lambda a:(a[0],0 if value_only else -rows[a[4]-1][7],rows[a[4]-1][0],a[4])))
    return table[n]

def inputs():
    with (dir/'inputs.txt').open('w',encoding='ascii') as fo:
        for index in range(3200):
            f=min(6,index//500)
            n,cap,wallet,rank,rows=make(f)
            print(index,f,n,cap,wallet,len(rows),rank,*itertools.chain.from_iterable(rows),file=fo)

def check():
    def lines(name):
        return [s.split() for s in (dir/name).read_text().splitlines()]
    source,old,new=map(lines,('inputs.txt','D.txt','E.txt'))
    assert len(source)==len(new)==len(old)==3200
    costs,prior,delta=[],[],[]
    bound_gaps=[]
    onlyE=onlyD=negative=blocked=0
    worse=[]
    exact=bounded=diff=miss=unknown=policies=0
    with (dir/'reference.txt').open('w',encoding='ascii') as fo:
        print("index family optimal_net_given_wallet_priority selected_net capital credit policy_score",file=fo)
        for k,(tokens,d,e) in enumerate(zip(source,old,new)):
            values=list(map(int,tokens))
            index,f,n,cap,wallet,count,rank=values[:7]
            assert k==index==int(d[0])==int(e[0])
            rows=[tuple(values[x:x+15]) for x in range(7,len(values),15)]
            def close(j,expected):
                assert abs(float(e[j])-expected)<1e-7,(k,j,e,expected)
            if f==5:
                assert e[2]=='?'
                unknown+=1
                print(k,f,"open",file=fo)
                continue
            def account(seq):
                return evaluate(seq,f,rows,rank,wallet)
            paths=[(1,2)] if f==3 else itertools.combinations_with_replacement(range(1,count+1),n)
            best=min(account(s) for s in paths)
            b=account(tuple(map(int,e[1])))
            a=account(tuple(map(int,d[1])))
            for i,x in [(2,b[1]),(3,b[5]),(4,b[4]),(5,b[3]),(11,max(0,b[5]-wallet))]:
                close(i,x)
            if a[0]==b[0]:
                prior.append(float(a[1]-b[1]))
                if a[1]<b[1]:worse.append((index,float(b[1]-a[1])))
            else:
                diff+=1
                onlyE+=int(not b[0]);onlyD+=int(not a[0])
            negative+=int(b[1]<0)
            blocked+=int(b[1]<0 and b[0])
            if b[0]!=best[0]:
                miss+=1
            else:
                gap=float(b[1]-best[1])
                assert gap>=0
                costs.append(gap)
            if e[10]=='0':
                assert b[:2]==best[:2],(k,b,best,e)
                exact+=1
            else:
                bounded+=1
                if best[0]==b[0]:bound_gaps.append(gap)
            expected='-'
            if f==1:
                expected,cash,revenue_,actions,i=dp(n,rows,False)
                close(6,expected);close(7,i);close(8,revenue_);close(9,cash);close(13,actions)
                before=dp(n,rows,True)
                assert abs(float(d[6])-before[0])<1e-7
                delta.append(float(before[1]-before[2]-expected))
                policies+=1
            if f==4:
                expected=rows[0][0]-(revenue(rows[0],1)[0]+revenue(rows[0],3)[0])/2
                close(6,expected);close(8,rows[0][0]-expected)
                policies+=1
            print(k,f,best[1],b[1],b[5],b[4],expected,file=fo)
    print("seed",seed,"3200 inputs, enumeration exact",exact,"limited",bounded,"unknown",unknown,"stochastic",policies)
    print("only E funded",onlyE,"only D funded",onlyD,"worse",worse,"negative",negative,"of which funding gaps",blocked)
    print("limited within same class",len(bound_gaps),"exact",bound_gaps.count(0),"mean",statistics.mean(bound_gaps),"max",max(bound_gaps))
    print("equal wallet class",len(costs),"optimum",costs.count(0),"mean gap",statistics.mean(costs),"max",max(costs),"missed funding",miss)
    print("D value route revalued vs E profit, comparable",len(prior),"improved",sum(x>0 for x in prior),
          "same",prior.count(0),"worse",sum(x<0 for x in prior),"mean savings",statistics.mean(prior),"different funding",diff)
    print("500 stochastic D to E mean improvement",statistics.mean(delta),"wrong numeric outputs / cash / false optimal claims: 0")
    assert len(delta)==500 and min(delta)>=0

if __name__=="__main__":
    if len(sys.argv)>2 and sys.argv[2]=="check": check()
    else: inputs()
