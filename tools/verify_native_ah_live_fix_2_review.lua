-- SPDX-License-Identifier: MIT
-- Review only. Lua 5.1, from the feature worktree, arg[1] = installed build's AH Shared folder.
local file=assert(io.open("tools/verify_native_ah_live_fix_review.lua","rb"))
local source=file:read("*a"):gsub("\r\n","\n")
file:close()
local boundary=assert(source:find("\ndo\n",1,true))
local fixture,output,rows=assert(loadstring(source:sub(1,boundary).."return fixture,output,rows"))()
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local close="AUCTION_HOUSE_CLOSED"
local keyEvent="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local update="COMMODITY_SEARCH_RESULTS_UPDATED"
local function fail()error("injected review exception")end

-- Original AH call; two timer cancels, deregistration, script detachment,
-- storage, chat and both clocks all fail in its post-hook. Replay stale closures
-- *during* teardown, after repair and again after a second owner has armed.
do
    local c,e=fixture()
    local calls,cancels,unregs,detaches=0,0,0,0
    local oldFrame,oldQuiet,oldDeadline
    local create,timer=e.CreateFrame,e.C_Timer.NewTimer
    e.CreateFrame=function(...)
        local f=create(...)
        local set=f.SetScript
        f.SetScript=function(self,event,fn)
            if not fn then detaches=detaches+1;fail() end
            return set(self,event,fn)
        end
        f.UnregisterAllEvents=function()unregs=unregs+1;fail()end
        return f
    end
    e.C_Timer.NewTimer=function(delay,fn)
        if delay==2 then oldQuiet=fn elseif delay==20 then oldDeadline=fn end
        local t=timer(delay,fn)
        t.Cancel=function()
            cancels=cancels+1
            oldQuiet();oldDeadline();oldFrame(nil,ready)
            fail()
        end
        return t
    end
    c.api.QueryOwnedAuctions=function()calls=calls+1 end
    c.query()
    oldFrame=c.listener
    local mono,wall,chat,realm=e.GetTime,e.time,e.print,e.GetRealmName
    local cache=setmetatable({schema=1},{__newindex=fail})
    c.app.character.nativeAHActiveTrace=cache
    e.GetTime,e.time,e.print,e.GetRealmName=fail,fail,fail,fail
    assert(pcall(c.api.QueryOwnedAuctions))
    oldQuiet();oldDeadline();oldFrame(nil,ready)
    assert(calls==1 and cancels==2 and unregs==1 and detaches==1 and c.sends==0 and not cache.attempt)
    e.GetTime,e.time,e.print,e.GetRealmName=mono,wall,chat,realm
    setmetatable(cache,nil)
    local log=output(c,"log active")
    local a=assert(c.attempt())
    assert(a.ended.signal=="QueryOwnedAuctions" and a.ended.code=="foreign" and not a.sent and a.clockFailure and a.storageFailure)
    assert(#a.cleanupErrors==3 and log:find("QueryOwnedAuctions",1,true))
    c.advance(25);assert(c.sends==0)
    e.CreateFrame,e.C_Timer.NewTimer=create,timer
    c.query();oldQuiet();oldDeadline();oldFrame(nil,close)
    c.advance(2);assert(c.sends==1)
    c.app.nativeAHCommand("stop");c.query();assert(c.sends==1 and c.app.character.nativeAHActiveStart.failure.check=="session.sent")
    print("Combined teardown: original=1, own=0, 3 reported cleanup errors; in-memory cause survived failed clocks, chat and storage; stale callbacks inert after failed detachment and new owner.")
end

-- Error in an event getter, unverified optional realm, changed visit, stale clocks
-- and reentrant actions during the pre-send check exercise separate entry points.
do
    local c,e,k=fixture()
    e.GetRealmName=fail
    c.query();c.advance(2);rows(c);c.emit(update,2840);c.emit(keyEvent,k);c.advance(0)
    assert(c.sends==1 and c.report().context:find("?",1,true) and c.report().requestKey=="2840/10/0/0")
    c,e,k=fixture()
    c.query();c.advance(2);rows(c)
    e.AuctionHouseFrame.GetDisplayMode=fail
    c.emit(keyEvent,k);c.advance(30)
    assert(c.attempt().ended.code=="api_error" and c.attempt().ended.failure.check=="AuctionHouseFrame.GetDisplayMode" and not c.report())
    c.query();assert(c.sends==1)
    c,e=fixture();c.query()
    c.app.shopping.epoch=2;c.advance(2)
    assert(c.sends==0 and c.attempt().ended.code=="interrupted")
    c,e=fixture()
    local n=0
    c.api.QueryOwnedAuctions=function()n=n+1 end
    c.query()
    local normal=c.api.GetItemKeyInfo
    c.api.GetItemKeyInfo=function(...)c.api.QueryOwnedAuctions();return normal(...)end
    c.advance(2);c.advance(30)
    assert(n==1 and c.sends==0 and c.attempt().ended.signal=="QueryOwnedAuctions")
    print("Realm failure alone permits one diagnostic with missing metadata; event exception, visit change and reentrant pre-send conflict fail closed.")
end

-- Show which timestamp the operator actually sees for the terminating foreign result.
do
    local c=fixture()
    c.query();local t=c.now;c.advance(1.75);c.emit("BIDS_UPDATED")
    local a=c.attempt()
    assert(c.sends==0 and a.lastResult.signal==a.ended.signal and a.ended.at==t+1.75 and a.lastResult.at==t)
    print(("A71: BIDS_UPDATED delivered at %.2f; lastResult.at=%.2f; ended.at=%.2f."):format(c.now,a.lastResult.at,a.ended.at))
end

-- An overlapping command from a completed, earlier attempt is still shown
-- alongside a later primary command that had no overlapping input.
do
    local c=fixture()
    c.query();c.query()
    local old=c.app.character.nativeAHActiveExtraStart.attemptID
    c.app.nativeAHCommand("stop")
    c.app.shopping.open=false;c.query()
    local current=c.app.character.nativeAHActiveStart
    local txt=output(c,"status")
    assert(current.failure.check=="shopping.open" and txt:find(old,1,true) and txt:find(current.attemptID,1,true) and not current.sent)
    print("A72: old additional command displayed beside unrelated new refusal; distinct IDs, zero sends.")
end

-- Retiring a frame after cleanup failure is protected. A normally unregistered
-- frame is instead reused. A retained OnEvent closure can thus address a later run.
do
    local c=fixture()
    c.query();local old=c.listener
    c.app.nativeAHCommand("stop")
    c.query();assert(old==c.listener)
    old(nil,"BIDS_UPDATED")
    c.advance(2)
    assert(c.sends==0 and c.attempt().ended.signal=="BIDS_UPDATED")
    print("A73: retained successfully unregistered frame callback addresses a new run; injected old BIDS aborts it with zero sends. Native delivery after unregister unproven.")
end

-- Synchronous side effects of a third-party metadata getter occur before the
-- first listener exists. This models a hooked getter, not an ordinary engine event.
do
    local c=fixture()
    local foreign,reads=0,0
    c.api.QueryOwnedAuctions=function()foreign=foreign+1 end
    local normal=c.api.GetItemKeyInfo
    c.api.GetItemKeyInfo=function(...)
        reads=reads+1
        if reads==1 then c.api.QueryOwnedAuctions() end
        return normal(...)
    end
    c.query();c.advance(2)
    assert(foreign==1 and c.sends==1)
    c.app.nativeAHCommand("stop")
    assert(not c.attempt().signalCounts.outbound)
    print("A74: injected first preflight getter dispatches a foreign call before observation; foreign=1, own=1. Requires synchronous getter side effect without subsequent conflict signal.")
end

-- Alternate candidate order in paired measurements. Heap deltas measured in
-- independent fresh fixtures, with GC explicitly controlled.
do
    local f=assert(io.open("tools/verify_native_ah_02c_fix_2.lua","rb"))
    local s=f:read("*a")
    f:close()
    local p=assert(s:find("local before,after",1,true))
    local ctor=assert(loadstring(s:sub(1,p-1).."\nreturn old,new"))
    setfenv(ctor,setmetatable({arg={arg[1],"reports/tests/ah-native-02-live-fix-2/alpha6","."}},{__index=_G}))
    local old,new=ctor()
    local function burst(factory,heap)
        local c=factory();c.query();c.advance(2)
        assert(c.sends==1)
        local lines=#c.chat
        collectgarbage("collect")
        if heap then collectgarbage("stop") end
        local h=collectgarbage("count")
        local t=os.clock()
        for i=1,10000 do c.emit(ready) end
        local elapsed=(os.clock()-t)*1000
        local growth=collectgarbage("count")-h
        collectgarbage("restart");collectgarbage("collect")
        local retained=collectgarbage("count")-h
        assert(#c.chat==lines)
        c.app.nativeAHCommand("stop")
        assert(c.attempt().readyCount==10000 and c.sends==1 and not c.emit(ready))
        return elapsed,growth,retained
    end
    local a,b={},{}
    for i=1,9 do
        if i%2==1 then a[i]=burst(old);b[i]=burst(new)
        else b[i]=burst(new);a[i]=burst(old) end
    end
    table.sort(a);table.sort(b)
    local _,h6,r6=burst(old,true)
    local _,h7,r7=burst(new,true)
    print(("Paired alternating order; 9 x 10000 READY: median %.1f / %.1f ms A6/A7; GC stopped %.1f / %.1f KiB; retained %+.1f / %+.1f KiB."):format(a[5],b[5],h6,h7,r6,r7))
end

