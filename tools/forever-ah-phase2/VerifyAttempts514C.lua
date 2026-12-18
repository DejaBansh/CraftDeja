-- SPDX-License-Identifier: MIT
-- Simulated event delivery on the packaged modules. No actual player data.
local dir=arg[1]
local app={}
assert(loadfile(arg[1].."/Market.lua"))("Model",app)
local function load(k)assert(loadfile(dir.."/"..k..".lua"))("Simulation",app) end
GetLocale=function()return "enUS" end
local build,owner,level,maximum,bonus,epoch="71427","model",75,150,0,1
local now=0
GetBuildInfo=function()return "1.60.1",build,0,16001 end
UnitGUID=function()return owner end
GetServerTime=function()return 1000+math.floor(now) end
ProfessionsFrame={IsShown=function()return true end}
local bags={[765]=1000000,[2447]=1000000,[3371]=1000000,[5997]=0,[2454]=0}
C_Item={GetItemCount=function(id)return bags[id] end}
local function product(id)return id==7183 and 5997 or 2454 end
C_TradeSkillUI={
    GetBaseProfessionInfo=function()return {professionID=171,skillLevel=level,maxSkillLevel=maximum,sourceCounter=epoch,skillModifier=bonus} end,
    GetRecipeInfo=function(id)return {recipeID=id,learned=true,relativeDifficulty=2,numSkillUps=1,canSkillUp=true} end,
    GetRecipeSchematic=function(id)
        local slots={}
        for _,k in ipairs({765,2447,3371}) do slots[#slots+1]={required=true,reagentType=1,quantityRequired=1,reagents={{itemID=k}}} end
        return {recipeID=id,outputItemID=product(id),recipeType=1,quantityMin=1,quantityMax=3,reagentSlotSchematics=slots}
    end}
local tasks={}
C_Timer={NewTimer=function(delay,fn)
    local t={at=now+delay,fn=fn,Cancel=function(self) self.off=true end}
    tasks[#tasks+1]=t;return t
end}
local function advance(dt)
    local untilAt=now+dt
    while true do
        local nextIndex
        for i=#tasks,1,-1 do
            if tasks[i].off then table.remove(tasks,i) end
        end
        for i,t in ipairs(tasks) do if t.at<=untilAt and (not nextIndex or t.at<tasks[nextIndex].at) then nextIndex=i end end
        if not nextIndex then break end
        local t=table.remove(tasks,nextIndex)
        now=t.at;t.fn()
    end
    now=untilAt
end
load("Economy");load("ProfitTest");load("SkillData");load("SkillAccess");load("SkillChance");load("SkillAttempts")
local j,A=app.skillSession,app.skillAttempts
j.start("model")
local event=A.event
local n,cast,id=0
local function start(spell)
    n=n+1;cast="test"..n;id=spell or 7183
    event("TRADE_SKILL_CRAFT_BEGIN",id)
    event("UNIT_SPELLCAST_START","player",cast,id)
    event("UNIT_SPELLCAST_START","player",cast,id)
end
local function done()
    event("UNIT_SPELLCAST_SUCCEEDED","player",cast,id)
    event("UNIT_SPELLCAST_SUCCEEDED","player",cast,id)
end
local function make(g,q)
    q=q or 1
    for _,k in ipairs({765,2447,3371}) do bags[k]=bags[k]-1 end
    bags[product(id)]=bags[product(id)]+q
    event("BAG_UPDATE_DELAYED")
    level=level+g
    event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=product(id),quantity=q})
end
local root=CraftDejaForeverAHPhaseFiveTests
local field=A.busy and "skillSeries" or "skillTrials"
local function last(status)
    advance(61)
    local list=root[field].last
    local x=list[#list]
    assert(x.status==status,x.status.." "..x.reason.." vs "..status)
    assert(#tasks==0)
    return x
end
event("UNIT_SPELLCAST_START","target","x",7183)
event("UNIT_SPELLCAST_START","player","y",999999)
event("TRAINER_SHOW");event("MERCHANT_SHOW");event("BAG_UPDATE_DELAYED")
assert(not root[field] and not next(tasks))
start();done();make(0)
assert(last("unchanged").gain==0)
done();assert(#root[field].last==1)
start();make(1);event("UNIT_SPELLCAST_STOP","player",cast,id);done()
assert(last("gain").gain==1)
start(2329);done();advance(.2);make(2,3)
local multi=last("gain");assert(multi.gain==2 and multi.quantity==3 and multi.recipe==2329)
start();done();make(0);advance(.35);level=level+1;event("SKILL_LINES_CHANGED")
assert(last("gain").gain==1)
start();done();make(0);advance(.75);level=level+1;last("unclear")
start();done();last("unclear")
start();event("UNIT_SPELLCAST_INTERRUPTED","player",cast,id);last("cancelled")
start();event("UNIT_SPELLCAST_FAILED","player",cast,id);last("failed")
start();last("unclear")
start();event("TRADE_SKILL_CLOSE");done();last("unclear")
start();maximum=225;done();make(0);last("unclear");maximum=150
level=maximum;start();make(0);done();last("unclear");level=75
start();owner="other";done();make(1);last("unclear");owner="model"
start();build="other";done();make(1);last("unclear");build="71427"
start();epoch=epoch+1;done();make(1);last("unclear")
start();bonus=1;done();make(1);last("unclear");bonus=0
start();done();make(1);event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=5997,quantity=3});last("unclear")
start();start();done();make(1);last("unclear")
event("UNIT_SPELLCAST_SUCCEEDED","player","reverse",7183)
event("UNIT_SPELLCAST_START","player","reverse",7183);last("unclear")
event("TRADE_SKILL_CRAFT_BEGIN",7183);advance(5);assert(j.counts["craft.begin_only"]==1)
local d=root[field]
assert(d.totals.gain==3 and d.totals.unchanged==1 and d.totals.cancelled==1 and d.totals.failed==1)
local function lookup()
    return A.lookup({skill=171,start=75,cap=150,page={modifier=0}},{id=7183,output=5997,points=1,canSkillUp=true},75,"green")
end
local sample=lookup()
assert(sample.k==1 and sample.n==2 and not sample.dist)
local gain=d.totals.gain
for i=1,10 do start();done();make(1);advance(.6) end
last("gain");assert(d.totals.gain==gain+10)
start();done();make(0);advance(.1);start();event("UNIT_SPELLCAST_INTERRUPTED","player",cast,id)
last("cancelled");assert(d.totals.unchanged==1)
start();event("PLAYER_LEAVING_WORLD");last("unclear")
j.finish();load("SkillAccess");load("SkillAttempts")
j,A=app.skillSession,app.skillAttempts;event=A.event;j.start("model")
assert(d.totals.gain==13)
if A.busy then assert(lookup().n==2 and not lookup().dist) else assert(not lookup()) end
for _,bad in ipairs({false,"broken",{schema=1},{schema=999}}) do
    root[field]=bad
    start();done();make(0);advance(61)
    assert(root[field]==bad and not lookup())
end
root[field]=d
print("PASS cast, materials, series, delayed events, identity, interruption, duplicates, restart, malformed DB")
local function bench(name,k,fn)
    collectgarbage();local mem=gcinfo()
    local t=os.clock()
    for i=1,k do fn() end
    local avg=(os.clock()-t)*1000/k
    local peak=gcinfo();collectgarbage()
    print("MODEL",name,k,avg,mem,peak,gcinfo())
    assert(#tasks==0)
end
bench("idle",10000,function() advance(10) end)
bench("burst100",1000,function() for i=1,100 do event("BAG_UPDATE_DELAYED") end end)
local function single()start();done();make(0);advance(2) end
bench("action",1000,single)
bench("series10",100,function()for i=1,10 do single() end end)
bench("rotate",600,function()epoch=epoch+1;bonus=bonus+1;single()end)
assert(#d.last==64 and #d.keys==512 and #j.active.craft==64)
print("PASS bounded history, no timer left")
