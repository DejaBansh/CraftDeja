-- SPDX-License-Identifier: MIT
-- Offline only. Arg 1: original 71309 Shared AH UI. Arg 2: optional verified release Lua.
local f=assert(io.open("tools/verify_native_ah_live_result_fix_2_review.lua","rb"))
local original=f:read("*a");f:close()
-- Execute the unmodified independent data and overflow coverage and export its timestamped fixture.
local boundary=assert(original:find("    c.attempt().ended=nil",1,true))
local setup,start,second,settle,outcome,show=assert(loadstring(original:sub(1,boundary-1)
    .."end\nreturn setup,start,second,settle,outcome,show"))()
local baseSetup=setup
setup=function()
    local c=baseSetup()
    for _,name in ipairs({"RequestMoreBrowseResults","RequestMoreCommoditySearchResults","RequestMoreItemSearchResults"}) do
        c.api[name]=function()c.more=c.more+1 end
    end
    return c
end
local fullSignal="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local updated="COMMODITY_SEARCH_RESULTS_UPDATED"
local quietAt,sendAt=96951.398,96953.398
local copperKey="2840/10/0/0"
local function assertCopper(c)
    outcome(c,"done")
    local a,r=c.attempt(),c.report()
    assert(a.sent.identity==copperKey and a.sent.observedIdentity==copperKey and a.sent.observation=="matched")
    assert(a.itemID==2840 and a.requestKey==copperKey and a.attemptID==r.attemptID)
    assert(r.requestKey==copperKey and r.itemID==2840 and r.sample[1].price==101 and c.reads==92)
    assert(c.app.nativeAHExperimentalCommodity(2840) and not c.app.nativeAHExperimentalCommodity(2770))
    assert(show(c):find("requestKey",1,true))
end
local function watchCopperGetters(c)
    for _,name in ipairs({"GetNumCommoditySearchResults","HasFullCommoditySearchResults",
        "GetCommoditySearchResultsQuantity","GetCommoditySearchResultInfo"}) do
        local get=c.api[name]
        c.api[name]=function(id,...)
            assert(id==2840,name.." received "..tostring(id))
            return get(id,...)
        end
    end
end

for _,mode in ipairs({"unchanged","last metadata","retained send table"}) do
    for _,field in ipairs(mode=="unchanged" and {"itemID"} or {"itemID","itemLevel","itemSuffix","battlePetSpeciesID"}) do
        local c=setup()
        local outgoing,calls= nil,0
        local get,send=c.api.GetItemKeyInfo,c.api.SendSearchQuery
        c.api.GetItemKeyInfo=function(key)
            local result=get(key);calls=calls+1
            if mode=="last metadata" and calls==2 then key[field]=2770 end
            return result
        end
        c.api.SendSearchQuery=function(key,...)
            assert(key.itemID==2840 and key.itemLevel==10 and key.itemSuffix==0 and key.battlePetSpeciesID==0)
            outgoing=key;return send(key,...)
        end
        watchCopperGetters(c)
        start(c,46);second(c)
        if mode=="retained send table" then outgoing[field]=2770 end
        settle(c);assertCopper(c)
    end
    print("A91 "..mode..": valid 2840 sent, read, isolated and displayed; observed and expected key equal; one send, zero MORE.")
end

do
    local c=setup()
    local make=c.api.MakeItemKey
    local borrowed,seen=nil,{}
    c.api.MakeItemKey=function(...) borrowed=make(...);return borrowed end
    local function mutate(key)
        assert(not seen[key] and key~=borrowed and key.itemID==2840)
        seen[key]=true;key.itemID=2770;borrowed.itemID=2770
    end
    local info=c.api.GetItemKeyInfo
    c.api.GetItemKeyInfo=function(key)local result=info(key);mutate(key);return result end
    local warm=c.api.HasSearchResults
    c.api.HasSearchResults=function(key)local result=warm(key);mutate(key);return result end
    watchCopperGetters(c)
    start(c,46);second(c);settle(c);assertCopper(c)
    local count=0;for _ in pairs(seen) do count=count+1 end;assert(count==4)
    c=setup()
    c.api.GetItemKeyInfo=function()return {itemID=2770,isCommodity=true}end
    c.now=quietAt;c.query();c.runAt(sendAt)
    assert(c.sends==0 and c.app.character.nativeAHActiveStart.failure.check=="C_AuctionHouse.GetItemKeyInfo.itemID")
    print("A91 MakeItemKey and metadata output: returned and disposable argument tables are independent; mismatched explicit metadata refused.")
end

for _,observable in ipairs({true,false}) do
    local c=setup()
    local e=getfenv(c.app.nativeAHCommand)
    if observable then
        c.api.SendSearchQuery=function(key)
            assert(key.itemID==2840);key.itemID=2770;c.sends=c.sends+1
        end
    else
        local hook=e.hooksecurefunc
        e.hooksecurefunc=function(api,name,callback)
            if name~="SendSearchQuery" then return hook(api,name,callback) end
        end
    end
    c.now=quietAt;c.query();c.runAt(sendAt)
    outcome(c,"identity_mismatch")
    local a=c.attempt()
    assert(a.sent.identity==copperKey and a.sent.observedIdentity==(observable and "2770/10/0/0" or nil))
    assert(a.sent.observation==(observable and "mismatch" or "unobserved") and c.reads==0 and not c.report())
    assert(c.app.nativeAHExperimentalCommodity(2840) and not c.app.nativeAHExperimentalCommodity(2770))
    c.query();assert(c.sends==1)
end
do
    local c=setup()
    local e=getfenv(c.app.nativeAHCommand)
    local secure=e.hooksecurefunc
    e.hooksecurefunc=function(api,name,callback)
        if name~="SendSearchQuery" then return secure(api,name,callback) end
        return secure(api,name,function(key,...)
            callback(key,...)
            key.itemID=2770
        end)
    end
    c.now=quietAt;c.query();c.runAt(sendAt)
    outcome(c,"identity_mismatch")
    local a=c.attempt()
    assert(a.sent.observedIdentity==copperKey and a.sent.returnedIdentity=="2770/10/0/0")
    assert(a.sent.observation=="argument_changed" and c.reads==0 and not c.report())
end
do
    local c=setup()
    c.now=quietAt;c.query()
    local lookups=0
    c.api.SendSearchQuery=nil
    setmetatable(c.api,{__index=function(_,name)
        if name=="SendSearchQuery" then lookups=lookups+1;return function()c.sends=c.sends+1 end end
    end})
    c.runAt(sendAt)
    assert(c.sends==0 and lookups==0 and c.attempt().ended.failure.check=="C_AuctionHouse.SendSearchQuery")
end
print("A91 send-wrapper boundary: mismatch before or after post-hook, missing hook and virtual send replacement all fail closed.")

for _,id in ipairs({2840,2770}) do
    local c=setup()
    local emit=c.emit
    local e=getfenv(c.app.nativeAHCommand)
    local now=e.GetTime
    c.emit=function(event,...)
        if event~=fullSignal then return emit(event,...) end
        local payload={itemID=id,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0}
        e.GetTime=function()payload.itemID=id==2840 and 2770 or 2840;return now()end
        local delivered=emit(event,payload)
        e.GetTime=now
        return delivered
    end
    if id==2840 then
        start(c,46);second(c);settle(c);assertCopper(c)
    else
        -- The original fixture expects the receiver to remain registered through all callbacks.
        c.now=quietAt;c.query();c.runAt(sendAt)
        c.now=96953.532;assert(c.emit(fullSignal))
        outcome(c,"changed")
        assert(c.attempt().lastResult.identity=="2770/10/0/0" and c.attempt().ended.identity=="2770/10/0/0")
    end
end

do
    local c=setup()
    local get=c.api.GetCommoditySearchResultInfo
    local first
    c.api.GetCommoditySearchResultInfo=function(id,i)
        local result=get(id,i)
        if c.reads==1 then first=result end
        if c.reads==46 then first.unitPrice=701;first.itemID=2770 end
        return result
    end
    start(c,46);second(c);settle(c);outcome(c,"invalid")
    assert(c.reads==47)
    c=setup()
    c.now=quietAt;c.query()
    local check=c.app.character.nativeAHActiveStart
    local originalID=check.attemptID
    check.itemKey.itemID=2770;check.attemptID="tampered"
    c.runAt(sendAt)
    c.app.nativeAHCommand("stop")
    assert(c.attempt().attemptID==originalID and c.attempt().itemID==2840)
end
print("Integrity audit: in-handler payload laundering, prior row alias and persisted start identity mutations cannot redirect the probe.")

for _,phase in ipairs({"already invalid","quiet","last Ready","after send"}) do
    local c=setup()
    local history={attemptID="old",quantity=573}
    local calls=0
    local store=setmetatable({schema=1,report=history},{__index=function()calls=calls+1 end})
    if phase=="already invalid" then c.app.character.nativeAHActiveTrace=store end
    if phase=="last Ready" then
        local get,checked=c.api.IsThrottledMessageSystemReady,0
        c.api.IsThrottledMessageSystemReady=function()
            checked=checked+1
            if checked==3 then c.app.character.nativeAHActiveTrace=store end
            return get()
        end
    end
    if phase=="after send" then
        start(c,46);second(c);c.app.character.nativeAHActiveTrace=store;settle(c)
    else
        c.now=quietAt;c.query()
        if phase=="quiet" then c.app.character.nativeAHActiveTrace=store end
        c.runAt(sendAt)
    end
    local check=c.app.character.nativeAHActiveStart
    assert(check.failure.check=="SavedVariables.report" and c.more==0 and calls==0 and rawget(store,"report")==history)
    assert(check.sent==(phase=="after send") and c.sends==(phase=="after send" and 1 or 0))
    assert(not show(c):find("requestKey",1,true))
    setmetatable(store,nil)
    if phase~="already invalid" then
        c.app.nativeAHCommand("log active")
        assert(c.attempt().ended.code==(phase=="after send" and "api_error" or "unavailable"))
    end
end
print("A92 unavailable storage detected at start, quiet or last Ready with zero sends; post-send fault rejects current report without deleting history.")

for name,edit in pairs({
    missingEnded=function(a)a.ended=nil end,
    wrongEndedType=function(a)a.ended=false end,
    aborted=function(a)a.ended.code="foreign" end,
    missingEndClock=function(a)a.ended.at=nil end,
    nonfiniteEndClock=function(a)a.ended.at=math.huge end,
    badEndOrder=function(a)a.ended.at=a.sent.at-1 end,
    mismatchedWall=function(a)a.at=a.at+1 end,
    attemptIdentity=function(a)a.itemID=2770 end,
    observedIdentity=function(a)a.sent.observedIdentity="2770/10/0/0" end,
    mismatchedAttempt=function(a)a.attemptID="old" end,
    reportIdentity=function(_,r)r.itemID=2770 end,
    reportKey=function(_,r)r.requestKey="2840/0/0/0" end,
    reportTime=function(_,r)r.publishedAt=r.publishedAt+100 end,
    reportSentTime=function(_,r)r.sentAt=r.sentAt+1 end,
    missingStartEnd=function(_,_,s)s.endedAt=nil end,
    missingStartKey=function(_,_,s)s.itemKey=nil end,
    mismatchedStartID=function(_,_,s)s.requestedItemID=2770 end,
}) do
    local c=setup()
    start(c,46);second(c);settle(c);assertCopper(c)
    local report=c.report()
    edit(c.attempt(),report,c.app.character.nativeAHActiveStart)
    local output=show(c)
    assert(output:find("Incomplete or inconsistent diagnostic report",1,true) and not output:find("requestKey",1,true),name)
    assert(c.report()==report)
end
do
    local c=setup()
    start(c,46);second(c);settle(c);assertCopper(c)
    local e=getfenv(c.app.nativeAHCommand)
    local output=e.print
    e.print=function(...)
        local report=c.report()
        report.itemID=2770;report.sample[1].price=701
        output(...)
    end
    local displayed=show(c)
    assert(displayed:find("observed 2840",1,true) and displayed:find("1 2 101 0",1,true))
    assert(not displayed:find("701",1,true))
end
print("A93 missing, corrupt and inconsistent persisted completion fields suppress prices; rendered projection survives a print-time mutation.")
