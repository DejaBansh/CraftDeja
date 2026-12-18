-- SPDX-License-Identifier: MIT
-- Run with Lua 5.1 and the extracted test package. No game, transport or SavedVariables output.
local dir=assert(arg[1])
local app={}
assert(loadfile(dir.."/Market.lua"))("Model",app)
local function load(name) assert(loadfile(dir.."/"..name..".lua"))("Simulation",app) end
GetLocale=function()return "deDE" end
UnitFactionGroup=function()return "Horde" end
GetMoney=function()return 320 end
GetServerTime=function()return 5000 end
GetBuildInfo=function()return "1.60.1","71427","",16001 end
UnitLevel=function()return 10 end
for _,file in ipairs({"Economy","ProfitTest","VendorReagents","PriceStore","SkillSearch","SkillData","SkillPlan"}) do
    if file=="SkillPlan" and loadfile(dir.."/SkillAccess.lua") then load("SkillAccess") end
    if file=="SkillPlan" and loadfile(dir.."/SkillPaths.lua") then load("SkillPaths") end
    if file=="SkillPlan" and loadfile(dir.."/SkillChance.lua") then load("SkillChance");load("SkillAttempts") end
    if file=="SkillPlan" and loadfile(dir.."/SkillPolicy.lua") then load("SkillPolicy") end
    load(file)
end
if loadfile(dir.."/SkillResale.lua") then load("SkillResale");load("SkillSales") end
local P=app.skillPlan
local function row(id,a,b,material,out,n)
    return {id=id,name="Model "..id,required=a,yellow=b,green=b,gray=b,learned=true,ingredients=material,output=out,units=n}
end
local function sheet(rows,level,cap)
    return {skill=171,name="Model",level=level or 1,maximum=cap or 75,at=5000,rows=rows,nextRank="Trainer"}
end
local function supply(offers,wallet)
    return {read=function(id)
        local offer=offers[id] or {}
        local rows={}
        for _,q in ipairs(offer) do rows[#rows+1]={quantity=q[1],unitCopper=q[2]} end
        return {bags=offer.bags or 0,reserved=offer.held or 0,curve=#rows>0 and app.profit.skillCurve({rows=rows,updatedAt=5000}) or nil,
            reason=#rows==0 and "missing_price" or nil,vendor=offer.vendor}
    end,at=5000,money=wallet or 320}
end
local function run(s,goal,source,mode)
    local j=P.job(s,goal,mode or "value",source)
    while not j.step(os.clock) do end
    assert(not j.error,j.error)
    return j.result,j
end
local function best(...) return assert(run(...).best) end
local x,y,z=7101,7102,7103
local a=row(1,1,3,{[x]=1})
local b=row(2,1,3,{[y]=1},z,1)
local c=row(3,3,5,{[z]=1})
local page=sheet({a,b,c})
local goods={[x]={{1,1},{5,40}},[y]={{3,6}},[z]={{1,30},{2,90}}}
local model=run(page,5,supply(goods,9))
local win=model.best
assert(win.cash==12 and win.funds==3 and win.crafts==4 and win.lines[z].self==2 and win.segments[1].recipe==2)
assert(model.alt and model.alt.cash==13,model.alt and model.alt.cash)
print("MODEL path 1-3: 2 x B, 3-5: 2 x C, 2 intermediate, pay 12, alternative 13 (extra grey craft); cash gap 3")
-- Independent exhaustive unit-by-unit enumeration. No use of quote, engine or ledger.
local function oracle(g)
    local low=math.huge
    for i=0,3 do
        local n=(i%2)+math.floor(i/2)
        for extra=0,n do
        local sum=0
        for id,qty in pairs({[x]=n,[y]=2-n+extra,[z]=n-extra}) do
            for _,tier in ipairs(g[id]) do
                local taken=math.min(qty,tier[1]);sum=sum+taken*tier[2];qty=qty-taken
            end
            if qty>0 then sum=math.huge end
        end
        low=math.min(low,sum)
        end
    end
    return low
end
for _,p in ipairs({1,4,10,31,44,55,80,150}) do
    goods[y][1][2]=p
    assert(best(page,5,supply(goods)).cash==oracle(goods))
end
local fruit={[x]={{1,1},{5,100},bags=2,held=1}}
local shared=sheet({row(4,1,3,{[x]=1}),row(5,3,5,{[x]=1})})
local path=best(shared,5,supply(fruit))
assert(path.cash==201 and path.ticks==301*5 and path.lines[x].owned==1)
fruit[x].bags=1
assert(best(shared,5,supply(fruit)).cash==301) -- same skill after failed attempt
fruit[x][2][2]=50
assert(best(shared,5,supply(fruit)).cash==151)
fruit[x][2][1]=1
assert(best(shared,5,supply(fruit)).unpriced)
local pack={[x]={vendor={packCopper=17,packQuantity=5,unlimited=true,updatedAt=1}}}
path=best(shared,5,supply(pack))
assert(path.cash==17 and path.ticks==68 and path.lines[x].quote.vendorRemainder==1)
local gray=row(6,1,2,{[y]=1},z,2)
local batch=sheet({gray,row(7,3,6,{[z]=1})},3)
goods[y][1][2]=3
path=best(batch,6,supply(goods))
assert(path.cash==6 and path.crafts==5 and path.remaining[z]==1)
gray.ingredients={[z]=1}
assert(run(batch,6,supply(goods)).cycle and best(batch,6,supply(goods)).cash==210)
a.learned=false;b.learned=nil
assert(run(page,5,supply(goods)).reason=="gap")
a.learned=true;b.learned=true
assert(run(sheet({a},75),80,supply(goods)).reason=="rank")
assert(run(sheet({gray},3),5,supply(goods)).reason=="gap")
local colors=sheet({a,b})
a.yellow=1;a.green=2
local both={[x]={{10,2}},[y]={{10,20},bags=2}}
assert(best(colors,3,supply(both)).risk==452)
assert(best(colors,3,supply(both),"reliable").risk==0)
assert(best(colors,3,supply(both),"cash").cash==0)
assert(best(batch,6,supply(goods),"few").crafts==3)
local cancel=P.job(page,5,"value",supply(goods))
assert(not cancel.step((function()local n=0;return function()n=n+.002;return n end end)()))
cancel.cancel();assert(cancel.step(os.clock) and not cancel.result and run(page,5,supply(goods)).best)
local example=supply({[x]={{1,10}},[y]={{2,50}}},10)
example.scope="fixture/Horde"
local opt=best(sheet({row(8,1,2,{[x]=1},y,2)}),2,example)
assert(opt.sale==96 and opt.cash==10 and opt.funds==0)
print("PASS exhaustive 8 schedules, phases, depth, inventory, reserved, money, pack, cycle, rank, eligibility, colors, cancel/restart")
local o={scope="fixture",at=4900,build="71427",items={},source="replicate"}
local root={schema=1,records={},overview=o}
CraftDejaForeverAHPhaseFivePrices=root
app.resolveMarket=function() return "fixture" end
local stock={[765]=26,[2447]=16,[3371]=4}
app.bagCount=function(id) return stock[id] or 0 end
local function tier(id,p,n)
    local key=id.."/5/0/0"
    local idx="fixture\n"..key
    o.items[key]={id=id}
    local r=root.records[idx] or {build=o.build,itemID=id,itemKey=key,scope="fixture",source="forever_native_diagnostic",
        updatedAt=4960,quantity=0,rows={},clientFull=true}
    r.rows[#r.rows+1]={auctionID=#r.rows+1,unitCopper=p,quantity=n,containsAccount=false,containsOwner=false,ownerQuantity=0}
    r.quantity=r.quantity+n
    root.records[idx]=r
end
for line in io.lines("tools/forever-ah-phase2/Replay511.txt") do
    local id,p,n=line:match("^(%d+) (%d+) (%d+)")
    if id then tier(tonumber(id),tonumber(p),tonumber(n)) end
end
local elixir=sheet({row(7183,1,95,{[765]=1,[2447]=1,[3371]=1})})
for _,case in ipairs({{1,0},{4,0},{5,17},{21,173},{22,194},{26,295},{27,334}}) do
    local r=best(elixir,1+case[1],P.inputs(171,{}))
    assert(not r.unpriced and r.cash==case[2],case[1].." = "..r.cash)
    assert(r.funds==math.max(0,case[2]-320))
end
print("REPLAY 511 price tiers / model skill 1: 0 0 17 173 194 295 334, max 26")
-- Two actual catalog recipes. Controlled inventory, skill and modeled offers.
local book={skill=171,level=23,maximum=75,at=5000,values={[7183]=true,[2331]=true},observed={}}
app.learningProfile=function()return {pages={[171]=book}} end
local examplePage=app.skillData.page(171)
local basket={[765]={{10,18},bags=1},[2447]={{10,21},bags=1},[785]={{10,10}},
    [3371]={vendor={packCopper=17,packQuantity=5,unlimited=true,updatedAt=5000}}}
local demo=run(examplePage,28,supply(basket))
local winner=demo.best
assert(winner.steps[1].cash+winner.steps[2].cash==149 and winner.steps[1].ticks+winner.steps[2].ticks==188*5)
assert(winner.cash==149 and winner.ticks==188*5 and demo.alt.cash==157)
assert(winner.segments[1].recipe==7183 and winner.segments[1].to==25 and winner.segments[2].recipe==2331)
assert(winner.lines[3371].quote.vendorPacks==1 and winner.lines[785].buy==3)
local optimum=math.huge
for gain=0,3 do optimum=math.min(optimum,(4-gain)*18+4*21+gain*10+17) end
assert(optimum==winner.cash)
print("CATALOG MODEL 23-25 7183 x2 / 25-28 2331 x3 | 765 x1 + 2447 x4 + 785 x3 + 3371 x5 = 149 cash, value 188. Alternative 157.")
local key="765/5/0/0"
local original=root.records["fixture\n"..key]
if app.clientBuild then
    local book=app.newNativeAHPriceStore(root)
    original.build=nil
    assert(select(2,book.inspect("fixture",key,5000))=="price_build_unknown")
    original.build="71542"
    assert(select(2,book.inspect("fixture",key,5000))=="price_build_unknown")
    original.build=o.build
    assert(book.inspect("fixture",key,5000))
end
original.updatedAt=4200
assert(P.inputs(171,{}).read(765).reason=="stale")
original.updatedAt=4960
o.items["765/6/0/0"]={id=765}
assert(P.inputs(171,{}).read(765).reason=="variant")
o.items["765/6/0/0"]=nil
o.singles={[765]={}}
assert(P.inputs(171,{}).read(765).reason=="multi_price_unknown")
o.singles=nil
o.scope="other"
assert(not P.inputs(171,{}).read(765).curve)
o.scope="fixture"
root.records["fixture\n"..key]=nil
local missing=run(elixir,28,P.inputs(171,{}))
assert(missing.best.unpriced and #missing.scan==1)
app.learningProfile=function()return {pages={[171]={level=1,at=5000}}} end
P.pending=missing
local ids={}
assert(P.extend({expected={},overview=o},ids,"fixture",5000,function()end))
assert(#ids==1 and ids[1]==765)
assert(not P.extend({expected={},overview=o},{},"other",5000,function()end))
o.build="71346"
assert(not P.inputs(171,{}).read(2447).curve)
o.build="71427"
print("PASS native scope, key, variant, multi, age, absent, focused queue binding")
-- Optional local projection of a private report. Only compare the two recorded
-- recipe routes with matching observations, balances and item keys.
if arg[2] and arg[2]~="-" then
    local expected={[765]="765/5/0/0 | Neu | 1797382373",[785]="785/10/0/0 | Neu | 1797382370",[2447]="2447/5/0/0 | Neu | 1797382371"}
    local items,mode,current,proof={},nil,nil,{}
    local times={reliable=1797382436,value=1797382474,cash=1797382604,few=1797382623}
    for l in io.lines(arg[2]) do
        local id=tonumber(l:match("^(%d+)/"))
        if expected[id] and l==expected[id].." | recent_observation | forever_native_diagnostic | unverified" then
            items[id]={};current=items[id]
        elseif current then
            local unit,n=l:match("^%d+ | (%d+) | (%d+) | 0 | false")
            if unit then current[#current+1]={tonumber(n),tonumber(unit)} else current=nil end
        end
        local key,stamp=l:match("^Skill | 171 | 75 | 150 | 85 | (%a+) | scenario | Forever/3/Normal/Horde | (%d+) | 99720 |")
        if key and times[key]==tonumber(stamp) then mode=key;proof[key]={}
        elseif mode and l:find("ENDE skill",1,true) then mode=nil
        elseif mode then
            local entry=proof[mode]
            local ticks,cash=l:match("^Skill | cost | (%d+) | fifths | (%d+) | 0 | 10")
            if ticks then entry.ticks=tonumber(ticks);entry.cash=tonumber(cash) end
            local spell=l:match("^Skill | step | 75 | 85 | (%d+) | 10")
            if spell then entry.id=tonumber(spell) end
            local item,bags=l:match("^Skill | item | (%d+) | [^|]+ | [^|]+ | [^|]+ | 10 | (%d+) | 0 |")
            if item then assert((stock[tonumber(item)] or 0)==tonumber(bags));entry[tonumber(item)]=true end
        end
    end
    for id in pairs(expected) do assert(#items[id]>0);items[id].bags=stock[id] or 0 end
    items[3371]={bags=4,vendor=basket[3371].vendor}
    book.level,book.maximum=75,150
    app.learningProfile=function()return {pages={[171]=book}} end
    for _,k in ipairs({"reliable","value","cash","few"}) do
        local entry=assert(proof[k])
        local m=run(app.skillData.page(171),85,supply(items,99720),k)
        local b=m.best
        for id in pairs(b.lines) do assert(entry[id],id) end
        print(("REPLAY 513 recorded inputs %s %d value %.1f paid %d"):format(k,b.segments[1].recipe,b.ticks/5,b.cash))
        assert(m.complete and #b.segments==1 and b.segments[1].recipe==entry.id and b.ticks==entry.ticks and b.cash==entry.cash,k)
    end
end
-- Catalog benchmark, same generated prices and timers on the two extracted packages.
if arg[3]=="scale" then
    local metrics={}
    for _,prof in ipairs({171,164,165,197,202,185,333}) do
        for _,n in ipairs({10,25,50,100}) do
            local page={skill=prof,level=50,maximum=150,values={},proof={},gaps={},observed={}}
            for id in pairs(app.catalog[prof]) do page.values[id]=true end
            app.learningProfile=function()return {pages={[prof]=page}} end
            local src={synthetic=true,build="71427",at=5000,money=1000000,read=function(id)
                local npc=id%2==0 and {id=id,build="71427",at=5000,unit=id%17,source="fixture",available=true,plain=true}
                return {bags=0,npc=npc,curve=app.profit.skillCurve({rows={{unitCopper=1+id%50,quantity=5000}}})}
            end}
            collectgarbage()
            local start=gcinfo()
            local times,blocks={},{}
            local visited,cut,hits,budget,complete,effort=0,0,0,0,0,0
            for i=1,5 do
                local m,j=run(app.skillData.page(prof),50+n,src,arg[4])
                times[i]=j.elapsed*1000
                for _,dt in ipairs(j.durations) do blocks[#blocks+1]=dt*1000 end
                complete=complete+(m.complete and 1 or 0)
                visited=visited+m.expansions
                cut=cut+m.discarded
                hits=hits+m.merged
                budget=budget+(m.expansions==1600 and 1 or 0)
                effort=effort+times[i]
                assert((m.totalExpansions or m.expansions)<=1600)
            end
            local temp=gcinfo()
            collectgarbage()
            table.sort(times);table.sort(blocks)
            print("SCALE",prof,n,#blocks,times[3],effort,blocks[math.ceil(#blocks/2)],blocks[math.ceil(#blocks*.95)],
                blocks[#blocks],visited,cut,hits,budget,complete,start,temp,gcinfo())
        end
    end
    print("PASS 28 scale inputs x 5")
    return
end
for _,prof in ipairs({171,164,165,197,202}) do
    local sheet={skill=prof,level=50,maximum=150,values={},proof={},gaps={},observed={}}
    for id in pairs(app.catalog[prof]) do sheet.values[id]=true end
    app.learningProfile=function()return {pages={[prof]=sheet}} end
    local src={read=function(id)return {bags=0,curve=app.profit.skillCurve({rows={{unitCopper=1+id%50,quantity=5000}}})} end}
    collectgarbage("collect")
    local initial=collectgarbage("count")
    local start=os.clock()
    local catalog=app.skillData.page(prof)
    local m,j=run(catalog,125,src)
    local finish,peak=os.clock(),collectgarbage("count")
    assert(m.best,prof)
    if app.skillChance then assert(m.forecast.status=="unknown") end
    if j.durations then print(("TIMING %d %.1f %.1f %.1f"):format(prof,j.durations[math.ceil(#j.durations*.5)]*1000,j.p95*1000,j.peak*1000)) end
    if m.schema then
        assert(m.best.target==125 and m.expansions<=1600)
        print(("WORK %d p95 %.2f ms | %d expansions | width %d quota %d depth %d | %.1f ms active"):format(
            prof,j.p95*1000,m.expansions,m.cuts.width or 0,m.cuts.expansions or 0,m.cuts.depth or 0,j.elapsed*1000))
    end
    collectgarbage("collect")
    print(("MODEL %d all learned %d rows 50-%d | %d blocks %.1f ms incl projection peak %.1f ms | heap %.0f KiB, delta %.0f, retained %.0f"):format(
        prof,#catalog.rows,m.best.target,j.blocks,(finish-start)*1000,j.peak*1000,peak,peak-initial,collectgarbage("count")-initial))
end
