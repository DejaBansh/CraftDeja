-- SPDX-License-Identifier: MIT
local path=arg[1] or "tools/forever-ah-phase1/CraftDejaForeverAHPhase1"
local ns={}
assert(loadfile(path.."/Driver.lua"))("CraftDejaForeverAHPhase1",ns)
local OPEN,CLOSE="AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED"
local READY="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local KEY="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local item={itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0}
local passed=0
local function test(name,fn)
    local ok,err=xpcall(fn,debug.traceback)
    assert(ok,name..": "..tostring(err))
    passed=passed+1
    print("PASS "..name)
end
local function fixture()
    local c={now=100,listeners={},old={},timers={},readCount=0,timeReads=0,sendCount=0,samples=0}
    local port={origin="simulator",clockName="fixture_clock",endpoint={session="ui",owner={}},
        interruptHook={PlaceBid=true},memory=function()c.samples=c.samples+1;return 100+c.samples end}
    c.port=port
    port.now=function()
        c.timeReads=c.timeReads+1
        if c.clockFault then return c.clockFault() end
        return c.now
    end
    for _,kind in ipairs({"regular","independent","hook"}) do
        local lane=kind
        port[lane=="hook" and "hooks" or lane]=function(deliver)
            c.old[lane]=deliver
            return {
                enable=function()
                    c.listeners[lane]=deliver
                    if c.onEnable then return c.onEnable(lane) end
                    return true
                end,
                alive=function()
                    if c.onAlive then return c.onAlive(lane) end
                    return c.listeners[lane]==deliver
                end,
                remove=function()
                    if c.beforeRemove then
                        local go=c.beforeRemove(lane)
                        if go==false then return false end
                    end
                    c.listeners[lane]=nil
                    if c.afterRemove then return c.afterRemove(lane) end
                    return true
                end,
            }
        end
    end
    port.timer=function(delay,callback)
        local timer={active=true,at=c.now+delay,fire=callback,cancelCalls=0}
        c.timers[#c.timers+1]=timer
        if c.onTimer then c.onTimer(timer) end
        if c.withholdTimer then return nil end
        return {remove=function()
            timer.cancelCalls=timer.cancelCalls+1
            if c.refuseCancel then return false end
            timer.active=false
            return true
        end}
    end
    port.ready=function()c.readCount=c.readCount+1;if c.ready then return c.ready() end;return true end
    port.bids=function()c.readCount=c.readCount+1;return true end
    port.clockProbe=function()c.readCount=c.readCount+1;if c.probe then return c.probe() end;return true end
    port.send=function()c.sendCount=c.sendCount+1;error("test transport must be unreachable")end
    c.driver=ns.newPassiveDriver(port)
    function c.emit(name,...)
        for _,lane in ipairs({"regular","independent"}) do
            local handler=c.listeners[lane]
            if handler then handler(name,...) end
        end
    end
    function c.advance(target)
        assert(target>=c.now)
        for _,timer in ipairs(c.timers) do
            if timer.active and timer.at<=target then
                timer.active=false
                c.now=math.max(c.now,timer.at)
                timer.fire()
            end
        end
        c.now=math.max(c.now,target)
    end
    function c.closed(reason,cleanup)
        local run=assert(c.driver.result())
        assert(run.reason==reason,run.reason.." vs "..reason)
        assert(run.cleanup==(cleanup or "complete"),run.cleanup)
        assert(run.origin=="simulator" and not run.clockQualified and run.phase==1)
        assert(run.ownAHCalls==0 and c.sendCount==0 and run.priceReports==0 and run.rowGetters==0)
        if run.cleanup=="complete" then
            assert(next(c.listeners)==nil)
            for _,timer in ipairs(c.timers) do assert(not timer.active) end
        end
        return run
    end
    return c
end
local function start(c)
    assert(c.driver.start("observe"))
    return c
end
local function opened(c)
    c.emit(OPEN)
    assert(c.driver.status()=="open")
    return c
end
local function signalExists(run,lane,name)
    for _,event in ipairs(run.trace) do if event.lane==lane and event.name==name then return true end end
end
local function oldCallbacks(c)
    local clocks,reads=c.timeReads,c.readCount
    for _,deliver in pairs(c.old) do deliver(KEY,item) end
    for _,timer in ipairs(c.timers) do timer.fire() end
    assert(c.timeReads==clocks and c.readCount==reads and c.sendCount==0)
end

test("observed independent handoff before, during and after physical detach",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then
            assert(c.listeners.regular==nil and c.listeners.independent)
            c.emit(KEY,item)
        end
        return true
    end
    assert(c.driver.handoff() and not c.listeners.regular and c.listeners.independent)
    c.emit(CLOSE)
    local r=c.closed("passive_observed")
    assert(r.preDetach and r.afterDetach and r.finishedAt==100)
    assert(signalExists(r,"regular",OPEN) and signalExists(r,"independent",OPEN))
    assert(signalExists(r,"independent",KEY) and not signalExists(r,"regular",KEY))
    assert(signalExists(r,"independent",CLOSE) and not signalExists(r,"regular",CLOSE))
    oldCallbacks(c)
end)
test("registered flag cannot replace the independent opening delivery",function()
    local c=start(fixture())
    c.listeners.regular(OPEN)
    assert(not c.driver.handoff())
    c.driver.stop()
    local r=c.closed("stopped")
    assert(not r.preDetach and not r.afterDetach)
end)
test("disabled independent ingress vetoes handoff",function()
    local c=opened(start(fixture()))
    c.onAlive=function()return false end
    assert(not c.driver.handoff())
    c.closed("observation_lost")
end)
test("flags and test calls cannot create a post-detach witness",function()
    local c=opened(start(fixture()))
    assert(c.driver.handoff())
    c.advance(170)
    local r=c.closed("deadline_queue")
    assert(r.preDetach and not r.afterDetach)
end)
test("second owner blocked while observation is active and recorded",function()
    local c=opened(start(fixture()))
    assert(c.driver.checkContender()=="busy")
    c.driver.stop()
    assert(signalExists(c.closed("stopped"),"control","second_owner"))
end)
for _,binding in ipairs({"session","owner"}) do
    test("actual "..binding.." change invalidates old delivery",function()
        local c=opened(start(fixture()))
        c.port.endpoint[binding]={}
        c.emit(READY)
        local r=c.closed("binding_lost")
        assert(not signalExists(r,"regular",READY))
        oldCallbacks(c)
    end)
end
test("old callbacks do not alter a new owner after confirmed cleanup",function()
    local c=opened(start(fixture()))
    c.port.endpoint.owner={}
    c.driver.bindingCheck()
    c.closed("binding_lost")
    local stale,staleTimer=c.old,c.timers[1]
    c.old={}
    local new=ns.newPassiveDriver(c.port)
    assert(new.start("observe"))
    local clocks,reads=c.timeReads,c.readCount
    for _,deliver in pairs(stale) do deliver(OPEN) end
    staleTimer.fire()
    assert(c.timeReads==clocks and c.readCount==reads and new.status()=="waiting_open")
    new.stop()
end)
for _,lane in ipairs({"independent","regular","hook"}) do
    for _,fault in ipairs({"false","exception"}) do
        test(lane.." partial registration "..fault.." is rolled back",function()
            local c=fixture()
            c.onEnable=function(which)
                if which~=lane then return true end
                if fault=="exception" then error("partial registration",0) end
                return false
            end
            assert(not c.driver.start("observe"))
            c.closed(fault=="exception" and "api_error" or "registration_failed")
            assert(#c.timers==0)
            oldCallbacks(c)
        end)
    end
end
for _,fault in ipairs({"refused","throw before","throw after"}) do
    test("unconfirmed listener "..fault.." quarantines endpoint",function()
        local c=opened(start(fixture()))
        if fault=="throw after" then
            c.afterRemove=function(lane) if lane=="regular" then error("detach after remove",0) end;return true end
        else
            c.beforeRemove=function(lane)
                if lane~="regular" then return true end
                if fault=="throw before" then error("detach before remove",0) end
                return false
            end
        end
        assert(not c.driver.handoff())
        local r=c.closed("removal_unconfirmed","failed")
        assert(r.resources.regular=="failed" and r.resources.independent=="removed")
        assert(c.driver.checkContender()=="quarantined")
        oldCallbacks(c)
    end)
end
test("unknown timer handle leaves the endpoint quarantined",function()
    local c=fixture();c.withholdTimer=true
    assert(not c.driver.start("observe"))
    c.closed("timer_unconfirmed","failed")
    assert(c.timers[1].active and c.driver.checkContender()=="quarantined")
    local n=c.timeReads
    c.advance(172)
    assert(c.timeReads==n and c.driver.checkContender()=="quarantined")
end)
test("stop during timer creation cancels the later returned handle",function()
    local c=fixture()
    c.onTimer=function()
        c.driver.stop()
        assert(c.driver.result().cleanup=="pending" and c.driver.checkContender()=="busy")
    end
    assert(not c.driver.start("observe"))
    c.closed("stopped")
    assert(c.timers[1].cancelCalls==1)
    oldCallbacks(c)
end)
test("cancel refusal leaves one inert tail timer and a quarantined endpoint",function()
    local c=start(fixture());c.refuseCancel=true
    c.driver.stop()
    c.closed("stopped","failed")
    assert(c.timers[1].active and c.driver.checkContender()=="quarantined")
    local reads=c.timeReads;c.advance(170)
    assert(c.timeReads==reads and not c.timers[1].active)
end)
test("native MORE during the physical detach is observed and stops the run",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then c.listeners.hook("RequestMoreCommoditySearchResults",2840) end
        return true
    end
    assert(not c.driver.handoff())
    local r=c.closed("native_more")
    assert(r.moreObserved==1 and not r.afterDetach)
    oldCallbacks(c)
end)
test("session loss during the physical detach aborts without arming another listener",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then c.port.endpoint.session="new" end
        return true
    end
    assert(not c.driver.handoff())
    c.closed("binding_lost")
end)
test("stop during listener enable keeps cleanup pending until the call returns",function()
    local c=fixture()
    c.onEnable=function(lane)
        if lane=="regular" then
            c.driver.stop()
            assert(c.driver.result().cleanup=="pending" and c.driver.checkContender()=="busy")
        end
        return true
    end
    assert(not c.driver.start("observe"))
    c.closed("stopped")
    assert(#c.timers==0)
    oldCallbacks(c)
end)
test("owner loss during a getter preserves the post-call sample and stops followup reads",function()
    local c=opened(start(fixture()))
    c.ready=function()c.now=150;c.port.endpoint.owner={};error("ready plus owner loss",0)end
    assert(not c.driver.readiness())
    local r=c.closed("binding_lost")
    assert(r.errors[1].detail=="ready plus owner loss" and c.readCount==1)
    for _,call in ipairs(r.calls) do
        if call.name=="IsThrottledMessageSystemReady" then assert(call.after==150) end
    end
end)
test("transaction event during detach is seen by the independent input",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then c.emit("COMMODITY_PURCHASE_SUCCEEDED") end
        return true
    end
    assert(not c.driver.handoff())
    local r=c.closed("interrupted_event")
    assert(signalExists(r,"independent","COMMODITY_PURCHASE_SUCCEEDED") and not r.afterDetach)
end)
test("close before handoff records the abort and releases resources",function()
    local c=opened(start(fixture()))
    c.emit(CLOSE)
    c.closed("unexpected_close")
end)
test("immutable payload snapshot records the pre-mutation key and no price",function()
    local c=start(fixture())
    local key={itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0}
    c.listeners.hook("SendSearchQuery",key,{},false)
    key.itemLevel=9
    c.driver.stop()
    local r=c.closed("stopped")
    assert(r.trace[1].value=="2840/10/0/0 argc=3" and r.hookDeliveries==1)
    r.trace[1].value="damaged external copy"
    assert(c.driver.result().trace[1].value=="2840/10/0/0 argc=3")
end)
test("bounded trace overflow cannot yield a valid passive report",function()
    local c=start(fixture())
    for i=1,130 do c.emit(READY) end
    local r=c.closed("trace_overflow")
    assert(#r.trace==256 and r.omitted==1 and not r.afterDetach)
    oldCallbacks(c)
end)
test("sampled memory and delayed memory observation are distinct",function()
    local c=start(fixture())
    c.driver.stop()
    local r=c.closed("stopped")
    assert(r.heap.beforeStart and r.heap.sampledPeak>=r.heap.beforeStart and r.heap.terminal)
    assert(not r.heap.laterObservation)
    assert(c.driver.markTail())
    assert(c.driver.result().heap.laterObservation)
    -- Only the harness forces a collection. The packaged client has no collect/reset path.
    collectgarbage("collect")
    assert(c.driver.markTail())
    assert(c.driver.result().heap.afterNaturalGC and not c.driver.markTail())
end)
for _,name in ipairs({"metadata","stability","item","queue"}) do
    local limit=({metadata=2,stability=3,item=20,queue=70})[name]
    for _,edge in ipairs({-.001,0,.001}) do
        test(name.." deadline edge "..edge.." after delayed getter exception",function()
            local c=fixture()
            assert(c.driver.start("clock"))
            for _,t in ipairs(c.timers) do
                if t.at==100+limit then
                    c.now=t.at-.002
                    c.probe=function()c.now=t.at+edge;error("boundary probe failure",0)end
                    t.active=false
                    t.fire()
                    break
                end
            end
            local r=c.closed(edge<0 and "api_error" or "deadline_"..name)
            local proof=assert(r.boundaries[name])
            assert(proof.beforeResult=="before" and proof.afterResult==(edge<0 and "before" or name))
            assert(r.errors[1].detail=="boundary probe failure")
        end)
    end
end
test("phase-specific clock checks preserve overall then item priority",function()
    assert(ns.passiveDeadline({queue=170,item=170,stability=170,metadata=170},170)=="queue")
    assert(ns.passiveDeadline({queue=171,item=170,stability=170,metadata=170},170)=="item")
end)
for _,edge in ipairs({-.001,0,.001}) do
    test("real readiness wrapper samples the clock after getter exception "..edge,function()
        local c=opened(start(fixture()))
        c.ready=function()c.now=170+edge;error("ready failed",0)end
        assert(not c.driver.readiness())
        local r=c.closed(edge<0 and "api_error" or "deadline_queue")
        assert(r.errors[1].name=="IsThrottledMessageSystemReady" and r.errors[1].detail=="ready failed")
        for _,call in ipairs(r.calls) do
            if call.name=="IsThrottledMessageSystemReady" then assert(call.after==170+edge and call.elapsed>69) end
        end
        assert(c.readCount==1)
    end)
end
test("clock study four one-shots provide elapsed duration and no timing qualification",function()
    local c=fixture();assert(c.driver.start("clock"))
    c.advance(170)
    local r=c.closed("clock_observed")
    assert(#c.timers==4 and c.readCount==4 and r.callbackCount==4)
    for _,b in pairs(r.boundaries) do assert(b.before==b.target and b.afterResult~="before") end
    oldCallbacks(c)
end)
test("monotonic clock backstep fails closed",function()
    local c=start(fixture())
    c.clockFault=function()return 99 end
    c.emit(OPEN)
    assert(c.closed("clock_fault").clockFaults>0)
end)

test("F801 opening and closing marks leave an unwitnessed detach open",function()
    local c=opened(start(fixture()))
    c.onAlive=function()
        c.emit(KEY,item)
        return true
    end
    -- Avoid recursive emission on the final health verification.
    local sent=false
    local publish=c.onAlive
    c.onAlive=function()
        if not sent then sent=true;return publish() end
        return true
    end
    assert(c.driver.handoff())
    c.emit(KEY,item)
    c.emit(CLOSE)
    local r=c.closed("passive_observed")
    assert(r.preDetach and r.afterDetach and not r.duringDetach and not r.detachWitness)
    assert(r.verdict=="handoff_unverified" and r.handoffProof=="open")
    local state,cleanup=c.driver.status()
    assert(state=="handoff_unverified" and cleanup=="complete")
end)
test("F801 only a suitable independent delivery inside physical detach qualifies",function()
    local c=opened(start(fixture()))
    c.beforeRemove=function(lane)
        if lane=="regular" then
            c.emit(KEY,item,123)
            c.emit(READY)
        end
        return true
    end
    assert(c.driver.handoff())
    c.emit(CLOSE)
    local r=c.closed("passive_observed")
    assert(r.verdict=="passive_observed" and r.handoffProof=="witnessed" and r.duringDetach)
    assert(r.detachBegin<r.detachWitness and r.detachWitness<r.detachConfirmed and r.detachConfirmed<r.closeSequence)
    assert(r.trace[r.detachWitness].lane=="independent" and r.trace[r.detachWitness].name==READY)
end)
test("F801 malformed or unrelated interval notifications cannot complete handoff proof",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then
            c.emit(KEY,item,123)
            c.emit(READY,nil)
            c.emit("COMMODITY_SEARCH_RESULTS_UPDATED",0)
            c.emit("DOCUMENTATION_TEST_NOTE")
        end
        return true
    end
    assert(c.driver.handoff())
    c.emit(CLOSE)
    local r=c.closed("passive_observed")
    assert(r.verdict=="handoff_unverified" and r.handoffProof=="open" and not r.duringDetach)
end)
test("F801 a conflict after an overlap witness still vetoes observation",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then c.emit(READY);c.emit("PLAYER_REGEN_DISABLED") end
        return true
    end
    assert(not c.driver.handoff())
    local r=c.closed("interrupted_event")
    assert(r.duringDetach and r.handoffProof=="open" and not r.afterDetach)
end)
test("F801 reentrant handoff cannot restart the detach window",function()
    local c=opened(start(fixture()))
    local entered=false
    c.onAlive=function()
        if not entered then
            entered=true
            assert(not c.driver.handoff())
        end
        return true
    end
    assert(c.driver.handoff())
    c.emit(CLOSE)
    assert(c.closed("passive_observed").detachBegin)
end)
test("F802 retired regular callback has no effects from removal entry onwards",function()
    local c=opened(start(fixture()))
    local old=c.old.regular
    c.beforeRemove=function(lane)
        if lane=="regular" then
            local reads=c.timeReads
            old("PLAYER_REGEN_DISABLED")
            assert(c.timeReads==reads)
            c.emit(READY)
        end
        return true
    end
    assert(c.driver.handoff())
    local clocks=c.timeReads
    old("PLAYER_REGEN_DISABLED")
    assert(c.timeReads==clocks and c.driver.status()=="waiting_close")
    c.emit(CLOSE)
    assert(c.closed("passive_observed").handoffProof=="witnessed")
end)
test("F802 retired regular callback cannot prevent the live independent input veto",function()
    local c=opened(start(fixture()))
    assert(c.driver.handoff())
    local clocks=c.timeReads
    c.old.regular("PLAYER_REGEN_DISABLED")
    assert(c.timeReads==clocks and c.driver.status()=="waiting_close")
    c.emit("PLAYER_REGEN_DISABLED")
    local r=c.closed("interrupted_event")
    assert(signalExists(r,"independent","PLAYER_REGEN_DISABLED"))
end)
local function fire(c,i,when)
    local timer=c.timers[i]
    if timer.active then timer.active=false end
    c.now=when or math.max(c.now,timer.at)
    timer.fire()
end
for skip=1,3 do
    test("F803 missing timer "..skip.." leaves the series incomplete",function()
        local c=fixture()
        assert(c.driver.start("clock"))
        for i=1,4 do if i~=skip then fire(c,i) end end
        local r=c.closed("clock_incomplete")
        assert(r.clockDeliveries==3)
        local before=c.timeReads
        fire(c,skip)
        assert(c.timeReads==before and c.driver.status()=="clock_incomplete")
    end)
end
test("F803 duplicated delivery cannot fill a missing interval",function()
    local c=fixture();assert(c.driver.start("clock"))
    fire(c,1);local reads=c.timeReads;fire(c,1)
    assert(c.timeReads==reads)
    fire(c,3);fire(c,4)
    local r=c.closed("clock_incomplete")
    assert(r.clockDeliveries==3 and r.boundaries.metadata.delivery==1 and not r.boundaries.stability)
end)
test("F803 stale timer from a different owner cannot count in a new run",function()
    local c=fixture();assert(c.driver.start("clock"))
    local old=c.timers[1]
    c.driver.stop()
    c.closed("stopped")
    local new=ns.newPassiveDriver(c.port)
    assert(new.start("clock"))
    local before=c.timeReads;old.fire();assert(c.timeReads==before)
    for i=5,8 do fire(c,i) end
    local r=new.result()
    assert(r.reason=="clock_observed" and r.clockDeliveries==4 and r.boundaries.metadata.generation==r.generation)
end)
for _,i in ipairs({1,2,3}) do
    local phase=({"metadata","stability","item"})[i]
    test("F803 "..phase.." delivery at the next boundary is incomplete",function()
        local c=fixture();assert(c.driver.start("clock"))
        for j=1,4 do fire(c,j,j==i and c.timers[i+1].at or nil) end
        local r=c.closed("clock_incomplete")
        assert(r.clockDeliveries==4 and r.boundaries[phase].deliveredAt==c.timers[i+1].at)
    end)
end
test("F803 time consumed inside a getter invalidates a late prior interval",function()
    local c=fixture();assert(c.driver.start("clock"))
    c.probe=function()if c.now==102 then c.now=103 end;return true end
    for i=1,4 do fire(c,i) end
    local r=c.closed("clock_incomplete")
    assert(r.boundaries.metadata.deliveredAt==102 and r.boundaries.metadata.after==103)
end)
test("F803 late terminal delivery preserves complete earlier evidence and visible lag",function()
    local c=fixture();assert(c.driver.start("clock"))
    for i=1,3 do fire(c,i) end
    fire(c,4,171)
    local r=c.closed("clock_observed")
    assert(r.boundaries.queue.target==170 and r.boundaries.queue.deliveredAt==171)
end)
test("F803 out of order timers at the same time cannot complete the clock series",function()
    local c=fixture();assert(c.driver.start("clock"))
    fire(c,2);fire(c,1);fire(c,3);fire(c,4)
    local r=c.closed("clock_incomplete")
    assert(r.boundaries.metadata.delivery==2 and r.boundaries.stability.delivery==1)
end)
test("F805 conflict is terminal before the first reentrant clock read",function()
    local c=opened(start(fixture()))
    c.afterRemove=function(lane)
        if lane=="regular" then c.emit(READY) end
        return true
    end
    assert(c.driver.handoff())
    local prohibited=c.old.independent
    local samples=0
    c.clockFault=function()
        samples=samples+1
        assert(c.driver.status()=="interrupted_event")
        prohibited(CLOSE)
        prohibited(READY)
        return c.now
    end
    c.emit("ITEM_SEARCH_RESULTS_ADDED",item)
    local r=c.closed("interrupted_event")
    assert(samples>0 and r.clockFaults==0 and r.verdict==r.reason and r.duringDetach)
    assert(r.handoffProof=="open" and not r.afterDetach and r.conflictName=="ITEM_SEARCH_RESULTS_ADDED")
    assert(r.conflictLane=="independent" and r.trace[r.conflictSequence].name==r.conflictName)
end)
test("F805 conflict during physical detach survives reentrant cleanup and refusal",function()
    local c=opened(start(fixture()))
    c.beforeRemove=function(lane)
        if lane=="regular" then
            c.emit(READY)
            c.emit("ITEM_SEARCH_RESULTS_ADDED",item)
            c.emit(CLOSE)
            return false
        end
        c.old.independent("COMMODITY_SEARCH_RESULTS_UPDATED",2840)
        return true
    end
    assert(not c.driver.handoff())
    local r=c.closed("interrupted_event","failed")
    assert(r.verdict==r.reason and r.duringDetach and r.handoffProof=="open" and not r.afterDetach)
    assert(c.driver.checkContender()=="quarantined" and r.conflictPayload=="2840/10/0/0 argc=1")
    oldCallbacks(c)
end)
test("F805 observed conflict survives a full event trace",function()
    local c=opened(start(fixture()))
    for _=1,126 do c.emit(READY) end
    c.old.independent(READY)
    c.old.independent(READY)
    c.old.independent("ITEM_SEARCH_RESULTS_ADDED",item)
    local r=c.closed("interrupted_event")
    assert(#r.trace==256 and r.omitted==1 and r.conflictName=="ITEM_SEARCH_RESULTS_ADDED" and not r.conflictSequence)
    assert(r.verdict==r.reason and r.handoffProof=="open")
end)
test("F805 callback after terminal success cannot create a post-decision conflict",function()
    local c=opened(start(fixture()))
    c.beforeRemove=function(lane)
        if lane=="regular" then
            c.emit(READY)
        elseif lane=="independent" then
            local reads=c.timeReads
            c.old.independent("ITEM_SEARCH_RESULTS_ADDED",item)
            c.old.hook("RequestMoreItemSearchResults",item)
            assert(c.timeReads==reads)
        end
        return true
    end
    assert(c.driver.handoff())
    c.emit(CLOSE)
    local r=c.closed("passive_observed")
    assert(r.handoffProof=="witnessed" and not r.conflictName and not signalExists(r,"independent","ITEM_SEARCH_RESULTS_ADDED"))
end)
test("F806 invalid independent closing mark cannot establish closing proof",function()
    local c=opened(start(fixture()))
    c.beforeRemove=function(lane)
        if lane=="regular" then c.emit(READY) end
        return true
    end
    assert(c.driver.handoff())
    c.emit(CLOSE,nil)
    local r=c.closed("invalid_event_signature")
    assert(r.conflictName==CLOSE and r.duringDetach and not r.afterDetach and not r.closeSequence)
    assert(r.conflictPayload=="argc=1" and r.handoffProof=="open")
end)print(("PASS %d passive driver scenarios"):format(passed))
