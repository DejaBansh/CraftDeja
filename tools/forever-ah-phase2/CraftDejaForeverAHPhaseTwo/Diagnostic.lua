-- SPDX-License-Identifier: MIT
local _, addon = ...
-- Session counter at the two actual native call sites, independent of observer lifetime.
addon.ownCalls=0
local SINGLE_ID, SINGLE_KEY = 2840, "2840/10/0/0"
local SERIES_IDS = {2840,2770,2589,2835,2447}
local KNOWN_KEYS = {[2840]=SINGLE_KEY,[2770]="2770/10/0/0",[2589]="2589/5/0/0"}
local HOOKS = {
    "SendBrowseQuery","SendSearchQuery","SendSellSearchQuery","SearchForItemKeys","SearchForFavorites",
    "RequestMoreBrowseResults","RequestMoreCommoditySearchResults","RequestMoreItemSearchResults",
    "QueryBids","QueryOwnedAuctions","RefreshCommoditySearchResults","RefreshItemSearchResults","ReplicateItems",
    "PlaceBid","StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase",
    "PostItem","PostCommodity","ConfirmPostItem","ConfirmPostCommodity",
    "RequestOwnedAuctionBidderInfo","CancelAuction","CancelSell","SetFavoriteItem",
}
local BARE = {
    AUCTION_HOUSE_SHOW=true,AUCTION_HOUSE_CLOSED=true,AUCTION_HOUSE_THROTTLED_SYSTEM_READY=true,
    AUCTION_HOUSE_THROTTLED_MESSAGE_SENT=true,AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED=true,
    AUCTION_HOUSE_BROWSE_RESULTS_UPDATED=true,COMMODITY_SEARCH_RESULTS_RECEIVED=true,
}
local SINGLE = {
    AUCTION_HOUSE_NEW_RESULTS_RECEIVED=true,COMMODITY_SEARCH_RESULTS_UPDATED=true,
    COMMODITY_SEARCH_RESULTS_ADDED=true,ITEM_KEY_ITEM_INFO_RECEIVED=true,
}
local function finite(n)
    return type(n)=="number" and n>=0 and n<math.huge
end
local function pack(...) return {n=select("#",...),...} end
local function noReturns(fn,...)
    local result=pack(pcall(fn,...))
    return result.n==1 and result[1]==true
end
function addon.newPhaseTwoDiagnostic(host)
    local used, current, closed
    local series=host.phase3==true
    local ids=series and (host.scanIDs or SERIES_IDS) or {SINGLE_ID}
    local planned={}
    for _,id in ipairs(ids) do planned[id]=true end
    local bench=host.benchmark
    local traceLimit=bench and 9000 or host.scanIDs and 1100 or series and 192 or 128
    local function keyText(key)
        local id=type(key)=="table" and rawget(key,"itemID")
        if not planned[id] then return end
        local text=addon.nativeAHValidateKey(key,id)
        if text and rawget(key,"itemSuffix")==0 and rawget(key,"battlePetSpeciesID")==0
            and (host.requestItem or not KNOWN_KEYS[id] or KNOWN_KEYS[id]==text) then return text end
    end
    local entry = {} -- permanent secure hooks retain this slot only
    local endpoint = {}

    local function log(run,kind,name,value)
        if #run.trace>=traceLimit then run.omitted=run.omitted+1;return end
        run.trace[#run.trace+1]={seq=#run.trace+1,clockBefore=run.lastTime,kind=kind,name=name,value=value}
    end
    local function fault(run,where,value)
        run.errors[#run.errors+1]={where=where,detail=type(value)=="string" and value:sub(1,180) or type(value)}
        log(run,"error",where)
    end
    local function sample(run)
        local now=host.now()
        assert(finite(now) and (not run.lastTime or now>=run.lastTime),"invalid monotone clock")
        run.lastTime=now
        run.clockReads=run.clockReads+1
        return now
    end
    local function active(run)
        return current==run and run.accepting and not run.closing
    end
    local function stop(run)
        run.preloading=false
        if run.preloadTimer then
            run.preloadTimer:Cancel()
            run.preloadTimer=nil
        end
        if run.chunk then run.chunk:Cancel();run.chunk=nil end
        if run.replicaTimer then run.replicaTimer:Cancel();run.replicaTimer=nil end
        if run.queue then run.queue.stop() end
    end
    local function confirm(run)
        local frame=run.frame
        local cleared,value=pcall(frame.GetScript,frame,"OnEvent")
        local count=0
        for _,event in ipairs(run.events) do
            local ok,registered=pcall(frame.IsEventRegistered,frame,event)
            if ok and registered==false then count=count+1 else fault(run,"registration/"..event,registered) end
        end
        run.removedEvents=count
        if not cleared or value~=nil then fault(run,"OnEvent removal",value) end
    end
    local function validTimer(handle)
        local ok,valid=pcall(host.validTimer,handle)
        return ok and valid==true
    end
    local function finishCleanup(run)
        run.cleanup=(#run.errors==0 and not next(run.timers) and
            (not run.queueCleanup or run.queueCleanup=="complete")) and "complete" or "failed"
        closed=run
        current=nil
        local archive=run.archiveResult
        run.archiveResult=nil
        if host.archive and run.cleanup=="complete" and archive and run.omitted==0 then
            local ok,stored,reason=pcall(host.archive,archive)
            run.stored=ok and stored or nil
            run.archiveStatus=ok and (reason or "processed") or "archive_error"
        end
        if series and host.onComplete then
            pcall(host.onComplete,run.verdict or "api_error",run.completed,bench and 58 or #ids,run.elapsed or 0,run.cleanup)
        end
    end
    local function removeFrame(run)
        if run.frame then
            local frame=run.frame
            if not noReturns(frame.SetScript,frame,"OnEvent",nil) then fault(run,"SetScript") end
            if not noReturns(frame.UnregisterAllEvents,frame) then fault(run,"UnregisterAllEvents") end
            confirm(run)
        end
        finishCleanup(run)
    end
    local function settle(run)
        if current~=run or run.initializing or run.preloading or run.closing or run.boundaryDepth~=0 then return end
        if run.replicaTimer then return end
        if run.queue then
            local progress=run.queue.progress()
            if not progress.terminal and progress.state~="idle" then return end
        end
        run.closing=true
        run.accepting=false
        entry.deliver=nil
        local result=run.queue and run.queue.result()
        if host.archive then run.archiveResult=result end
        run.queueCleanup=result and result.cleanupStatus
        run.verdict=result and result.state or run.reason
        run.completed=result and result.completed or 0
        if run.startedAt and result and result.lastClock then run.elapsed=result.lastClock-run.startedAt end
        for _ in pairs(run.timers) do fault(run,"outstanding queue timer") end
        if run.eventDepth==0 then removeFrame(run);return end

        -- Run only after native OnEvent returns. A synchronous/invalid scheduler fails closed.
        run.cleanup="pending"
        local armed, premature=false,false
        local ok,handle=pcall(host.timer,0,function()
            if not armed then premature=true;return end
            if current~=run or run.cleanup~="pending" then return end
            if run.eventDepth~=0 then fault(run,"cleanup still inside dispatch");finishCleanup(run);return end
            run.cleanup="removing"
            removeFrame(run)
        end)
        if not ok or not validTimer(handle) or premature then
            fault(run,"defer physical removal",handle)
            -- Revoke physical registrations as far as possible, keeping failure explicit.
            removeFrame(run)
            return
        end
        armed=true
    end
    local function boundary(run,kind,fn,...)
        if not active(run) then return end
        run.boundaryDepth=run.boundaryDepth+1
        local ok,err=pcall(fn,...)
        if not ok then
            fault(run,kind,err)
            run.reason="api_error"
            stop(run)
        end
        run.boundaryDepth=run.boundaryDepth-1
        settle(run)
    end

    local function timer(run,delay,action)
        local slot={active=true}
        run.timers[slot]=true
        local armed, premature=false,false
        local ok,handle=pcall(host.timer,delay,function()
            if not slot.active then return end
            if not armed then premature=true;return end
            slot.active=false
            slot.cancelled=true
            run.timers[slot]=nil
            boundary(run,"timer",action)
        end)
        if not ok or not validTimer(handle) or premature then
            slot.active=false
            if ok and validTimer(handle) then
                local removed,confirmed=pcall(host.cancelTimer,handle)
                if removed and confirmed==true then run.timers[slot]=nil end
            end
            fault(run,"timer registration",handle)
            error("unconfirmed timer registration",0)
        end
        armed=true
        return {Cancel=function()
            if not slot.active then return slot.cancelled==true end
            slot.active=false
            local removed,confirmed=pcall(host.cancelTimer,handle)
            slot.cancelled=removed and confirmed==true
            if slot.cancelled then run.timers[slot]=nil
            else fault(run,"timer cancellation",confirmed) end
            return slot.cancelled
        end}
    end

    -- Separate opt-in experiment. Never entered by the detail benchmark.
    local function startReplica(run,ah,alive,guards)
        local r=host.replica
        local function safe()
            return active(run) and not run.reason and alive() and guards() and host.emptyBrowse()
                and host.marketMatches() and active(run) and not run.reason
        end
        local function finish(reason)
            run.reason=reason
            stop(run)
        end
        -- Metadata fills can generate thousands of list updates. Keep the listener
        -- live but verify the ordered raw tuples, not the number of notifications.
        local deadline,total
        local checked,cache,requested={},{},{}
        local signals,queued,head={}, {},1
        run.loading={}
        r.perID=run.loading
        r.lookups,r.eventReads,r.eventHits,r.cacheHits,r.avoided=0,0,0,0,0
        -- A notification contains only an ID. Defer the full-key read to the
        -- next existing work block, even when the getter itself fires the event.
        function r.signal(id)
            local rec=run.loading[id]
            rec.events=rec.events+1
            if not queued[id] and rec.retries<2 and not rec.closed then
                queued[id]=true
                signals[#signals+1]=id
            end
        end
        local function resolve(id,stage)
            local rec=run.loading[id]
            if rec.closed then return end
            local key=ah.MakeItemKey(id,0,0,0)
            if not active(run) or run.reason then return end
            local text=keyText(key)
            local state,info
            -- MakeItemKey(id,0,0,0) may return just the request again after
            -- delivering a real level. It cannot replace or contradict a known
            -- variant. Only reuse a validated positive-level key of THIS scan.
            if type(key)~="table" then state="key_missing"
            elseif not text or key.itemID~=id then state="identity_conflict"
            elseif rec.confirmed and key.itemLevel==0 then
                state=cache[rec.confirmed]
                rec.requestOnly=true
                r.cacheHits=r.cacheHits+1
            elseif rec.confirmed and rec.confirmed~=text then state="key_changed"
            elseif cache[text] then
                state=cache[text]
                r.cacheHits=r.cacheHits+1
            else
                rec.reads=rec.reads+1
                r.lookups=r.lookups+1
                info=ah.GetItemKeyInfo(key)
                if not active(run) or run.reason then return end
                if keyText(key)~=text then state="identity_conflict"
                elseif info==nil then state="info_missing"
                elseif type(info)~="table" then state="invalid_info"
                elseif info.itemID==nil or info.battlePetSpeciesID==nil then state="metadata_partial"
                elseif info.itemID~=id or info.battlePetSpeciesID~=0 or info.isPet==true then state="identity_conflict"
                -- A cold key may trigger loading, but ItemKeyInfo has no level
                -- with which to promote it to a resolved full key.
                elseif key.itemLevel==0 then state="key_unresolved"
                elseif info.isCommodity==true and info.isEquipment~=true then state="commodity"
                elseif info.isCommodity==false then state="non_commodity"
                else state="commodity_unknown" end
                if state=="commodity" or state=="non_commodity" then
                    cache[text],rec.confirmed,rec.source=state,text,stage
                    if stage=="event" then r.eventHits=r.eventHits+1 end
                end
            end
            if state=="non_commodity" then
                -- ItemKeyInfo carries no binding or class. Read the separate
                -- C_Item cache now, while the confirmed key is still warm.
                addon.captureAuctionInfo(r,id,rec.confirmed,stage)
                if not active(run) or run.reason then return end
                local info=r.references[id]
                if info.why and not requested[id] and stage~="late" then
                    requested[id]=true
                    r.loads=r.loads+1
                    host.requestItem(id)
                    if not active(run) or run.reason then return end
                end
            end
            rec.last=text
            if stage=="verify" or stage=="late" then
                r.previous[id]=r.meta[id]
                if state=="commodity" then r.keys[id]=rec.confirmed end
                if state=="non_commodity" then r.unsupported=r.unsupported+1 end
                rec.closed=stage=="late" or state=="commodity" or state=="non_commodity"
            end
            if state=="identity_conflict" or state=="key_changed" then rec.closed=true end
            r.meta[id]=state
        end
        local function readStable()
            total=ah.GetNumReplicateItems()
            if not safe() then finish("interrupted");return end
            if not finite(total) or total%1~=0 or total==0 then finish("invalid_count");return end
            r.reset(1,total,r.first)
            local index,pass=0,1
            local pages,buffer,pending={},{},{}
            local groups,retry,offset={},1,1
            local function field(v)
                if v==nil then return "?" end
                if not finite(v) or v%1~=0 or v>9007199254740991 then error("invalid replicate integer") end
                return ("%.0f"):format(v)
            end
            -- Compact exact strings instead of a hash or one table per auction.
            local function checkRaw(i,id,count,buyout)
                buffer[#buffer+1]=field(id).."/"..field(count).."/"..field(buyout)
                if #buffer==100 or i+1==total then
                    local page=math.floor(i/100)+1
                    local raw=table.concat(buffer,";")
                    buffer={}
                    if pass==1 then pages[page]=raw
                    elseif pages[page]~=raw then
                        finish("changed/raw_page_"..page)
                        return false
                    else pages[page]=nil end
                end
                return true
            end
            local function current() return active(run) and not run.reason end
            -- Hold only unresolved lots. A late missing key skips its whole
            -- group without querying a single lot again.
            local function inspect(i,id,qty,price,full,late,owner,realm,sale)
                if not checked[id] then
                    checked[id]=true
                    resolve(id,"verify")
                end
                if current() and r.meta[id]=="non_commodity" then
                    local link=ah.GetReplicateItemLink(i)
                    if current() then r.auction(id,run.loading[id].confirmed,link,qty,price,full,owner,realm,sale) end
                    return
                end
                local ready=r.keys[id]
                if not current() or (not ready and run.loading[id].closed) then return end
                local link=ready and ah.GetReplicateItemLink(i)
                if not current() then return end
                if not late and (not ready or full~=true or not link) then
                    local group=pending[id]
                    if not group then
                        group={}
                        pending[id]=group
                        groups[#groups+1]=id
                    end
                    local n=#group
                    group[n+1],group[n+2],group[n+3]=i,qty or false,price or false
                elseif ready then
                    r.row(id,qty,price,full,link)
                end
            end
            local function chunk()
                run.chunk=nil
                if not current() then return end
                local started=sample(run)
                if started>=deadline then finish("timeout");return end
                if not safe() then finish("interrupted");return end
                if ah.GetNumReplicateItems()~=total then finish("changed");return end
                if not current() then return end
                -- Bounded FIFO. Notifications during the read cannot recurse or
                -- displace an ID already waiting. Regular passes also cover silent IDs.
                local tail=math.min(head+7,#signals)
                while head<=tail do
                    local id=signals[head]
                    queued[id],head=nil,head+1
                    local rec=run.loading[id]
                    if not rec.closed and not rec.confirmed and rec.retries<2 then
                        rec.retries=rec.retries+1
                        r.eventReads=r.eventReads+1
                        resolve(id,"event")
                        if not current() then return end
                    end
                    if sample(run)-started>=0.0015 then
                        r.block(sample(run)-started,pass==1 and "raw" or index<total and "verify" or "metadata")
                        run.chunk=timer(run,0,chunk)
                        return
                    end
                end
                if index==total and retry<=#groups then
                    for j=1,120 do
                        local id=groups[retry]
                        if not id then break end
                        local group=pending[id]
                        if offset==1 and not r.keys[id] then
                            resolve(id,"late")
                            if not current() then return end
                        end
                        if not r.keys[id] and r.meta[id]~="non_commodity" then
                            r.avoided=r.avoided+#group/3
                            offset=#group+1
                        else
                            local i=group[offset]
                            local _,_,qty,_,_,_,_,_,_,price,_,_,_,owner,realm,sale,actual,full=ah.GetReplicateItemInfo(i)
                            if not current() then return end
                            if id~=actual or (qty or false)~=group[offset+1] or (price or false)~=group[offset+2] then
                                finish("changed/retry");return
                            end
                            inspect(i,id,qty,price,full,true,owner,realm,sale)
                            if not current() then return end
                            r.rechecked=r.rechecked+1
                            offset=offset+3
                        end
                        if offset>#group then pending[id],retry,offset=nil,retry+1,1 end
                        if sample(run)-started>=0.0015 then break end
                    end
                    r.block(sample(run)-started,"metadata")
                    if current() then run.chunk=timer(run,0,chunk) end
                    return
                end
                if index==total then
                    local exported=r.exportNext()
                    r.block(sample(run)-started,"tiers")
                    if not exported then
                        if current() then run.chunk=timer(run,0,chunk) end
                        return
                    end
                    if run.nativeHook~=1 or r.read~=total or r.verified~=total or sample(run)>=deadline then
                        finish("unverified_replica")
                    elseif current() then finish("replica_read") end
                    return
                end
                for i=index,math.min(index+239,total-1) do
                    local _,_,count,_,_,_,_,_,_,buyout,_,_,_,owner,realm,sale,id,full=ah.GetReplicateItemInfo(i)
                    if not current() or not checkRaw(i,id,count,buyout) then return end
                    if pass==1 then
                        if id and id>0 and r.include and r.include(id) and not planned[id] then
                            ids[#ids+1]=id
                            planned[id]=true
                        end
                        if not id or id==0 then r.unknown=r.unknown+1
                        elseif planned[id] then
                            if not run.loading[id] then run.loading[id]={events=0,retries=0,reads=0} end
                            if not full and not requested[id] then
                                requested[id]=true
                                r.loads=r.loads+1
                                host.requestItem(id)
                                if not current() then return end
                            end
                            if not r.seen[id] then
                                if not current() then return end
                                resolve(id,"warm")
                            end
                            r.seen[id]=(r.seen[id] or 0)+1
                        end
                        r.read=i+1
                    else
                        if planned[id] then inspect(i,id,count,buyout,full,false,owner,realm,sale) end
                        r.verified=i+1
                    end
                    if not current() then return end
                    index=i+1
                    if sample(run)-started>=0.0015 then break end
                end
                r.block(sample(run)-started,pass==1 and "raw" or "verify")
                if sample(run)>=deadline then finish("timeout");return end
                local delay=index==total and (pass==1 or #groups>0) and 0.5 or 0
                if pass==1 and index==total then pass,index=2,0 end
                if current() then run.chunk=timer(run,delay,chunk) end
            end
            chunk()
        end
        local function updated()
            local at=sample(run)
            if at>=deadline then finish("timeout");return end
            r.signals=r.signals+1
            r.last=at-run.startedAt
            if r.first then return end
            r.first=r.last
            r.at=host.wall()
            -- Fixed start delay, never pushed back by local cache notifications.
            run.chunk=timer(run,0.75,readStable)
        end
        run.replicaEvent=function(event,n)
            if event=="REPLICATE_ITEM_LIST_UPDATE" and n==0 and run.nativeSends==1 then
                updated()
            elseif event=="TOKEN_STATUS_CHANGED" and n==0 then
                r.tokens=r.tokens+1
                if not safe() then finish("interrupted/token_context") end
            elseif n~=0 or (event~="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
                and event~="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT"
                and event~="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED") then
                finish("foreign/"..event)
            end
        end
        assert(type(ah.GetReplicateItemInfo)=="function" and type(ah.GetReplicateItemLink)=="function")
        assert(run.frame:IsEventRegistered("REPLICATE_ITEM_LIST_UPDATE") and ah.GetNumReplicateItems()==0,"replica not cold")
        local now=host.wall()
        local last=r.history.lastReplicate
        if last~=nil and (not finite(last) or now-last<=900) then finish("replicate_cooldown");return end
        run.startedAt=sample(run)
        deadline=run.startedAt+600
        run.replicaTimer=timer(run,600,function()finish("timeout")end)
        assert(safe() and ah.HasFullBidResults()==true and ah.IsThrottledMessageSystemReady()==true and not run.reason,"replica guards")
        r.history.lastReplicate=now
        run.nativeSends=1
        run.replicating=true
        addon.ownCalls=addon.ownCalls+1
        ah.ReplicateItems()
        run.replicating=false
        if run.nativeHook~=1 and not run.reason then finish("missing_hook") end
    end
    local function install(run)
        local ah=host.api
        local observer={}
        local state={keys={},data={},open=true,store=true}
        -- The accepted adapter requires stable scalar binding tokens.
        state.session,state.owner,state.visit="phase-two-ui","phase-two-owner","phase-two-visit"
        run.state=state
        local function revoke(reason)
            run.reason=reason
            log(run,"invalidate",reason)
            state.visit=nil
            stop(run)
        end
        local function ingress(event,...)
            local handler=observer.handler
            local n=select("#",...)
            local a,b=...
            -- Only locally requested item metadata, never a search result or price witness.
            if event=="ITEM_KEY_ITEM_INFO_RECEIVED" and n==1 and run.loading and run.loading[a] then
                host.replica.metadataEvents=(host.replica.metadataEvents or 0)+1
                host.replica.signal(a)
                return
            end
            -- Count every replication signal in the summary, leaving room for conflicts.
            if not (host.replica and event=="REPLICATE_ITEM_LIST_UPDATE" and n==0 and host.replica.signals>0) then
                log(run,"event",event,type(a)=="table" and keyText(a) or
                    (type(a)=="number" and a or nil))
            end
            if event=="AUCTION_HOUSE_CLOSED" or event=="AUCTION_HOUSE_SHOW" or
                event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LOGOUT" or event=="PLAYER_REGEN_DISABLED" then
                revoke(event)
                return
            end
            if run.replicaEvent and not run.reason then run.replicaEvent(event,n);return end
            if not handler then revoke("event before queue binding");return end
            if (BARE[event] and n~=0) or (SINGLE[event] and n~=1) or
                (event=="ITEM_SEARCH_RESULTS_ADDED" and n~=1) or (event=="ITEM_SEARCH_RESULTS_UPDATED" and (n<1 or n>2)) then
                handler.event(event,nil,nil,nil,"invalid arity")
            elseif event=="ITEM_KEY_ITEM_INFO_RECEIVED" then
                handler.metadata(...)
            else
                if n>2 then handler.event(event,nil,nil,nil,"invalid arity")
                else handler.event(event,a,b) end
            end
        end
        local function onEvent(_,event,...)
            if not active(run) then return end
            run.eventDepth=run.eventDepth+1
            boundary(run,"OnEvent",ingress,event,...)
            run.eventDepth=run.eventDepth-1
        end
        local function observed(name,...)
            local handler=observer.handler
            local key=...
            log(run,"hook",name,keyText(key))
            if name=="ReplicateItems" and run.replicating and run.nativeHook==0 and select("#",...)==0 then
                run.nativeHook=1;return
            end
            if not handler then revoke("outbound before queue binding");return end
            if name=="SendSearchQuery" and rawequal(run.sendArgument,key) then
                run.nativeHook=run.nativeHook+1
                local sort,useSell=select(2,...)
                if select("#",...)~=3 or not rawequal(sort,run.sort) or useSell~=false or
                    keyText(key)~=run.sendKey or not rawequal(run.sort[1],run.priceSort) or
                    run.priceSort.sortOrder~=host.priceOrder or run.priceSort.reverseSort~=false or
                    rawget(run.sort,2)~=nil then
                    handler.outbound("invalid Search post-hook",nil)
                    return
                end
            end
            handler.outbound(name,key)
        end
        local function alive()
            if not active(run) then return false end
            if run.frame:GetScript("OnEvent")~=onEvent then return false end
            for _,event in ipairs(run.events) do
                if run.frame:IsEventRegistered(event)~=true then return false end
            end
            return active(run)
        end
        local function guards()
            state.open=host.open()==true
            state.combat=host.inCombat()
            state.purchase=host.inPurchase()
            return state.open and state.combat==false and state.purchase==false
        end
        local function cold(id,key)
            -- Only our own prior complete snapshot may still be visible on a repeat.
            -- It never counts as a result. The normal send, event and two-pass checks still apply.
            if host.itemKeys and host.itemKeys[id] then
                return keyText(key)==host.itemKeys[id] and not addon.coldItem(ah,function()return addon.nativeAHKeySnapshot(key)end)
            end
            local old=bench and bench.previous[id]
            if old and ah.HasSearchResults(addon.nativeAHKeySnapshot(key))==true then
                return old.key==keyText(key) and ah.HasFullCommoditySearchResults(id)==true
                    and ah.GetNumCommoditySearchResults(id)==old.count
                    and ah.GetCommoditySearchResultsQuantity(id)==old.quantity
            end
            return keyText(key)~=nil and ah.HasSearchResults(addon.nativeAHKeySnapshot(key))==false
                and ah.GetNumCommoditySearchResults(id)==0
                and ah.GetCommoditySearchResultsQuantity(id)==0
                and ah.HasFullCommoditySearchResults(id)==false
        end
        for event in pairs(addon.nativeAHEventPolicy) do
            if host.isEventValid(event)==true then run.events[#run.events+1]=event
            elseif BARE[event] or SINGLE[event] or event=="ITEM_SEARCH_RESULTS_UPDATED"
                or event=="ITEM_SEARCH_RESULTS_ADDED" or event=="BIDS_UPDATED"
                or event=="PLAYER_REGEN_DISABLED" then
                error("required event missing: "..event)
            end
        end
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LOGOUT"}) do
            assert(host.isEventValid(event)==true,"missing session event")
            run.events[#run.events+1]=event
        end
        table.sort(run.events)
        for _,name in ipairs(HOOKS) do assert(type(ah[name])=="function","missing hook: "..name) end
        run.frame=host.frame()
        run.frame:SetScript("OnEvent",onEvent)
        for _,event in ipairs(run.events) do
            assert(run.frame:RegisterEvent(event)==true,"register: "..event)
        end
        assert(alive(),"independent listener")
        entry.deliver=function(...)boundary(run,"secure hook",observed,...)end
        for _,name in ipairs(HOOKS) do
            local method=name
            host.hook(ah,method,function(...)
                local deliver=entry.deliver
                if deliver then deliver(method,...) end
            end)
        end
        assert(active(run) and not run.reason and guards(),"start guards")
        state.bids=ah.HasFullBidResults()
        state.ready=ah.IsThrottledMessageSystemReady()
        assert(state.bids==true and state.ready==true,"Ready/Bids")
        if host.replica then return startReplica(run,ah,alive,guards) end
        local api={}
        for _,name in ipairs({"MakeItemKey","GetItemKeyInfo","HasFullBidResults","IsThrottledMessageSystemReady",
            "HasSearchResults","GetNumCommoditySearchResults","HasFullCommoditySearchResults",
            "GetCommoditySearchResultsQuantity","GetCommoditySearchResultInfo"}) do
            assert(type(ah[name])=="function","missing getter: "..name)
            api[name]=ah[name]
        end
        if host.itemKeys then
            for _,name in ipairs({"GetNumItemSearchResults","HasFullItemSearchResults","GetItemSearchResultsQuantity","GetItemSearchResultInfo"}) do
                assert(type(ah[name])=="function","missing getter: "..name)
                api[name]=ah[name]
            end
        end
        api.MakeItemKey=function(id,...)
            local key=ah.MakeItemKey(id,...)
            local text=keyText(key)
            assert(text and key.itemID==id and (not run.preloadedKeys or run.preloadedKeys[id]==text)
                and (not state.keys[id] or keyText(state.keys[id])==text),
                "unexpected Forever ItemKey")
            state.keys[id]=addon.nativeAHKeySnapshot(key)
            return addon.nativeAHKeySnapshot(key)
        end
        api.GetItemKeyInfo=function(key)
            local result=ah.GetItemKeyInfo(key)
            state.metaReady=type(result)=="table" and result.isCommodity==(not (host.itemKeys and host.itemKeys[key.itemID]))
            return result
        end
        api.IsThrottledMessageSystemReady=function()
            state.ready=ah.IsThrottledMessageSystemReady()
            if bench then bench.ready(state.ready,run.lastTime) end
            return state.ready
        end
        api.HasFullBidResults=function()
            state.bids=ah.HasFullBidResults()
            return state.bids
        end
        api.HasSearchResults=function(key)
            local id=key.itemID
            local result=ah.HasSearchResults(key)
            if result==false then state.data[id]=nil else state.data[id]=true end
            return result
        end
        run.startedAt=sample(run)
        local clock={now=run.startedAt}
        run.priceSort={sortOrder=host.priceOrder,reverseSort=false}
        run.sort={run.priceSort}
        local port={
            benchmark=bench,itemKeys=host.itemKeys,hybrid=host.hybrid,phase2=not series,phase3=series,profitSeries=host.scanIDs~=nil,state=state,clock=clock,observer=observer,transport=endpoint,
            api=api,wall=host.wall,readNativeTime=function()return sample(run)end,
            listen=function(enable)
                if enable then return alive() end
                -- Only the queue's logical subscription ends here.
                log(run,"observer","logical detach")
                return true
            end,
            timer=function(delay,action)return timer(run,delay,action)end,
            verifyNativeContext=function(beforeSend,id)
                -- Showing the native detail pane starts a refresh of the shared cache.
                return alive() and guards() and host.emptyBrowse()==true
                    and (not bench or host.marketMatches())
                    and (not beforeSend or cold(id,state.keys[id])) and alive()
            end,
            send=function(key)
                local id=rawget(key,"itemID")
                local text=keyText(key)
                local round=math.floor(run.nativeSends/#ids)+1
                if bench and run.omitted>0 then error("incomplete benchmark trace",0) end
                if not active(run) or not observer.handler or run.sendArgument or run.sentIDs[id]==round
                    or round>(bench and 2 or 1) or id~=ids[run.nativeSends%#ids+1] or not text or keyText(state.keys[id])~=text then
                    error("native send gate",0)
                end
                local hooks=run.nativeHook
                run.nativeSends=run.nativeSends+1
                run.sentIDs[id]=round
                run.sendArgument,run.sendKey=key,text
                log(run,"send","SendSearchQuery",text)
                addon.ownCalls=addon.ownCalls+1
                local accepted=ah.SendSearchQuery(key,run.sort,false)
                if bench and accepted==false then error("SendSearchQuery refused",0) end
                run.sendArgument,run.sendKey=nil,nil
                if active(run) and observer.handler and run.nativeHook~=hooks+1 then
                    observer.handler.outbound("missing native Search post-hook",nil)
                end
            end,
        }
        run.queue=addon.makeAdapter(addon,addon.makeQueue,port)
        if run.reason then error("lost binding before queue start",0) end
        run.queue.start(ids)
    end
    local function startScan(run)
        if host.preflight()~=true then
            run.reason="start_refused"
            return
        end
        if host.captureScope then run.scopeStatus=host.captureScope() end
        if host.replica then host.replica.keys=run.preloadedKeys end
        if (bench or host.replica) and not host.marketMatches() then run.reason="market_unknown";return end
        if host.selectMissing and active(run) and not run.reason then
            local missing,reason=host.selectMissing(ids,run.preloadedKeys)
            if not missing then run.reason=reason;return end
            run.reused=#ids-#missing
            run.skipped=host.skipped or 0
            ids=missing
            if #ids==0 then run.reason="cached";return end
        end
        if active(run) and not run.reason then install(run) end
    end

    local function checkPreload(run,deadline,checksLeft)
        run.preloadTimer=nil
        local allowed=host.preflight()
        if not active(run) or not run.preloading then return end
        if allowed~=true then
            run.preloading,run.reason=false,"start_refused"
            return
        end
        local before=sample(run)
        if not active(run) or not run.preloading then return end
        if checksLeft==0 or before>=deadline then
            run.preloading,run.reason=false,"item_data_timeout"
            return
        end
        local keys,allReady={},true
        for _,id in ipairs(ids) do
            local key=host.api.MakeItemKey(id,0,0,0)
            local text=keyText(key)
            local info=text and key.itemID==id and host.api.GetItemKeyInfo(key)
            if type(info)=="table" and info.itemID==id and info.battlePetSpeciesID==0
                and (not host.itemKeys or not host.itemKeys[id] or key.itemLevel>0)
                and info.isCommodity==(not (host.itemKeys and host.itemKeys[id])) and keyText(key)==text then
                keys[id]=text
            else
                allReady=false
            end
            if not active(run) or not run.preloading then return end
        end
        local now=sample(run)
        if not active(run) or not run.preloading then return end
        if now>=deadline then
            run.preloading,run.reason=false,"item_data_timeout"
        elseif allReady then
            run.preloadedKeys,run.preloading=keys,false
            startScan(run)
        else
            local pending=timer(run,math.min(0.5,deadline-now),function()
                checkPreload(run,deadline,checksLeft-1)
            end)
            if run.preloading then run.preloadTimer=pending else pending:Cancel() end
        end
    end

    local diagnostic={}
    function diagnostic.start()
        if used then return false,"used" end
        used=true
        if host.authorized~=true then return false,"phase_2_locked" end
        local run={initializing=true,accepting=true,cleanup="pending",trace={},errors={},events={},timers={},
            eventDepth=0,boundaryDepth=0,omitted=0,nativeSends=0,nativeHook=0,clockReads=0,sentIDs={}}
        current=run
        local ok,allowed=pcall(host.preflight)
        if ok and allowed==true then
            local ready,err=pcall(function()
                if host.replica then
                    -- Discover keys only for catalogue IDs actually encountered in the bounded passes.
                    run.preloadedKeys={}
                    startScan(run)
                    return
                end
                if not host.requestItem then install(run);return end
                run.preloading=true
                local deadline=sample(run)+10
                for _,id in ipairs(ids) do
                    host.requestItem(id)
                    if not run.preloading then return end
                end
                checkPreload(run,deadline,20)
            end)
            if not ready then
                if not run.reason then run.reason="start_refused" end
                log(run,"refusal",type(err)=="string" and err:sub(1,180) or type(err))
                stop(run)
            end
        else
            run.reason="start_refused"
            log(run,"refusal","host preflight")
        end
        run.initializing=false
        settle(run)
        return current==run and not run.closing, run.verdict or run.reason
    end
    function diagnostic.stop()
        local run=current
        if not run or run.closing then return end
        run.reason="stopped"
        if run.state then run.state.visit=nil end
        stop(run)
        settle(run)
    end
    -- Read counters only. No material snapshots or transport.
    function diagnostic.counters()
        local run=current or closed
        if not run then return 0 end
        return run.nativeSends,run.queue and run.queue.progress()
    end
    function diagnostic.read(selectedID)
        local run=current or closed
        if not run then return {state=used and "locked" or "idle",nativeSends=0} end
        local result=run.queue and run.queue.result()
        local valid=run.cleanup=="complete" and result and result.state=="done" and result.completed==1
            and result.sends==1 and run.nativeSends==1 and run.nativeHook==1
            and run.omitted==0 and result.omitted==0
        local item=result and result.items[1]
        local summaries,progress
        if series then
            item,valid=nil,false
            progress=run.queue and run.queue.progress()
            if not bench and run.cleanup=="complete" and result and run.omitted==0 and result.omitted==0 then
                summaries={}
                for index=1,result.completed do
                    local completed=result.items[index]
                    local report=completed.report
                    local lowest
                    if report.kind=="commodity" then
                        for _,row in ipairs(report.sample) do lowest=lowest and math.min(lowest,row.price) or row.price end
                    end
                    summaries[index]={kind=report.kind,followup=completed.followup,itemID=completed.id,itemKey=report.requestKey,clientFull=report.clientFull,
                        rows=report.count,quantity=report.quantity,lowestUnitPrice=lowest,
                        sentAt=completed.attempt.sent.at,verifiedAt=completed.completion.at,
                        duration=completed.completion.at-completed.attempt.sent.at}
                    if selectedID==completed.id and (not completed.followup or completed.followup=="verified") then
                        item,valid=completed,true
                    end
                end
            end
        end
        local function clone(value)
            if type(value)~="table" then return value end
            local out={}
            for key,entryValue in next,value do out[key]=clone(entryValue) end
            return out
        end
        return {state=run.verdict or (run.queue and run.queue.status()) or run.reason or (run.preloading and "preloading" or "initializing"),
            cleanup=run.cleanup,nativeSends=run.nativeSends,nativeHook=run.nativeHook,
            clockReads=run.clockReads,lastClock=run.lastTime,registered=#run.events,removed=run.removedEvents,
            trace=not selectedID and clone(run.trace) or nil,omitted=run.omitted,errors=clone(run.errors),
            attribution=series and "unverified" or nil,freshness=series and "unverified" or nil,
            progress=progress,materials=summaries,elapsed=series and run.elapsed or nil,
            reused=run.reused,skipped=run.skipped,stored=run.stored,archiveStatus=run.archiveStatus,scopeStatus=run.scopeStatus,
            queue=result and {state=result.state,lastClock=result.lastClock,deadline=result.deadline,
                log=result.log,omitted=result.omitted,cleanupErrors=result.cleanupErrors,childCleanupErrors=result.childCleanupErrors,
                getterFailure=result.getterFailure,integrity=result.integrity,
                limits=result.limits,limitFailure=result.limitFailure},
            diagnosticPrices=valid and item and item.report or nil,
            evidence=valid and item and {completion=item.completion,dispatch=item.dispatch,
                started=item.start,send=item.attempt.sent,ended=item.attempt.ended,
                clocks=item.attempt.reportCommit} or nil}
    end
    return diagnostic
end
