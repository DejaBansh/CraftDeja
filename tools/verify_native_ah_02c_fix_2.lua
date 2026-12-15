-- SPDX-License-Identifier: MIT
-- Lua 5.1: Build-71139 Shared UI, Alpha.4 checkout, Alpha.5 checkout.
local ui,oldRoot,newRoot=assert(arg[1]),assert(arg[2]),assert(arg[3])
local function read(path)
    local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close()
    return s:gsub("\r\n","\n")
end
local function fixtureFor(root)
    local source=read(newRoot.."/tools/verify_native_ah_02c.lua")
    local finish=assert(source:find("local function sent()",1,true))
    source=source:sub(1,finish-1):gsub('loadModule%("src/', 'loadModule(root.."/src/')
    local chunk=assert(loadstring(source.."\nreturn fixture, key, tier","independent review fixture"))
    setfenv(chunk,setmetatable({root=root,arg={ui}},{__index=_G}))
    local fixture,key,tier=chunk()
    local function build()
        local c=fixture()
        c.browse:Reset()
        c.api.HasFullBidResults=function() return c.bidsFull~=false end
        local env=getfenv(c.app.nativeAHCommand)
        local registered={}
        local original=env.CreateFrame
        env.CreateFrame=function(...)
            local frame=original(...)
            function frame:RegisterEvent(name)
                if c.rejectEvent==name then return false end
                registered[name]=true;return true
            end
            frame.RegisterUnitEvent=frame.RegisterEvent
            function frame:UnregisterAllEvents() registered={} end
            return frame
        end
        function c.emit(event,...)
            if registered[event] then c.event(event,...);return true end
            return false
        end
        function c.attempt()local cache=c.app.character.nativeAHActiveTrace;return cache and cache.attempt end
        return c
    end
    local function commodityTier(...)
        local row=tier(...)
        row.totalNumberOfOwners,row.owners=1,{}
        return row
    end
    return build,key,commodityTier
end
local old,key,tier=fixtureFor(oldRoot)
local new=fixtureFor(newRoot)
local result="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local detail="COMMODITY_SEARCH_RESULTS_UPDATED"
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local browse="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED"
local drop="AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED"
local receipt="COMMODITY_SEARCH_RESULTS_RECEIVED"
local function phase(build,name)
    local c=build();c.query()
    if name=="quiet" then return c end
    c.advance(2);assert(c.sends==1)
    if name=="observing" then return c end
    if name=="partial" then
        c.emit(detail,2840);c.emit(result,key(2840));return c
    end
    c.full=true;c.rows={tier(91,182,4)}
    c.emit(detail,2840);c.emit(result,key(2840))
    if name=="settling" then c.ready=false;c.advance(0) end
    return c
end
local function firstLoad(build)
    local c=build()
    local env=getfenv(c.app.nativeAHCommand)
    env.UIPanelWindows,env.StaticPopupDialogs={},{}
    env.NORMAL_FONT_COLOR={WrapTextInColorCode=function()return "" end}
    env.GenerateClosure=function()return function()end end
    env.tInvert=function(t)local m={};for i,v in ipairs(t) do m[v]=i end;return m end
    env.CreateFromMixins=function()return {GenerateCallbackEvents=function()end} end
    env.g_auctionHouseSortsBySearchContext={auctionHouseSortVersion=2}
    env.AuctionHouseSearchContext={AllBids=3,AllAuctions=2,AllFavorites=1}
    local bids=0
    c.api.QueryBids=function()bids=bids+1 end
    c.api.GetNumBids=function()return 0 end
    setfenv(assert(loadfile(ui.."/Blizzard_AuctionHouseFrame.lua")),env)()
    local frame=setmetatable({activeSearches={},UnregisterEvent=function()end,ClearMaxWidthCaches=function()end},
        {__index=env.AuctionHouseFrameMixin})
    env.AuctionHouseFrame.GetDisplayMode=function()return env.AuctionHouseFrameDisplayMode.Buy end
    frame:OnEvent("ADDON_LOADED","Blizzard_AuctionHouseUI")
    assert(bids==1 and not c.browse.searchStarted and #c.browse.browseResults==0)
    return c,frame
end
local function check(build)
    local c,frame=firstLoad(build)
    c.query();c.advance(1.8);frame:OnEvent("BIDS_UPDATED");c.emit("BIDS_UPDATED");c.emit(ready);c.advance(0.21)
    local k01=c.sends==0
    c=phase(build,"observing")
    local row=tier(91,182,4);row.numOwnerItems=1;row.containsOwnerItem=false;c.data({row})
    local k02=not c.report()
    c=phase(build,"observing");c.emit(result,key(2840));c.app.nativeAHCommand("stop")
    local a=c.attempt()
    local k03=a.ended.code=="stopped" and not a.ended.signal and a.lastResult and a.lastResult.signal==result
    return {k01,k02,k03}
end
local before,after=check(old),check(new)
for i=1,3 do assert(not before[i] and after[i],"K0"..i);print("K0"..i.." Alpha.4=FAIL Alpha.5=PASS") end

for _,order in ipairs({"UI first","probe first"}) do
    local c,uiFrame=firstLoad(new)
    c.query();c.advance(1.8)
    if order=="UI first" then uiFrame:OnEvent("BIDS_UPDATED") end
    assert(c.emit("BIDS_UPDATED"))
    if order=="probe first" then uiFrame:OnEvent("BIDS_UPDATED") end
    c.emit(ready);c.advance(1)
    assert(c.sends==0 and c.attempt().ended.signal=="BIDS_UPDATED")
end
local c=firstLoad(new)
c.bidsFull=false;c.query();c.advance(2)
assert(c.sends==0 and not c.attempt())
c=phase(new,"quiet");c.bidsFull=false;c.advance(2)
assert(c.sends==0 and c.attempt().ended.code=="busy")
c=new();c.rejectEvent="BIDS_UPDATED";c.query();c.advance(2)
assert(not c.emit("BIDS_UPDATED") and c.sends==0 and not c.attempt())
print("First-load QueryBids, both dispatch orders; partial bid cache and failed registration refuse send")

local declarations=read(ui.."/../../Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua")
local tokenDeclarations=read(ui.."/../../Blizzard_APIDocumentationGenerated/WowTokenUIDocumentation.lua")
local count=0
local policy=new().app.nativeAHEventPolicy
for event in declarations:gmatch('LiteralName = "([A-Z_]+)"') do assert(policy[event],event);count=count+1 end
assert(count==47)
for event in pairs(policy) do
    if event:match("^TOKEN_") then assert(tokenDeclarations:find('"'..event..'"',1,true),event) end
end
print("47/47 build-71139 AuctionHouse events included; Token signals verified against Token declarations")

local scenarios=0
for _,state in ipairs({"quiet","observing","partial","reading","settling"}) do
    for event,class in pairs(policy) do
        if class=="foreign" or class=="foreignResult" or class=="interrupt" or class=="item" or class=="browse" then
            local f=phase(new,state)
            assert(f.emit(event,2770),event)
            f.emit(ready);f.advance(25)
            assert(f.attempt().ended.signal==event and not f.report(),state.." "..event)
            assert(f.sends==(state=="quiet" and 0 or 1))
            scenarios=scenarios+1
        end
    end
end
print(scenarios.." registered foreign/interrupt events across 5 live phases: no report and no restart")
for _,event in ipairs({"BIDS_UPDATED","COMMODITY_PRICE_UPDATED","AUCTION_CANCELED",drop}) do
    local f=new();local send=f.api.SendSearchQuery
    f.api.SendSearchQuery=function(...)send(...);assert(f.emit(event)) end
    f.query();f.advance(2);f.emit(ready);f.advance(30);f.query()
    assert(f.sends==1 and f.attempt().ended.signal==event and not f.report())
end
print("4 synchronous interrupts inside the send, no second attempt")

c=phase(new,"observing");assert(c.emit(receipt));assert(not c.report())
c.data({tier(91,182,4)});assert(c.report().quantity==4 and c.report().diagnosticOnly)
for _,order in ipairs({"UI first","probe first","after done"}) do
    for _,full in ipairs({false,true}) do
        c=phase(new,"observing")
        if order=="after done" then c.data({tier(91,183,4)}) end
        c.browseRows={{itemKey=key(2840)}}
        c.api.HasFullBrowseResults=function()return full end
        if order=="probe first" then c.emit(browse) end
        c.browse:OnEvent(browse)
        if order~="probe first" then c.emit(browse) end
        assert(c.more==(full and 0 or 1) and c.sends==1)
        assert((c.report()~=nil)==(order=="after done"))
    end
end
print("6 original UI sequences: partial/full -> 1/0 RequestMore, both orders and after done")

for _,ending in ipairs({"send-error","timeout","stop","done"}) do
    c=new();c.throwSend=ending=="send-error";c.query();c.advance(2)
    if ending=="timeout" then c.advance(18)
    elseif ending=="stop" then c.app.nativeAHCommand("stop")
    elseif ending=="done" then c.data({tier(91,183,2)}) end
    local terminal=c.attempt().ended
    c.emit("AUCTION_HOUSE_CLOSED");c.emit("AUCTION_HOUSE_SHOW");c.emit(result,key(2840));c.emit(detail,2840)
    for _,timer in ipairs(c.timers) do timer.fn() end
    c.rows={};c.full=false;c.query();c.advance(25)
    assert(c.sends==1 and c.attempt().ended==terminal)
end
print("4 terminal paths: no reactivation after close/open, stale callbacks and new command")
c=phase(new,"observing");c.full=true
for i=1,41 do c.rows[i]=tier(i,100,1) end
c.emit(result,key(2840));c.emit(detail,2840)
for _,price in ipairs({100,200,100,200}) do
    c.rows[1].unitPrice=price;c.rows[41].unitPrice=price
    local timer=c.timers[#c.timers];timer.off=true;timer.fn()
end
assert(c.report().sample[1].price==100 and c.report().sample[41].price==200 and c.report().freshness=="unverified")
print("ABA at rows 40/41 remains unverified")

local function measure(build)
    local ms={}
    for i=1,7 do
        local f=phase(build,"observing");local lines=#f.chat;local now=os.clock()
        for _=1,10000 do f.emit(ready) end
        ms[i]=(os.clock()-now)*1000;assert(#f.chat==lines)
    end
    table.sort(ms);return ms[4]
end
c=new()
for _=1,10000 do assert(not c.emit(ready)) end
assert(#c.timers==0 and c.sends==0)
c=phase(new,"observing")
for _=1,65540 do c.emit(ready) end
c.emit(drop);assert(c.attempt().readyCount==65535 and #c.attempt().events<=16)
print(("10,000 Ready signals, median of 7 / no Chat lines: Alpha.4 %.1f ms; Alpha.5 %.1f ms. Idle: 0 timers, 0 sends")
    :format(measure(old),measure(new)))

local adapter=read(newRoot.."/src/NativeAHClient.lua")
local hooksTested=0
for _,group in ipairs({{"outbound","C_AuctionHouse"},{"tokenOutbound","C_WowTokenPublic"}}) do
    local methods=assert(adapter:match("local "..group[1].."={(.-)}"))
    for name in methods:gmatch('"([%w_]+)"') do
        local f=new();local env=getfenv(f.app.nativeAHCommand)
        local calls=0
        env[group[2]]=env[group[2]] or {}
        env[group[2]][name]=function()calls=calls+1 end
        f.query()
        env[group[2]][name]()
        f.advance(2)
        assert(calls==1 and f.sends==0 and f.attempt().ended.code=="foreign",name)
        hooksTested=hooksTested+1
    end
end
print(hooksTested.." outbound secure hooks: call allowed, prepared experiment cancelled")
