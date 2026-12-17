-- SPDX-License-Identifier: MIT
-- Use the same real catalog and passive API fixture as the B.1 tests.
local base=arg[0]:gsub("Verify514B2.lua","Verify514B1.lua")
local f=assert(io.open(base));local setup=f:read("*a"):match('^(.-)bench%("trainer17') or nil;f:close()
arg[3]="deDE"
local body=[=[
bags[2449]=2
-- Report only has aggregate color exclusions. Model two conflicting rows
-- among the otherwise eligible offers. Also exercise the unfiltered set.
local info=C_TradeSkillUI.GetRecipeInfo
local conflicts=true
C_TradeSkillUI.GetRecipeInfo=function(id)
    local r=info(id)
    if conflicts and (id==2332 or id==2334) then r.relativeDifficulty=3 end
    return r
end
if arg[2]=="trace" then
    local h=assert(io.open(dir.."/SkillPaths.lua"));local code=h:read("*a");h:close()
    code=code:gsub("local before=m.expansions","local incoming=#front;local before=m.expansions;m.acquisitions=0")
        :gsub("t.learn%[r.id%]=a","m.acquisitions=m.acquisitions+1;t.learn[r.id]=a")
        :gsub("front={}%s+for _,k","print('TRACE',at,incoming,#candidates,m.expansions-before,#nextList,m.expansions,m.acquisitions);front={} for _,k")
    assert(loadstring(code))("Trace",app)
end
GetTrainerServiceSkillReq=function(i)return prof,skills[pos(i)],i<=7 end
local function run(kind)
    npc=kind=="vendor" and 3348 or 3347
    A.visit=kind and A.scan(kind) or nil
    collectgarbage();local h=gcinfo()
    local m,t=solve()
    local peak=gcinfo();collectgarbage()
    local b=m.best
    print("CASE",kind or "base",#m.page.rows,#m.ordered,b.target,b.cash,m.expansions,m.compared,t.elapsed*1000,t.blocks,t.p50*1000,t.p95*1000,t.peak*1000,h,peak,gcinfo()-h)
    if kind=="trainer" and conflicts and m.stages then
        assert(m.reference.target==85 and m.reference.cash==34 and m.first==10)
        assert(m.seedWork+m.searchWork==m.expansions and m.complete and not m.optimal)
        assert(b.segments[1].recipe==7183 and b.segments[1].crafts==10)
        print("FIRST",m.first,m.firstTime*1000)
    end
    if kind=="trainer" and m.stages then
        for _,s in ipairs(m.stages) do print("STAGE",s.at,s.incoming,s.recipes,s.offers,s.generated,s.merged,s.kept,s.work,s.quota,s.trim or 0,s.attempts,s.unlocks) end
    end
    for _,s in ipairs(b.segments)do print(s.recipe,s.crafts) end
    if kind=="trainer" and (arg[2]=="legacy" or arg[2]=="trace") then
        assert(#b.segments==3 and b.segments[1].recipe==2329 and b.segments[2].recipe==7183 and b.segments[2].crafts==6 and b.segments[3].recipe==2329)
        assert(b.target==83 and b.cash==67 and m.expansions==1600 and m.compared==0)
    else
        assert(b.target==85 and b.cash==(kind=="vendor" and 40 or 34) and b.learning==0)
    end
end
if arg[2]=="replay" then
    npc=3348
    CraftDejaForeverAHPhaseFiveTests={skillVisits={vendor={rows=A.scan("vendor").rows}}}
    for _,kind in ipairs({"closed","trainer","closed","vendor","closed"}) do
        npc=kind=="vendor" and 3348 or 3347
        A.visit=kind~="closed" and A.scan(kind) or nil
        local m,t=solve()
        local b=m.best
        assert(m.complete and b.target==85 and #b.segments==1 and b.segments[1].recipe==7183 and b.learning==0)
        if app.skillChance then assert(m.forecast.status=="unknown" and not m.forecast.mean) end
        if kind=="vendor" then
            local q=b.lines[3371].quote
            assert(b.capital==40 and q.vendorPacks==2 and q.vendorRemainder==4)
        else assert(b.unpriced and not b.capital and b.missingUnits==6) end
        if kind=="trainer" then assert(m.expansions==610 and m.compared==24 and m.first==10) end
        print("PASS B2 observed-input model",kind,m.expansions,b.target,b.capital)
    end
    return
end
if arg[2]=="bench" or arg[2]=="legacy" then
    for i=1,15 do run("trainer") end
    return
end
run();run();run("trainer");run();run("vendor")
CraftDejaForeverAHPhaseFiveTests={skillVisits={vendor={rows=A.visit.rows}}}
A.visit=nil
local closed=solve()
assert(closed.complete and closed.best.target==85 and closed.best.unpriced and not closed.best.capital
    and closed.best.missingUnits==6 and closed.prices[3371].vendorState=="historical")
print("PASS closed vendor, 6 missing, payment unknown")
CraftDejaForeverAHPhaseFiveTests=nil
if not arg[2] then
    conflicts=false
    run("trainer")
    for _,mode in ipairs({"value","cash","few","reliable"}) do
        for _,reserved in ipairs({0,16}) do
            local page=app.skillData.page(171)
            local src=P.inputs(171,{[2447]=reserved})
            local read=src.read
            src.read=function(id)
                local p=read(id)
                p.curve=app.profit.skillCurve({rows={{quantity=200,unitCopper=20}}})
                p.reason=nil
                return p
            end
            local t=P.job(page,85,mode,src)
            while not t.step(os.clock) do end
            local m=assert(t.result,t.error)
            assert(m.complete and m.reference and m.reference.target==85 and m.expansions<=1600)
            assert(m.reference.capital and not m.best.unknown)
            if reserved>0 then assert((m.best.lines[2447] or {}).owned==0 or not m.best.lines[2447]) end
        end
    end
    print("PASS unfiltered trainer, current prices, reservations and four modes")
end
]=]
assert(loadstring(assert(setup)..body))()
