-- SPDX-License-Identifier: MIT
-- Lua 5.1, from feature worktree. Argument: Build 71309 Shared AH UI.
-- Reuse the timestamped Alpha.7 live fixture; prices, quantities and post-abort Ready are simulated.
local ui=assert(arg[1])
local f=assert(io.open("tools/verify_native_ah_live_result.lua","rb"))
local source=f:read("*a");f:close()
local cut=assert(source:find("local expected=",1,true))
local fixture=assert(loadstring(source:sub(1,cut-1).."\nreturn setup,live"))
setfenv(fixture,setmetatable({arg={ui}},{__index=_G}))
local setup,live=fixture()
local update="COMMODITY_SEARCH_RESULTS_UPDATED"
local added="COMMODITY_SEARCH_RESULTS_ADDED"
local result="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local close="AUCTION_HOUSE_CLOSED"
local bids="BIDS_UPDATED"
local expectedKey={itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0}
local function verify(c,code)
    local a=assert(c.attempt(),code)
    assert(a.ended.code==code,a.ended.code.." instead of "..code)
    assert(c.sends==1 and c.more==0)
    return a
end
local function runSecond(c)
    c.runAt(live.second);assert(c.emit(update,2840))
end
local function stabilize(c)
    c.ready=true
    c.runAt(96954.183) -- First scheduled wake at first pair + 650 ms.
    c.runAt(96954.304) -- Updated quiet edge at second callback + 400 ms.
end
local mutations={
    {"unchanged",function()end,101,92,0,false},
    {"price",function(r)r.unitPrice=199 end,199,92,0,false},
    {"quantity",function(r)r.quantity=5 end,101,95,0,false},
    {"ownership",function(r)r.numOwnerItems=1;r.containsOwnerItem=true;r.containsAccountItem=true end,101,92,1,true}
}
for _,case in ipairs(mutations) do
    local c=setup()
    c.beginResults();c.runAt(live.settling)
    assert(c.reads==0 and not c.report())
    case[2](c.rows[1]);runSecond(c)
    assert(c.reads==0 and not c.report())
    c.ready=true;c.emit(ready)
    c.runAt(96954.183)
    assert(c.reads==0 and not c.report(),"second callback must re-establish quiet")
    c.runAt(96954.304)
    local a=verify(c,"done")
    local report=c.report()
    assert(a.signalCounts[update]==2 and a.cacheUpdates==2 and a.localReads==1 and c.reads==92)
    assert(report.count==46 and report.quantity==case[4] and report.sample[1].price==case[3])
    assert(report.sample[1].ownerQuantity==case[5] and report.sample[1].containsAccount==case[6])
    assert(report.clientFull and report.requestKey=="2840/10/0/0")
    assert(report.diagnosticOnly and report.attribution=="unverified" and report.freshness=="unverified")
    print("71309 replay: second callback ("..case[1]..") -> done, 46 rows from two stable passes, one send.")
end
do
    local c=setup();c.beginResults();c.full=false;c.ready=true
    c.runAt(96954.183);assert(c.reads==0 and not c.report())
    for _,t in ipairs({96954.30,96954.40,96954.50}) do
        c.runAt(t);assert(c.emit(added,2840))
    end
    c.full=true;c.runAt(96954.899);assert(c.reads==0)
    c.runAt(96954.901);local a=verify(c,"done")
    assert(c.reads==92 and a.cacheUpdates==4 and a.localReads==1)
    print("Partial then full with multiple ADDED: coalesced, no cache rows read while partial.")
end
for _,edge in ipairs({10,46,60}) do
    for _,withSignal in ipairs({false,true}) do
        local c=setup()
        local getter=c.api.GetCommoditySearchResultInfo
        c.api.GetCommoditySearchResultInfo=function(id,idx)
            local row=getter(id,idx)
            if c.reads==edge then
                c.rows[1].unitPrice=771
                c.rows[1].quantity=5
                if withSignal then assert(c.emit(update,2840)) end
            end
            return row
        end
        c.beginResults();runSecond(c);stabilize(c)
        c.runAt(96954.706)
        if withSignal then
            local a=verify(c,"done")
            assert(a.localReads==2 and c.reads==edge+92)
            assert(c.report().quantity==95 and c.report().sample[1].price==771)
        else verify(c,"changed");assert(not c.report()) end
    end
end
print("Generation invalidation during pass 1, at boundary and during pass 2; silent mutations fail closed.")
do
    local c=setup()
    local getter=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(id,idx)
        local row=getter(id,idx)
        if c.reads==10 or c.reads==20 then c.emit(update,2840) end
        return row
    end
    c.beginResults();runSecond(c);stabilize(c);c.runAt(96954.706);c.runAt(96955.107)
    local a=verify(c,"unstable")
    assert(a.localReads==2 and c.reads==20 and not c.report())
end
local function expire(c,stamp,code)
    c.runAt(stamp)
    verify(c,code)
    assert(not c.report() and not c.emit(ready))
end
do
    local c=setup();c.beginResults()
    for i=1,7 do
        c.runAt(live.first+i*0.39);assert(c.emit(update,2840))
    end
    expire(c,live.first+3.001,"unstable")
    c=setup();c.beginResults()
    for _=1,8 do c.emit(update,2840) end
    verify(c,"unstable")
    assert(c.reads==0)
    c=setup()
    local c2,_,e=setup()
    c=c2; c.now=live.started;c.query();c.runAt(live.sent)
    c.now=live.started+19
    assert(c.emit(result,expectedKey));assert(c.emit(update,2840))
    for _,delta in ipairs({19.2,19.5,19.8,19.99}) do
        c.runAt(live.started+delta);assert(c.emit(update,2840))
    end
    expire(c,live.started+20,"timeout")
    assert(c.reads==0)
end
print("Limits: two local reads, eight updates, fixed stabilization horizon and original 20-second deadline.")
for _,phase in ipairs({"preflight","quiet","awaiting","stabilizing","partial",
    "pass1","between passes","pass2","settling","final header"}) do
    local c=setup()
    local calls=0
    c.api.QueryOwnedAuctions=function()calls=calls+1 end
    if phase=="preflight" then
        local maker=c.api.MakeItemKey
        c.api.MakeItemKey=function(...)c.api.QueryOwnedAuctions();return maker(...) end
        c.now=live.started;c.query()
    elseif phase=="quiet" or phase=="awaiting" then
        c.now=live.started;c.query()
        if phase=="awaiting" then c.runAt(live.sent) end
        c.api.QueryOwnedAuctions()
    else
        local edge=({pass1=10,pass2=60})[phase]
        if edge or phase=="settling" then
            local get=c.api.GetCommoditySearchResultInfo
            c.api.GetCommoditySearchResultInfo=function(id,idx)
                local row=get(id,idx)
                if c.reads==edge then c.api.QueryOwnedAuctions() end
                if phase=="settling" and c.reads==92 then c.ready=false end
                return row
            end
        elseif phase=="between passes" or phase=="final header" then
            local get=c.api.GetNumCommoditySearchResults
            c.api.GetNumCommoditySearchResults=function(id)
                if c.reads==(phase=="between passes" and 46 or 92) then c.api.QueryOwnedAuctions() end
                return get(id)
            end
        end
        c.beginResults();runSecond(c)
        if phase=="partial" then c.full=false end
        if phase~="stabilizing" then stabilize(c) end
        if phase=="stabilizing" or phase=="partial" or phase=="settling" then
            assert(not c.attempt() and not c.report())
            if phase=="partial" then assert(c.reads==0) end
            if phase=="settling" then assert(c.reads==92) end
            c.api.QueryOwnedAuctions()
        end
    end
    local attempt=assert(c.attempt(),phase)
    assert(attempt.ended.code=="foreign" and attempt.ended.signal=="QueryOwnedAuctions",phase)
    assert(c.sends==((phase=="preflight" or phase=="quiet") and 0 or 1) and calls==1 and c.more==0,phase)
    c.ready=true;c.runAt(live.started+21)
    for _,timer in ipairs(c.timers) do timer.fn() end
    assert(calls==1 and not c.emit(ready) and not c.report() and c.attempt()==attempt,phase)
end
print("Foreign original call takes priority in all ten phases, including both validation passes and final header.")

for _,op in ipairs({"foreign","stop","close","lateKey","wrongKey","wrongID","getterException","timerException"}) do
    local c,_,e=setup()
    c.api.QueryOwnedAuctions=function()c.foreignCalls=(c.foreignCalls or 0)+1 end
    if op=="getterException" then c.api.GetCommoditySearchResultInfo=function()error("row")end end
    c.beginResults();runSecond(c)
    if op=="foreign" then c.api.QueryOwnedAuctions();assert(c.foreignCalls==1);verify(c,"foreign")
    elseif op=="stop" then c.app.nativeAHCommand("stop");verify(c,"stopped")
    elseif op=="close" then c.emit(close);verify(c,"interrupted")
    elseif op=="lateKey" then c.emit(result,expectedKey);verify(c,"changed")
    elseif op=="wrongKey" then c.emit(result,{itemID=2840,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0});verify(c,"changed")
    elseif op=="wrongID" then c.emit(update,2770);verify(c,"foreign")
    elseif op=="getterException" then stabilize(c);verify(c,"api_error")
    else
        e.C_Timer.NewTimer=function()error("timer")end
        stabilize(c);verify(c,"api_error")
    end
    local a=c.attempt()
    for _,t in ipairs(c.timers) do t.fn() end
    assert(not c.emit(ready) and not c.report() and c.attempt()==a and c.sends==1)
end
print("Foreign calls, close, stop, same or wrong late ItemKey, wrong ID, getter/timer error and stale callbacks stay terminal.")
do
    local c=setup();c.beginResults()
    c.now=live.second;assert(c.emit(bids))
    local a=verify(c,"foreign")
    assert(a.lastResult.at==a.ended.at and a.ended.at==live.second)
    print("A71: terminal foreign result uses the actual terminal timestamp.")
end
do
    local c=setup();c.now=live.started;c.query();c.query()
    local extra=c.app.character.nativeAHActiveExtraStart
    assert(extra.parentAttemptID==c.app.character.nativeAHActiveStart.attemptID)
    c.app.nativeAHCommand("stop");c.app.shopping.open=false;c.query()
    c.chat={};c.app.nativeAHCommand("status")
    assert(not table.concat(c.chat,"\n"):find(extra.attemptID,1,true))
    print("A72: overlap refusal is shown only with its parent.")
end
do
    local c=setup();c.now=live.started;c.query();local old=c.listener
    c.app.nativeAHCommand("stop");local previous=c.attempt();c.query()
    old(nil,bids);c.runAt(live.sent)
    assert(c.sends==1 and c.attempt()==previous)
    c.app.nativeAHCommand("stop")
    verify(c,"stopped")
    print("A73: old successful-unregister frame callback cannot reach a new run.")
end
for _,getter in ipairs({"MakeItemKey","GetItemKeyInfo","HasFullBidResults"}) do
    local c=setup()
    local count=0;c.api.QueryOwnedAuctions=function()count=count+1 end
    local original=c.api[getter]
    c.api[getter]=function(...)
        c.api.QueryOwnedAuctions()
        return original(...)
    end
    c.now=live.started;c.query();c.runAt(live.sent);c.emit(ready)
    local a=assert(c.attempt())
    assert(count==1 and c.sends==0 and c.more==0 and a.ended.signal=="QueryOwnedAuctions")
end
print("A74: first Maker, metadata and bid getter run under observation; foreign original runs, own sends=0.")
