-- SPDX-License-Identifier: MIT
-- Synthetic acquisition documents. This file is deliberately outside the TOC.
local dir=assert(arg[1])
local app={}
assert(loadfile(dir.."/Market.lua"))("Model",app)
GetLocale=function()return "deDE" end
local function load(k) assert(loadfile(dir.."/"..k..".lua"))("Model",app) end
for _,k in ipairs({"Economy","ProfitTest","SkillSearch","SkillData","SkillPaths","SkillPlan","Guide","SkillView"}) do load(k) end
if loadfile(dir.."/SkillChance.lua") then load("SkillChance");load("SkillAttempts") end
local P=app.skillPlan
local function row(id,item,known,required,gray)
    return {id=id,name="Model "..id,required=required or 1,yellow=gray or 50,green=gray or 50,gray=gray or 50,
        learned=known,ingredients={[item]=1},blocked=not known and "unlearned" or nil,listed=true,scroll=900+id}
end
local function offer(id,cost,fee,kind)
    return {kind=kind or "vendor",spell=id,skill=171,build="71427",at=4900,location="Model",proof="TEST",
        requirementsMet=true,reputationMet=true,specializationMet=true,required=1,level=10,rank=75,faction="Horde",
        available=true,quantity=1,template=900+id,stock=1,offerID="slot-"..id,bindingVerified=true,usable=true,
        fixedSupply=true,cost=cost,fee=fee or 0}
end
local function source(items,offers,gold)
    local counts={}
    local function read(id)
        assert(not counts[id],"input reread "..id);counts[id]=1
        local v=items[id]
        if type(v)=="number" then v={price=v} end
        v=v or {}
        return {bags=v.bags or 0,reserved=v.reserved,reason=not v.price and "missing_price" or nil,
            vendor=v.vendor,curve=v.price and app.profit.skillCurve({rows={{quantity=v.qty or 1000,unitCopper=v.price}}})}
    end
    return {money=gold or 850,read=read,stamp=4700,at=5000,scope="test/Horde",skill=171,level=12,faction="Horde",build="71427",evidence=offers}
end
local function start(rows,prices,offers,goal,wallet,mode,cap)
    local page={skill=171,level=1,maximum=cap or 75,at=5000,rows=rows}
    return P.job(page,goal or 11,mode or "value",source(prices,offers,wallet))
end
local function solve(...)
    local t=start(...)
    while not t.step(os.clock) do end
    assert(not t.error,t.error)
    assert(t.result.expansions<=1600)
    return t.result
end
local a,b=row(1,11,true),row(2,12,false)
local pair={a,b}
local prices={[11]=100,[12]=60}
local function main(price,gold,fee)
    return solve(pair,prices,{[2]={offer(2,price,fee)}},11,gold)
end
local m=main(250,850)
assert(m.complete and m.optimal and m.baseline.cash==1000 and m.best.cash==850 and m.best.once5==1250)
assert(m.best.material5==3000 and m.best.ticks==4250 and #m.best.events==1 and m.best.funds==0)
assert(m.limits[1].delta5==2000 and m.limits[1].strict==399 and m.limits[1].budget==250)
assert(main(401).best.cash==1000 and main(399).best.cash==999)
assert(main(250,849).best.funds==1 and main(250,849).limits[1].budget==249)
assert(main(250,0).best.funds==850)
assert(main(220,850,30).limits[1].strict==369 and main(220,850,30).best.cash==850)
assert(main(500,5000).newRoute.cash==1100)
for _,locale in ipairs({"deDE","enUS"}) do
    GetLocale=function()return locale end
    load("SkillView")
    local lines={}
    app.skillView.comparison(m,function(_,s)lines[#lines+1]=s end)
    local msg=table.concat(lines," ")
    assert(msg:find(locale=="deDE" and "Gleichstand" or "Break-even",1,true) and msg:find("3s 99"),msg)
end
print("PASS 10 steps: known=1000 new=850 saving=150 break-even=400 strict=399 budget=250; DE/EN")
for _,bad in ipairs({"bindingVerified","stock","fee","rank","level","faction","at","specializationMet","reputationMet",
    "available","spell","template","requirementsMet","quantity","build","proof","location","usable","required"}) do
    local v=offer(2,0)
    v[bad]=({stock=0,rank=150,level=20,at=4000,faction="Alliance",quantity=2,spell=99,template=77})[bad]
    assert(not solve(pair,prices,{[2]={v}},3).newRoute,bad)
end
local t=offer(2,0,0,"trainer")
t.template=nil;t.stock=nil
assert(solve(pair,prices,{[2]={t,offer(2,20)}}).best.cash==600)
b.learned=true;b.blocked=nil
assert(solve(pair,prices,{[2]={offer(2,200)}}).best.cash==600)
b.learned=nil
assert(not solve(pair,prices,{[2]={t}}).newRoute)
b.learned=false;b.blocked="unlearned";b.restriction="disabled"
assert(not main(0).newRoute)
b.restriction=nil
local own=offer(2,0,12,"owned")
own.value5=101
prices[902]={bags=1}
local owned=solve(pair,prices,{[2]={own}})
assert(owned.best.cash==612 and owned.best.ticks==3161 and owned.best.once5==161)
prices[902].reserved=1
assert(not solve(pair,prices,{[2]={own}}).newRoute)
local ah=offer(2,250,0,"auction")
ah.market="test/Horde";ah.tradable=true;ah.basis="single";ah.complete=true;ah.external=true
ah.key="902/1/0/0";ah.requiredKey=ah.key
assert(solve(pair,prices,{[2]={ah}}).best.cash==850)
ah.key="902/2/0/0"
assert(not solve(pair,prices,{[2]={ah}}).newRoute)
assert(not solve(pair,prices,{[2]={offer(2,0,0,"drop")}}).newRoute)
local c=row(3,13,true,2,3)
local split=solve({a,b,c},{[11]=100,[12]=60,[13]=1},{[2]={offer(2,3)}},4)
assert(split.best.cash==124 and #split.best.segments==3 and #split.best.events==1)
local rank=solve(pair,prices,{[2]={t}},85,900, "value",3)
assert(not rank.complete and rank.best.target==3 and #rank.rankEvents==1)
print("PASS evidence gates, cap, free teacher, exclusive sources, owned value/reserve, auction identity, interrupted use")
-- Two activations only pay off together. A learned path costs 100.
-- A grey provider unlock + a second unlock together turn 120 into 50.
local maker=row(7,17,false,1,1);maker.output=12;maker.units=2
local m2=solve({a,b,maker},{[11]=100,[12]=120,[17]=10},{[2]={offer(2,20)},[7]={offer(7,20)}},2)
assert(m2.best.cash==50 and m2.best.remaining[12]==1 and #m2.best.events==2 and #m2.limits==2)
for _,v in ipairs(m2.limits) do assert(v.strict==69) end
local other=row(8,18,true,1,1);other.output=12;other.units=1
assert(solve({a,b,maker,other},{[11]=100,[12]=120,[17]=10,[18]=8},{[2]={offer(2,20)},[7]={offer(7,20)}},2).best.cash==28)
local sparse=solve(pair,{[11]=100,[12]={price=60,qty=1}},{[2]={offer(2,1)}},3)
assert(sparse.best.cash==161 and sparse.hasGap and sparse.limits[1].open)
local fraction=solve(pair,{[11]={vendor={packCopper=17,packQuantity=5,unlimited=true,updatedAt=1}},[12]=1},{[2]={offer(2,1)}},2)
assert(fraction.limits[1].delta5==12 and fraction.limits[1].strict==2)
assert(solve(pair,{[11]=1,[12]=1},{[2]={offer(2,1)}},2).limits[1].strict==nil)
local unknown=solve({b},prices,{[2]={offer(2,1)}},2)
assert(unknown.limits[1].open)
local uncertain=offer(2,50);uncertain.fixedSupply=false
assert(#solve(pair,prices,{[2]={uncertain}},2).limits==0)
print("PASS recursive first use, shared savings, multiple providers, missing depth, fractional and unavailable limits")
-- Independent exhaustive search on small cases. Keep an individual unit
-- counter and independently charge the listed tiers, not the planner quotes.
local seed=514
local function rnd(n) seed=seed*16807%2147483647;return seed%n+1 end
for round=1,32 do
    local list={a,b,row(3,13,false)}
    local cost={0,rnd(60),rnd(60)}
    local goods,offers={},{}
    for i=1,3 do
        goods[i+10]={price=rnd(80),bags=rnd(3)-1}
        if i>1 then offers[i]={offer(i,cost[i])} end
    end
    local function oracle(mode)
        local best=math.huge
        for code=0,80 do
            local used={0,0,0}
            for p=0,3 do local i=1+math.floor(code/(3^p))%3;used[i]=used[i]+1 end
            local n=0
            for i,q in ipairs(used) do
                local g=goods[i+10]
                if q>0 then n=n+cost[i]+math.max(0,q-(mode=="cash" and g.bags or 0))*g.price end
            end
            best=math.min(n,best)
        end
        return best
    end
    for _,mode in ipairs({"value","cash"}) do
        local result=solve(list,goods,offers,5,500,mode)
        assert(result.optimal and result.best.net==oracle(mode)*(mode=="value" and 5 or 1))
        list[1],list[3]=list[3],list[1]
        assert(result.best.routeKey==solve(list,goods,offers,5,500,mode).best.routeKey)
    end
end
local many,goods={},{}
for i=1,30 do many[i]=row(i,100+i,true);goods[100+i]=100+i end
local large=solve(many,goods,{},11)
assert(large.complete and large.limited and large.cuts.width and not large.optimal)
local delayed=offer(2,0)
delayed.required=3
local later=solve(pair,prices,{[2]={delayed}},5)
assert(later.best.cash==320 and later.best.events[1].at==3)
local gated=offer(2,0);gated.stock=0
assert(not solve(pair,prices,{[2]={gated}},3).newRoute)
local conflict=row(4,902,true)
local shared=solve({a,b,conflict},prices,{[2]={offer(2,1)}},3)
assert(not shared.newRoute and shared.open[2]=="shared")
local src=source(goods,{})
local active=true
src.valid=function()return active end
local changed=P.job({skill=171,level=1,maximum=75,rows=many},75,"value",src)
local now=0
local function clockStep()now=now+.002;return now end
assert(not changed.step(clockStep))
active=false
assert(changed.step(clockStep) and changed.error=="changed" and not changed.result)
local n=now
assert(changed.step(clockStep) and now==n)
local j=start(many,goods,{},75)
local clock=0
assert(not j.step(function()clock=clock+.002;return clock end))
j.cancel("changed");assert(not j.result and j.error=="changed")
print("PASS 32 fixed-seed cases x value/cash against independent 81-sequence enumeration and permutation, width, budget, cancellation")
