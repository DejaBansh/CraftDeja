-- SPDX-License-Identifier: MIT
-- Reuse only the client stub, clock and emitters. Expected outputs are built
-- independently from scripted actions, never from internal scanner state.
local source=arg[0]:gsub("VerifySeries514C1","VerifyAttempts514C")
local file=assert(io.open(source))
local prefix=file:read("*a"):match("^(.-)local function last")
file:close()
local tests=[=[
GetTimePreciseSec=function()return now end
local function endBatch()
    advance(61)
    assert(#tasks==0)
    if A.busy then assert(not A.busy()) end
    return A.last
end
local function gain(n)level=level+n;event("SKILL_LINES_CHANGED") end
local function use(q)
    for _,k in ipairs({765,2447,3371}) do bags[k]=bags[k]-1 end
    bags[product(id)]=bags[product(id)]+q;event("BAG_UPDATE_DELAYED")
end
local function productEvent(q)
    event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=product(id),quantity=q})
end
local function serialize(x)
    if type(x)=="string" then return string.format("%q",x) end
    if type(x)~="table" then return tostring(x) end
    local output={"{"}
    for k,v in pairs(x) do output[#output+1]="["..serialize(k).."]="..serialize(v).."," end
    return table.concat(output).."}"
end
local function store()
    local h=assert(io.open(arg[3],"wb"))
    h:write("return "..serialize(root));h:close()
end
if arg[2]=="legacy" then
    start();done();make(1);endBatch();assert(root.skillTrials.totals.gain==1);store();return
elseif arg[2]=="migrate" or arg[2]=="reload" or arg[2]=="again" then
    root=dofile(arg[3]);CraftDejaForeverAHPhaseFiveTests=root
    load("SkillAccess");load("SkillAttempts");j,A=app.skillSession,app.skillAttempts;event=A.event
    now=1000*root.sessionSerial;j.start("model")
    assert(root.skillTrials.schema==1 and root.skillTrials.totals.gain==1)
    if arg[2]=="migrate" then
        assert(not A.goal(171));assert(A.goal(171,85)==85)
        start();done();make(0);endBatch()
    elseif arg[2]=="reload" then
        assert(A.goal(171)==85)
        start();done();make(1);endBatch()
        assert(A.goal(171)==85)
        local m={skill=171,start=75,cap=150,page={modifier=0}}
        local row={id=7183,output=5997,canSkillUp=true,points=1}
        local function sample()return A.lookup(m,row,75,"green")end
        assert(sample().n==2 and sample().k==1 and not sample().dist)
        owner="different";assert(not sample() and not A.goal(171));owner="model"
        assert(not A.goal(164));assert(A.goal(171,100)==100)
        m.page.modifier=1;assert(not sample());m.page.modifier=0
        row.points=2;assert(not sample());row.points=1
        build="71428";assert(not sample());build="71427"
        assert(not A.lookup(m,row,75,"yellow"))
    else
        assert(A.goal(171)==100 and root.skillSeries.totals.gain==1 and root.skillSeries.totals.unchanged==1)
        assert(A.goal(171,180)==180 and not A.goal(171,451))
    end
    j.finish();store();print("PASS process",arg[2],root.sessionSerial)
    return
end
if arg[2]=="bench" then
    local reads,peak=0,0
    local callbacks={}
    local function record(t)callbacks[#callbacks+1]=(os.clock()-t)*1000 end
    local send,arm=event,C_Timer.NewTimer
    event=function(...)local t=os.clock();send(...);record(t) end
    C_Timer.NewTimer=function(delay,fn)
        local active=1
        for _,k in ipairs(tasks) do if not k.off then active=active+1 end end
        peak=math.max(peak,active)
        return arm(delay,function()local t=os.clock();fn();record(t) end)
    end
    local read=C_Item.GetItemCount
    C_Item.GetItemCount=function(...)reads=reads+1;return read(...)end
    local function bench(label,k,fn)
        reads,peak,callbacks=0,0,{};collectgarbage()
        local before=gcinfo()
        local times={}
        local t=os.clock()
        for i=1,k do local a=os.clock();fn();times[i]=(os.clock()-a)*1000 end
        local dt=(os.clock()-t)*1000
        table.sort(times)
        local temp=gcinfo()
        table.sort(callbacks)
        local count=#callbacks
        local median,p95,maximum=callbacks[math.ceil(count/2)],callbacks[math.ceil(count*.95)],callbacks[count]
        callbacks=nil;collectgarbage()
        print(label,k,dt,times[math.ceil(k/2)],times[math.ceil(k*.95)],times[k],before,temp,gcinfo(),reads,#tasks,peak,count,median,p95,maximum)
    end
    ProfessionsFrame.IsShown=function()return false end
    bench("closed",1000,function()advance(1)end)
    ProfessionsFrame.IsShown=function()return true end
    bench("open",1000,function()advance(1)end)
    bench("bags1000",100,function()for i=1,1000 do event("BAG_UPDATE_DELAYED")end end)
    for _,size in ipairs({1,3,10,100}) do
        bench("actions"..size,50,function()
            level=1
            for i=1,size do start();done();make(i%2);advance(.1) end
            endBatch()
        end)
    end
    bench("rotate",600,function()bonus=bonus+1;start();done();make(0);endBatch()end)
    bench("switch",1000,function()event("TRADE_SKILL_CLOSE");epoch=epoch+1;event("TRADE_SKILL_SHOW")end)
    print("session bytes",#serialize(root),"queue",j.counts["craft.maxQueue"])
    return
end
-- A/B: observations as supplied, event chronology reconstructed.
bags[765],bags[2447],bags[3371]=26,16,4
start();done();make(1);event("SKILL_LINES_CHANGED")
local a=endBatch()
local function liveB()
    start();done();productEvent(1)
    advance(.1);start();use(1);gain(1)
    advance(2.9);done();productEvent(1);advance(.1)
    start();use(1);advance(2.9);done();productEvent(1)
    bags[3371]=0;event("BAG_UPDATE_DELAYED")
    advance(.75)
    assert(bags[765]==23 and bags[2447]==13 and bags[3371]==0)
    if A.busy then assert(A.busy()) end
    bags[765]=22;bags[2447]=12;bags[5997]=bags[5997]+1
    return endBatch()
end
local b=liveB()
if not A.busy then
    local d=root.skillTrials
    assert(d.totals.gain==1 and d.totals.unclear==3)
    print("RED C",d.last[2].reason,d.last[3].reason,d.last[4].reason)
    return
end
assert(a.status=="resolved" and a.gain==1 and a.units==1)
assert(b.status=="aggregate" and b.actions==3 and b.units==3 and b.gain==1 and b.before==76 and b.after==77 and not b.positive)
local d=root.skillSeries
assert(d.totals.gain==1 and d.totals.unclear==3 and not d.totals.unchanged)
print("GREEN A +1, B aggregate +1, 0 assigned to individual actions")
bags[765],bags[2447],bags[3371]=100000,100000,100000
local function one(g,q)
    start();done();make(g,q);advance(.6)
end
for _,size in ipairs({3,10,20,100}) do
    for _,kind in ipairs({0,1,2}) do
        level=1
        local points=0
        for i=1,size do
            local g=kind==2 and (i%3) or kind
            points=points+g;one(g,2)
        end
        local v=endBatch()
        assert(v.resolved==size and v.units==size*2 and v.gain==points)
    end
end
level=1
one(0);start();event("UNIT_SPELLCAST_INTERRUPTED","player",cast,id)
assert(endBatch().status=="partial")
start();done();make(1);advance(.1);start();done();make(0);advance(.7)
one(1);local v=endBatch()
assert(v.covered==3 and v.resolved==1 and v.gain==2 and not v.positive)
event("UNIT_SPELLCAST_SUCCEEDED","player",cast,id);assert(endBatch()==v)
start();done();make(1);bags[765]=bags[765]+1;assert(endBatch().status=="unknown")
start();done();make(1);bags[765]=bags[765]-1;assert(endBatch().status=="unknown")
start();done();make(1);bags[999]=9;assert(endBatch().gain==1)
start();done();make(1);event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{bonusCraft=true,itemID=5997,quantity=1})
assert(endBatch().status=="unknown")
start();done();make(0);advance(.15);start(2329);done();make(1);assert(endBatch().recipe==2329)
start();done();make(1);bonus=1;assert(endBatch().status=="unknown");bonus=0
start();done();make(1);epoch=epoch+1;event("TRADE_SKILL_DATA_SOURCE_CHANGING");assert(endBatch().status=="unknown")
start();done();make(1);event("TRADE_SKILL_CLOSE");assert(endBatch().status=="unknown")
start();done();productEvent(1);advance(1.2);use(1);assert(endBatch().gain==0)
start();done();make(0);advance(.85);gain(1);assert(endBatch().gain==1)
start();done();make(0);advance(.75);event("SKILL_LINES_CHANGED");assert(endBatch().gain==0)
event("UNIT_SPELLCAST_START","player",nil,7183);assert(j.counts["craft.missingGuid"]==1)
assert(endBatch().status=="unknown")
-- Late, uniquely identified cast success while the next action is open.
start();local prev=cast;make(0);start();done();make(2)
event("UNIT_SPELLCAST_SUCCEEDED","player",prev,id)
local late=endBatch();assert(late.actions==2 and late.gain==2 and late.resolved==0)
-- Different difficulty at the next exact level is a new histogram.
local oldRecipe=C_TradeSkillUI.GetRecipeInfo
one(1)
C_TradeSkillUI.GetRecipeInfo=function(i)local r=oldRecipe(i);r.relativeDifficulty=1;return r end
one(0);assert(endBatch().resolved==2)
assert(d.last[#d.last-1].color=="green" and d.last[#d.last].color=="yellow")
C_TradeSkillUI.GetRecipeInfo=oldRecipe
one(1);start();event("UNIT_SPELLCAST_FAILED","player",cast,id)
assert(endBatch().status=="partial")
one(0);assert(endBatch().gain==0)
local real=root.skillSeries
for _,bad in ipairs({{schema=2},{schema=999},{schema=2,keys="broken"}}) do
    root.skillSeries=bad;one(1);endBatch()
    assert(root.skillSeries==bad and not A.goal(171,85))
end
root.skillSeries=real
local before=real.rotations
for i=1,514 do bonus=i;one(0);endBatch() end
assert(#d.keys==512 and d.rotations>before)
bonus=0
local seed=514031
local function rand(n)seed=seed*16807%2147483647;return seed%n end
local singles,groups,unclear,cancelled,actions=0,0,0,0,0
for i=1,1000 do
    -- Generate the oracle before any event delivery. Each trial has a
    -- predetermined output, gain, source of evidence and delay schedule.
    local class=rand(5)
    local size=class==3 and 2+rand(4) or 1
    local plan,points,units={},0,0
    for k=1,size do
        local x={g=rand(3),q=1+rand(3),dt=rand(39)/100,order=rand(4)}
        plan[k]=x;points=points+x.g;units=units+x.q
    end
    level=1+rand(110)
    local before=d.totals.unchanged+d.totals.gain
    for _,x in ipairs(plan) do
        start()
        if class==4 then
            if x.order<2 then event("UNIT_SPELLCAST_INTERRUPTED","player",cast,id)
            else done();productEvent(x.q);gain(x.g) end
        elseif class==3 then
            done();make(x.g,x.q);advance(x.dt)
        else
            if x.order==0 then make(x.g,x.q);done()
            elseif x.order==1 then done();productEvent(x.q);advance(x.dt);use(x.q);gain(x.g)
            elseif x.order==2 then done();use(x.q);advance(x.dt);gain(x.g);productEvent(x.q)
            else gain(x.g);done();advance(x.dt);use(x.q);productEvent(x.q) end
        end
    end
    local v=endBatch()
    local delta=d.totals.unchanged+d.totals.gain-before
    for j=1,size do
        local row=d.last[#d.last-size+j]
        assert(row.pos==j and row.series==v.id)
        if class>=3 then assert(not row.stat and row.gain==nil)
        else assert(row.stat and row.gain==points) end
    end
    if class==4 then assert(delta==0 and not v.gain)
        if plan[1].order<2 then assert(d.last[#d.last].status=="cancelled");cancelled=cancelled+1
        else assert(d.last[#d.last].status=="unclear");unclear=unclear+1 end
    elseif class==3 then
        assert(delta==0 and v.status=="aggregate" and v.gain==points and v.units==units and not v.positive)
        groups=groups+1;actions=actions+size
    else
        assert(delta==1 and v.status=="resolved" and v.gain==points and v.units==units)
        singles=singles+1
    end
end
assert(#d.last==64 and #d.series==32)
print("PASS seed 514031 1000 singles/aggregate/missing/cancelled/actions-in-groups",singles,groups,unclear,cancelled,actions)
start();j.finish();assert(endBatch().status=="unknown")
]=]
assert(loadstring(prefix..tests))()
