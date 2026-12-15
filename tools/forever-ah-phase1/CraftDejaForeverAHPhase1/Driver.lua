-- SPDX-License-Identifier: MIT
local _, addon = ...
local LIMITS = {metadata=2, stability=3, item=20, queue=70}
local TIME_ORDER = {"queue", "item", "stability", "metadata"}
local TIMER_ORDER = {"metadata", "stability", "item", "queue"}
local NEXT_TIMER = {metadata="stability",stability="item",item="queue"}
local generation = 0
local TRACE_LIMIT, SAMPLE_LIMIT = 256, 512
local leases = setmetatable({}, {__mode="k"})
local INTERRUPT_EVENT={
    ITEM_SEARCH_RESULTS_ADDED=true,AUCTION_HOUSE_BROWSE_RESULTS_ADDED=true,
    COMMODITY_PURCHASE_SUCCEEDED=true,COMMODITY_PURCHASE_FAILED=true,AUCTION_HOUSE_PURCHASE_COMPLETED=true,
    AUCTION_HOUSE_AUCTION_CREATED=true,AUCTION_CANCELED=true,PLAYER_REGEN_DISABLED=true,
    AUCTION_HOUSE_SHOW_ERROR=true,AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED=true,
}
local HANDOFF_EVENT={
    ITEM_SEARCH_RESULTS_UPDATED=true,AUCTION_HOUSE_BROWSE_RESULTS_UPDATED=true,
    BIDS_UPDATED=true,OWNED_AUCTIONS_UPDATED=true,
    AUCTION_HOUSE_THROTTLED_MESSAGE_SENT=true,AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED=true,
}
local HANDOFF_HOOK={
    SendBrowseQuery=true,SendSearchQuery=true,SendSellSearchQuery=true,
    SearchForItemKeys=true,SearchForFavorites=true,QueryBids=true,QueryOwnedAuctions=true,
}
local function finite(n)
    return type(n)=="number" and n>=0 and n<math.huge
end
local function whole(n)
    return finite(n) and n<=9007199254740991 and n%1==0
end
local function keyText(key)
    if type(key)~="table" or getmetatable(key)~=nil then return end
    local id,level,suffix,pet=key.itemID,key.itemLevel,key.itemSuffix,key.battlePetSpeciesID
    if whole(id) and id>0 and whole(level) and whole(suffix) and whole(pet) then
        return ("%d/%d/%d/%d"):format(id,level,suffix,pet)
    end
end
local function deadline(bounds, time)
    for _, name in ipairs(TIME_ORDER) do
        if bounds[name] and time>=bounds[name] then return name end
    end
end

function addon.newPassiveDriver(port)
    local endpoint, origin = port.endpoint, port.origin
    local used, current, report = false
    local driver = {}
    local finish, dispose

    local function trace(run, lane, name, value)
        if #run.trace>=TRACE_LIMIT then
            run.omitted=run.omitted+1
            if run.active then finish(run,run.conflictReason or "trace_overflow") end
            return
        end
        local seq=#run.trace+1
        run.trace[seq]={seq=seq,t=run.now,lane=lane,name=name,value=value}
        return seq
    end

    local function heap(run, field)
        local ok,kib=pcall(port.memory)
        if not ok or not finite(kib) then return end
        run.heap.sampleCount=run.heap.sampleCount+1
        if field then run.heap[field]=kib end
        if run.active or field=="terminal" then
            run.heap.sampledPeak=math.max(run.heap.sampledPeak or 0,kib)
        end
    end

    local function clock(run)
        if run.readingClock then
            run.clockFaults=run.clockFaults+1
            return nil
        end
        run.clockCalls=run.clockCalls+1
        run.readingClock=true
        local ok,t=pcall(port.now)
        run.readingClock=false
        if not ok or not finite(t) or (run.now and t<run.now) then
            run.clockFaults=run.clockFaults+1
            return nil
        end
        run.now=t
        return t
    end

    local function recordError(run, name, value)
        if #run.errors>=16 then return end
        run.errors[#run.errors+1]={name=name,detail=type(value)=="string" and value:sub(1,160) or type(value)}
    end

    local function enforce(run, bounds, t)
        if not run.active then return false end
        if endpoint.session~=run.session or endpoint.owner~=run.owner then
            finish(run,"binding_lost");return false
        end
        if not t then finish(run,"clock_fault");return false end
        local expired=deadline(bounds or run.bounds,t)
        if expired then finish(run,"deadline_"..expired);return false end
        return true
    end

    local function check(run, bounds)
        if not run.active then return false end
        if endpoint.session~=run.session or endpoint.owner~=run.owner then
            finish(run,"binding_lost");return false
        end
        return enforce(run,bounds,clock(run))
    end

    -- Capture errors before rechecking the clock: expiry remains the terminal reason.
    local function invoke(run, name, bounds, fn, settle, ...)
        if not check(run,bounds) then return end
        if not run.active then return end
        local before=run.now
        local measurement=run.measurement
        run.depth=run.depth+1
        local ok,value=pcall(fn,...)
        if not ok then recordError(run,name,value) end
        if settle then settle(ok,value) end
        local after=clock(run)
        local valid=enforce(run,bounds,after)
        if measurement and measurement.label==name then
            local kind,target=measurement.kind,measurement.target
            run.boundaries[kind]={target=target,before=before,after=after,ok=ok,
                deliveredAt=measurement.deliveredAt,delivery=measurement.delivery,generation=run.generation,
                beforeResult=deadline({[kind]=target},before) or "before",
                afterResult=after and (deadline({[kind]=target},after) or "before") or "clock_fault"}
        end
        if #run.calls<SAMPLE_LIMIT then
            run.calls[#run.calls+1]={name=name,before=before,after=after,
                elapsed=after and after-before or nil,ok=ok,continuing=valid}
        else
            run.omittedCalls=run.omittedCalls+1
            if run.active then finish(run,"sample_overflow") end
        end
        if valid and not ok then
            local expired=measurement and run.boundaries[measurement.kind]
            finish(run,expired and expired.afterResult~="before" and "deadline_"..expired.afterResult or "api_error")
        end
        run.depth=run.depth-1
        if not run.active then dispose(run) end
        if run.active and ok then return true,value end
    end

    local function resource(run,name,firstState)
        local slot={name=name,state=firstState or "new"}
        run.resources[#run.resources+1]=slot
        return slot
    end

    local function cleanupEvidence(run,slot,rows)
        if not rows then return end
        for _,row in ipairs(rows) do
            row.resource=slot.name
            run.cleanupCalls[#run.cleanupCalls+1]=row
        end
    end

    local function remove(run,slot)
        if slot.state=="removed" or slot.state=="fired" or slot.state=="failed" then return end
        if slot.state=="new" then slot.state="removed";return end
        if slot.state=="registering" or slot.state=="removing" then return end
        slot.state="removing"
        slot.authority=nil
        local fn=slot.handle and slot.handle.remove
        local before=clock(run)
        local handoff=slot.name=="regular" and run.active and run.handoff=="detaching"
        if handoff then run.detachWindow=true end
        local ok,value,rows,confirm=pcall(fn)
        if handoff then run.detachWindow=false end
        local after=clock(run)
        if #run.calls<SAMPLE_LIMIT then
            run.calls[#run.calls+1]={name="remove_"..slot.name,before=before,after=after,
                elapsed=before and after and after-before or nil,ok=ok,confirmed=ok and value==true,
                pending=ok and value=="pending"}
        end
        if ok then cleanupEvidence(run,slot,rows) end
        if ok and value==true then
            slot.state="removed"
        elseif ok and value=="pending" and slot.name=="independent" and not run.active and type(confirm)=="function" then
            slot.state="confirming"
            run.pendingRemoval,slot.confirm=slot,confirm
            run.cleanupConfirmation="pending"
        else
            slot.state="failed"
            recordError(run,"remove_"..slot.name,value)
        end
        slot.handle=nil
    end

    local function settleCleanup(run)
        local complete=true
        for _,slot in ipairs(run.resources) do
            if slot.state~="removed" and slot.state~="fired" then complete=false end
        end
        run.cleanup=complete and "complete" or "failed"
        if complete and leases[endpoint]==run then leases[endpoint]=nil end
        if not complete and leases[endpoint]==run then leases[endpoint]=false end
        heap(run,"terminal")
        -- A weak-only marker tracks a collection after teardown without forcing or polling GC.
        run.gcMarker=setmetatable({{}},{__mode="v"})
    end

    local function scheduleConfirmation(run,slot)
        local timerSlot=resource(run,"timer_cleanup","registering")
        local gate=run.gate
        local scheduling,inline=true,false
        gate.cleanup=function()
            if scheduling then inline=true;return end
            if leases[endpoint]~=run then return end
            gate.cleanup=nil
            timerSlot.state="fired"
            local confirm=slot.confirm
            slot.confirm=nil
            local ok,confirmed,rows,why=pcall(confirm)
            if ok then cleanupEvidence(run,slot,rows) end
            if #run.calls<SAMPLE_LIMIT then
                run.calls[#run.calls+1]={name="confirm_independent",ok=ok,confirmed=ok and confirmed==true}
            end
            if ok and confirmed==true then
                slot.state,run.cleanupConfirmation="removed","confirmed"
            else
                slot.state,run.cleanupConfirmation="failed","failed"
                recordError(run,"confirm_independent",why or confirmed)
            end
            settleCleanup(run)
        end
        local ok,handle,rows=pcall(port.deferCleanup,function()
            if gate.cleanup then gate.cleanup() end
        end)
        local valid=ok and type(handle)=="table" and getmetatable(handle)==nil and type(handle.remove)=="function"
        if ok then cleanupEvidence(run,timerSlot,rows) end
        run.cleanupCalls[#run.cleanupCalls+1]={resource=timerSlot.name,stage="schedule",name="HandleValidation",
            ok=ok,valueType=type(handle),value=valid and "handle" or "unconfirmed",
            inline=inline,exception=not ok and (type(handle)=="string" and handle:sub(1,160) or type(handle)) or nil}
        scheduling=false
        if valid and not inline then timerSlot.state="active";return end
        gate.cleanup,slot.confirm=nil,nil
        slot.state,run.cleanupConfirmation="failed","failed"
        timerSlot.state=valid and "active" or "failed"
        if valid then
            timerSlot.handle=handle
            remove(run,timerSlot)
        end
        recordError(run,"schedule_cleanup",inline and "inline_delivery" or (ok and "unconfirmed timer handle" or handle))
        settleCleanup(run)
    end

    dispose=function(run)
        if run.active or run.depth~=0 or run.disposing or run.disposed then return end
        run.disposing=true
        for _,slot in ipairs(run.resources) do remove(run,slot) end
        run.disposing,run.disposed=false,true
        local pending=run.pendingRemoval
        run.pendingRemoval=nil
        if pending then scheduleConfirmation(run,pending) else settleCleanup(run) end
    end

    finish=function(run,reason)
        if not run.active then return end
        run.active=false
        run.reason=reason
        run.finishedAt=run.now
        run.gate.delivery,run.gate.timer=nil,nil
        run.cleanup="pending"
        current=nil
        report=run
        dispose(run)
    end

    local function callback(run)
        local at=run.now
        run.callbackCount=run.callbackCount+1
        return at
    end
    local function callbackEnd(run,name,before)
        local t=clock(run)
        if #run.callbacks<SAMPLE_LIMIT then
            run.callbacks[#run.callbacks+1]={name=name,before=before,after=t,
                elapsed=before and t and t-before or nil}
        elseif run.active then
            finish(run,"sample_overflow")
        end
        if run.active and (not t or deadline(run.bounds,t)) then
            finish(run,t and "deadline_"..deadline(run.bounds,t) or "clock_fault")
        end
        if run.active then heap(run) end
        return t
    end

    local function independentHealthy(run)
        local slot=run.resources[1]
        local ok,alive=invoke(run,"verify_independent",nil,slot.handle.alive)
        if not ok then return false end
        if alive~=true then finish(run,"observation_lost");return false end
        return true
    end

    local function conflictReason(run,lane,name,count)
        local handoff=run.handoff~="waiting_open" and run.handoff~="open"
        if lane=="hook" then
            if name:match("^RequestMore") then return "native_more" end
            if port.interruptHook[name] then return "transaction_or_refresh" end
            if handoff and HANDOFF_HOOK[name] then return "unexpected_outbound" end
        elseif name=="PLAYER_ENTERING_WORLD" or name=="PLAYER_LOGOUT" then
            return "session_ended"
        elseif INTERRUPT_EVENT[name] or (handoff and HANDOFF_EVENT[name]) then
            return "interrupted_event"
        elseif (name=="AUCTION_HOUSE_SHOW" or name=="AUCTION_HOUSE_CLOSED") and count~=0 then
            return "invalid_event_signature"
        end
    end

    local function receive(run,slot,authority,name,a,b,count)
        if current~=run or leases[endpoint]~=run or slot.authority~=authority
            or slot.generation~=run.generation then return end
        if endpoint.session~=run.session or endpoint.owner~=run.owner then
            finish(run,"binding_lost");return
        end
        local lane=slot.name
        local reason=conflictReason(run,lane,name,count)
        local inDetach=lane=="independent" and run.detachWindow
        -- Revoke before a clock read or cleanup can deliver a later positive event.
        if not reason and (not check(run) or slot.authority~=authority) then return end
        local before=callback(run)
        run.depth=run.depth+1
        local value
        if name=="AUCTION_HOUSE_NEW_RESULTS_RECEIVED" or name=="ITEM_SEARCH_RESULTS_UPDATED"
            or name=="ITEM_SEARCH_RESULTS_ADDED" or name=="SendSearchQuery" or name=="SendSellSearchQuery"
            or name=="RefreshItemSearchResults" or name=="RequestMoreItemSearchResults" then
            value=keyText(a)
            if name=="ITEM_SEARCH_RESULTS_UPDATED" and whole(b) then
                value=(value or "?").." auctionID="..b
            end
        elseif name=="COMMODITY_SEARCH_RESULTS_UPDATED" or name=="COMMODITY_SEARCH_RESULTS_ADDED"
            or name=="ITEM_KEY_ITEM_INFO_RECEIVED" or name=="RequestMoreCommoditySearchResults"
            or name=="RefreshCommoditySearchResults" or name=="StartCommoditiesPurchase" then
            if whole(a) then value=a end
        end
        local payload=(value and tostring(value).." " or "").."argc="..count
        if reason then
            run.conflictReason,run.conflictName,run.conflictLane,run.conflictPayload=reason,name,lane,payload
        end
        local seq=trace(run,lane,name,payload)
        if reason then
            run.conflictSequence=seq
            if lane=="hook" then
                run.hookDeliveries=run.hookDeliveries+1
                if reason=="native_more" then run.moreObserved=run.moreObserved+1 end
            end
            finish(run,reason)
            run.conflictSampleAt=callbackEnd(run,lane.."/"..name,before)
            run.depth=run.depth-1
            dispose(run)
            return
        end
        if seq and inDetach and run.detachWindow and not run.detachWitness then
            local fullKey=name=="AUCTION_HOUSE_NEW_RESULTS_RECEIVED" and count==1 and value~=nil
            local commodity=(name=="COMMODITY_SEARCH_RESULTS_UPDATED" or name=="COMMODITY_SEARCH_RESULTS_ADDED")
                and count==1 and value~=nil and value>0
            local ready=name=="AUCTION_HOUSE_THROTTLED_SYSTEM_READY" and count==0
            if fullKey or commodity or ready then run.detachWitness=seq end
        end
        if run.active and lane=="hook" then
            run.hookDeliveries=run.hookDeliveries+1
        elseif run.active and name=="AUCTION_HOUSE_SHOW" then
            if run.handoff~="waiting_open" and run.handoff~="open" then
                finish(run,"visit_changed")
            else
                run.openBy[lane]=(run.openBy[lane] or 0)+1
                if run.openBy[lane]>1 then finish(run,"visit_changed")
                elseif run.openBy.regular and run.openBy.independent then run.handoff="open" end
            end
        elseif run.active and name=="AUCTION_HOUSE_CLOSED" then
            if lane=="independent" and run.handoff=="waiting_close" then
                run.handoff="deciding"
                if independentHealthy(run) then
                    run.afterDetach=true
                    run.closeSequence=seq
                    -- The terminal reason describes the observed close. The handoff verdict
                    -- additionally requires a delivery inside the native removal call.
                    if run.detachWitness and run.detachBegin<run.detachWitness
                        and run.detachWitness<run.detachConfirmed and run.detachConfirmed<seq then
                        run.handoffProof="witnessed"
                    end
                    finish(run,"passive_observed")
                end
            elseif run.handoff~="waiting_close" then
                finish(run,"unexpected_close")
            end
        end
        callbackEnd(run,lane.."/"..name,before)
        run.depth=run.depth-1
        if not run.active then dispose(run) end
    end

    local function attach(run,lane,factory)
        local slot=resource(run,lane)
        local gate,authority=run.gate,{}
        slot.generation=run.generation
        local function deliver(name,...)
            if slot.authority~=authority then return end
            if gate.delivery then
                gate.delivery(slot,authority,name,select(1,...),select(2,...),select("#",...))
            end
        end
        local ok,handle=invoke(run,"allocate_"..lane,nil,factory, nil,deliver)
        if not ok then return false end
        if type(handle)~="table" or getmetatable(handle)~=nil or type(handle.enable)~="function" or type(handle.remove)~="function" then
            finish(run,"registration_invalid");return false
        end
        slot.handle=handle
        local available=invoke(run,"enable_"..lane,nil,function()
            slot.state,slot.authority="registering",authority
            return handle.enable()
        end,function(success,value)
            slot.state="active"
            if not success or value~=true then run.registrationFault=lane end
        end)
        if run.active and run.registrationFault then finish(run,"registration_failed") end
        return available and run.active
    end

    local function timer(run,name,seconds,job)
        local slot=resource(run,"timer_"..name)
        local gate=run.gate
        local target=run.started+seconds
        local function alarm()
            if gate.timer then gate.timer(slot,target,job) end
        end
        return invoke(run,"schedule_"..name,nil,function()
            slot.state="registering"
            return port.timer(math.max(0,target-run.now),alarm)
        end,function(ok,handle)
            if slot.state=="fired" then return end
            if ok and type(handle)=="table" and getmetatable(handle)==nil and type(handle.remove)=="function" then
                slot.state,slot.handle="active",handle
            else
                slot.state="failed"
                recordError(run,"schedule_"..name,"unconfirmed timer handle")
                finish(run,"timer_unconfirmed")
            end
        end)
    end

    local function clockComplete(run)
        local previous=run.started
        for ordinal,kind in ipairs(TIMER_ORDER) do
            local row=run.boundaries[kind]
            local limit=run.started+LIMITS[kind]
            if not row or row.delivery~=ordinal or row.generation~=run.generation or not row.ok
                or row.target~=limit or row.deliveredAt<limit or row.deliveredAt<previous
                or row.before<row.deliveredAt or not row.after or row.after<row.before then return false end
            local nextKind=NEXT_TIMER[kind]
            if nextKind and row.after>=run.started+LIMITS[nextKind] then return false end
            previous=row.after
        end
        return run.clockDeliveries==#TIMER_ORDER
    end

    function driver.start(mode)
        if used then return false,"used" end
        used=true
        if leases[endpoint]~=nil then return false,leases[endpoint] and "busy" or "quarantined" end
        if mode~="observe" and mode~="clock" then return false,"invalid_mode" end
        if not endpoint.session or not endpoint.owner then return false,"missing_binding" end
        generation=generation+1
        local run={active=true,session=endpoint.session,owner=endpoint.owner,origin=origin,generation=generation,
            gate={},depth=0,mode=mode,trace={},calls={},callbacks={},resources={},errors={},heap={sampleCount=0},
            bounds={},openBy={},handoff="waiting_open",clockCalls=0,clockFaults=0,callbackCount=0,
            hookDeliveries=0,moreObserved=0,omitted=0,omittedCalls=0,boundaries={},clockDeliveries=0,
            handoffProof="open",cleanupConfirmation="not_required",cleanupCalls={}}
        current=run
        leases[endpoint]=run
        if port.preflight then
            run.depth=run.depth+1
            local ok,allowed,reason=pcall(port.preflight)
            if not ok then recordError(run,"preflight",allowed);finish(run,"preflight_error")
            elseif allowed~=true then finish(run,type(reason)=="string" and reason or "preflight_refused") end
            run.depth=run.depth-1
            if not run.active then dispose(run);return false,run.reason end
        end
        if not check(run) then return false,run.reason end
        run.started=run.now
        if mode=="observe" then run.bounds.queue=run.started+LIMITS.queue end
        heap(run,"beforeStart")
        if not check(run) then return false,run.reason end
        run.gate.delivery=function(...) receive(run,...) end
        run.gate.timer=function(slot,target,job)
            if slot.state=="fired" or slot.state=="failed" or slot.state=="removed" then return end
            slot.state,slot.handle="fired",nil
            if not check(run) then return end
            local before=callback(run)
            run.depth=run.depth+1
            job(target)
            callbackEnd(run,slot.name,before)
            run.depth=run.depth-1
            if not run.active then dispose(run) end
        end
        if mode=="observe" then
            if attach(run,"independent",port.independent) and attach(run,"regular",port.regular)
                and attach(run,"hook",port.hooks) then
                timer(run,"queue",LIMITS.queue,function() finish(run,"early_timer") end)
            end
        else
            for _,name in ipairs(TIMER_ORDER) do
                local kind=name
                if not timer(run,kind,LIMITS[kind],function(target)
                    local before=run.now
                    local label="clock_read_"..kind
                    run.clockDeliveries=run.clockDeliveries+1
                    local earlier=run.measurement
                    run.measurement={kind=kind,label=label,target=target,deliveredAt=before,
                        delivery=run.clockDeliveries}
                    local ok=invoke(run,label,nil,port.clockProbe)
                    run.measurement=earlier
                    if ok then
                        if before<target then finish(run,"early_timer")
                        elseif kind=="queue" then
                            finish(run,clockComplete(run) and "clock_observed" or "clock_incomplete")
                        end
                    end
                end) then break end
            end
        end
        return run.active,run.reason
    end

    function driver.handoff()
        local run=current
        if not run or run.mode~="observe" or run.handoff~="open" then return false end
        run.handoff="verifying"
        if not check(run) then return false end
        local slot
        for _,entry in ipairs(run.resources) do if entry.name=="regular" then slot=entry end end
        if not independentHealthy(run) then return false end
        run.handoff="detaching"
        run.detachBegin=trace(run,"control","detach_begin")
        local ok=invoke(run,"detach_regular",nil,function()
            remove(run,slot)
            return slot.state=="removed"
        end)
        if not ok then return false end
        if slot.state~="removed" then finish(run,"removal_unconfirmed");return false end
        run.handoff="waiting_close"
        run.detachConfirmed=trace(run,"control","detach_confirmed")
        return run.active
    end

    function driver.checkContender()
        if leases[endpoint]==nil then return "no_active_owner" end
        local _,reason=addon.newPassiveDriver(port).start("observe")
        if current then trace(current,"control","second_owner",reason) end
        return reason
    end

    function driver.bindingCheck()
        local run=current
        return run and check(run) or false
    end
    function driver.stop()
        if current then finish(current,"stopped") end
    end
    function driver.readiness()
        local run=current
        if not run or run.mode~="observe" or run.handoff~="open" then return false end
        local ok,r=invoke(run,"IsThrottledMessageSystemReady",nil,port.ready)
        if not ok then return false end
        local _,b=invoke(run,"HasFullBidResults",nil,port.bids)
        if not run.active then return false end
        trace(run,"read","ready_bids",type(r)..":"..tostring(r==true).." "..type(b)..":"..tostring(b==true))
        return run.active
    end

    function driver.markTail()
        if not report or report.cleanup=="pending" or report.heap.afterNaturalGC or (report.tailSamples or 0)>=3 then return false end
        report.tailSamples=(report.tailSamples or 0)+1
        heap(report,"laterObservation")
        if report.gcMarker[1]==nil then report.heap.afterNaturalGC=report.heap.laterObservation end
        return true
    end
    local function verdict(run)
        if run.reason=="passive_observed" and run.handoffProof~="witnessed" then return "handoff_unverified" end
        return run.reason
    end

    function driver.status()
        local run=current or report
        return run and (verdict(run) or (run.mode=="clock" and "clock_measuring" or run.handoff)) or "idle",
            run and run.cleanup
    end
    function driver.result()
        local run=report
        if not run then return end
        local function snapshot(t)
            local copy={}
            for k,v in pairs(t) do copy[k]=type(v)=="table" and snapshot(v) or v end
            return copy
        end
        local public={origin=run.origin,phase=1,clockQualified=false,mode=run.mode,reason=run.reason,
            verdict=verdict(run),generation=run.generation,clockDeliveries=run.clockDeliveries,
            duringDetach=run.detachWitness~=nil,handoffProof=run.handoffProof,
            detachBegin=run.detachBegin,detachWitness=run.detachWitness,detachConfirmed=run.detachConfirmed,
            closeSequence=run.closeSequence,conflictReason=run.conflictReason,conflictName=run.conflictName,
            conflictLane=run.conflictLane,conflictPayload=run.conflictPayload,conflictSequence=run.conflictSequence,
            conflictSampleAt=run.conflictSampleAt,
            session=run.session,visit=run.openBy.independent and 1 or 0,started=run.started,finishedAt=run.finishedAt,
            cleanup=run.cleanup,cleanupConfirmation=run.cleanupConfirmation,cleanupCalls=run.cleanupCalls,preDetach=run.openBy.independent==1 and run.openBy.regular==1,
            afterDetach=run.afterDetach==true,handoff=run.handoff,trace=run.trace,omitted=run.omitted,errors=run.errors,
            calls=run.calls,omittedCalls=run.omittedCalls,callbacks=run.callbacks,callbackCount=run.callbackCount,
            clockCalls=run.clockCalls,clockFaults=run.clockFaults,heap=run.heap,boundaries=run.boundaries,clockName=port.clockName,
            ownAHCalls=0,priceReports=0,rowGetters=0,hookDeliveries=run.hookDeliveries,moreObserved=run.moreObserved,
            resources={}}
        for _,slot in ipairs(run.resources) do public.resources[slot.name]=slot.state end
        return snapshot(public)
    end
    return driver
end

addon.passiveDeadline=deadline
