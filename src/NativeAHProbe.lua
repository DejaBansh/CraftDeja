-- SPDX-License-Identifier: MIT
local _,app=...
local TIMEOUT,MAX_ROWS,CHUNK,SAMPLE,ACTIVE_MAX,QUIET=20,2000,40,12,128,2
local FIRST_WAIT,UPDATE_QUIET,STABILITY_LIMIT,UPDATE_LIMIT,READ_LIMIT=0.650,0.400,3,8,2

local MAX_EXACT_INTEGER=9007199254740991
local MAX_LISTED_OWNERS=128
local function whole(n,min)
    return type(n)=="number" and n>=min and n<=MAX_EXACT_INTEGER and n==math.floor(n)
end
local function ownerListSize(owners,sellers)
    if type(owners)~="table" then return end
    local count,last=0,0
    for index,name in next,owners do
        if not whole(index,1) or index>sellers or index>MAX_LISTED_OWNERS or type(name)~="string" then return end
        count=count+1
        if index>last then last=index end
    end
    if count==last then return count end
end
local EXPERIMENT_ITEM_ID=2840
app.nativeAHExperimentItemID=EXPERIMENT_ITEM_ID
local function diagnosticValue(value)
    local kind=type(value)
    if kind=="string" then return (value:gsub("[%c]"," ")):sub(1,180) end
    if kind=="boolean" or (kind=="number" and value==value and math.abs(value)<math.huge) then return value end
    if kind=="number" then return tostring(value) end
end
function app.nativeAHFailure(check,expected,actual,err,target)
    return {check=check,expected=expected,actual=diagnosticValue(actual),actualType=type(actual),
        error=err~=nil and (diagnosticValue(err) or type(err)) or nil,target=target}
end
function app.nativeAHRead(check,fn,expected,...)
    if type(fn)~="function" then return nil,app.nativeAHFailure(check,"function",fn) end
    local ok,value=pcall(fn,...)
    if not ok then return nil,app.nativeAHFailure(check,expected,nil,value) end
    return value
end
function app.nativeAHKeySnapshot(k)
    if type(k)~="table" then return diagnosticValue(k) end
    return {itemID=diagnosticValue(rawget(k,"itemID")),itemLevel=diagnosticValue(rawget(k,"itemLevel")),
        itemSuffix=diagnosticValue(rawget(k,"itemSuffix")),battlePetSpeciesID=diagnosticValue(rawget(k,"battlePetSpeciesID"))}
end
local function readKey(k)
    local failure=app.nativeAHFailure
    if type(k)~="table" then return nil,failure("ItemKey","table",k) end
    local id,level,suffix,pet=rawget(k,"itemID"),rawget(k,"itemLevel"),rawget(k,"itemSuffix"),rawget(k,"battlePetSpeciesID")
    if not whole(id,1) then return nil,failure("ItemKey.itemID","positive integer",id) end
    if not whole(level,0) then return nil,failure("ItemKey.itemLevel","nonnegative integer",level) end
    if type(suffix)~="number" or math.abs(suffix)>MAX_EXACT_INTEGER or suffix~=math.floor(suffix) then
        return nil,failure("ItemKey.itemSuffix","signed integer",suffix)
    end
    if not whole(pet,0) then return nil,failure("ItemKey.battlePetSpeciesID","nonnegative integer",pet) end
    return id,level,suffix,pet
end
local function keyText(id,level,suffix,pet)
    return ("%.0f/%.0f/%.0f/%.0f"):format(id,level+0,suffix+0,pet+0)
end
local function itemKey(k)
    local id,level,suffix,pet=readKey(k)
    if id then return keyText(id,level,suffix,pet) end
end
function app.nativeAHValidateKey(k,requested)
    local id,level,suffix,pet=readKey(k)
    if not id then return nil,level end
    if id~=requested then return nil,app.nativeAHFailure("ItemKey.itemID",requested,id) end
    return keyText(id,level,suffix,pet)
end
local function argumentKey(owner)
    return {itemID=owner.itemID,itemLevel=owner.itemLevel,itemSuffix=owner.itemSuffix,battlePetSpeciesID=owner.battlePetSpeciesID}
end

local function plainTable(value)
    return type(value)=="table" and getmetatable(value)==nil
end
local function safeNumber(value)
    return type(value)=="number" and value>=0 and value<math.huge
end
local function validOwnerAmount(quantity,owned,containsOwner)
    return whole(owned,0) and owned<=quantity and (owned>0)==containsOwner
end
local function validSellerCount(quantity,sellers)
    return whole(sellers,0) and sellers<=quantity
end
local function validStoredRows(report)
    local rows,count,quantity=report.sample,report.count,report.quantity
    if not plainTable(rows) or not whole(count,1) or count>ACTIVE_MAX or not whole(quantity,1) then return false,"row_header" end
    for index in next,rows do
        if not whole(index,1) or index>count then return false,"row_index" end
    end
    local ids,total={},0
    for index=1,count do
        local row=rawget(rows,index)
        if not plainTable(row) then return false,"missing_row" end
        local id,amount,price=row.id,row.quantity,row.price
        if not whole(id,1) or ids[id] or not whole(amount,1) or amount>quantity-total or not whole(price,1)
            or type(row.containsOwner)~="boolean" or type(row.containsAccount)~="boolean"
            or not validOwnerAmount(amount,row.ownerQuantity,row.containsOwner)
            or not validSellerCount(amount,row.sellerCount) then return false,"row_fields" end
        ids[id]=true
        total=total+amount
    end
    if total~=quantity then return false,"quantity_total" end
    return true
end
local function validSend(last,sent,ended,signalAt)
    local started,events=last.started,last.events
    if not plainTable(sent) or sent.code~="sent" or sent.signal~="SendSearchQuery" or sent.observation~="matched"
        or sent.returnedIdentity~=nil or not safeNumber(sent.at)
        or not whole(sent.sequence,2) or not whole(ended.sequence,sent.sequence+1)
        or not plainTable(started) or started.code~="quiet" or started.sequence~=1
        or started.identity~=sent.identity or not safeNumber(started.at) or started.at>sent.at
        or not plainTable(events) or not whole(last.omitted,0) then return false,"send_evidence" end
    local count=#events
    if count<1 or count>16 or (last.omitted>0 and count~=16)
        or last.omitted~=ended.sequence-count-1 then return false,"ring_size" end
    for index in next,events do
        if not whole(index,1) or index>count then return false,"ring_index" end
    end
    local previousAt,keySeen=started.at,false
    for index=1,count do
        local row=rawget(events,index)
        local sequence=last.omitted+index
        if not plainTable(row) or row.sequence~=sequence or type(row.code)~="string"
            or not safeNumber(row.at) or row.at<previousAt or row.at>ended.at then return false,"event_sequence" end
        if row.signal=="AUCTION_HOUSE_NEW_RESULTS_RECEIVED" then
            if keySeen or row.code~="event" or row.identity~=sent.identity or sequence<=sent.sequence
                or row.at>signalAt then return false,"key_event" end
            keySeen=true
        end
        if sequence==1 and (row.code~=started.code or row.at~=started.at or row.identity~=started.identity) then
            return false,"quiet_event"
        end
        if sequence==sent.sequence then
            if row.code~=sent.code or row.signal~=sent.signal or row.at~=sent.at or row.identity~=sent.identity
                or row.observedIdentity~=sent.observedIdentity or row.observation~=sent.observation
                or row.returnedIdentity~=nil then return false,"send_event" end
        elseif row.code=="sent" or (sequence<sent.sequence and row.at>sent.at)
            or (sequence>sent.sequence and row.at<sent.at) then return false,"send_order" end
        previousAt=row.at
    end
    -- The ring drops a prefix. A missing key after the send needs room in that prefix.
    return keySeen or last.omitted>sent.sequence or last.reportCommit==nil
end

local function validCommitProof(proof,last,report,ended)
    local version=report.commitProofVersion
    if proof==nil then return version==nil end
    -- Alpha.15 had a proof without a separate version marker. Older reports had neither.
    if (version~=nil and version~=1) or not plainTable(proof)
        or not whole(proof.generation,1) or proof.generation>UPDATE_LIMIT or proof.generation~=last.cacheUpdates
        or proof.attemptID~=last.attemptID or proof.itemID~=last.itemID or proof.requestKey~=last.requestKey
        or not safeNumber(proof.pairAt) or not safeNumber(proof.at) or not safeNumber(proof.stabilityUntil)
        or proof.stabilityUntil~=proof.pairAt+STABILITY_LIMIT or proof.at>=proof.stabilityUntil
        or proof.pairAt<report.signalAt or proof.at<proof.pairAt+FIRST_WAIT
        or proof.at<report.detailAt+UPDATE_QUIET or proof.at>ended.at then return false,"commit_proof" end
    local updates=last.compatibleUpdates
    if not plainTable(updates) then return false,"update_table" end
    for index in next,updates do
        if not whole(index,1) or index>proof.generation then return false,"update_index" end
    end
    local previousAt=report.sentAt
    for index=1,proof.generation do
        local update=rawget(updates,index)
        if not plainTable(update) or update.generation~=index or not safeNumber(update.at)
            or update.at<previousAt or update.at>report.detailAt
            or (index==1 and update.at>proof.pairAt)
            or (update.signal~="COMMODITY_SEARCH_RESULTS_UPDATED" and update.signal~="COMMODITY_SEARCH_RESULTS_ADDED") then
            return false,"update_event"
        end
        previousAt=update.at
    end
    return previousAt==report.detailAt
end

function app.nativeAHValidateActiveReport(start,last,report,requestID)
    if not plainTable(start) or not plainTable(last) or not plainTable(report) then return false,"report_shape" end
    local ended,sent=last.ended,last.sent
    local requested=app.nativeAHValidateKey(start.itemKey,requestID)
    local id=start.attemptID
    if type(id)~="string" or id=="" or last.attemptID~=id or report.attemptID~=id then return false,"attempt_id" end
    if start.phase~="finished" or start.outcome~="done" or start.sent~=true then return false,"start_state" end
    if not plainTable(ended) or ended.code~="done" or not safeNumber(ended.at) then return false,"terminal" end
    if not safeNumber(report.signalAt) then return false,"signal_clock" end
    local sentOK,sendReason=validSend(last,sent,ended,report.signalAt)
    if not sentOK then return false,sendReason or "key_missing" end
    if start.clock~=nil and (not safeNumber(start.clock) or start.clock>last.started.at) then return false,"start_clock" end
    if sent.at>ended.at or report.sentAt~=sent.at then return false,"send_clock" end
    if sent.at>report.signalAt or report.signalAt>ended.at then return false,"signal_order" end
    if not safeNumber(report.detailAt) or sent.at>report.detailAt or report.detailAt>ended.at then return false,"detail_order" end
    local committed,proofReason=validCommitProof(last.reportCommit,last,report,ended)
    if not committed then return false,proofReason or "commit_detail" end
    if not safeNumber(start.endedAt) or last.at~=start.endedAt then return false,"terminal_wall" end
    if not safeNumber(start.at) or not safeNumber(report.requestedAt) or start.at>report.requestedAt then return false,"request_wall" end
    if not safeNumber(report.observedAt) or report.requestedAt>report.observedAt or report.at~=report.observedAt then return false,"observed_wall" end
    if not safeNumber(report.readEndedAt) or report.observedAt>report.readEndedAt then return false,"read_wall" end
    if not safeNumber(report.publishedAt) then return false,"publication_wall" end
    if report.readEndedAt>report.publishedAt then return false,"published_before_read" end
    if report.publishedAt>last.at then return false,"ended_before_publication" end
    if not (requested~=nil and start.requestedItemID==requestID and start.keyText==requested
        and sent.identity==requested and sent.observedIdentity==requested and last.requestKey==requested
        and report.requestKey==requested and last.itemID==requestID and report.itemID==requestID) then return false,"identity" end
    if not (last.active==true and report.active==true and report.kind=="commodity" and report.clientFull==true
        and report.diagnosticOnly==true and report.attribution=="unverified" and report.freshness=="unverified") then return false,"scope" end
    return validStoredRows(report)
end
-- Build 71139: shared by registration and dispatch. The active experiment
-- permits only the explicitly classified signals. No native handler is replaced.
local eventPolicy={
    AUCTION_HOUSE_CLOSED="interrupt", AUCTION_HOUSE_SHOW="interrupt", PLAYER_REGEN_DISABLED="interrupt",
    AUCTION_HOUSE_DISABLED="interrupt", AUCTION_HOUSE_SHOW_ERROR="interrupt", AUCTION_HOUSE_BROWSE_FAILURE="interrupt",
    AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED="interrupt", AUCTION_HOUSE_SCRIPT_DEPRECATED="interrupt",

    AUCTION_HOUSE_THROTTLED_SYSTEM_READY="ready",
    AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED="transport", AUCTION_HOUSE_THROTTLED_MESSAGE_SENT="transport",
    AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED="transport",
    AUCTION_HOUSE_NEW_RESULTS_RECEIVED="key",
    COMMODITY_SEARCH_RESULTS_UPDATED="commodity", COMMODITY_SEARCH_RESULTS_ADDED="commodity",
    COMMODITY_SEARCH_RESULTS_RECEIVED="unkeyed", ITEM_KEY_ITEM_INFO_RECEIVED="metadata",

    AUCTION_HOUSE_BROWSE_RESULTS_UPDATED="browse", AUCTION_HOUSE_BROWSE_RESULTS_ADDED="browse",
    ITEM_SEARCH_RESULTS_UPDATED="item", ITEM_SEARCH_RESULTS_ADDED="item",
    BIDS_UPDATED="foreignResult", BID_ADDED="foreignResult", OWNED_AUCTIONS_UPDATED="foreignResult",
    OWNED_AUCTION_BIDDER_INFO_RECEIVED="foreignResult", REPLICATE_ITEM_LIST_UPDATE="foreignResult",
    EXTRA_BROWSE_INFO_RECEIVED="foreignResult", AUCTION_HOUSE_FAVORITES_UPDATED="foreignResult",

    AUCTION_HOUSE_NEW_BID_RECEIVED="foreign", AUCTION_CANCELED="foreign", AUCTION_HOUSE_AUCTION_CREATED="foreign",
    AUCTION_HOUSE_AUCTIONS_EXPIRED="foreign", AUCTION_HOUSE_ITEM_DELIVERY_DELAY_UPDATE="foreign",
    AUCTION_HOUSE_POST_ERROR="foreign", AUCTION_HOUSE_POST_WARNING="foreign",
    AUCTION_HOUSE_PURCHASE_COMPLETED="foreign", AUCTION_HOUSE_SHOW_COMMODITY_WON_NOTIFICATION="foreign",
    AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION="foreign", AUCTION_HOUSE_SHOW_NOTIFICATION="foreign",
    AUCTION_MULTISELL_FAILURE="foreign", AUCTION_MULTISELL_START="foreign", AUCTION_MULTISELL_UPDATE="foreign",
    COMMODITY_PRICE_UNAVAILABLE="foreign", COMMODITY_PRICE_UPDATED="foreign",
    COMMODITY_PURCHASE_FAILED="foreign", COMMODITY_PURCHASE_SUCCEEDED="foreign", COMMODITY_PURCHASED="foreign",
    ITEM_PURCHASED="foreign",

    TOKEN_AUCTION_SOLD="foreign", TOKEN_BUY_CONFIRM_REQUIRED="foreign", TOKEN_BUY_RESULT="foreign",
    TOKEN_MARKET_PRICE_UPDATED="foreign", TOKEN_SELL_CONFIRM_REQUIRED="foreign", TOKEN_SELL_CONFIRMED="foreign",
    TOKEN_SELL_RESULT="foreign", TOKEN_STATUS_CHANGED="foreign",
    ADDON_LOADED="context"
}
app.nativeAHEventPolicy=eventPolicy

-- The AH exposes shared result caches, not responses identified by request.
-- An explicit active start may send one request. Neither mode publishes market prices.
function app.newNativeAHProbe(env,expectedItemID)
    local authorizedItemID=expectedItemID or EXPERIMENT_ITEM_ID
    assert(whole(authorizedItemID,1),"invalid diagnostic itemID")
    local api=env.api
    local probe={state="idle",log={}}
    local run,alarm,step,stepToken,stabilityAlarm,finishing
    local activeAttempted=false
    local failure,read=app.nativeAHFailure,app.nativeAHRead
    local function clock(label,fn)
        local value,err=read(label,fn,"finite nonnegative time")
        if not err and (type(value)~="number" or not (value>=0 and value<math.huge)) then
            err=failure(label,"finite nonnegative time",value)
        end
        if err then return nil,err end
        return value
    end
    local function record(code,count,clientFull,signal,identity)
        run.sequence=run.sequence+1
        local entry={at=run.lastClock,sequence=run.sequence,code=code,count=count,clientFull=clientFull,
            signal=signal,identity=identity}
        if #probe.log==16 then
            table.remove(probe.log,1)
            run.omitted=run.omitted+1
        end
        probe.log[#probe.log+1]=entry
        return entry
    end
    local function identity(event,arg)
        local class=eventPolicy[event]
        if class=="key" or class=="item" or event=="SendSearchQuery" then return itemKey(arg) end
        if (class=="commodity" or class=="metadata") and whole(arg,1) then return arg end
    end
    local function cleanup(owner)
        local retiredStep,retiredAlarm,retiredStability=step,alarm,stabilityAlarm
        step,stepToken,alarm,stabilityAlarm=nil,nil,nil,nil
        local function cancel(timer,target)
            if not timer then return end
            local ok,err=pcall(function()timer:Cancel()end)
            if not ok then
                owner.cleanupErrors=owner.cleanupErrors or {}
                owner.cleanupErrors[#owner.cleanupErrors+1]=failure("C_Timer.Cancel","successful call",nil,err,target)
            end
        end
        cancel(retiredStep,"step")
        cancel(retiredAlarm,"deadline")
        cancel(retiredStability,"stability")
        local ok,result=pcall(env.listen,false)
        if not ok or (result~=nil and result~=true) then
            owner.cleanupErrors=owner.cleanupErrors or {}
            local actual,err
            if ok then actual=result else err=result end
            owner.cleanupErrors[#owner.cleanupErrors+1]=failure("listener cleanup","confirmed removal",actual,err)
        end
    end
    local function finish(reason,event,arg,problem,initializing)
        local owner=run
        if not owner then return end
        -- Revoke the run before any hook, clock, formatter or persistence operation.
        run=nil;finishing=true
        probe.state=reason
        local entries=probe.log
        cleanup(owner)
        local stamp,clockError=clock("GetTime",env.now)
        local wall,wallError=clock("time",env.wall)
        local terminal={code=reason,at=stamp or owner.lastClock,sequence=owner.sequence+1,signal=event,failure=problem,identity=arg}
        if owner.lastResult and owner.lastResult.pendingClock then
            owner.lastResult.at=terminal.at
            owner.lastResult.pendingClock=nil
        end
        local check=owner.startCheck
        if check then
            rawset(check,"phase","finished");rawset(check,"outcome",reason)
            rawset(check,"failure",problem);rawset(check,"endedAt",wall)
            rawset(check,"clockFailure",clockError or wallError)
            rawset(check,"cleanupErrors",owner.cleanupErrors)
        end
        local attempt={started=owner.started,sent=owner.sent,ended=terminal,readyCount=owner.readyCount,
            omitted=owner.omitted,events=entries,lastResult=owner.lastResult,at=wall,requestKey=owner.keyText,
            active=owner.active,signalCounts=owner.signalCounts,attemptID=owner.attemptID,itemID=owner.itemID,
            reportCommit=owner.reportCommit,
            cacheUpdates=owner.generation,localReads=owner.localReads,compatibleUpdates=owner.compatibleUpdates,
            coalescedUpdates=owner.compatibleUpdates and math.max(0,#owner.compatibleUpdates-1) or nil,
            clockFailure=clockError or wallError,cleanupErrors=owner.cleanupErrors}
        if not initializing then probe.lastAttempt=attempt end
        if not initializing and owner.active and env.saveAttempt then
            local ok,err=pcall(env.saveAttempt,attempt,owner.subject)
            if not ok then attempt.storageFailure=failure("SavedVariables.attempt","successful write",nil,err) end
        end
        finishing=false;if not initializing then pcall(env.notify,terminal) end
    end
    local function inTime()
        local owner=run
        if not owner then return false end
        local stamp,err=clock("GetTime",env.now)
        if run~=owner then return false end
        if err or stamp<owner.lastClock then
            finish("api_error",nil,nil,err or failure("GetTime",owner.lastClock,stamp));return false
        end
        owner.lastClock=stamp
        if stamp>=owner.deadline then finish("timeout");return false end
        if owner.stabilityUntil and stamp>=owner.stabilityUntil then finish("unstable");return false end
        return true
    end
    local function alive(event,arg)
        if not inTime() then return false end
        local owner=run
        local ok,why,problem=pcall(env.blocked,owner.active,owner.active and not owner.sentAt)
        if run~=owner then return false end
        if not ok then finish("api_error",event,arg,failure("AH.safetyGuards","successful call",nil,why));return false end
        if not why then
            local scope,err=read("AH.context",env.context,"same visit")
            if run~=owner then return false end
            if err then finish("api_error",event,arg,err);return false end
            if scope~=owner.context then why="interrupted";problem=failure("AH.context","same visit",scope) end
        end
        if not inTime() then return false end
        if why then finish(why,event,arg,problem);return false end
        return true
    end
    local function guarded(label,fn,...)
        local owner=run
        if not owner then return end
        local ok,err=pcall(fn,...)
        if not ok and run==owner then finish("api_error",nil,nil,failure(label,"successful call",nil,err)) end
    end
    local function notify(entry)
        local owner=run
        local ok,err=pcall(env.notify,entry)
        if not ok and run==owner and owner then
            finish("api_error",nil,nil,failure("diagnostic.notify","successful call",nil,err))
        end
        return ok
    end
    local cacheChecks={
        {"HasSearchResults",false,true},
        {"GetNumCommoditySearchResults",0},
        {"GetCommoditySearchResultsQuantity",0},
        {"HasFullCommoditySearchResults",false}
    }
    local function readyToSend()
        local ready,failed=read("C_AuctionHouse.IsThrottledMessageSystemReady",api.IsThrottledMessageSystemReady,true)
        if failed then return "api_error",failed end
        if ready~=true then return "not_ready",failure("C_AuctionHouse.IsThrottledMessageSystemReady",true,ready) end
    end
    local function prepareActive(owner)
        local commodity,problem=env.isCommodity(argumentKey(owner))
        if run~=owner then return end
        if problem then return "unavailable",problem end
        if commodity~=true then return "unavailable",failure("C_AuctionHouse.GetItemKeyInfo.isCommodity",true,commodity) end
        local why,failed=readyToSend()
        if why or run~=owner then return why,failed end
        for _,check in ipairs(cacheChecks) do
            local name,expected,arg=check[1],check[2],check[3] and argumentKey(owner) or owner.itemID
            local label="C_AuctionHouse."..name
            local value,err=read(label,api[name],expected,arg)
            if run~=owner then return end
            if err then return "api_error",err end
            if value~=expected then return "warm",failure(label,expected,value) end
        end
    end
    local function rejectSendIdentity(owner,observed)
        finish("identity_mismatch","SendSearchQuery",observed,
            failure("C_AuctionHouse.SendSearchQuery.ItemKey",owner.keyText,observed))
    end
    local function sendActive()
        local owner=run
        local why,problem=prepareActive(owner)
        if run~=owner then return end
        if why then finish(why,nil,nil,problem);return end
        local requestedAt,wallError=clock("time",env.wall)
        if run~=owner then return end
        if wallError then finish("api_error",nil,nil,wallError);return end
        if not alive() then return end
        why,problem=readyToSend()
        if run~=owner then return end
        if why then finish(why,nil,nil,problem);return end
        if not inTime() then return end
        -- The remaining production checks read plain tables and bind the actual callable.
        if env.preflight then
            why,problem=env.preflight(owner.subject)
            if run~=owner then return end
            if why then finish(why,nil,nil,problem);return end
        end
        local sendError,nativeSend,sortOrder
        if env.sendCheck then sendError,nativeSend,sortOrder=env.sendCheck() end
        if run~=owner then return end
        if sendError then finish("unavailable",nil,nil,sendError);return end
        -- An injected coordinator must finish its preflight before this child commits the send.
        if env.authorizeSend then
            local at
            why,problem,at=env.authorizeSend(owner.itemID,owner.keyText)
            if run~=owner then return end
            if why then finish(why,nil,nil,problem);return end
            if not safeNumber(at) or at<owner.lastClock or at>=owner.deadline then
                finish("api_error",nil,nil,failure("send authorization clock",owner.lastClock,at));return
            end
            owner.lastClock=at
        end
        -- The argument has no authority over the private identity. It exists only for this call and its post-hook.
        local outgoing=argumentKey(owner)
        activeAttempted=true
        owner.sendArgument=outgoing
        owner.sentAt=owner.lastClock;owner.requestedAt=requestedAt
        if owner.startCheck then rawset(owner.startCheck,"sent",true) end
        probe.state="observing";owner.sent=record("sent",nil,nil,"SendSearchQuery",owner.keyText)
        owner.sendObservation="unobserved"
        owner.sent.observation=owner.sendObservation
        local ok,err=pcall(env.send,outgoing,owner.itemID,nativeSend,sortOrder)
        if run~=owner then return end
        owner.sendArgument=nil
        if not ok then finish("api_error",nil,nil,failure("C_AuctionHouse.SendSearchQuery","successful call",nil,err));return end
        local returned=itemKey(outgoing)
        if returned~=owner.keyText then
            owner.sent.returnedIdentity=returned;owner.sent.observation="argument_changed"
            rejectSendIdentity(owner,returned);return
        end
        if owner.sendObservation~="matched" then rejectSendIdentity(owner,nil);return end
        notify(owner.sent)
    end
    local function startTimer(delay,fn)
        local timer,err=read("C_Timer.NewTimer",env.timer,"cancellable timer",delay,fn)
        if err then return nil,err end
        if (type(timer)~="table" and type(timer)~="userdata") or type(timer.Cancel)~="function" then
            return nil,failure("C_Timer.NewTimer","cancellable timer",timer)
        end
        return timer
    end
    function probe.running()
        return run~=nil or finishing==true
    end
    local function start(key,check)
        local active=key~=nil
        if active and activeAttempted then return false,"spent",failure("session.sent",false,true) end
        if not active then
            local why,problem=env.blocked(false,false)
            if why then return false,why,problem end
        end
        local stamp,clockError=clock("GetTime",env.now)
        if clockError then return false,"api_error",clockError end
        local wall,wallError=clock("time",env.wall)
        if wallError then return false,"api_error",wallError end
        local subject,subjectError
        if env.subject then subject,subjectError=read("CraftDeja.character",env.subject,"character") end
        if subjectError then return false,"api_error",subjectError end
        probe.log={};probe.lastAttempt=nil
        local owner={deadline=stamp+TIMEOUT,lastClock=stamp,active=active,sequence=0,omitted=0,
            readyCount=0,subject=subject,startCheck=check,attemptID=check and rawget(check,"attemptID"),
            signalCounts=active and {} or nil,
            kind=active and "detail" or nil,commodity=active and true or nil,generation=0,localReads=0,
            compatibleUpdates=active and {} or nil}
        run=owner
        probe.state="preparing"
        local listening,listenError=env.listen(true,active)
        if run~=owner then cleanup(owner);return true end
        local function refuse(code,problem)
            finish(code,nil,nil,problem,true)
            return false,code,problem
        end
        if not listening then return refuse("unavailable",listenError) end
        local scope,contextError=read("AH.context",env.context,"visit")
        if run~=owner then return true end
        if contextError then return refuse("api_error",contextError) end
        owner.context=scope
        if not inTime() then return true end
        local requestedKey
        if active then
            local why,problem=env.blocked(true,true)
            if run~=owner then return true end
            if why then return refuse(why,problem) end
            if env.preflight then
                why,problem=env.preflight(owner.subject)
                if run~=owner then return true end
                if why then return refuse(why,problem) end
            end
            if key==true then
                key,problem=env.makeKey(check)
                if run~=owner then return true end
                if problem then return refuse("unavailable",problem) end
            end
            local id,level,suffix,pet=readKey(key)
            if not id then return refuse("unavailable",level) end
            if id~=authorizedItemID then
                return refuse("unavailable",failure("ItemKey.itemID",authorizedItemID,id))
            end
            if type(env.send)~="function" then return refuse("unavailable",failure("C_AuctionHouse.SendSearchQuery","function",env.send)) end
            owner.itemID,owner.itemLevel,owner.itemSuffix,owner.battlePetSpeciesID=id,level,suffix,pet
            requestedKey=keyText(id,level,suffix,pet);owner.keyText=requestedKey
            local ok,reason,detail=pcall(prepareActive,owner)
            if run~=owner then return true end
            if not ok then return refuse("api_error",failure("probe.preflight","successful call",nil,reason)) end
            if reason then return refuse(reason,detail) end
        end
        if not alive() then return true end
        local remaining=owner.deadline-owner.lastClock
        local timer,timerError=startTimer(remaining,function() if run==owner and probe.state~="preparing" then finish("timeout") end end)
        if run~=owner then alarm=timer;cleanup(owner);return true end
        alarm=timer
        if alarm and active then
            timer,timerError=startTimer(QUIET,function()
                if run~=owner or probe.state~="quiet" then return end
                step=nil
                if alive() then guarded("pre-send",sendActive) end
            end)
            if run~=owner then step=timer;cleanup(owner);return true end
            step=timer
        end
        if timerError then finish("api_error",nil,nil,timerError,true);return false,"api_error",timerError end
        if check then rawset(check,"phase","armed") end
        probe.state=active and "quiet" or "armed"
        run.started=record(probe.state,nil,nil,nil,requestedKey)
        notify(run.started)
        return true
    end
    function probe.start(key,check)
        if probe.running() then return false,"busy",failure("probe.state","idle",probe.state) end
        local ok,started,reason,detail=pcall(start,key,check)
        if ok then return started,reason,detail end
        local err=failure("probe.initialization","successful call",nil,started)
        finish("api_error",nil,nil,err,true)
        return false,"api_error",err
    end
    local function outbound(name,arg)
        local owner=run
        if not owner then return end
        if name=="SendSearchQuery" and owner.sendArgument and rawequal(arg,owner.sendArgument) then
            owner.sendArgument=nil
            local observed=itemKey(arg)
            owner.sent.observedIdentity=observed
            if observed~=owner.keyText then
                owner.sent.observation="mismatch"
                rejectSendIdentity(owner,observed)
            else
                owner.sendObservation="matched"
                owner.sent.observation=owner.sendObservation
            end
            return
        end
        if owner.active then
            owner.signalCounts.outbound=1
            finish("foreign",name,identity(name,arg));return
        end
        local id,level,suffix,pet,filters
        if probe.state=="armed" and name=="SendSearchQuery" then id,level,suffix,pet=readKey(arg)
        elseif probe.state=="armed" and name=="SendBrowseQuery" and type(arg)=="table" then
            filters={}
            local requested=rawget(arg,"itemClassFilters")
            if type(requested)=="table" then
                if #requested>64 then finish("invalid");return end
                for index=1,#requested do
                    local f=rawget(requested,index)
                    if type(f)~="table" then finish("invalid");return end
                    local class,sub,inventory=rawget(f,"classID"),rawget(f,"subClassID"),rawget(f,"inventoryType")
                    if not whole(class,0) or (sub~=nil and not whole(sub,0))
                        or (inventory~=nil and not whole(inventory,0)) then finish("invalid");return end
                    filters[#filters+1]={classID=class,subClassID=sub,inventoryType=inventory}
                end
            end
        end
        if not alive() or run~=owner then return end
        if probe.state~="armed" then finish("foreign",name,identity(name,arg));return end
        if filters then
            owner.kind="browse";owner.filters=filters
        elseif id then
            owner.kind="detail"
            owner.itemID,owner.itemLevel,owner.itemSuffix,owner.battlePetSpeciesID=id,level,suffix,pet
            owner.keyText=keyText(id,level,suffix,pet)
            local ok,commodity=pcall(env.isCommodity,argumentKey(owner))
            if run~=owner then return end
            if not ok or type(commodity)~="boolean" then finish("unavailable");return end
            owner.commodity=commodity
        else
            finish("foreign");return
        end
        probe.state="observing";notify(record("observing"))
    end
    function probe.outbound(name,arg)
        guarded("AH.outbound",outbound,name,arg)
    end

    local function bindingsCurrent(bindings)
        if bindings==nil then return true end
        if not plainTable(bindings) then return false end
        for index=1,#bindings do
            local binding=rawget(bindings,index)
            if not plainTable(binding) then return false end
            local target,key=rawget(binding,1),rawget(binding,2)
            if type(target)~="table" or type(key)~="string"
                or not rawequal(rawget(target,key),rawget(binding,3)) then return false end
        end
        return true
    end

    local function publish(report,generation)
        local owner=run
        local function current()
            return run==owner and (not owner.active or owner.generation==generation)
        end
        if not alive() or not current() then return end
        if env.reportContext then
            local context=read("diagnostic.context",env.reportContext,"text")
            if not current() then return end
            if type(context)=="string" then report.context=context end
        else
            report.context=owner.context
        end
        report.attemptID=owner.attemptID
        report.observedAt=run.observedAt
        if report.readEndedAt==nil then
            local stamp,err=clock("time",env.wall)
            if not current() then return end
            if err then finish("api_error",nil,nil,err);return end
            report.readEndedAt=stamp
        end
        report.at=report.observedAt
        report.active=run.active
        report.requestedAt=run.requestedAt
        report.sentAt=run.sentAt
        report.signalAt=run.signalAt
        report.detailAt=run.detailAt
        report.diagnosticOnly=true
        report.attribution="unverified"
        report.freshness="unverified"
        local ready=api.IsThrottledMessageSystemReady()
        if not current() or not alive() or not current() then return end
        if ready~=true then
            if not owner.active then run.report=report end
            if probe.state~="settling" then probe.state="settling";notify(record("settling")) end
            return
        end
        local stamp,err=clock("time",env.wall)
        if not current() or not inTime() or not current() then return end
        if err then finish("api_error",nil,nil,err);return end
        if owner.active then
            local id=owner.itemID
            if report.itemID~=id or report.requestKey~=owner.keyText or owner.sendObservation~="matched" then
                finish("identity_mismatch");return
            end
            local count,full,quantity=api.GetNumCommoditySearchResults(id),
                api.HasFullCommoditySearchResults(id),api.GetCommoditySearchResultsQuantity(id)
            if not current() or not alive() or not current() then return end
            if count~=report.count or full~=true or quantity~=report.quantity then finish("changed");return end
            local stillReady=api.IsThrottledMessageSystemReady()
            if not current() or not inTime() or not current() then return end
            if stillReady~=true then
                probe.state="settling";notify(record("settling"));return
            end
        end
        report.publishedAt=stamp
        if owner.active then
            local ok,store,field,newCache,bindings=pcall(env.stageActiveReport,owner.subject)
            if not current() then return end
            if not ok then
                finish("api_error",nil,nil,failure("SavedVariables.report","successful staging",nil,store));return
            end
            if not plainTable(store) or type(field)~="string" or field=="" then
                finish("api_error",nil,nil,failure("SavedVariables.report","plain destination and field",nil));return
            end
            local previous=rawget(store,field)
            -- The final clock read may itself reenter. Check the owner/generation again after it
            -- and read destination bindings without calling the adapter.
            if not inTime() or not current() then return end
            if not plainTable(store) or not rawequal(rawget(store,field),previous)
                or (newCache~=nil and (not plainTable(newCache) or rawget(newCache,"schema")~=1
                    or rawget(newCache,"report")~=nil or rawequal(newCache,store)))
                or not bindingsCurrent(bindings) then
                finish("api_error",nil,nil,failure("SavedVariables.report","unchanged prepared destination",nil));return
            end
            if not owner.stabilityUntil or not owner.pairAt or report.attemptID~=owner.attemptID
                or report.itemID~=owner.itemID or report.requestKey~=owner.keyText or owner.sendObservation~="matched" then
                finish("identity_mismatch");return
            end
            report.commitProofVersion=1
            owner.reportCommit={at=owner.lastClock,pairAt=owner.pairAt,stabilityUntil=owner.stabilityUntil,
                generation=generation,attemptID=owner.attemptID,itemID=owner.itemID,requestKey=owner.keyText}
            -- Local writes only until finish revokes the probe. For the offline adapter this is a private draft.
            if newCache then rawset(newCache,"report",report) end
            rawset(store,field,newCache or report)
            finish("done")
            return
        end
        local ok,problem=pcall(env.commit,report,owner.subject)
        if not current() then return end
        if not ok then finish("api_error",nil,nil,failure("SavedVariables.report","successful write",nil,problem))
        else finish("done") end
    end
    local function schedule(fn,delay)
        local owner=run
        local token={}
        stepToken=token
        local creating=true
        local timer,err=startTimer(delay or 0,function()
            if owner~=run or stepToken~=token then return end
            if creating then
                finish("api_error",nil,nil,failure("C_Timer.NewTimer","asynchronous callback",nil));return
            end
            step,stepToken=nil,nil
            if alive() then guarded("read chunk",fn) end
        end)
        creating=false
        if run~=owner or stepToken~=token then
            if timer then pcall(function()timer:Cancel()end) end
        elseif err then finish("api_error",nil,nil,err)
        else step=timer end
    end
    local function browse()
        local owner=run
        local rows,flag=api.GetBrowseResults(),api.HasFullBrowseResults()
        if run~=owner then return end
        if type(rows)~="table" or type(flag)~="boolean" then finish("invalid");return end
        local count=#rows
        if count>MAX_ROWS then finish("limit");return end
        local stamp,err=clock("time",env.wall)
        if run~=owner then return end
        if err then finish("api_error",nil,nil,err);return end
        run.observedAt=stamp
        probe.state="reading";if not notify(record("reading",count,flag)) or run~=owner then return end
        local i,seen=1,{}
        local function chunk()
            for index=i,math.min(i+CHUNK-1,count) do
                local row=rawget(rows,index)
                local key=type(row)=="table" and itemKey(rawget(row,"itemKey"))
                if not key or seen[key] or not whole(rawget(row,"totalQuantity"),1) or not whole(rawget(row,"minPrice"),0) then
                    finish("invalid");return
                end
                seen[key]=true
            end
            i=i+CHUNK
            if i<=count then schedule(chunk)
            else
                -- Request filters describe the outgoing UI call only. Drop all browse rows
                -- and never assign the client completion flag to those filters.
                publish({kind="browse",requestFilters=run.filters,count=count,clientFull=flag})
            end
        end
        schedule(chunk)
    end
    local kick
    local function detail(commodity)
        local owner=run
        local id=owner.itemID
        local function apiArgument()
            if commodity then return id end
            return argumentKey(owner)
        end
        local countOf=commodity and api.GetNumCommoditySearchResults or api.GetNumItemSearchResults
        local fullOf=commodity and api.HasFullCommoditySearchResults or api.HasFullItemSearchResults
        local quantityOf=commodity and api.GetCommoditySearchResultsQuantity or api.GetItemSearchResultsQuantity
        local get=commodity and api.GetCommoditySearchResultInfo or api.GetItemSearchResultInfo
        local generation=owner.generation
        local function current()
            return run==owner and owner.generation==generation
        end
        local count,full=countOf(apiArgument()),fullOf(apiArgument())
        if not current() then return end
        if not whole(count,0) or type(full)~="boolean" then finish("invalid");return end
        if count>(run.active and ACTIVE_MAX or MAX_ROWS) then finish("limit");return end
        if not full then
            if owner.active then owner.partialGeneration=generation end
            if run.intermediate~=count then run.intermediate=count;notify(record("intermediate",count,false)) end
            return
        end
        if owner.active and count==0 then finish("invalid");return end
        if owner.active then
            if owner.localReads>=READ_LIMIT then finish("unstable");return end
            owner.localReads=owner.localReads+1
        end
        local quantity=quantityOf(apiArgument())
        if not current() then return end
        if not whole(quantity,0) then finish("invalid");return end
        local stamp,err=clock("time",env.wall)
        if not current() then return end
        if err then finish("api_error",nil,nil,err);return end
        run.observedAt=stamp
        probe.state="reading";if not notify(record("reading",count,true)) or not current() then return end
        local i,pass,sum=1,1,0
        local seen,verified={},{}
        local ownerLists=owner.active and {} or nil
        local function chunk()
            if not current() then if run==owner then kick() end;return end
            local currentCount,currentFull,currentQuantity=countOf(apiArgument()),fullOf(apiArgument()),quantityOf(apiArgument())
            if not current() then return end
            if currentCount~=count or currentFull~=true or currentQuantity~=quantity then finish("changed");return end
            for index=i,math.min(i+CHUNK-1,count) do
                local r=get(apiArgument(),index)
                if not current() then return end
                if type(r)~="table" then finish("invalid");return end
                local auctionID,amount=rawget(r,"auctionID"),rawget(r,"quantity")
                local isOwner,isAccount=rawget(r,"containsOwnerItem"),rawget(r,"containsAccountItem")
                if not whole(auctionID,1) or not whole(amount,1)
                    or type(isOwner)~="boolean" or type(isAccount)~="boolean" then finish("invalid");return end
                local price,owned,sellers,owners,names
                if commodity then
                    price,owned=rawget(r,"unitPrice"),rawget(r,"numOwnerItems")
                    if rawget(r,"itemID")~=id or not whole(price,1) or not validOwnerAmount(amount,owned,isOwner) then finish("invalid");return end
                    if owner.active then
                        sellers,owners=rawget(r,"totalNumberOfOwners"),rawget(r,"owners")
                        if not validSellerCount(amount,sellers) then finish("invalid");return end
                        names=ownerListSize(owners,sellers)
                        if not names then finish("invalid");return end
                    end
                else
                    price=rawget(r,"buyoutAmount")
                    if itemKey(rawget(r,"itemKey"))~=owner.keyText or (price~=nil and not whole(price,0)) then
                        finish("invalid");return
                    end
                end
                if pass==1 then
                    if seen[auctionID] or amount>quantity-sum then finish("invalid");return end
                    seen[auctionID]=true;sum=sum+amount
                    verified[index]={id=auctionID,quantity=amount,price=price,ownerQuantity=owned,
                        containsOwner=isOwner,containsAccount=isAccount,sellerCount=sellers}
                    if names and names>0 then
                        local copy={}
                        for j=1,names do copy[j]=rawget(owners,j) end
                        ownerLists[index]=copy
                    end
                else
                    local first=verified[index]
                    -- Per-index ID equality also proves pass 2 has the same unique IDs.
                    if first.id~=auctionID or first.quantity~=amount or first.price~=price
                        or first.ownerQuantity~=owned or first.containsOwner~=isOwner
                        or first.containsAccount~=isAccount or first.sellerCount~=sellers then finish("changed");return end
                    if names then
                        local firstOwners=ownerLists[index]
                        if (firstOwners and #firstOwners or 0)~=names then finish("changed");return end
                        for j=1,names do
                            if firstOwners[j]~=rawget(owners,j) then finish("changed");return end
                        end
                    end
                end
            end
            i=i+CHUNK
            if i<=count then schedule(chunk)
            elseif pass==1 then
                if sum~=quantity then finish("invalid");return end
                pass=2;i=1;schedule(chunk)
            else
                if not owner.active then
                    for index=count,SAMPLE+1,-1 do verified[index]=nil end
                end
                publish({kind=commodity and "commodity" or "item",requestKey=owner.keyText,
                    itemID=commodity and id or nil,observedKey=not commodity and owner.keyText or nil,count=count,clientFull=true,
                    quantity=quantity,sample=verified},generation)
            end
        end
        schedule(chunk)
    end
    kick=function()
        local owner=run
        if not owner or not owner.pairAt or stepToken or probe.state=="reading" then return end
        if not inTime() or stepToken or owner.partialGeneration==owner.generation then return end
        local due=math.max(owner.pairAt+FIRST_WAIT,owner.detailAt+UPDATE_QUIET)
        if due>=math.min(owner.deadline,owner.stabilityUntil) then return end
        if owner.lastClock<due then
            schedule(kick,due-owner.lastClock)
            return
        end
        local generation=owner.generation
        local ready=api.IsThrottledMessageSystemReady()
        if run~=owner or owner.generation~=generation or not inTime() then return end
        if ready~=true then return end
        detail(true)
    end
    local function pair(owner)
        if not (owner.signalAt and owner.detailAt) then return end
        if not owner.pairAt then
            owner.pairAt=owner.lastClock
            owner.stabilityUntil=owner.pairAt+STABILITY_LIMIT
            if owner.stabilityUntil<owner.deadline then
                local timer,err=startTimer(STABILITY_LIMIT,function()
                    if run==owner then
                        if inTime() then finish("unstable") end
                    end
                end)
                if run~=owner then
                    if timer then pcall(function()timer:Cancel()end) end
                    return
                end
                if err then finish("api_error",nil,nil,err);return end
                stabilityAlarm=timer
            end
        end
        probe.state="stabilizing"
        kick()
    end
    local function eventReceived(event,arg,auctionID)
        if not run then return end
        if event=="UNIT_SPELLCAST_START" or event=="UNIT_SPELLCAST_CHANNEL_START" then
            if arg=="player" and inTime() then finish("busy",event) end
            return
        end
        local owner=run
        local class=eventPolicy[event]
        -- Read the payload before guards or clocks can reenter addon code.
        local observedIdentity=identity(event,arg)
        -- An observed foreign action closes the gate even with an unavailable clock.
        local foreign=run.active and (not class or class=="foreign" or class=="foreignResult"
            or ((probe.state=="quiet" or probe.state=="preparing") and class~="context" and class~="ready" and class~="interrupt")
            or (class=="browse" or class=="item" or (class=="commodity" and (not owner.itemID or observedIdentity~=owner.itemID))))
        if not foreign and not (run.active and class=="interrupt") and not inTime() then return end
        if run.signalCounts and class and class~="context" and class~="ready" then
            run.signalCounts[event]=math.min((run.signalCounts[event] or 0)+1,65535)
        end
        if class=="interrupt" then finish("interrupted",event,observedIdentity);return end
        local isBrowse=class=="browse"
        local isCommodity=class=="commodity"
        local isItem=class=="item"
        if isItem and auctionID~=nil and not run.active then return end
        local observed=isBrowse or isCommodity or isItem or class=="key" or class=="unkeyed" or class=="foreignResult"

        if observed then
            run.lastResult={signal=event,identity=observedIdentity,at=run.lastClock,pendingClock=foreign or nil}
        end
        if foreign then
            finish("foreign",event,observedIdentity);return
        end
        if not alive(event,observedIdentity) or run~=owner then return end
        if class=="ready" then
            run.readyCount=math.min(run.readyCount+1,65535)
            if run.active and (probe.state=="stabilizing" or probe.state=="settling") then kick()
            elseif run.report then publish(run.report) end
            return
        end
        if class=="context" then return end
        if run.active then
            if class=="metadata" or class=="unkeyed" or class=="transport" then
                if (class=="metadata" and observedIdentity~=owner.itemID)
                    or (class=="unkeyed" and probe.state~="observing") then finish("foreign",event,observedIdentity);return end
                notify(record("event",nil,nil,event,observedIdentity))
                return
            end
        elseif class=="transport" then
            notify(record("event",nil,nil,event,observedIdentity));return
        elseif probe.state=="armed" then return end
        if class=="key" then
            if not notify(record("event",nil,nil,event,observedIdentity)) or run~=owner then return end
            if not owner.active then return end
            if observedIdentity~=run.keyText or probe.state~="observing" or run.signalAt then
                finish("changed",event,observedIdentity);return
            end
            run.signalAt=run.lastClock
            pair(run)
            return
        end
        if run.active and isCommodity then
            local owner=run
            owner.generation=owner.generation+1
            if owner.generation>UPDATE_LIMIT then finish("unstable",event,observedIdentity);return end
            owner.detailAt=owner.lastClock
            owner.compatibleUpdates[owner.generation]={signal=event,at=owner.detailAt,generation=owner.generation}
            owner.report=nil
            if owner.generation==1 then
                if not notify(record("event",nil,nil,event,observedIdentity)) or run~=owner then return end
            end
            pair(owner)
            return
        end
        if isBrowse or isCommodity or isItem then
            if not notify(record("event",nil,nil,event,observedIdentity)) or run~=owner then return end
        end
        local matches=(run.kind=="browse" and isBrowse)
            or (run.kind=="detail" and ((owner.commodity and isCommodity and observedIdentity==owner.itemID)
                or (not owner.commodity and isItem and observedIdentity==owner.keyText)))
        if not matches then
            -- Blizzard's listener can already have asked for another browse page.
            if run.active and (isBrowse or isCommodity or isItem) then finish("foreign",event,observedIdentity) end
            return
        end

        if run.kind=="browse" and event=="AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then finish("changed",event,observedIdentity);return end
        if probe.state~="observing" then finish("changed",event,observedIdentity);return end

        if isBrowse then browse() else detail(isCommodity) end
    end
    function probe.event(event,arg,auctionID)
        guarded("AH.event",eventReceived,event,arg,auctionID)
    end
    function probe.abort(problem)
        if run then finish("api_error",nil,nil,problem) end
    end
    function probe.stop() if inTime() then finish("stopped") end end
    function probe.yield(action)
        if run and run.active and inTime() then finish("foreign",action) end
    end
    return probe
end
