-- SPDX-License-Identifier: MIT
-- Isolated coordinator. Kept outside the regular WoW load order and player package.
-- All I/O is injected through an explicit port.
local MAX_ITEMS, ITEM_LIMIT, RUN_LIMIT, META_LIMIT, QUIET, TRANSITION, LOG_LIMIT = 3, 20, 70, 2, 2, 2, 32
local function copy(t)
    if type(t)~="table" then return t end
    local result={}
    for key,value in next,t do result[key]=copy(value) end
    return result
end
local function finite(t)
    return type(t)=="number" and t>=0 and t<math.huge
end
local function itemID(id)
    return finite(id) and id>=1 and id<=9007199254740991 and id==math.floor(id)
end
local guardReasons={busy=true,unavailable=true,interrupted=true,not_ready=true,warm=true,foreign=true,api_error=true}
local function guardResult(reason)
    if not reason then return nil end
    return type(reason)=="string" and guardReasons[reason] and reason or "api_error"
end
local serial=0
local transportOwners=setmetatable({},{__mode="k"})
local childPhases={preparing=true,quiet=true,observing=true,stabilizing=true,settling=true,reading=true}

return function(app,env)
    local queue={}
    local run,closing,closed,used
    local finish,dispose,beginItem,observe,outbound
    local eventPolicy=app.nativeAHEventPolicy
    local validateReport=app.nativeAHValidateActiveReport
    local validateKey=app.nativeAHValidateKey
    -- The offline adapter supplies a shared endpoint token and authoritative plain state.
    -- The last gate reads that state without invoking any test callbacks.
    local endpoint,state,observer=rawget(env,"transport"),rawget(env,"sendState"),rawget(env,"observer")
    local forever=rawget(env,"forever")
    local clock=forever and rawget(forever,"clock") or state
    local scope=rawget(env,"scope")
    local phase2,phase3=rawget(env,"phase2")==true,rawget(env,"phase3")==true
    local native=phase2 or phase3
    local nativeTime=native and rawget(forever,"readNativeTime")
    local profitSeries=phase3 and env.forever.profitSeries==true
    local maxItems,logLimit=phase3 and 5 or MAX_ITEMS,phase3 and 64 or LOG_LIMIT
    if profitSeries then maxItems,logLimit=29,384 end
    local benchmark=profitSeries and forever.benchmark
    if benchmark then maxItems,logLimit=58,3072 end
    local function scopeMatches()
        return rawequal(rawget(forever,"state"),state) and rawequal(rawget(forever,"clock"),clock)
            and rawequal(rawget(forever,"observer"),observer) and rawequal(rawget(forever,"transport"),endpoint)
            and getmetatable(clock)==nil and rawequal(rawget(state,"session"),scope.session)
            and rawequal(rawget(state,"owner"),scope.owner) and rawequal(rawget(state,"visit"),scope.visit)
    end

    local function record(owner,code,signal)
        if #owner.log==logLimit then table.remove(owner.log,1);owner.omitted=owner.omitted+1 end
        owner.log[#owner.log+1]={at=owner.clock,index=owner.index,code=code,
            signal=type(signal)=="string" and signal:sub(1,128) or nil}
    end
    local function cleanupError(owner,name)
        owner.cleanupErrors[#owner.cleanupErrors+1]=name
    end
    local function endOperation(owner)
        owner.operations=owner.operations-1
        if owner.closed then dispose(owner) end
    end
    local function removed(ok,result)
        -- The offline adapter may acknowledge removal with no result or true.
        return ok and (result==nil or result==true)
    end
    local function retire(owner,slot,retry)
        if slot.state=="registering" then
            -- The adapter may already have registered the timer without returning its handle.
            slot.cancelRequested=true
            slot.fire=nil
            return nil
        end
        if slot.state=="retiring" then return nil end
        if slot.state~="active" then return slot.state=="removed" or slot.state=="fired" end
        local timer=slot.timer
        slot.state,slot.fire,slot.timer="retiring",nil,nil
        owner.operations=owner.operations+1
        owner.retirements=owner.retirements+1
        local function stop()return timer:Cancel()end
        local ok,result=pcall(stop)
        local confirmed=removed(ok,result)
        if not confirmed then
            cleanupError(owner,slot.name)
            -- One idempotent retry for parent timers. The adapter failure remains recorded.
            if retry then pcall(stop) end
        end
        slot.state=confirmed and "removed" or "failed"
        owner.retirements=owner.retirements-1
        endOperation(owner)
        return confirmed
    end
    local function cancel(owner,name)
        local slot=owner.alarms[name]
        if not slot then return true end
        local confirmed=retire(owner,slot,true)
        if confirmed~=nil and owner.alarms[name]==slot then owner.alarms[name]=nil end
        return confirmed
    end
    local function detach(owner)
        if owner.listener=="registering" then
            owner.listenerCancelRequested=true
            return
        end
        if owner.listener~="active" and owner.listener~="unconfirmed" then return end
        owner.listener="retiring"
        owner.operations=owner.operations+1
        owner.retirements=owner.retirements+1
        local ok,result=pcall(env.listen,false)
        local confirmed=removed(ok,result)
        if not confirmed then
            cleanupError(owner,"listener")
            -- Keep the overlap ingress alive while making a bounded idempotent retry.
            pcall(env.listen,false)
        end
        owner.listener=confirmed and "removed" or "failed"
        owner.retirements=owner.retirements-1
        endOperation(owner)
    end
    local function captureChildErrors(owner,item)
        local errors=(item.attempt and item.attempt.cleanupErrors) or item.start.cleanupErrors
        if not errors then return end
        for index=(item.childErrors or 0)+1,#errors do
            local detail=errors[index]
            owner.childCleanupErrors[#owner.childCleanupErrors+1]={attemptID=item.start.attemptID,
                itemID=item.id,detail=copy(detail)}
            if detail.check=="C_Timer.Cancel" and (item.timerFailures or 0)>0 then
                item.timerFailures=item.timerFailures-1
            else
                cleanupError(owner,detail.check=="C_Timer.Cancel" and "child timer" or "child listener")
            end
        end
        item.childErrors=#errors
    end
    local function callChild(owner,item,action,...)
        owner.operations=owner.operations+1
        local ok,a,b=pcall(action,...)
        captureChildErrors(owner,item)
        if not ok then
            cleanupError(owner,"probe")
            finish(owner,"api_error","child callback")
        end
        endOperation(owner)
        return a,b
    end
    local function close(owner,reason)
        -- Local terminal decision. The independent ingress now counts only synchronous tail events.
        owner.draining=true
        closed={id=owner.id,state=reason,terminal=true,total=#owner.ids,completed=owner.completed,
            remaining=#owner.ids-owner.completed-#owner.limits,at=owner.committed and owner.clock or nil,
            lastClock=owner.clock,deadline=owner.deadline,
            items=owner.items,sends=owner.sends,reservations=owner.reservations,
            limits=owner.limits,limitFailure=owner.limitFailure,
            log=owner.log,omitted=owner.omitted,cleanupErrors=owner.cleanupErrors,
            childCleanupErrors=owner.childCleanupErrors,cleanupStatus="pending",tail=owner.tail,
            getterFailure=owner.getterFailure,integrity=owner.integrity}
        owner.closed=closed
        run,closing=nil,nil
    end
    dispose=function(owner)
        if owner.disposing or not owner.draining then return end
        owner.disposing=true
        for _,name in ipairs({"run","item","metadata","transition"}) do cancel(owner,name) end
        detach(owner)
        local item=owner.item
        if item then
            -- Retain registrations that are still returning a handle. The child already lost authority.
            for slot in pairs(item.timers) do
                if slot.state=="registering" then retire(owner,slot,false)
                elseif owner.operations==0 then
                    item.timers[slot]=nil
                    retire(owner,slot,false)
                end
            end
            if owner.operations==0 then
                if item.listening then
                    cleanupError(owner,"child listener unconfirmed")
                    item.listening=false
                end
            end
        end
        owner.disposing=false
        if owner.operations~=0 then return end
        owner.draining=false
        if owner.ingress then
            if rawequal(rawget(observer,"handler"),owner.ingress) then rawset(observer,"handler",nil)
            else cleanupError(owner,"observer binding") end
            owner.ingressGate.event,owner.ingressGate.outbound,owner.ingressGate.metadata=nil,nil,nil
        end
        owner.closed.cleanupStatus=#owner.cleanupErrors==0 and "complete" or "failed"
        if owner.closed.cleanupStatus=="complete" and owner.hasLease
            and (owner.sends==0 or owner.committed) then transportOwners[endpoint]=nil end
    end
    finish=function(owner,reason,signal)
        if run~=owner then return end
        -- Only the internal final commit can publish success.
        if type(reason)~="string" or #reason==0 or #reason>80 or reason=="done" then reason="api_error" end
        run,closing=nil,owner
        owner.state="closing"
        owner.draining=true
        record(owner,reason,signal)
        local item=owner.item
        local child=item and item.probe
        if child and child.running() then
            callChild(owner,item,child.abort,app.nativeAHFailure("queue",reason,signal))
        end
        if item then
            item.rejected={queueID=owner.id,position=owner.index,id=item.id,
                attemptID=item.start.attemptID,state="invalid",reason=reason,start=item.start,
                attempt=item.attempt,dispatch=item.dispatch,
                completion={decision="rejected",lastClock=owner.clock,itemDeadline=item.deadline,queueDeadline=owner.deadline}}
            owner.items[owner.completed+1]=item.rejected
        end
        close(owner,reason)
        dispose(owner)
    end
    local function acceptTime(owner,t)
        if run~=owner then return false end
        if not finite(t) or t<owner.clock then finish(owner,"api_error","clock");return false end
        owner.clock=t
        if t>=owner.deadline then finish(owner,"timeout","queue");return false end
        if owner.item and t>=owner.item.deadline then finish(owner,"timeout","item");return false end
        local item=owner.item
        if forever and item then
            if item.resultDeadline and t>=item.resultDeadline then
                finish(owner,"unstable","completion stability");return false
            end
            if not item.start.itemKey and t>=item.metadataDeadline then
                finish(owner,"metadata_unavailable","metadata");return false
            end
        end
        return true
    end
    local function stateTime(owner,sample)
        if run~=owner then return false end
        if not rawequal(rawget(env,"sendState"),state) or getmetatable(state)~=nil then
            finish(owner,"api_error","clock source");return false
        end
        if forever and not scopeMatches() then
            finish(owner,"interrupted","session or owner");return false
        end
        local now=rawget(clock,"now")
        if native then
            if owner.readingNativeTime then finish(owner,"api_error","native clock reentry");return false end
            owner.readingNativeTime=true
            local ok,fresh=pcall(nativeTime)
            owner.readingNativeTime=false
            if run~=owner then return false end
            if not scopeMatches() then finish(owner,"interrupted","session or owner");return false end
            if not ok or not finite(fresh) then finish(owner,"api_error","native clock");return false end
            now=fresh
            rawset(clock,"now",now)
        end
        if sample and finite(now) and sample>now then
            finish(owner,"api_error","clock disagreement");return false
        end
        return acceptTime(owner,now)
    end
    local function getterError(owner,name,err)
        local failure=app.nativeAHFailure(name,"successful getter",nil,err)
        owner.getterFailure=owner.getterFailure or failure
        if owner.closed then owner.closed.getterFailure=owner.getterFailure end
    end
    local function checkTime(owner,phase)
        if run~=owner then return false end
        if owner.readingClock then finish(owner,"api_error","clock reentry");return false end
        owner.readingClock=true
        local ok,sample=pcall(env.now,phase)
        owner.readingClock=false
        if forever then
            if not ok then getterError(owner,"sampleTime",sample) end
            if not stateTime(owner) then return false end
        elseif run~=owner then return false end
        -- Keep the optional observation's watermark separate from the authoritative clock.
        if not ok or not finite(sample) or (owner.sampleAt and sample<owner.sampleAt) then
            finish(owner,"api_error","clock");return false
        end
        owner.sampleAt=sample
        return stateTime(owner,sample)
    end
    local function metadataInTime(owner,item)
        if run~=owner or owner.item~=item or not stateTime(owner) then return false end
        if owner.clock>=item.metadataDeadline then
            finish(owner,"metadata_unavailable","metadata");return false
        end
        return true
    end
    local function readNative(owner,name,fn,...)
        if not stateTime(owner) then return end
        local item=owner.item
        local ok,result=pcall(fn,...)
        if not ok then getterError(owner,name,result) end
        if not stateTime(owner) or owner.item~=item then return end
        if not ok then finish(owner,"api_error",name);return end
        return result
    end
    local function bidsReady(owner)
        return readNative(owner,"HasFullBidResults",env.api.HasFullBidResults)==true and rawget(state,"bids")==true
    end
    local function checkContext(owner,beforeSend)
        if not checkTime(owner) then return false end
        local why=guardResult(env.blocked(true,beforeSend))
        if run~=owner then return false end
        if why then finish(owner,why,"guards");return false end
        local context=env.context()
        if run~=owner then return false end
        if context==nil or not rawequal(context,owner.context) then finish(owner,"interrupted","context");return false end
        if forever and beforeSend and not bidsReady(owner) then finish(owner,"busy","bids");return false end
        return checkTime(owner)
    end
    local function safe(owner,action,...)
        local ok=pcall(action,owner,...)
        if not ok then finish(owner,"api_error","callback") end
    end
    local function timerMethod(timer)
        return (type(timer)=="table" or type(timer)=="userdata") and type(timer.Cancel)=="function"
    end
    local function createTimer(owner,slot,delay,action)
        owner.operations=owner.operations+1
        owner.registrations=owner.registrations+1
        slot.state="registering"
        slot.fire=function()
            if slot.state=="registering" then finish(owner,"api_error","synchronous timer");return end
            slot.state,slot.fire,slot.timer="fired",nil,nil
            action()
        end
        local ok,timer=pcall(env.timer,delay,function()
            if slot.fire then slot.fire() end
        end)
        local checked,usable
        if ok then checked,usable=pcall(timerMethod,timer) end
        if not ok or not checked or not usable then
            slot.state,slot.fire="unconfirmed",nil
            cleanupError(owner,slot.name.." timer creation")
            finish(owner,"api_error","timer")
        else
            slot.state,slot.timer="active",timer
            if slot.cancelRequested or run~=owner then retire(owner,slot,slot.name~="child timer") end
        end
        owner.registrations=owner.registrations-1
        endOperation(owner)
        return slot.state=="active"
    end
    local function schedule(owner,name,delay,action)
        if run~=owner then return end
        if owner.alarms[name] then finish(owner,"api_error","duplicate timer");return end
        local slot={name=name}
        owner.alarms[name]=slot
        local active=createTimer(owner,slot,delay,function()
            if owner.alarms[name]~=slot or run~=owner then return end
            owner.alarms[name]=nil
            safe(owner,action)
        end)
        if not active and owner.alarms[name]==slot then owner.alarms[name]=nil end
    end
    local function childTimer(owner,item,delay,action)
        if run~=owner or owner.item~=item then return end
        local quietTimer=native and item.probe.state=="preparing" and delay==QUIET
        if quietTimer then
            -- The child registers the quiet timer before it emits "quiet".
            if not stateTime(owner) or owner.item~=item then return end
            -- One interval per benchmark sample. Transition already waited except on item one.
            if benchmark then delay=math.max(0,benchmark.due-owner.clock)
            elseif profitSeries and owner.index>1 then delay=math.max(0,owner.transitionAt-owner.clock) end
            item.quietUntil=owner.clock+delay
        end
        local currentSlot,waited
        local function arm(seconds)
            local slot={name="child timer"}
            currentSlot=slot
            item.timers[slot]=true
            local active=createTimer(owner,slot,seconds,function()
                item.timers[slot]=nil
                if run~=owner or owner.item~=item then return end
                if quietTimer then
                    if not stateTime(owner) or owner.item~=item then return end
                    local remaining=item.quietUntil and item.quietUntil-owner.clock
                    if not remaining or (waited and remaining>0) then
                        finish(owner,"api_error","early quiet timer");return
                    end
                    if remaining>0 then
                        -- Replace this one-shot timer once. Keep the original deadline.
                        waited=true
                        arm(remaining)
                        return
                    end
                end
                callChild(owner,item,action)
            end)
            if not active then item.timers[slot]=nil end
            return active
        end
        if not arm(delay) then return end
        return {Cancel=function()
            local slot=currentSlot
            local confirmed=retire(owner,slot,false)
            if confirmed~=nil then item.timers[slot]=nil end
            if confirmed==false then
                item.timerFailures=(item.timerFailures or 0)+1
                error("child timer cancellation unconfirmed",0)
            end
        end}
    end
    local function resourcesSettled(owner)
        return owner.registrations==0 and owner.retirements==0 and #owner.cleanupErrors==0
    end
    local function selectItem(owner)
        owner.index=owner.index+1
        local id=owner.ids[owner.index]
        owner.state="preparing"
        owner.item={id=id,timers={},deadline=owner.clock+ITEM_LIMIT,metadataDeadline=owner.clock+META_LIMIT,
            start={attemptID=owner.id.."/"..owner.index,requestedItemID=id,clock=owner.clock,phase="checking",sent=false},
            dispatch={phase="planned"}}
        record(owner,"preparing")
    end
    local function prepareTransition(owner)
        if not stateTime(owner) then return end
        if owner.clock<owner.transitionAt then
            if phase3 and not owner.transitionWaited then
                owner.transitionWaited=true
                schedule(owner,"transition",owner.transitionAt-owner.clock,prepareTransition)
            else
                finish(owner,"api_error","early transition timer")
            end
            return
        end
        -- The child has already committed. A later invalidation can only
        -- quarantine its use, never reopen that child or start another search.
        local prior=owner.items[owner.completed]
        if prior and prior.followup=="pending" then
            if not checkContext(owner,true) then return end
            local function get(name,i)
                local key=app.nativeAHKeySnapshot(prior.start.itemKey)
                local value
                if i then value=readNative(owner,name,env.api[name],key,i)
                else value=readNative(owner,name,env.api[name],key) end
                if run==owner and validateKey(key,prior.id)==prior.report.requestKey then return value end
            end
            local nextRow,reason=app.checkAuctionSlice(prior.report,get,owner.nextRow or 1)
            if run~=owner then return end
            if not nextRow then
                prior.followup="changed"
                finish(owner,"changed",reason);return
            end
            if nextRow<=prior.report.count then
                owner.nextRow=nextRow
                schedule(owner,"transition",0,prepareTransition)
                return
            end
            owner.nextRow=nil
            prior.followup="verified"
            record(owner,"previous_item_verified",prior.report.requestKey)
        end
        selectItem(owner)
        if not checkContext(owner,true) then return end
        local why=guardResult(env.preflight())
        if run~=owner then return end
        if why then finish(owner,why,"storage");return end
        local ready
        if forever then ready=readNative(owner,"IsThrottledMessageSystemReady",env.api.IsThrottledMessageSystemReady)
        else ready=env.api.IsThrottledMessageSystemReady() end
        if run~=owner or not checkTime(owner) then return end
        if ready~=true then finish(owner,"not_ready","transition");return end
        beginItem(owner)
    end
    local function completeItem(owner,item,terminal)
        if run~=owner or owner.item~=item then return end
        -- A complete transport can exceed the local storage bound. Never read a
        -- prefix or invent a report. Only the hybrid plan may advance.
        local over
        if terminal.code=="limit" and profitSeries and terminal.signal=="GetNumCommoditySearchResults" then
            local f=terminal.failure
            if f and f.check=="detail_rows" and f.observed>f.maximum then
                owner.limitFailure={check=f.check,api=terminal.signal,maximum=f.maximum,observed=f.observed,
                    clientFull=f.clientFull,itemKey=item.start.keyText,index=owner.index,at=terminal.at,
                    completed=owner.completed,sends=owner.sends,total=#owner.ids,stage="detail_header"}
                if forever.hybrid==true and not benchmark and f.clientFull==true and item.fullKeySeen and item.updated
                    and item.receipt and item.resultDeadline then over=owner.limitFailure end
            end
        end
        if terminal.code~="done" and not over then finish(owner,terminal.code,terminal.signal);return end
        owner.state="finalizing"
        if not checkTime(owner,"completeItem") then return end
        if not item.sentEvent or not item.responseEvent then
            finish(owner,"unverified_transition","transport");return
        end
        local index=owner.index
        local attempt,report,dispatch=item.attempt,item.draft,item.dispatch
        local function reject(check)
            owner.integrity={check=check,itemID=item.id,index=index,start=item.start.at,ended=attempt and attempt.at}
            if report then
                for _,field in ipairs({"requestedAt","observedAt","readEndedAt","publishedAt","sentAt","signalAt","detailAt","count","quantity"}) do
                    owner.integrity[field]=report[field]
                end
            end
            finish(owner,"invalid","integrity/"..check)
        end
        if not attempt then return reject("missing_attempt") end
        if not rawequal(terminal,attempt.ended) then return reject("terminal_binding") end
        if over then
            if report or attempt.reportCommit or attempt.clockFailure or attempt.storageFailure
                or attempt.requestKey~=item.start.keyText or attempt.attemptID~=item.start.attemptID
                or not attempt.sent or attempt.sent.observation~="matched"
                or attempt.sent.observedIdentity~=item.start.keyText or attempt.sent.returnedIdentity~=nil then
                return reject("limit_binding")
            end
        else
            if not report then return reject("missing_draft") end
            if not attempt.reportCommit then return reject("missing_commit") end
        end
        if next(item.timers) or item.listening or (attempt.cleanupErrors and #attempt.cleanupErrors>0) then
            finish(owner,"api_error","child completion cleanup");return
        end
        local last=index==#owner.ids
        -- The ordinary subscription may detach here. The independent ingress remains live.
        if last then detach(owner) else cancel(owner,"item") end
        if run~=owner then return end
        local validator=app.nativeAHValidateActiveReport
        if not over and validator~=validateReport then
            -- An injected validator can keep its arguments. It never sees the private archive.
            local startCopy,attemptCopy,reportCopy=copy(item.start),copy(attempt),copy(report)
            if not validator(startCopy,attemptCopy,reportCopy,item.id)
                or not validateReport(startCopy,attemptCopy,reportCopy,item.id) then
                return reject("external_validator")
            end
        end
        if run~=owner or owner.item~=item then return end
        if owner.completed+#owner.limits~=index-1 or item.id~=owner.ids[index] or item.start.attemptID~=owner.id.."/"..index
            then return reject("queue_binding") end
        if not over then
            local valid,reason=validateReport(item.start,attempt,report,item.id)
            if not valid then return reject(reason or "report") end
        end
        if forever then
            if not item.resultDeadline or (not native and not item.dispatch.detailSeen) then
                finish(owner,"unverified_transition",native and "commodity result" or "detail view");return
            end
            if not bidsReady(owner) then finish(owner,"busy","bids");return end
            if readNative(owner,"IsThrottledMessageSystemReady",env.api.IsThrottledMessageSystemReady)~=true then
                finish(owner,"not_ready","completion ready");return
            end
            local single=item.start.itemAuction
            local function header(prefix,suffix)
                local name=prefix..(single and "Item" or "Commodity").."SearchResults"..suffix
                return readNative(owner,name,env.api[name],single and app.nativeAHKeySnapshot(item.start.itemKey) or item.id)
            end
            if readNative(owner,"HasSearchResults",env.api.HasSearchResults,app.nativeAHKeySnapshot(item.start.itemKey))~=true
                or header("HasFull","")~=true or header("GetNum","")~=(over and over.observed or report.count)
                or (not over and header("Get","Quantity")~=report.quantity) then
                finish(owner,"changed","completion header");return
            end
        end
        if native and readNative(owner,"verifyNativeContext",forever.verifyNativeContext,false,item.id)~=true then
            finish(owner,"interrupted","native AH context or observation");return
        end
        local sent,proof=attempt.sent,attempt.reportCommit
        if dispatch.phase~="observed" or dispatch.returned~=true or dispatch.observedKey~=sent.observedIdentity
            or dispatch.at~=sent.at then finish(owner,"invalid","send evidence");return end
        if not stateTime(owner) then return end
        if owner.clock>=(over and item.resultDeadline or proof.stabilityUntil) then finish(owner,"unstable","completion stability");return end
        if not rawequal(rawget(env,"observer"),observer) or not rawequal(rawget(observer,"handler"),owner.ingress) then
            finish(owner,"api_error","observation lost");return
        end
        if not resourcesSettled(owner) then finish(owner,"api_error","completion cleanup");return end
        if not rawequal(rawget(state,"visit"),owner.context) then finish(owner,"interrupted","context");return end
        if rawget(state,"store")~=true then finish(owner,"unavailable","storage");return end
        if rawget(state,"open")~=true or rawget(state,"purchase") or rawget(state,"combat") then
            finish(owner,"busy","completion guards");return
        end
        if rawget(state,"ready")~=true then finish(owner,"not_ready","completion ready");return end
        if forever and (rawget(state,"bids")~=true
            or (not native and validateKey(rawget(state,"detailKey"),item.id)~=item.start.keyText)) then
            finish(owner,"interrupted","detail context");return
        end
        if terminal.at>owner.clock then finish(owner,"invalid","completion time");return end

        -- No adapter calls after the final authoritative clock read and before archival/publication.
        if over then
            owner.limits[#owner.limits+1]=over
            owner.limitFailure=nil
            record(owner,"skipped_limit",item.start.keyText)
        else
            dispatch.reportValidated=true
            owner.completed=owner.completed+1
            owner.items[owner.completed]={queueID=owner.id,position=index,id=item.id,attemptID=item.start.attemptID,
                state="valid",start=item.start,attempt=attempt,report=report,dispatch=dispatch,
                completion={decision="accepted",at=owner.clock,childEndedAt=terminal.at,
                    itemDeadline=item.deadline,queueDeadline=owner.deadline,stabilityDeadline=proof.stabilityUntil,
                    childCommittedAt=proof.at,generation=proof.generation}}
            record(owner,"recorded")
        end
        owner.item=nil
        if benchmark then
            owner.items[index]={id=item.id,state="valid"}
            benchmark.record(index,item.id,report,sent.at,owner.clock,item.responseAt)
            if run~=owner then return end
        end
        if last then
            owner.committed=true
            local outcome=#owner.limits>0 and "partial" or "done"
            record(owner,outcome)
            close(owner,outcome)
            dispose(owner)
        else
            owner.state="transition"
            record(owner,"transition")
            local delay=benchmark and math.max(0,benchmark.due-owner.clock) or profitSeries and 0.50 or TRANSITION
            owner.transitionAt=owner.clock+delay
            owner.transitionWaited=false
            schedule(owner,"transition",delay,prepareTransition)
        end
    end
    local function readMetadata(owner,item)
        if not checkContext(owner,true) or not metadataInTime(owner,item) then return end
        local key
        if forever then key=readNative(owner,"MakeItemKey",env.makeKey,item.id)
        else key=env.makeKey(item.id) end
        if not metadataInTime(owner,item) then return end
        local text
        if key~=nil then
            text=app.nativeAHValidateKey(key,item.id)
            if not text then finish(owner,"invalid","ItemKey");return end
            key=app.nativeAHKeySnapshot(key)
        end
        local commodity
        if key then
            local argument=app.nativeAHKeySnapshot(key)
            if forever then commodity=readNative(owner,"GetItemKeyInfo",env.isCommodity,argument)
            else commodity=env.isCommodity(argument) end
        end
        if not checkTime(owner) or not metadataInTime(owner,item) then return end
        return commodity,key,text
    end
    local function acceptMetadata(owner,item,key,text)
        if not metadataInTime(owner,item) then return end
        local confirmed=cancel(owner,"metadata")
        if not metadataInTime(owner,item) then return end
        if confirmed==nil then
            item.awaitingMetadata={key=key,text=text}
            return
        end
        if not confirmed or not resourcesSettled(owner) then finish(owner,"api_error","metadata cleanup");return end
        item.start.itemKey=app.nativeAHKeySnapshot(key)
        item.start.keyText=text
        local api=env.api
        if forever then
            api={}
            for name,getter in pairs(env.api) do
                api[name]=function(...)return readNative(owner,name,getter,...)end
            end
        end
        local childEnv={
            itemAuction=item.start.itemAuction,
            repeatCache=benchmark and benchmark.previous[item.id] and function()
                if readNative(owner,"repeatCache",forever.verifyNativeContext,true,item.id)~=true then return "warm" end
            end,
            api=api,wall=forever and function()return readNative(owner,"wall",env.wall)end or env.wall,
            context=env.context,
            timer=function(delay,action)return childTimer(owner,item,delay,action)end,
            blocked=function(active,before)
                local reason=guardResult(env.blocked(active,before))
                if not reason and forever and before and not bidsReady(owner) then return "busy" end
                return reason
            end,
            now=function()checkTime(owner);return owner.clock end,
            listen=function(enable)
                -- The child borrows the parent input. It never registers another physical listener.
                item.listening=enable and true or false
                return true
            end,
            preflight=function()return guardResult(env.preflight())end,
            isCommodity=function(k)
                -- Revalidate the actual metadata key just before the child can consume its send.
                local actual
                if forever then actual=readNative(owner,"MakeItemKey",env.makeKey,item.id)
                else actual=env.makeKey(item.id) end
                if run~=owner or app.nativeAHValidateKey(actual,item.id)~=text then return nil end
                if forever then return readNative(owner,"GetItemKeyInfo",env.isCommodity,k) end
                return env.isCommodity(k)
            end,
            authorizeSend=function(authorized,authorizedKey)
                -- Clock, visit, guards and storage may change inside an injected getter.
                -- Finish before the child marks sent, then reserve from a callback-free snapshot.
                if native then
                    if readNative(owner,"verifyNativeContext",forever.verifyNativeContext,true,item.id)~=true then
                        finish(owner,"interrupted","native AH context or observation");return "interrupted"
                    end
                    if not bidsReady(owner) or readNative(owner,"IsThrottledMessageSystemReady",
                        env.api.IsThrottledMessageSystemReady)~=true then
                        finish(owner,"not_ready","native AH guards");return "not_ready"
                    end
                end
                if not checkTime(owner,"authorizeSend") then return "timeout" end
                if not resourcesSettled(owner) or item.awaitingMetadata then
                    finish(owner,"api_error","pre-send cleanup");return "api_error"
                end
                if not rawequal(rawget(env,"observer"),observer) or not rawequal(rawget(observer,"handler"),owner.ingress) then
                    finish(owner,"api_error","observation lost");return "api_error"
                end
                if not item.quietUntil or owner.clock<item.quietUntil then
                    finish(owner,"api_error","early quiet timer");return "api_error"
                end
                local dispatch=item.dispatch
                local send=rawget(env,"send")
                if owner.item~=item or dispatch.phase~="planned" or owner.reservations>=maxItems
                    or authorized~=item.id or authorizedKey~=text or type(send)~="function" then
                    finish(owner,"invalid","send gate");return "invalid"
                end
                if not rawequal(rawget(state,"visit"),owner.context) then
                    finish(owner,"interrupted","context");return "interrupted"
                end
                if rawget(state,"store")~=true then finish(owner,"unavailable","storage");return "unavailable" end
                if rawget(state,"open")~=true or rawget(state,"bids")~=true
                    or rawget(state,"purchase") or rawget(state,"combat") then
                    finish(owner,"busy","guards");return "busy"
                end
                if rawget(state,"ready")~=true then finish(owner,"not_ready","send gate");return "not_ready" end
                local keys=rawget(state,"keys")
                if rawget(state,"metaReady")~=true or type(keys)~="table"
                    or app.nativeAHValidateKey(rawget(keys,item.id),item.id)~=text then
                    finish(owner,"unavailable","metadata");return "unavailable"
                end
                local data=rawget(state,"data")
                if type(data)~="table" or (rawget(data,item.id)~=nil and not (benchmark and benchmark.previous[item.id])) then
                    finish(owner,"warm","send gate");return "warm"
                end
                item.transport=send
                dispatch.phase="reserved";dispatch.at=owner.clock;dispatch.key=text
                owner.reservations=owner.reservations+1
                return nil,nil,dispatch.at
            end,
            send=function(k)
                -- Recheck the reservation at the adapter boundary, without any injected code.
                local dispatch=item.dispatch
                if run~=owner or owner.item~=item or dispatch.phase~="reserved" then return end
                if forever and not stateTime(owner) then return end
                local send=item.transport
                item.transport=nil;item.sendArgument=k
                dispatch.phase="entered";dispatch.entered=true
                owner.sends=owner.sends+1
                owner.state="sending"
                local ok,err
                if forever then
                    -- The model can tag deliveries it owns. This is not a Blizzard request ID.
                    ok,err=pcall(send,k,item.start.attemptID)
                    if ok and err~=nil and err~=true then ok,err=false,"unconfirmed simulated send" end
                else ok,err=pcall(send,k) end
                item.sendArgument=nil
                dispatch.returned=ok
                if forever and not stateTime(owner) then return end
                if not ok then dispatch.phase="failed";error(err,0) end
                if dispatch.phase=="entered" then dispatch.phase="unconfirmed" end
                if stateTime(owner) then
                    owner.state="active"
                    record(owner,"returned")
                end
            end,
            stageActiveReport=function()
                if not checkTime(owner) then error("queue expired") end
                local why=guardResult(env.preflight())
                if why or not checkTime(owner) or rawget(state,"store")~=true then error("queue storage unavailable") end
                if not rawequal(rawget(state,"visit"),owner.context) then error("queue context changed") end
                return item,"draft",nil,{{state,"store",true},{state,"visit",owner.context},{state,"open",true},
                    {state,"ready",true},{state,"purchase",rawget(state,"purchase")},{state,"combat",rawget(state,"combat")}}
            end,
            saveAttempt=function(attempt)
                item.attempt=attempt
                if item.rejected then item.rejected.attempt=attempt end
                captureChildErrors(owner,item)
            end,
            notify=function(entry)
                if run~=owner then return end
                if entry.code=="quiet" then
                    if stateTime(owner) and not native then item.quietUntil=owner.clock+QUIET end
                elseif entry.code=="reading" then record(owner,"reading")
                elseif entry.code=="done" or (item.probe and not item.probe.running()) then
                    safe(owner,function(o)completeItem(o,item,entry)end)
                end
            end
        }
        owner.state="active"
        local ok,reason=callChild(owner,item,function()
            item.probe=app.newNativeAHProbe(childEnv,item.id)
            if run==owner and owner.item==item then return item.probe.start(key,item.start) end
        end)
        if not ok then finish(owner,reason,"preflight") end
    end
    local function tryMetadata(owner)
        local item=owner.item
        item.checkingMetadata=true
        local commodity,key,text=readMetadata(owner,item)
        if commodity==nil and item.metadataRetry and run==owner then
            commodity,key,text=readMetadata(owner,item)
        end
        item.checkingMetadata=false
        if run~=owner then return end
        if commodity==nil then
            if owner.state~="metadata" then
                owner.state="metadata"
                record(owner,"metadata")
                schedule(owner,"metadata",math.max(0,item.metadataDeadline-owner.clock),function(o)
                    if metadataInTime(o,item) then finish(o,"api_error","early metadata timer") end
                end)
                local awaiting=item.awaitingMetadata
                item.awaitingMetadata=nil
                if awaiting and run==owner then
                    -- The wait was accepted. Report any synchronous follow-on failure in result().
                    owner.startAccepted=true
                    acceptMetadata(owner,item,awaiting.key,awaiting.text)
                end
            end
            return
        end
        local single=forever and forever.itemKeys and forever.itemKeys[item.id]
        if single and single~=text or commodity~=(not single) then finish(owner,"unavailable","wrong market type");return end
        item.start.itemAuction=single and true or nil
        acceptMetadata(owner,item,key,text)
    end
    beginItem=function(owner)
        if not checkContext(owner,true) then return end
        local wall
        if forever then wall=readNative(owner,"wall",env.wall) else wall=env.wall() end
        if run~=owner or not checkTime(owner) then return end
        if not finite(wall) then finish(owner,"api_error","wall");return end
        owner.item.start.at=wall
        schedule(owner,"item",owner.item.deadline-owner.clock,function(o)
            if stateTime(o) then finish(o,"api_error","early item timer") end
        end)
        if run==owner then tryMetadata(owner) end
    end
    local function foreverResult(owner,item,event,arg,auctionID,tag)
        local dispatch=item.dispatch
        if tag~=nil and tag~=item.start.attemptID then finish(owner,"foreign","generation");return end
        if event=="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT" then
            if item.sentEvent or arg~=nil or auctionID~=nil then finish(owner,"foreign",event);return end
            if not stateTime(owner) then return end
            item.sentEvent=true
        else
            if dispatch.phase~="observed" or not item.sentEvent then finish(owner,"foreign",event);return end
            if not stateTime(owner) then return end
            local frame=rawget(state,"frame")
            if event=="FOREVER_DETAIL_VIEW" then
                if native or auctionID~=nil or validateKey(arg,item.id)~=item.start.keyText
                    or validateKey(rawget(state,"detailKey"),item.id)~=item.start.keyText then
                    finish(owner,"foreign",event);return
                end
                dispatch.detailSeen=true;dispatch.viewAt=dispatch.viewAt or owner.clock
                return
            elseif event=="AUCTION_HOUSE_NEW_RESULTS_RECEIVED" then
                if item.fullKeySeen or auctionID~=nil or validateKey(arg,item.id)~=item.start.keyText then
                    finish(owner,"foreign",event);return
                end
                item.fullKeySeen,item.keyFrame=true,frame
                arg=app.nativeAHKeySnapshot(arg)
            elseif event=="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED" then
                if item.responseEvent or arg~=nil or auctionID~=nil then finish(owner,"foreign",event);return end
                item.responseEvent,item.responseFrame,item.responseAt=true,frame,owner.clock
            elseif item.start.itemAuction and (event=="ITEM_SEARCH_RESULTS_UPDATED" or event=="ITEM_SEARCH_RESULTS_ADDED") then
                if validateKey(arg,item.id)~=item.start.keyText
                    or (auctionID~=nil and (event~="ITEM_SEARCH_RESULTS_UPDATED" or not itemID(auctionID))) then
                    finish(owner,"foreign",event);return
                end
                -- ADDED alone cannot establish the initial item cache. Once UPDATED
                -- was seen, a matching addition must invalidate any in-flight read.
                if event=="ITEM_SEARCH_RESULTS_ADDED" and not item.updated then finish(owner,"foreign",event);return end
                arg=app.nativeAHKeySnapshot(arg)
                item.updated=true
            elseif item.start.itemAuction and (eventPolicy[event]=="commodity" or event=="COMMODITY_SEARCH_RESULTS_RECEIVED") then
                finish(owner,"foreign",event);return
            elseif event=="COMMODITY_SEARCH_RESULTS_UPDATED" or event=="COMMODITY_SEARCH_RESULTS_ADDED" then
                if arg~=item.id or auctionID~=nil then finish(owner,"foreign",event);return end
                item.updated=true
            elseif event=="COMMODITY_SEARCH_RESULTS_RECEIVED" then
                if item.receipt or arg~=nil or auctionID~=nil then finish(owner,"foreign",event);return end
                item.receipt=true
                return
            elseif event=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
                if arg~=nil or auctionID~=nil or not finite(frame) or frame~=math.floor(frame)
                    or not item.fullKeySeen or not item.responseEvent or frame~=item.keyFrame
                    or frame~=item.responseFrame or dispatch.passiveBrowse then
                    finish(owner,"foreign",event);return
                end
                dispatch.passiveBrowse=true
                record(owner,"passive_browse",event)
                return
            elseif event=="ITEM_SEARCH_RESULTS_UPDATED" then
                -- 71346 declares an optional newAuctionID. A compatible update
                -- is diagnostic only and never attests the commodity cache.
                if validateKey(arg,item.id)~=item.start.keyText or (auctionID~=nil and not itemID(auctionID)) then
                    finish(owner,"foreign",event);return
                end
                record(owner,"passive_item",event)
                return
            else
                finish(owner,"foreign",event);return
            end
            if not item.resultDeadline and item.fullKeySeen and item.updated then
                item.resultDeadline=owner.clock+3
            end
        end
        callChild(owner,item,item.probe.event,event,arg,auctionID)
    end
    observe=function(owner,event,payload,auctionID,tag,...)
        if forever then
            -- ITEM_SEARCH_RESULTS_ADDED belongs to the single-auction cache.
            -- It conflicts with a commodity run even when its sole ItemKey is valid.
            if (event=="ITEM_SEARCH_RESULTS_ADDED" and not (owner.item and owner.item.start.itemAuction)) or select("#",...)~=0 then
                finish(owner,"foreign",event);return
            end
        end
        local class=eventPolicy[event]
        local item=owner.item
        if class=="ready" then
            if forever and (payload~=nil or auctionID~=nil) then finish(owner,"foreign",event);return end
            if forever and tag~=nil and (not item or tag~=item.start.attemptID) then
                finish(owner,"foreign","generation");return
            end
            if forever and not stateTime(owner) then return end
            if item and item.probe then callChild(owner,item,item.probe.event,event,payload,auctionID) end
            return
        end
        local previousWindow=owner.state=="transition" and not item
            or (profitSeries and item and item.probe and item.probe.state=="quiet" and item.dispatch.phase=="planned")
        -- Phase 5.4.1: one predecessor update can trail the observed send into the
        -- next response gap. Never use it as evidence or extend any deadline.
        local late=benchmark and item and item.sentEvent and item.dispatch.phase=="observed"
            and not item.fullKeySeen and not item.responseEvent and not item.updated and not item.receipt
            and not item.previousTail
        local previous=owner.completed+#owner.limits
        if profitSeries and forever.itemKeys and not item and owner.state=="transition"
            and previous==owner.index and event=="ITEM_SEARCH_RESULTS_UPDATED" then
            local prior=owner.items[owner.completed]
            if prior and prior.position==previous and prior.queueID==owner.id and prior.id==owner.ids[previous]
                and prior.report.kind=="item" and prior.dispatch.reportValidated
                and validateKey(payload,prior.id)==prior.report.requestKey then
                if prior.followup or auctionID~=nil or tag~=nil then
                    prior.followup="conflict"
                    finish(owner,"foreign",event);return
                end
                -- Only one untagged notification before the next job, no new auction.
                -- Recheck the stable snapshot on the existing transition timer.
                prior.followup="pending"
                record(owner,"previous_item_pending",prior.report.requestKey)
                return
            end
        end
        if phase3 and (previousWindow or late) and previous>0
            and event=="COMMODITY_SEARCH_RESULTS_UPDATED" and payload==owner.ids[previous]
            and not (forever and forever.itemKeys and forever.itemKeys[payload])
            and auctionID==nil and tag==nil then
            if late then
                if not stateTime(owner) then return end
                if owner.clock-item.dispatch.at>0.5 then finish(owner,"foreign",event);return end
                item.previousTail=true
                record(owner,"previous_tail",tostring(payload))
                benchmark.tails=(benchmark.tails or 0)+1
            end
            -- A late update for the archived material is neither a result nor a new request.
            return
        end
        -- Do not call reentrant clocks or getters before making an obvious conflict terminal.
        if not item or not item.probe or not childPhases[item.probe.state] or (item.dispatch.phase~="entered" and item.dispatch.phase~="observed") then
            finish(owner,"foreign",event);return
        end
        if forever then foreverResult(owner,item,event,payload,auctionID,tag);return end
        if class=="key" then
            if not item.sentEvent or app.nativeAHValidateKey(payload,item.id)~=item.start.keyText then finish(owner,"foreign",event);return end
            payload=app.nativeAHKeySnapshot(payload)
            item.fullKeySeen=true
        elseif class=="unkeyed" then
            if not item.responseEvent or item.receipt or item.updated then finish(owner,"foreign",event);return end
            item.receipt=true
        elseif class=="transport" then
            if event=="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT" and not item.sentEvent and not item.fullKeySeen then
                item.sentEvent=true
            elseif event=="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED" and item.fullKeySeen and not item.responseEvent then
                item.responseEvent=true
            else finish(owner,"foreign",event);return end
        elseif class=="commodity" then
            if not item.responseEvent or payload~=item.id then finish(owner,"foreign",event);return end
            item.updated=true
        elseif class~="context" and (class~="metadata" or payload~=item.id) then
            finish(owner,"foreign",event);return
        end
        callChild(owner,item,item.probe.event,event,payload,auctionID)
    end
    outbound=function(owner,name,arg,tag)
        -- Revoke on foreign activity even when the clock is unavailable.
        local item=owner.item
        if not item or not item.probe or not childPhases[item.probe.state]
            or name~="SendSearchQuery" or not item.sendArgument or not rawequal(arg,item.sendArgument)
            or item.dispatch.phase~="entered" or (forever and tag~=nil and tag~=item.start.attemptID) then
            finish(owner,"foreign",name);return
        end
        if forever and not stateTime(owner) then return end
        item.dispatch.observed=true
        item.dispatch.observedKey=app.nativeAHValidateKey(arg,rawget(arg,"itemID"))
        item.dispatch.phase=item.dispatch.observedKey==item.dispatch.key and "observed" or "unconfirmed"
        callChild(owner,item,item.probe.outbound,name,arg)
    end
    local function tail(owner,kind,signal)
        if not owner.draining then return end
        local trace=owner.tail
        trace[kind]=math.min(trace[kind]+1,65535)
        trace.lastSignal=type(signal)=="string" and signal:sub(1,128) or nil
    end
    local function start(owner)
        local gate={
            event=function(e,...)
                if run==owner then safe(owner,observe,e,...)
                else tail(owner,"events",e) end
            end,
            outbound=function(name,...)
                if run==owner then safe(owner,outbound,name,...)
                else tail(owner,"outbound",name) end
            end,
            metadata=function(id,...)
                if run~=owner then tail(owner,"metadata");return end
                if forever and (not itemID(id) or select("#",...)~=0) then
                    finish(owner,"foreign","ITEM_KEY_ITEM_INFO_RECEIVED");return
                end
                local item=owner.item
                if not item or id~=item.id or item.metadataSignal then return end
                if forever and not stateTime(owner) then return end
                if item.checkingMetadata then
                    item.metadataSignal,item.metadataRetry=true,true
                elseif owner.state=="metadata" then
                    item.metadataSignal=true
                    safe(owner,tryMetadata)
                end
            end,
        }
        local ingress={
            event=function(...)if gate.event then gate.event(...) end end,
            outbound=function(...)if gate.outbound then gate.outbound(...) end end,
            metadata=function(...)if gate.metadata then gate.metadata(...) end end,
        }
        owner.ingress,owner.ingressGate=ingress,gate
        rawset(observer,"handler",ingress)
        owner.listener="registering"
        owner.operations=owner.operations+1
        owner.registrations=owner.registrations+1
        local ok,enabled=pcall(env.listen,true,ingress.event,ingress.outbound,ingress.metadata)
        owner.listener=ok and enabled==true and "active" or "unconfirmed"
        if owner.listenerCancelRequested then detach(owner) end
        owner.registrations=owner.registrations-1
        endOperation(owner)
        if run~=owner then return end
        if not ok then finish(owner,"api_error","listener");return end
        if enabled~=true then finish(owner,"unavailable","listener");return end
        if not checkTime(owner) then return end
        owner.context=env.context()
        if run~=owner then return end
        if not finite(owner.context) and (type(owner.context)~="string" or #owner.context>128) then
            finish(owner,"interrupted","context");return
        end
        schedule(owner,"run",owner.deadline-owner.clock,function(o)
            if stateTime(o) then finish(o,"api_error","early queue timer") end
        end)
        if run==owner then beginItem(owner) end
    end

    function queue.start(ids)
        if used then return false,"used" end
        if type(ids)~="table" or getmetatable(ids)~=nil or #ids<1 or #ids>maxItems then return false,"invalid" end
        if phase2 and (#ids~=1 or rawget(ids,1)~=2840) then return false,"invalid" end
        if phase3 and not profitSeries and #ids~=maxItems then return false,"invalid" end
        local selected,seen={},{}
        for key in next,ids do if not itemID(key) or key>#ids then return false,"invalid" end end
        for index=1,#ids do
            local id=rawget(ids,index)
            if not itemID(id) or seen[id] then return false,"invalid" end
            seen[id]=true;selected[index]=id
        end
        if benchmark then
            if #ids~=29 then return false,"invalid" end
            for i=30,58 do selected[i]=ids[(i-1)%29+1] end
        end
        used=true
        serial=serial+1
        local t=type(clock)=="table" and rawget(clock,"now")
        local owner={id=(phase3 and "phase3/" or phase2 and "phase2/" or "offline/")..serial,ids=selected,index=0,state="preparing",
            sends=0,reservations=0,completed=0,items={},limits={},alarms={},log={},omitted=0,cleanupErrors={},
            operations=0,registrations=0,retirements=0,childCleanupErrors={},tail={events=0,outbound=0,metadata=0}}
        run=owner
        if type(endpoint)~="table" or type(state)~="table" or getmetatable(state)~=nil then
            finish(owner,"unavailable","transport state")
        elseif type(observer)~="table" or getmetatable(observer)~=nil then finish(owner,"unavailable","observer")
        elseif forever and not scopeMatches() then finish(owner,"interrupted","start binding")
        elseif transportOwners[endpoint] or rawget(observer,"handler")~=nil then finish(owner,"busy","transport owner")
        elseif not finite(t) or t+RUN_LIMIT<=t then finish(owner,"api_error","clock")
        else
            transportOwners[endpoint]=true;owner.hasLease=true
            owner.clock=t
            owner.deadline=benchmark and benchmark.deadline or t+(profitSeries and math.max(RUN_LIMIT,14*#selected) or RUN_LIMIT)
            selectItem(owner)
            safe(owner,start)
        end
        if run or owner.startAccepted then return true end
        return false,closed.state
    end
    function queue.stop()
        if run then finish(run,"stopped") end
    end
    function queue.status()
        local owner=run or closing
        if not owner then return closed and closed.state or "idle" end
        local item=owner.item
        if owner.state=="active" and item and item.probe then
            local phase=item.probe.state
            return childPhases[phase] and phase or "finalizing",item.id
        end
        return owner.state,item and item.id
    end
    function queue.progress()
        local owner=run or closing
        if owner then
            local status,id=queue.status()
            local item=owner.item
            return {queueID=owner.id,state=status,terminal=false,total=#owner.ids,completed=owner.completed,
                remaining=#owner.ids-owner.completed-#owner.limits,excluded=#owner.limits,itemID=id,itemState=item and owner.state,
                attemptID=item and item.start.attemptID,childState=item and item.probe and item.probe.state}
        end
        if closed then
            return {queueID=closed.id,state=closed.state,terminal=true,total=closed.total,
                completed=closed.completed,remaining=closed.remaining,excluded=#closed.limits,cleanupStatus=closed.cleanupStatus}
        end
        return {state="idle",terminal=false,total=0,completed=0,remaining=0}
    end
    function queue.result()
        if closed then return copy(closed) end
    end
    return queue
end
