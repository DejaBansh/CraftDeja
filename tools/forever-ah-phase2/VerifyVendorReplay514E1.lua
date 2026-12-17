-- SPDX-License-Identifier: MIT
-- Extension of the existing client fixture. No access to real player files.
-- lua VerifyVendorReplay514E1.lua addon output.lua deDE cold|compare [extra]
local f=assert(io.open(arg[0]:gsub("VerifyVendorReplay514E1.lua","Verify514B1.lua"),"rb"))
local code=f:read("*a");f:close()
local replay=[=[
local counts=J.counts
local modern=J.compact~=nil
local cold=arg[7]=="cold"
local extra=tonumber(arg[5]) or 0
local cached,requests,reads,hits,checks=true,0,0,0,0
local function resetMarket()
    npc=3348;level=78;money=99680
    bags[765],bags[2447],bags[3371],bags[5997]=18,8,6,16
end
drain();panel:Hide();resetMarket()
visit("MERCHANT_SHOW");drain();visit("MERCHANT_CLOSED");drain()
C_Item.IsItemDataCachedByID=function(id)
    checks=checks+1
    if id==5997 and not cached then return false end
    hits=hits+1
    return true
end
C_Item.RequestLoadItemDataByID=function(id)
    assert(id==5997);requests=requests+1
end
C_Item.GetItemInfo=function(id)
    reads=reads+1
    -- All other quotes are artificial. No AH quote is supplied.
    return "Model","|cffffffff|Hitem:"..id.."::::::::12:::::::|h[Model]|h|r",
        1,5,1,"Consumable","Elixir",20,"INVTYPE_NON_EQUIP_IGNORE",1,id==5997 and 5 or 1,0,0,0,0,nil,false,""
end
local peak=0
local function done()
    drain()
    local t=tonumber(plan():match("blocks | %d+ | [^|]+ | ([%d.]+)"))
    peak=math.max(peak,assert(t))
    assert(counts.failed+counts.cancelled+counts.nativeSends==0 and #queue==0)
end
C.goal(171,85);app.captureLearning("skill");app.skillView.captured();drain()
assert(counts.started==0)
app.skillView.show();done();assert(counts.completed==1)
expect("trigger | initial")
if modern then expect("npc | 5997 | vendor_closed") end
for i=1,4 do click(353,37);done() end
expect("resale | profit")
for i=1,9 do click(555,518);done() end
assert(counts.completed==14)
cached=not cold
visit("MERCHANT_SHOW");done()
if cold then
    expect("npc | 5997 | item_cache_missing");assert(requests==1)
    cached=true
    for i=1,50 do emit("ITEM_DATA_LOAD_RESULT",5997,true) end
    done();assert(requests==1 and counts.npcLoaded==1)
    expect("trigger | item_ready")
else
    click(575,37);done()
end
assert(counts.completed==16,counts.completed)
local each=checks
click(575,37);done()
each=checks-each
expect("payment | 20 | false | 0")
if modern then
    expect("npc | 5997 | accepted | cached | true | stack | 20 | equip | INVTYPE_NON_EQUIP_IGNORE | bind | 0 | field11 | 5")
    expect("npc_inventory | 5997 | bags_separate | 80 | planned | 35 | combined_only | 115")
    expect("npc_flow | incremental | 35 | cash_difference | 15 | not_profit | true")
    expect("lower_bound | true")
    local before=checks
    local model=solve(7183,"profit")
    local b=model.best
    local n=0
    for k in pairs(model.prices) do n=n+1 end
    assert(n==checks-before and n==4,"duplicate item reads")
    assert(b.capital==20 and b.funds==0 and b.resale.net==35 and b.resale.open and not b.resale.cost)
    assert(b.crafts==7 and b.lines[3371].buy==1 and b.lines[3371].quote.vendorPacks==1)
    assert(b.lines[3371].quote.vendorQuantity==5 and b.lines[3371].quote.vendorRemainder==4)
    click(tabX(5),161)
    local text=""
    local pages=tonumber(panel.num.text:match("(%d+)$"))
    for i=1,pages do click(20,435) end
    for i=1,pages do
        tab(5,i)
        for _,w in ipairs(panel.rows) do text=text..(w.text or "").."\n" end
        click(151,435)
    end
    for _,word in ipairs(de and {"Zur Verwertung geplant 7","Bereits in Taschen 16","kein Gewinnbeleg"} or
        {"Planned for sale 7","Already in bags 16","not realized profit"}) do
        assert(text:find(word,1,true),word..text:sub(-650))
    end
    click(tabX(1),161)
end
visit("MERCHANT_CLOSED");done()
if modern then expect("npc | 5997 | vendor_closed") end
visit("MERCHANT_SHOW");done()
stock=10;visit("MERCHANT_UPDATE");done()
click(575,37);done()
assert(counts.completed==21,counts.completed)
local function history()
    local n,bytes=0,0
    for _,block in ipairs(J.active.compact or {}) do
        assert(#block==1 and #block[1]<1024)
        n=n+tonumber(block[1]:match("|runs=(%d+)"))
        bytes=bytes+#block[1]
    end
    if modern then
        assert(n+(counts.compactLostPlans or 0)==counts.completed and #J.active.compact<=48)
        assert(J.active.compact[1][1]:find("|plans=1-",1,true))
        assert(J.active.compact[#J.active.compact][1]:find("-"..counts.completed.."|",1,true))
        assert(counts.plansRotated==counts.completed-16)
    end
    print("history",counts.completed,n,#(J.active.compact or {}),bytes,counts.compactLostPlans or 0,counts.compactMerged or 0)
end
history()
-- Separate the fixture's deterministic 200 us ticks from actual host timing.
local stepTime,maxTime,nested=0,0,0
local oldJob=P.job
P.job=function(...)
    local t=oldJob(...)
    local step=t.step
    t.step=function(...)
        local begin=os.clock()
        local result=step(...)
        local dt=os.clock()-begin
        maxTime=math.max(maxTime,dt)
        stepTime=stepTime+dt
        nested=nested+1
        return result
    end
    return t
end
local start=checks
local us=counts.activeUs
local blocks=counts.blocks
bench("strategy and manual",extra>0 and extra or 1,function()
    if extra==0 then return end
    if (counts.completed-21)%4<2 then click(575,37) else click(353,37) end
    done()
end)
assert(counts.completed==21+extra and counts.nativeSends==0 and #queue==0)
if extra>0 then
    assert((checks-start)==each*extra)
    history()
    print("extra",extra,"checks",checks-start,"perPlan",each,"activeUs",counts.activeUs-us,"blocks",counts.blocks-blocks,"simulatedPeakMs",peak)
    print("HOST step_ms",stepTime*1000,"steps",nested,"maxStepMs",maxTime*1000)
end
assert(hits==checks-(cold and 1 or 0))
panel:Hide()
if modern then
    local snapshot=P.inputs(171,{})
    assert(snapshot.valid())
    npc=12345
    assert(not snapshot.valid() and P.inputs(171,{}).read(5997).npcStatus=="vendor_changed")
    npc=3348;now=now+601
    assert(P.inputs(171,{}).read(5997).npcStatus=="vendor_stale")
    now=now-601
    local guid=UnitGUID
    UnitGUID=function(kind) if kind=="player" then return "other" end return guid(kind) end
    assert(P.inputs(171,{}).read(5997).npcStatus=="vendor_owner_mismatch")
    UnitGUID=guid
    visit("MERCHANT_CLOSED");drain()
    assert(P.inputs(171,{}).read(5997).npcStatus=="vendor_closed")
    assert(counts.completed==21+extra and #queue==0)
end
visit("PLAYER_LOGOUT");drain()
local session=J.active
assert(#session.plans==16 and session.summary and #queue==0)
local out=assert(io.open(output,"wb"))
out:write('CraftDejaForeverAHPhaseFiveTests = {\n')
for _,k in ipairs({"header","plans","trainer","vendor","errors","actions","history","craft","sales","compact"}) do
    for _,block in ipairs(session[k] or {}) do
        for _,line in ipairs(block) do out:write(string.format("%q,\n",line)) end
    end
end
out:write('["summary"] = "'..session.summary..'",\n}\n')
out:close()
print("PASS synthetic",locale,counts.completed,"hits/checks",hits,checks,"info (incl. merchant)",reads,"requests",requests)
]=]
arg[7],arg[4]=arg[4],"phaseD"
local toc=assert(io.open(arg[1].."/CraftDejaForeverAHPhaseFive.toc"))
local version=assert(toc:read("*a"):match("## Version: ([^%s]+)"));toc:close()
code=code:gsub('1%.0%.0%-phase5%.14B%.1',version,1)
local patched,n=code:gsub("        local counts=J.counts",function()return "        do\n"..replay.."\nreturn end\n" end,1)
assert(n==1)
assert(loadstring(patched,"@model"))()
