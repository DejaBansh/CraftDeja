-- SPDX-License-Identifier: MIT
-- Private-free offline models, never loaded by the game.
local dir=assert(arg[1])
local app={}
assert(loadfile(arg[1].."/Market.lua"))("Model",app)
GetLocale=function()return "deDE" end
local function load(k) assert(loadfile(dir.."/"..k..".lua"))("Model",app) end
for _,k in ipairs({"Economy","ProfitTest","SkillSearch","SkillData","SkillPaths","SkillPlan","Guide","SkillView"}) do load(k) end
local chance=io.open(dir.."/SkillChance.lua")
if chance then chance:close();load("SkillChance");load("SkillAttempts") end
local function row(id,item,known,cost)
    return {id=id,name="Model "..id,required=1,yellow=450,green=450,gray=450,learned=known,ingredients={[item]=1},
        blocked=not known and "unlearned" or nil,listed=true,scroll=900+id,price=cost}
end
local function offer(id,slot,cost,fee)
    return {kind="vendor",spell=id,skill=171,build="71427",at=4900,location=slot,proof="TEST",
        requirementsMet=true,reputationMet=true,specializationMet=true,required=1,level=10,rank=75,faction="Horde",
        available=true,quantity=1,template=900+id,stock=1,offerID=slot..id,bindingVerified=true,usable=true,
        fixedSupply=true,cost=cost,fee=fee or 0}
end
local a,b=row(1,11,true,100),row(2,12,false,60)
local function input(list,offers)
    local price={}
    for _,r in ipairs(list) do for id in pairs(r.ingredients) do price[id]=r.price end end
    return {level=12,build="71427",at=5000,stamp=4700,scope="test/Horde",skill=171,faction="Horde",money=850,
        evidence=offers,read=function(id)
            return {bags=id==902 and 1 or 0,curve=price[id] and app.profit.skillCurve({rows={{quantity=5000,unitCopper=price[id]}}})}
        end}
end
local function run(rows,src,goal,start,cap)
    local t=app.skillPlan.job({name="Alchemy",skill=171,level=start or 1,maximum=cap or 75,at=5000,rows=rows},goal or 11,"value",src)
    while not t.step(os.clock) do end
    assert(not t.error,t.error)
    return t.result,t
end
local function two(first,other,extra)
    local rows={a,b,extra}
    local m=run(rows,input(rows,{[2]={first,other}}))
    for _,lim in ipairs(m.limits) do if lim.source=="A" then return lim,m end end
    error("missing quote A")
end
local function A(cost,fee)return offer(2,"A",cost,fee) end
local function B(cost,fee)return offer(2,"B",cost,fee) end
local limit,case=two(A(250),B(300))
assert(case.optimal and case.baseline.cash==1000 and case.best.cash==850 and case.limits[2].total5==4500)
assert(limit.strict==399 and limit.bid==299 and limit.budget==250 and limit.samePath==250)
for _,n in ipairs({299,300,301,399}) do
    local h,m=two(A(n),B(300))
    assert(h.strict==399 and h.bid==299 and m.best.cash==math.min(600+n,900))
end
assert(two(A(250,35),B(300,10)).bid==274)
local teacher=B(0);teacher.kind="trainer";teacher.template=nil;teacher.stock=nil
assert(two(A(250),teacher).competitor5==0)
local own=B(0);own.kind="owned";own.value5=101
assert(two(A(250),own).bid==20)
for _,k in ipairs({"stock","level","required"}) do
    local bad=B(1);bad[k]=k=="stock" and 0 or 100
    assert(two(A(250),bad).bid==399)
end
local cheap=row(3,13,true,85)
assert(two(A(1),B(300),cheap).bid==249)
local ah=B(50);ah.kind="auction";ah.market="test/Horde";ah.complete=true;ah.external=true
ah.key="902/1/0/0";ah.requiredKey=ah.key;ah.basis="single"
assert(two(A(250),ah).bid==399)
ah.tradable=true;ah.at=3999;assert(two(A(250),ah).bid==399)
local duplicate=A(999)
assert(not run({a,b},input({a,b},{[2]={A(250),duplicate}})).newRoute)
for _,locale in ipairs({"deDE","enUS"}) do
    GetLocale=function()return locale end;load("SkillView")
    local lines={}
    app.skillView.comparison(case,function(_,s)lines[#lines+1]=s end)
    assert(table.concat(lines):find("2s 99",1,true))
end
print("PASS complete routes 1000/850/900; A=399 B=299 C=250; fees, stock, alternative recipe, template, AH and locale")
load("SkillAccess")
local access=app.skillAccess
assert(app.routeRankSpells[171][75]==3101)
local function rank(from,to,fee,at)
    return {from=from,to=to,skill=171,level=10,required=at,kind="trainer",spell=10000+from,location="TEST",
        available=true,confirmed=true,build="71427",at=4990,cost=fee,faction="Both"}
end
local s=input({a})
s.ranks={[75]=rank(75,150,37,50),[150]=rank(150,225,19,125)}
local chain=run({a},s,155,70)
assert(chain.complete and chain.best.tuition==56 and chain.best.cash==8556 and chain.rankEvents[1].at==70)
assert(run({a},s,85,75,150).best.tuition==0)
assert(run({a},s,75,70).best.cash==500)
s.ranks[150].cost=nil
local part=run({a},s,155,70)
assert(part.best.target==150 and part.best.cash==8037 and part.rankEvents[2].reason=="fee" and not part.complete)
s.level=nil;assert(not run({a},s,85,75).best)
print("PASS early training, two ranks, inside cap, unknown fee, missing level, partial target, no repeated payment")
local npc=3347
UnitGUID=function(kind)return kind=="npc" and ("Creature-0-0-0-0-"..npc.."-0") or "owner" end
UnitName=function()return "TEST" end
UnitLevel=function()return 12 end;UnitFactionGroup=function()return "Horde" end
GetServerTime=function()return 5000 end;GetBuildInfo=function()return "1.60.1","71427","",16001 end
local id,fee,state=3101,31,"available"
GetNumTrainerServices=function()return 1 end
GetTrainerServiceInfo=function()return "TEST",state,99001 end
GetTrainerServiceItemLink=function()return "|Hspell:"..id.."|h[Test]|h" end
GetTrainerServiceCost=function()return fee end
local function live(rows,kind,goal)
    access.visit=access.scan(kind or "trainer")
    local src=input(rows)
    src.access=access.snapshot()
    return run(rows,src,goal or 85,75,goal and 150 or 75)
end
assert(live({a}).best.cash==1031)
fee=nil;assert(not live({a}).best)
fee=0;assert(live({a}).best.tuition==0)
state="unavailable";assert(not live({a}).best)
GetTrainerServiceInfo=function()return "TEST","Rank",state end
state="available";id=2331
local rec=row(2331,55,false,1)
assert(live({a,rec},"trainer",85).best.cash==10)
id=999999;assert(not live({a,rec},"trainer",85).newRoute)
GetNumTrainerServices=function()return 0 end
assert(not live({a,rec},"trainer",85).newRoute)
GetNumTrainerServices=function()return 1 end
id=2331;state="used";assert(not live({a,rec},"trainer",85).newRoute)
local events={}
CreateFrame=function()return {RegisterEvent=function(_,ev)events[ev]=true end,SetScript=function(_,_,cb)events.cb=cb end} end
local pending,logs={},{}
C_Timer={After=function(_,cb)pending[#pending+1]=cb end}
access.install(function(x)logs[#logs+1]=x end)
events.cb(nil,"TRAINER_SHOW")
for i=1,30 do events.cb(nil,"TRAINER_UPDATE") end
assert(#pending==1);pending[1]();assert(#logs==1)
events.cb(nil,"TRAINER_CLOSED")
assert(not access.snapshot().visit)
load("SkillAccess");access=app.skillAccess
assert(access.snapshot().prior.trainer.rows[1].spell==2331 and not access.snapshot().visit)
local book=app.catalog[171][3449].scroll
assert(book)
GetMerchantNumItems=function()return 1 end
GetMerchantItemLink=function()return "|Hitem:"..book..":0|h[Test]|h" end
local goods={price=100,stackCount=1,hasExtendedCost=false,isPurchasable=true,numAvailable=0}
C_MerchantFrame={GetItemInfo=function()return goods end}
local function shop()return assert(access.scan("vendor").rows[1])end
assert(shop().state=="sold")
goods.numAvailable=1;assert(shop().stock=="limited" and shop().state=="listed")
goods.numAvailable=-1;assert(shop().stock=="unlimited")
goods.hasExtendedCost=true;assert(shop().state=="currency")
goods.hasExtendedCost=false;goods.numAvailable=nil;assert(shop().state=="stock")
local r=row(3449,19,false,1)
r.scroll=book
C_Item={GetItemInfo=function(i)return "TEST","|Hitem:"..i..":0|h[Test]|h",nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,0 end}
goods.numAvailable=1
local doc=offer(3449,"Shop",100)
doc.template=book;doc.bind=0;doc.at=5000;doc.npc=npc
local function buying(kind)
    access.visit=access.scan(kind)
    local src=input({r},{[3449]={doc}})
    src.access=access.snapshot()
    local read=src.read
    src.read=function(id)
        if id==book then return {bags=1,at=5000,key=book.."/1/0/0",source="forever_native_diagnostic",
            curve=app.profit.skillCurve({rows={{quantity=1,unitCopper=100}}})} end
        return read(id)
    end
    return run({r},src)
end
assert(buying("vendor").best.cash==110)
goods.numAvailable=0;assert(not buying("vendor").best)
goods.numAvailable=1;goods.hasExtendedCost=true;assert(not buying("vendor").best)
doc.kind="auction";doc.tradable=true;doc.external=true;doc.complete=true;doc.market="test/Horde"
doc.basis="single";doc.key=book.."/1/0/0";doc.requiredKey=doc.key
assert(buying("trainer").best.cash==110)
doc.market="other";assert(not buying("trainer").best)
doc.kind="owned";doc.cost=0;doc.value5=101
assert(buying("trainer").best.cash==10)
doc.bind=nil;assert(not buying("trainer").best)
print("PASS passive modern/legacy signatures, identity, status, filtered, restart, coalescing, vendor limits and currency")
-- Larger-budget counterfactual only in this offline verifier (not in TOC).
local original=app.skillPaths
local file=assert(io.open(dir.."/SkillPaths.lua","r"))
local code=file:read("*a");file:close()
local reference=code:gsub("1600","6400"):gsub("#front>6","#front>24"):gsub("i=7,#front","i=25,#front")
    :gsub("retain%(learned,6%)","retain(learned,24)"):gsub("retain%(extra,5%)","retain(extra,23)")
assert(loadstring(reference))("MODEL",app)
local wide=app.skillPaths
local same,done,worst,total=0,0,0,0
for k=1,12 do
    local rows,options={},{}
    for i=1,7+k%4 do
        local r=row(i,100+i,i<3,1+(i*19+k*17)%90)
        rows[#rows+1]=r
        if not r.learned then
            local list={}
            for slot=1,1+k%3 do
                list[slot]=offer(i,"provider"..slot,25+(i*173+k*13+slot*91)%370)
            end
            options[i]=list
        end
    end
    local function solve(impl)
        app.skillPaths=impl
        local s=input(rows,options)
        local read=s.read
        s.read=function(id)
            local p=read(id)
            p.curve=app.profit.skillCurve({rows={{quantity=2+k%4,unitCopper=p.curve.lowest},{quantity=25,unitCopper=100+id%19}}})
            return p
        end
        return run(rows,s,11)
    end
    local regular,j=solve(original)
    local high=solve(wide)
    local backwards={}
    for i=#rows,1,-1 do backwards[#backwards+1]=rows[i] end
    rows=backwards
    for _,v in pairs(options) do v[1],v[#v]=v[#v],v[1] end
    local reverse=solve(original)
    assert(regular.best.routeKey==reverse.best.routeKey and regular.expansions<=1600)
    if regular.complete and high.complete then
        done=done+1
        local diff=(regular.best.ticks-high.best.ticks)/5
        if diff==0 then same=same+1 end
        worst=math.max(worst,math.abs(diff));total=total+math.abs(diff)
        print(("MODEL quality %d %d %d %d %d %.0f %.0f %.0f"):format(k,regular.best.cash,high.best.cash,
            regular.expansions,high.expansions,j.p50*1000,j.p95*1000,j.peak*1000))
    end
end
print(("QUALITY reach %d/12 identical %d mean absolute %.2f worst %.0f copper"):format(done,same,total/done,worst))
assert(done==12)

-- Independent finite alternative-provider oracle. No route or account helper used for expected totals.
app.skillPaths=original
local checked=0
for round=1,16 do
    local low=row(3,13,false,1+(round*19)%54)
    local list={a,b,low}
    local docs={[2]={A(12*round),B(99,round)},[3]={offer(3,"X",round*4,11),offer(3,"Y",round*5,1)}}
    docs[2][2].required=2;docs[3][1].required=3
    local function exhaustive(skip,zero)
        local best=math.huge
        for seq=0,80 do
            local chosen={}
            local paid=0
            for i=1,4 do
                local index=1+math.floor(seq/3^(i-1))%3
                if index>1 and not chosen[index] then
                    local cost=math.huge
                    for _,doc in ipairs(docs[index]) do
                        if i>=doc.required and doc~=skip and index~=skip then
                            cost=math.min(cost,(doc==zero and 0 or doc.cost)+doc.fee)
                        end
                    end
                    if zero and index==zero.spell then cost=i>=zero.required and zero.fee or math.huge end
                    paid=paid+cost
                    chosen[index]=true
                end
                paid=paid+list[index].price
            end
            if not zero or chosen[zero.spell] then best=math.min(best,paid) end
        end
        return best
    end
    local m=run(list,input(list,docs),5)
    assert(m.optimal and m.best.cash==exhaustive())
    for _,lim in ipairs(m.limits) do
        for _,doc in ipairs(docs[lim.id]) do
            if doc.location==lim.source then
                local base=exhaustive(nil,doc)
                assert(lim.delta5==5*(exhaustive(lim.id)-base))
                assert(lim.competitor5==5*(exhaustive(doc)-base))
                assert(lim.budget==850-base)
                checked=checked+1
            end
        end
    end
end
print("PASS 16 provider oracles of 81 sequences, thresholds checked "..checked)
