-- SPDX-License-Identifier: MIT
-- Lua 5.1. Input: Build-71139 Shared UI directory, Alpha.3 checkout, Alpha.4 checkout.
-- Reuse the independent review's fixture and its unmodified Blizzard UI methods.
local ui,baseline,candidate=assert(arg[1]),assert(arg[2]),assert(arg[3])
local function read(path)
    local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close()
    return s:gsub("\r\n","\n")
end
local function fixtureFor(root)
    local source=read(candidate.."/tools/verify_native_ah_02c.lua")
    local stop=assert(source:find("local function sent()",1,true))
    source=source:sub(1,stop-1):gsub('loadModule%("src/', 'loadModule(root.."/src/')
    local chunk=assert(loadstring(source.."\nreturn fixture","independent review fixture"))
    setfenv(chunk,setmetatable({root=root,arg={ui}},{__index=_G}))
    local fixture=chunk()
    return function()
        local c=fixture()
        c.browse.searchStarted=false -- actual Reset contract in Build 71139
        return c
    end
end
local drop="AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED"
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local detail="COMMODITY_SEARCH_RESULTS_UPDATED"
local result="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local browse="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED"
local function key(id)
    return {itemID=id,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0}
end
local function tier(id)
    return {itemID=2840,auctionID=id,unitPrice=182,quantity=2,numOwnerItems=0,
        containsOwnerItem=false,containsAccountItem=false}
end
local function sent(build)
    local c=build();c.query();c.advance(2);assert(c.sends==1)
    return c
end
local function check(build)
    local check={}
    local c=build()
    c.browse:OnBrowseSearchStarted();assert(#c.browse.browseResults==0)
    c.query()
    if c.listener then
        c.advance(1.8);c.ready=false
        for _,name in ipairs({"QUEUED","SENT","RESPONSE_RECEIVED"}) do
            c.event("AUCTION_HOUSE_THROTTLED_MESSAGE_"..name)
        end
        c.ready=true;c.event(ready)
    end
    c.advance(2.1);check.C01=c.sends==0
    c=sent(build);c.app.nativeAHCommand("stop");c.shoppingFresh=true
    local copper,ore={id=2840,buy=2,name="Copper Bar",maxUnit=200},{id=2770,buy=4,name="Copper Ore",maxUnit=200}
    local offer=c.app.ahBuyStatus({rows={copper,ore}})
    check.C02=offer.id==2770 and offer.quantity==4 and not offer.disabled
    c=sent(build);local row=tier(91);row.containsAccountItem="false";row.containsOwnerItem=nil
    c.data({row});check.C03=not c.report()
    c=sent(build)
    for _=1,30 do c.event(ready) end
    c.event(drop)
    local cache=c.app.character.nativeAHActiveTrace
    local a=cache and cache.attempt
    check.C04=a and a.started.code=="quiet" and a.sent.signal=="SendSearchQuery" and a.ended.signal==drop
        and a.readyCount==30 and #a.events<=16
    return check
end
local old,new=fixtureFor(baseline),fixtureFor(candidate)
local failing,passing=check(old),check(new)
for _,id in ipairs({"C01","C02","C03","C04"}) do
    assert(not failing[id] and passing[id],id)
    print(id.." Alpha.3=FAIL Alpha.4=PASS")
end
for _,suffix in ipairs({"QUEUED","SENT","RESPONSE_RECEIVED"}) do
    local c=new();c.query();c.advance(1.8);c.ready=false
    c.event("AUCTION_HOUSE_THROTTLED_MESSAGE_"..suffix);c.ready=true;c.event(ready);c.advance(1)
    assert(c.sends==0 and c.app.character.nativeAHActiveTrace.attempt.ended.code=="foreign")
end
local c=new();c.query();c.browse:OnBrowseSearchStarted();c.advance(2)
assert(c.sends==0 and c.app.character.nativeAHActiveTrace.attempt.ended.code=="busy")
c=sent(new);c.app.nativeAHYield("CraftDeja.purchase")
assert(c.app.character.nativeAHActiveTrace.attempt.ended.signal=="CraftDeja.purchase")
c=sent(new);c.app.nativeAHCommand("stop");c.shoppingFresh=true
local copper,ore={id=2840,buy=2,name="Copper Bar",maxUnit=200},{id=2770,buy=4,name="Copper Ore",maxUnit=200}
for _,rows in ipairs({{copper,ore},{ore,copper}}) do
    local offer=c.app.ahBuyStatus({rows=rows});assert(offer.id==2770 and offer.quantity==4 and not offer.disabled)
end
local offer=c.app.ahBuyStatus({rows={copper}})
assert(offer.id==2840 and offer.phase=="ah_wait" and offer.disabled)
c.app.purchasePending=function()return {id=2840,quantity=2,status="pending"} end
offer=c.app.ahBuyStatus({rows={ore,copper}})
assert(offer.id==2840 and offer.quantity==2 and offer.phase=="ah_wait")
print("Isolation: two plan orders, isolated-only fallback, pending, purchase yield")

for _,full in ipairs({true,false}) do
    c=sent(new);c.browseRows={{itemKey=key(2840)}}
    c.api.HasFullBrowseResults=function()return full end
    c.browse:OnEvent(browse)
    c.event(browse)
    assert(c.sends==1 and c.more==(full and 0 or 1) and not c.report())
    assert(c.app.character.nativeAHActiveTrace.attempt.ended.code~="done")
    print(("original 71139 UI, full=%s: CraftDeja sends=1, Blizzard RequestMore=%d, no report"):format(tostring(full),c.more))
end
c=sent(new);c.app.character.nativeAHActiveTrace={schema=1,report={tag="previous"}}
c.event(result,key(2912))
local a=c.app.character.nativeAHActiveTrace
assert(a.report.tag=="previous" and a.attempt.ended.identity=="2912/0/0/0")
c.chat={};c.app.nativeAHCommand("show active")
assert(not table.concat(c.chat,"\n"):find("Trace recorded"))
c.chat={};c.app.nativeAHCommand("log active")
assert(table.concat(c.chat,"\n"):find("2912/0/0/0"))
c=sent(new);c.advance(18)
assert(c.app.character.nativeAHActiveTrace.attempt.ended.code=="timeout")
c.query();c.advance(2);assert(c.sends==1)
print("History: mismatched key persisted, prior report retained, timeout and one-shot")

c=sent(new);local rows={}
for i=1,128 do rows[i]=tier(i) end
c.data(rows)
assert(c.reads==256 and c.report().count==128 and #c.report().sample==128)
print("Read budget: 128 rows, 256 getters across two passes")

local function measure(build)
    local results={}
    for i=1,7 do
        local f=sent(build)
        local before=#f.chat;local now=os.clock()
        for _=1,10000 do f.event(ready) end
        results[i]={ms=(os.clock()-now)*1000,chat=#f.chat-before}
    end
    table.sort(results,function(a,b)return a.ms<b.ms end)
    return results[4]
end
local previous,current=measure(old),measure(new)
assert(previous.chat==10000 and current.chat==0)
print(("10,000 Ready signals, median of 7: Alpha.3 %.1f ms/%d chat lines; Alpha.4 %.1f ms/%d chat lines")
    :format(previous.ms,previous.chat,current.ms,current.chat))
