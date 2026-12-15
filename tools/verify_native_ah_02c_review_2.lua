-- SPDX-License-Identifier: MIT
-- AH-NATIVE-02C-REVIEW-2. Lua 5.1; run from the feature worktree.
-- Reuse the earlier fake client, load the actual adapter, honor its event subscriptions.
local ui = assert(arg[1], "expected 71139 Blizzard_AuctionHouseUI/Shared")
local file = assert(io.open("tools/verify_native_ah_02c.lua", "rb"))
local source = file:read("*a")
file:close()
local boundary = assert(source:find("local function sent()", 1, true))
local make = assert(loadstring(source:sub(1,boundary-1) .. "\nreturn fixture, key, tier"))
setfenv(make, setmetatable({arg={ui}}, {__index=_G}))
local fixture, key, tier = make()
local result = "AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local detail = "COMMODITY_SEARCH_RESULTS_UPDATED"
local ready = "AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local browse = "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED"
local drop = "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED"
local function build()
    local c = fixture()
    c.browse:Reset()
    local env = getfenv(c.app.nativeAHCommand)
    local registered = {}
    local original = env.CreateFrame
    env.CreateFrame = function(...)
        local frame = original(...)
        function frame:RegisterEvent(name) registered[name]=true; return true end
        frame.RegisterUnitEvent=frame.RegisterEvent
        function frame:UnregisterAllEvents() registered={} end
        return frame
    end
    function c.emit(event,...)
        if registered[event] then c.event(event,...); return true end
        return false
    end
    function c.attempt() return c.app.character.nativeAHActiveTrace.attempt end
    return c
end
local function phase(name)
    local c=build()
    c.query()
    if name=="quiet" then return c end
    c.advance(2)
    assert(c.sends==1)
    if name=="observing" then return c end
    if name=="partial" then
        c.emit(detail,2840); c.emit(result,key(2840)); return c
    end
    c.full=true; c.rows={tier(91,182,4)}
    c.emit(detail,2840); c.emit(result,key(2840))
    if name=="settling" then c.ready=false; c.advance(0) end
    return c
end
for _,state in ipairs({"quiet","observing","partial","reading","settling"}) do
    for _,action in ipairs({"other API","other result","drop","CraftDeja","close"}) do
        local c=phase(state)
        if action=="other API" then c.api.RequestMoreBrowseResults()
        elseif action=="other result" then c.emit(detail,2770)
        elseif action=="CraftDeja" then c.app.nativeAHYield("CraftDeja.performAHBuy")
        elseif action=="drop" then c.emit(drop)
        else c.emit("AUCTION_HOUSE_CLOSED") end
        assert(c.attempt().ended.code~="done" and not c.report())
        c.full=false; c.rows={}; c.ready=true
        assert(not c.emit(result,key(2840)))
        c.advance(25)
        assert(c.sends==(state=="quiet" and 0 or 1))
        if state~="quiet" then c.query(); c.advance(2); assert(c.sends==1) end
    end
end
print("25 state/action combinations: no publication; 0 sends in quiet, 1 after dispatch")
for _,ending in ipairs({"send-error","timeout","stop","done"}) do
    local c=build(); c.throwSend=ending=="send-error"; c.query(); c.advance(2)
    if ending=="timeout" then c.advance(18)
    elseif ending=="stop" then c.app.nativeAHCommand("stop")
    elseif ending=="done" then c.data({tier(91,183,2)}) end
    local terminal=c.attempt().ended.code
    assert(terminal==({["send-error"]="api_error",timeout="timeout",stop="stopped",done="done"})[ending])
    c.emit("AUCTION_HOUSE_CLOSED"); c.emit("AUCTION_HOUSE_SHOW"); c.emit(result,key(2840)); c.emit(detail,2840)
    for _,timer in ipairs(c.timers) do timer.fn() end -- even retired callbacks
    c.rows={}; c.full=false; c.query(); c.advance(25)
    assert(c.sends==1 and c.attempt().ended.code==terminal)
end
print("one shot: exception, timeout, stop, success, close/open and stale callbacks")
for _,event in ipairs({"COMMODITY_SEARCH_RESULTS_RECEIVED","COMMODITY_PRICE_UPDATED"}) do
    for _,state in ipairs({"quiet","observing","reading","settling"}) do
        local c=phase(state)
        local delivered
        if event=="COMMODITY_PRICE_UPDATED" then delivered=c.emit(event,182,728)
        else delivered=c.emit(event) end
        assert(not delivered)
        if state=="quiet" then c.advance(2) end
        if state=="quiet" or state=="observing" then c.data({tier(91,182,4)})
        elseif state=="reading" then c.advance(0)
        else c.ready=true; c.emit(ready) end
        assert(c.sends==1 and c.report().diagnosticOnly and c.report().freshness=="unverified")
    end
end
print("unsubscribed receipt/price-quote events: 8/8 complete; isolated before send: 1 send")
for _,owned in ipairs({0,1,5}) do
    for _,flag in ipairs({false,true}) do
        local c=phase("observing"); local row=tier(91,182,4)
        row.numOwnerItems=owned; row.containsOwnerItem=flag; c.data({row})
        assert((c.report()~=nil)==(owned<=4))
    end
end
print("ownerCount/ownerFlag: (0,true) and (1,false) accepted; 5/4 rejected")
do
    local c=phase("observing")
    c.emit(result,key(2840))
    for _=1,65540 do c.emit(ready) end
    for _=1,40 do c.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT") end
    c.emit(drop)
    local a=c.attempt()
    assert(a.readyCount==65535 and a.omitted==27 and #a.events==16)
    assert(a.started.code=="quiet" and a.sent.code=="sent" and a.ended.signal==drop)
    for _,e in ipairs(a.events) do assert(e.signal~=result) end
    print("history: 65540 READY -> 65535; 27 evicted, result signal gone, start/send/drop survive")
end
do
    local c=phase("observing"); c.emit(result,key(2840)); c.app.nativeAHCommand("stop")
    assert(c.attempt().ended.code=="stopped" and c.attempt().ended.signal==result)
    print("stop after result: stopped carries the preceding result as terminal signal")
end
for _,order in ipairs({"UI first","probe first","after done"}) do
    for _,full in ipairs({false,true}) do
        local c=phase("observing")
        if order=="after done" then c.data({tier(91,183,4)}) end
        c.browseRows={{itemKey=key(2840)}}
        c.api.HasFullBrowseResults=function() return full end
        if order=="probe first" then c.emit(browse) end
        c.browse:OnEvent(browse)
        if order~="probe first" then c.emit(browse) end
        assert(c.more==(full and 0 or 1) and c.sends==1)
        assert((c.report()~=nil)==(order=="after done"))
    end
end
print("original UI: partial/full -> 1/0 RequestMore, in both listener orders and after done")
do
    local c=phase("observing")
    c.emit(detail,2840); c.full=true; c.rows={tier(91,999,2)}
    c.emit(result,key(2840)); c.advance(0)
    assert(c.report().attribution=="unverified" and c.report().freshness=="unverified")
    c=phase("observing"); c.full=true
    for i=1,41 do c.rows[i]=tier(i,100,1) end
    c.emit(result,key(2840)); c.emit(detail,2840)
    for _,price in ipairs({100,200,100,200}) do
        c.rows[1].unitPrice=price; c.rows[41].unitPrice=price
        local timer=c.timers[#c.timers]; timer.off=true; timer.fn()
    end
    assert(c.report().sample[1].price==100 and c.report().sample[41].price==200 and c.report().diagnosticOnly)
    print("indistinguishable late same-key and repeated ABA mixing remain unverified")
end

do
    local c=build()
    local env=getfenv(c.app.nativeAHCommand)
    env.UIPanelWindows,env.StaticPopupDialogs={},{}
    env.NORMAL_FONT_COLOR={WrapTextInColorCode=function()return "" end}
    env.GenerateClosure=function()return function()end end
    env.tInvert=function(t)local m={}; for i,v in ipairs(t) do m[v]=i end; return m end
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
    c.query(); c.advance(1.8)
    frame:OnEvent("BIDS_UPDATED")
    assert(not c.emit("BIDS_UPDATED")); c.advance(0.21)
    assert(bids==1 and c.sends==1)
    print("original first-load QueryBids=1; BIDS_UPDATED in quiet, empty overview, own sends=1")
end
