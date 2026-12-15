-- SPDX-License-Identifier: MIT
-- Offline only. Run from candidate or Alpha.7 fixture directory with build-71309 Shared UI.
local ui,mode=assert(arg[1]),arg[2] or "review"
local function read(path)
    local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s
end
local s=read("tools/verify_native_ah_live_result.lua")
local first=assert(s:find("local expected=",1,true))
local setup=assert(loadstring(s:sub(1,first-1).."\nreturn setup"))()
local t0,send,firstAt,second=96951.398,96953.398,96953.532,96953.903
local key={itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0}
local UPDATED="COMMODITY_SEARCH_RESULTS_UPDATED"
local ADDED="COMMODITY_SEARCH_RESULTS_ADDED"
local READY="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local function row(i)
    return {itemID=2840,auctionID=i,quantity=2,unitPrice=100+i,numOwnerItems=0,
        containsOwnerItem=false,containsAccountItem=false,totalNumberOfOwners=1,owners={}}
end
local function start(c,n)
    c.now=t0;c.wall=1796492909;c.query();c.wall=1796492911;c.runAt(send)
    assert(c.sends==1)
    c.now=firstAt;c.ready=false;c.full=true
    for i=1,n do c.rows[i]=row(i) end
    for _,v in ipairs({{"AUCTION_HOUSE_NEW_RESULTS_RECEIVED",key},
        {"AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"},{"COMMODITY_SEARCH_RESULTS_RECEIVED"},{UPDATED,2840}}) do
        assert(c.emit(unpack(v)))
    end
    c.runAt(96953.573)
end
local function secondCallback(c)
    c.now=second;c.wall=1796492912;assert(c.emit(UPDATED,2840))
end
local function settle(c)
    c.ready=true;c.emit(READY);c.runAt(firstAt+.6501);c.runAt(second+.4001)
end
local function outcome(c,name)
    assert(c.attempt() and c.attempt().ended.code==name,name.." got "..tostring(c.attempt() and c.attempt().ended.code))
    assert(c.sends==1 and c.more==0)
    if name~="done" then assert(not c.report()) end
end
local function liveCases()
    local modifications={
        {function()end,101,92,0,false},
        {function(r)r.unitPrice=317 end,317,92,0,false},
        {function(r)r.quantity=8 end,101,98,0,false},
        {function(r)r.containsOwnerItem=true;r.containsAccountItem=true;r.numOwnerItems=1 end,101,92,1,true}
    }
    for _,m in ipairs(modifications) do
        local c=setup();start(c,46);m[1](c.rows[1])
        local before=c.reads;secondCallback(c)
        if mode=="old" then
            outcome(c,"changed")
            assert(c.reads==92 and c.reads==before and c.attempt().ended.at==second and c.attempt().ended.signal==UPDATED)
        else
            assert(before==0 and c.reads==0 and not c.report())
            settle(c);outcome(c,"done")
            local r=c.report();assert(c.reads==92 and r.quantity==m[3] and r.sample[1].price==m[2])
            assert(r.sample[1].ownerQuantity==m[4] and r.sample[1].containsAccount==m[5])
            assert(r.attribution=="unverified" and r.freshness=="unverified" and r.requestKey=="2840/10/0/0")
        end
    end
    print(mode=="old" and "Recorded timeline: all 4 Alpha.7 variants changed on callback 2, no further row reads." or
        "Recorded timeline: all 4 Alpha.8 variants use latest synthetic prices, quantities and ownership; 92 reads, 1 send, 0 more.")
end
if mode=="old" then liveCases();return end

if mode=="review" then
    liveCases()
    -- Withhold a READY until *after* the unobserved part of the actual live run.
    local c=setup();start(c,46);secondCallback(c);c.runAt(firstAt+3.001)
    outcome(c,"unstable");assert(c.reads==0)
    -- Same-key late pair accepted as a diagnostic only, never on the 20 s edge.
    for _,late in ipairs({18,19.5}) do
        c=setup();c.now=t0;c.query();c.runAt(send);c.now=t0+late;c.full=true;c.rows={row(1)}
        c.emit("AUCTION_HOUSE_NEW_RESULTS_RECEIVED",key);c.emit(UPDATED,2840)
        c.runAt(t0+math.min(late+.651,20))
        if late==18 then outcome(c,"done");assert(c.report().attribution=="unverified") else outcome(c,"timeout") end
        c.query();assert(c.sends==1)
    end
    -- Compatible update injected in the last header, *after* 256 row reads.
    c=setup();local getCount=c.api.GetNumCommoditySearchResults
    local fired=false
    c.api.GetNumCommoditySearchResults=function(...)
        local n=getCount(...)
        if not fired and c.reads==256 then
            fired=true;c.rows[1].unitPrice=919;c.emit(ADDED,2840)
        end
        return n
    end
    start(c,128);secondCallback(c);settle(c)
    assert(fired and not c.report() and c.reads==256)
    c.runAt(second+.802);outcome(c,"done")
    assert(c.reads==512 and c.report().sample[1].price==919 and c.attempt().localReads==2)
    -- Silent update to a field already verified in pass 2. Aggregates are unchanged.
    c=setup();local getter=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(...)
        local r=getter(...)
        if c.reads==92 then c.rows[1].unitPrice=773 end
        return r
    end
    start(c,46);secondCallback(c);settle(c);outcome(c,"done")
    assert(c.report().sample[1].price==101 and c.rows[1].unitPrice==773)
    print("Non-atomic cache: silent change behind pass 2 cursor accepted as unverified. Last header update with signal restarts; maximum 512 row reads.")
    -- Distinct, exactly representable IDs serialize to the same Lua 5.1 string.
    local idA,idB=100000000000001,100000000000002
    assert(idA~=idB and tostring(idA)==tostring(idB))
    c=setup();getter=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(...)
        if c.reads==46 then c.rows[1].auctionID=idB end
        return getter(...)
    end
    start(c,46);c.rows[1].auctionID=idA;secondCallback(c);settle(c);outcome(c,"done")
    assert(c.report().sample[1].id==idA and c.rows[1].auctionID==idB)
    print("A81: numeric ID differs before first getter of pass 2, price/quantity stable, Lua 5.1 signature equal, report accepted with old ID.")
    -- Publish callback that crosses a clear foreign action when the SavedVariables
    -- container invokes user code on assignment. Ordinary SavedVariables are plain tables.
    c=setup();local foreign=0;c.api.QueryOwnedAuctions=function()foreign=foreign+1 end
    start(c,46);secondCallback(c)
    local cache=setmetatable({schema=1},{__newindex=function(self,k,v)
        if k=="report" then c.api.QueryOwnedAuctions() end
        rawset(self,k,v)
    end})
    c.app.character.nativeAHActiveTrace=cache;settle(c)
    assert(foreign==1 and c.attempt().ended.code=="foreign" and c.report() and c.sends==1 and c.more==0)
    assert(c.report().attemptID==c.attempt().attemptID)
    c.chat={};c.app.nativeAHCommand("show active");assert(not table.concat(c.chat," "):find("requestKey",1,true))
    print("A82: reentrant SavedVariables __newindex during commit: foreign terminal, report still stored with same ID, normal show hides it.")
    -- Owner flags are stable but malformed native owners array element type.
    c=setup();start(c,46);c.rows[1].owners={false};secondCallback(c);settle(c)
    outcome(c,"done");assert(c.report().sample[1].sellerCount==1)
    print("A83: owners={false} passes shape check; invalid native name type not validated, no name exported.")
    -- The aggregate counters have no per-callback chronology for middle updates.
    c=setup();start(c,46);secondCallback(c)
    c.now=second+.20;c.emit(ADDED,2840)
    c.now=second+.30;c.emit(UPDATED,2840)
    c.ready=true;c.emit(READY);c.runAt(second+.701);outcome(c,"done")
    local a=c.attempt();local entries=0
    for _,v in ipairs(a.events) do if v.signal==UPDATED or v.signal==ADDED then entries=entries+1 end end
    assert(a.signalCounts[UPDATED]==3 and a.signalCounts[ADDED]==1 and a.cacheUpdates==4 and entries==1)
    assert(a.lastResult.at==second+.30 and a.omitted==0)
    print("A84: 4 compatible updates, 1 time-stamped ring entry, lastResult and counters retained; omitted=0.")
    -- More general than a stale identifier: the second pass can contain duplicate IDs.
    c=setup();getter=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(...)
        if c.reads==46 then c.rows[1].auctionID=idB end
        return getter(...)
    end
    start(c,46);c.rows[1].auctionID=idA;c.rows[2].auctionID=idB
    secondCallback(c);settle(c);outcome(c,"done")
    assert(c.rows[1].auctionID==c.rows[2].auctionID and c.report().sample[1].id~=c.report().sample[2].id)
    print("A81 duplicate control: pass 2 has two identical auctionIDs throughout; report done uses two distinct IDs from pass 1.")

    -- No data rows read from a partial generation or beyond the 8-update limit.
    c=setup();start(c,46);c.full=false;secondCallback(c);settle(c);assert(c.reads==0)
    c.full=true;c.ready=true;c.emit(ADDED,2840);c.runAt(second+.801);outcome(c,"done")
    c=setup();start(c,46);for i=1,20 do c.emit(ADDED,2840) end;c.runAt(t0+20)
    outcome(c,"unstable");assert(c.reads==0 and c.attempt().cacheUpdates==9)
    print("Partial then full requires fresh signal; continuous changes abort at ninth callback, no deadline extension.")
    return
end

if mode=="storm" then
    local samples,dispatchCPU,peak=80,0,0
    local granted=0
    for i=1,samples do
        local c=setup();start(c,128)
        collectgarbage("collect");collectgarbage("stop")
        local h=collectgarbage("count")
        local t=os.clock();local delivered=0
        for _=1,10000 do if c.emit(ADDED,2840) then delivered=delivered+1 end end
        dispatchCPU=dispatchCPU+os.clock()-t;granted=granted+delivered
        peak=math.max(peak,collectgarbage("count")-h)
        collectgarbage("restart")
        outcome(c,"unstable")
        assert(delivered==8 and c.reads==0 and c.attempt().cacheUpdates==9)
    end
    print(("10000 attempted callbacks after first pair: %.3f ms mean per burst, %d delivered per burst, %.1f KiB max GC-off growth; no row reads, remainder dropped by mock bus (n=%d)."):format(dispatchCPU*1000/samples,granted/samples,peak,samples))
    return
end

assert(mode=="bench" or mode=="bench-expanded")
-- Test-only loader. Change one numeric constant in memory for the scale study,
-- leaving all production files, validation paths, chunk sizes and budgets untouched.
if mode=="bench-expanded" then
    local normal=loadfile
    loadfile=function(path)
        if path:match("NativeAHProbe%.lua$") then
            local code,n=read(path):gsub("20,2000,40,12,128,2","20,2000,40,12,1000,2")
            assert(n==1);return loadstring(code,"@review-only raised cap")
        end
        return normal(path)
    end
end
local function sample(n,paused,bursts)
    local c=setup()
    -- Constant-time numeric header, fresh copies from row API (emulated marshaling).
    c.api.GetCommoditySearchResultsQuantity=function()return #c.rows*2 end
    local orig=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(...)
        local r=orig(...);local copy={};for k,v in pairs(r) do copy[k]=v end
        copy.owners={};return copy
    end
    start(c,n);secondCallback(c)
    if bursts then
        for i=1,6 do c.emit(ADDED,2840) end
    end
    collectgarbage("collect")
    local h=collectgarbage("count")
    if paused then collectgarbage("stop") end
    local t=os.clock();settle(c);local ms=(os.clock()-t)*1000
    local delta=collectgarbage("count")-h
    collectgarbage("restart")
    local g=os.clock();collectgarbage("collect");local gc=(os.clock()-g)*1000
    local retained=collectgarbage("count")-h
    local expected=mode=="bench" and n>128 and "limit" or "done"
    outcome(c,expected)
    assert(c.reads==(expected=="limit" and 0 or 2*n))
    return ms,delta,gc,retained,c.reads
end
for _,n in ipairs({46,128,500,1000}) do
    local reps=40
    sample(n,false)
    local cpu,gct=0,0
    for i=1,reps do local t,_,g=sample(n,false);cpu=cpu+t;gct=gct+g end
    local _,heap,_,retained,reads=sample(n,true)
    print(("%s rows=%d reads=%d avg_validation_ms=%.3f heap_paused_KiB=%.1f retained_KiB=%.1f avg_fullGC_ms=%.3f n=%d"):format(mode,n,reads,cpu/reps,heap,retained,gct/reps,reps))
end
local _,_,_,_,reads=sample(128,true,true);assert(reads==256)
print("8 compatible callbacks including initial two -> one complete validation, 256 getters for 128 rows.")

