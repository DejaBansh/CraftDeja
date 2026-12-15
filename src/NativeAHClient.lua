-- SPDX-License-Identifier: MIT
local _,app=...
local probe,frame
local isolatedCommodity

-- The shared cache cannot distinguish a delayed experiment response. Keep
-- this one ID out of CraftDeja's automatic price listeners for this UI session.
function app.nativeAHExperimentalCommodity(id)
    return isolatedCommodity~=nil and id==isolatedCommodity
end
function app.nativeAHYield(action)
    if probe then probe.yield(action) end
end
local hooks={}
local messages={
    idle={"Messung bereit","Trace ready"},
    quiet={"Einzelabfrage vorbereitet. AH zwei Sekunden nicht bedienen.","One query armed. Leave the AH untouched for two seconds."},
    sent={"Einzelabfrage gesendet","Single search requested"},
    event={"AH-Ereignis","AH event"},
    last_result={"Letztes beobachtetes Ergebnis","Last observed result"},
    warm={"Kupferbarren bereits im AH-Cache. Versuch verworfen.","Copper Bar already in AH cache. Attempt declined."},
    not_ready={"AH-Kanal nicht bereit","AH channel not ready"},
    spent={"Eigene Einzelabfrage in dieser UI-Sitzung bereits versucht","One own request already attempted in this UI session"},
    armed={"Messung aktiv. Eine Suche im Blizzard-AH auslösen.","Trace armed. Run one search in the Blizzard AH."},
    observing={"Beobachte AH-Ereignisse","Observing AH events"},reading={"Prüfe Clientdaten","Checking client data"},
    settling={"Warte auf Serverfreigabe","Waiting for server readiness"},
    stabilizing={"Warte auf stabilen Commodity-Cache","Waiting for commodity cache stability"},
    unstable={"Commodity-Cache blieb unbestätigt","Commodity cache did not stabilize"},
    done={"Diagnose erfasst","Trace recorded"},stopped={"Messung abgebrochen","Trace stopped"},
    timeout={"Zeitlimit erreicht","Trace timed out"},foreign={"Andere AH-Aktion hat Vorrang","Yielded to other AH activity"},
    busy={"Einkauf, Beruf oder AH-Ansicht belegt","Shopping, profession or AH view busy"},
    unavailable={"Schnittstelle oder Daten fehlen","API or data unavailable"},
    interrupted={"AH-Wechsel, Kampf oder Serverfehler","AH visit changed, combat or server error"},
    addons={"Auctionator oder TSM aktiv","Auctionator or TSM active"},invalid={"Clientdaten ungültig","Invalid client data"},
    changed={"Ergebnisbestand hat sich geändert","Results changed"},limit={"Messgrenze erreicht","Trace limit reached"},
    identity_mismatch={"Sendeschlüssel nicht bestätigt","Outgoing ItemKey could not be confirmed"},
    damaged={"Diagnosebericht unvollständig oder widersprüchlich","Incomplete or inconsistent diagnostic report"},
    api_error={"Fehler beim Lesen der AH-API","Could not read the AH API"},
    usage={"Befehle","Commands"},empty={"Kein lesbarer Diagnosebericht","No readable trace"},
    intermediate={"Teilantwort","Intermediate response"},
    unverified={"Diagnose aus gemeinsamem Clientcache. Herkunft und Marktabdeckung unbestätigt.",
        "Shared client cache diagnostics. Request ownership and market coverage unverified."}
}
local function say(code,details)
    local pair=messages[code]
    local label=pair and pair[app.lang()=="de" and 1 or 2] or code
    print("CraftDeja AH · "..label..(details and " · "..details or ""))
end
local function display(e)
    local text=string.format("%.1f",e.at)
    if e.count~=nil then text=text.." · n="..e.count end
    if e.clientFull~=nil then text=text.." · clientFull="..tostring(e.clientFull) end
    if e.signal then text=text.." · "..e.signal end
    if e.identity~=nil then text=text.." · "..tostring(e.identity) end
    say(e.code,text)
end
local failure,read=app.nativeAHFailure,app.nativeAHRead
local function failedGuard(label,expected,actual,problem)
    return problem and "api_error" or "busy",problem or failure(label,expected,actual)
end
local competingAddons={"Auctionator","TradeSkillMaster"}
local function blocked(active,beforeSend)
    if type(app.character)~="table" then return "busy",failure("CraftDeja.character","initialized",app.character) end
    if not app.shopping.open then return "busy",failure("shopping.open",true,app.shopping.open) end
    local ah=AuctionHouseFrame
    if not ah then return "busy",failure("AuctionHouseFrame","visible frame",ah) end
    local shown,problem=read("AuctionHouseFrame.IsShown",ah.IsShown,true,ah)
    if problem or not shown then return failedGuard("AuctionHouseFrame.IsShown",true,shown,problem) end
    local isLoaded=C_AddOns and C_AddOns.IsAddOnLoaded
    if type(isLoaded)~="function" then return "unavailable",failure("C_AddOns.IsAddOnLoaded","function",isLoaded) end
    for _,name in ipairs(competingAddons) do
        local loaded,err=read("C_AddOns.IsAddOnLoaded",isLoaded,false,name)
        if err then err.target=name;return "api_error",err end
        if loaded then return "addons",failure("C_AddOns.IsAddOnLoaded",false,loaded,nil,name) end
    end
    local purchases=rawget(app.character,"ahPurchase")
    if purchases~=nil and type(purchases)~="table" then return "busy",failure("ahPurchase","table or absent",purchases) end
    local purchase=purchases and rawget(purchases,"transaction")
    if purchase~=nil and type(purchase)~="table" then return "busy",failure("ahPurchase.transaction","table or absent",purchase) end
    local combat,err=read("InCombatLockdown",InCombatLockdown,false)
    if err or combat then return failedGuard("InCombatLockdown",false,combat,err) end
    local crafting,craftError=read("craftRefreshBusy",app.craftRefreshBusy,false)
    if craftError or crafting then return failedGuard("craftRefreshBusy",false,crafting,craftError) end
    if app.nativeCraftHandoff then return "busy",failure("nativeCraftHandoff","falsy",app.nativeCraftHandoff) end
    if app.shopping.started then return "busy",failure("shopping.started","falsy",app.shopping.started) end
    if app.shopping.pendingScan then return "busy",failure("shopping.pendingScan","falsy",app.shopping.pendingScan) end
    local offers,offerError=read("hasRecipeAHOffers",app.hasRecipeAHOffers,false)
    if offerError or offers then return failedGuard("hasRecipeAHOffers",false,offers,offerError) end
    if purchase then
        local status=rawget(purchase,"status")
        if status=="quoted" or status=="pending" or status=="uncertain" then
            return "busy",failure("ahPurchase.transaction.status","no active purchase",status)
        end
        if status~="succeeded" and status~="failed" then
            return "busy",failure("ahPurchase.transaction.status","known purchase status",status)
        end
        local id,quantity,applied=rawget(purchase,"id"),rawget(purchase,"quantity"),rawget(purchase,"applied")
        if type(id)~="number" or not (id>0 and id<math.huge and id==math.floor(id)) then
            return "busy",failure("ahPurchase.transaction.id","positive integer",id)
        end
        if type(quantity)~="number" or not (quantity>0 and quantity<math.huge and quantity==math.floor(quantity)) then
            return "busy",failure("ahPurchase.transaction.quantity","positive integer",quantity)
        end
        if type(applied)~="number" or not (applied>=0 and applied<=quantity and applied==math.floor(applied))
            or (status=="succeeded" and applied~=quantity) then
            return "busy",failure("ahPurchase.transaction.applied",status=="succeeded" and quantity or "integer within quantity",applied)
        end
    end
    if not active then return end
    local buy=AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
    if buy==nil then return "unavailable",failure("AuctionHouseFrameDisplayMode.Buy","defined",buy) end
    local mode,modeError=read("AuctionHouseFrame.GetDisplayMode",ah.GetDisplayMode,"Buy",ah)
    if modeError or mode~=buy then
        local actual=mode
        for name,value in pairs(AuctionHouseFrameDisplayMode) do if value==mode then actual=name;break end end
        return failedGuard("AuctionHouseFrame.GetDisplayMode","Buy",actual,modeError)
    end
    local browse=ah.BrowseResultsFrame
    if not browse then return "busy",failure("BrowseResultsFrame","available frame",browse) end
    local count,countError=read("BrowseResultsFrame.GetNumBrowseResults",browse.GetNumBrowseResults,0,browse)
    if countError or count~=0 then return failedGuard("BrowseResultsFrame.GetNumBrowseResults",0,count,countError) end
    if beforeSend and browse.searchStarted~=false then return "busy",failure("BrowseResultsFrame.searchStarted",false,browse.searchStarted) end
    local fresh,freshError=read("shoppingFresh",app.shoppingFresh,false)
    if freshError or fresh then return failedGuard("shoppingFresh",false,fresh,freshError) end
    if app.mailOpen then return "busy",failure("mailOpen","falsy",app.mailOpen) end
    if app.vendorPurchase.pending then return "busy",failure("vendorPurchase.pending","falsy",app.vendorPurchase.pending) end
    if beforeSend then
        local bids,bidError=read("C_AuctionHouse.HasFullBidResults",C_AuctionHouse and C_AuctionHouse.HasFullBidResults,true)
        if bidError or bids~=true then return failedGuard("C_AuctionHouse.HasFullBidResults",true,bids,bidError) end
    end
end
local outbound={"SendBrowseQuery","SendSearchQuery","SendSellSearchQuery","SearchForItemKeys","SearchForFavorites",
    "ReplicateItems","RequestMoreBrowseResults","RequestMoreCommoditySearchResults","RequestMoreItemSearchResults",
    "RefreshItemSearchResults","RefreshCommoditySearchResults","QueryOwnedAuctions","QueryBids","PlaceBid",
    "StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase","PostItem","PostCommodity",
    "ConfirmPostItem","ConfirmPostCommodity","CancelAuction","RequestOwnedAuctionBidderInfo",
    "CancelSell","CloseAuctionHouse","SetFavoriteItem"}
local tokenOutbound={"BuyToken",
    "UpdateMarketPrice","UpdateTokenCount","UpdateListedAuctionableTokens"}
local events={"AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","PLAYER_REGEN_DISABLED","AUCTION_HOUSE_DISABLED",
    "AUCTION_HOUSE_SHOW_ERROR","AUCTION_HOUSE_BROWSE_FAILURE","AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
    "COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED","ITEM_SEARCH_RESULTS_UPDATED",
    "ITEM_SEARCH_RESULTS_ADDED","ADDON_LOADED","AUCTION_HOUSE_NEW_RESULTS_RECEIVED",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT","AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"}
local unitEvents={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_CHANNEL_START"}
local activeEvents={}
for event in pairs(app.nativeAHEventPolicy) do activeEvents[#activeEvents+1]=event end
table.sort(activeEvents)
local function register(method,event,unit)
    local registered,err
    if unit then registered,err=read(method,frame[method],true,frame,event,unit)
    else registered,err=read(method,frame[method],true,frame,event) end
    if registered==true then return true end
    err=err or failure(method,true,registered)
    err.target=event
    return false,err
end
local listenerToken
local function listen(enable,active)
    if not enable then
        listenerToken=nil
        if frame then
            local retired=frame
            local ok,err=pcall(retired.UnregisterAllEvents,retired)
            if not ok then
                -- Retire the callback first, even when both cleanup primitives fail.
                frame=nil
                pcall(retired.SetScript,retired,"OnEvent",nil)
                error(err,0)
            end
        end
        return true
    end
    if not frame then
        local new,err=read("CreateFrame",CreateFrame,"diagnostic frame","Frame")
        if err or not new then return false,err or failure("CreateFrame","diagnostic frame",new) end
        frame=new
    end
    local token={}
    listenerToken=token
    local _,scriptError=read("Frame.SetScript",frame.SetScript,"successful call",frame,"OnEvent",function(_,event,...)
        if listenerToken==token then probe.event(event,...) end
    end)
    if scriptError then return false,scriptError end
    if type(frame.UnregisterAllEvents)~="function" then return false,failure("Frame.UnregisterAllEvents","function",frame.UnregisterAllEvents) end
    for _,event in ipairs(active and activeEvents or events) do
        local ok,err=register("RegisterEvent",event)
        if not ok then return false,err end
    end
    for _,event in ipairs(unitEvents) do
        local ok,err=register("RegisterUnitEvent",event,"player")
        if not ok then return false,err end
    end
    local function watch(api,names,prefix)
        for _,name in ipairs(names) do
            local label=prefix..name
            if type(api[name])=="function" and not hooks[label] then
                local _,err=read("hooksecurefunc",hooksecurefunc,"successful call",api,name,function(arg) probe.outbound(label,arg) end)
                if err then err.target=label;return false,err end
                hooks[label]=true
            end
        end
        return true
    end
    local ok,err=watch(C_AuctionHouse,outbound,"")
    if not ok then return false,err end
    if active and C_WowTokenPublic then
        ok,err=watch(C_WowTokenPublic,tokenOutbound,"C_WowTokenPublic.")
        if not ok then return false,err end
    end
    if active and C_WowTokenUI then return watch(C_WowTokenUI,{"StartTokenSell"},"C_WowTokenUI.") end
    return true
end
local visitCharacter,visitEpoch,visit
local function context()
    local character,epoch=app.character,app.shopping.epoch
    if not visit or character~=visitCharacter or epoch~=visitEpoch then
        visitCharacter,visitEpoch,visit=character,epoch,{}
    end
    return visit
end
local function safeNumber(value)
    return type(value)=="number" and value>=0 and value<math.huge
end
local function displayAttempt(attempt)
    if type(attempt)~="table" or type(attempt.events)~="table" then return end
    local output,repeated={},{}
    local function add(e)
        if type(e)=="table" and safeNumber(e.at) and safeNumber(e.sequence) and type(e.code)=="string"
            and (e.signal==nil or type(e.signal)=="string") and (e.identity==nil or type(e.identity)=="string" or safeNumber(e.identity))
            and (e.count==nil or safeNumber(e.count)) and not repeated[e.sequence] then
            repeated[e.sequence]=true
            output[#output+1]=e
        end
    end
    add(attempt.started);add(attempt.sent);add(attempt.ended)
    for i=1,math.min(16,#attempt.events) do add(attempt.events[i]) end
    table.sort(output,function(a,b)return a.sequence<b.sequence end)
    for _,e in ipairs(output) do display(e) end
    local sent=attempt.sent
    if type(sent)=="table" and type(sent.identity)=="string" and type(sent.observation)=="string" then
        local observed=type(sent.observedIdentity)=="string" and sent.observedIdentity or "-"
        local returned=type(sent.returnedIdentity)=="string" and (" · returned="..sent.returnedIdentity) or ""
        print("CraftDeja AH · requested="..sent.identity.." · observed="..observed.." · "..sent.observation..returned)
    end
    local last=attempt.lastResult
    if type(last)=="table" and safeNumber(last.at) and type(last.signal)=="string"
        and (last.identity==nil or type(last.identity)=="string" or safeNumber(last.identity)) then
        say("last_result",string.format("%.1f · %s · %s",last.at,last.signal,tostring(last.identity or "-")))
    end
    if safeNumber(attempt.readyCount) and safeNumber(attempt.omitted) then
        print("CraftDeja AH · Ready="..attempt.readyCount.." · ring omitted="..attempt.omitted)
    end
    local updates=attempt.compatibleUpdates
    if type(updates)=="table" and #updates>=1 and #updates<=8 and safeNumber(attempt.coalescedUpdates) then
        local first,last=updates[1],updates[#updates]
        if type(first)=="table" and type(last)=="table" and type(first.signal)=="string"
            and type(last.signal)=="string" and safeNumber(first.at) and safeNumber(last.at) then
            local de=app.lang()=="de"
            print(("CraftDeja AH · %s=%d · %s=%d · %s %.3f → %s %.3f"):format(
                de and "Kompatible Updates" or "Compatible updates",#updates,
                de and "zusammengefasst" or "coalesced",attempt.coalescedUpdates,
                first.signal,first.at,last.signal,last.at))
        end
    end
end
local function activeCache()
    local character=app.character
    local cache=type(character)=="table" and rawget(character,"nativeAHActiveTrace")
    if type(cache)=="table" and rawget(cache,"schema")==1 then return cache end
end
local requestID=app.nativeAHExperimentItemID
local requestText=tostring(requestID)
local serial=0
local session=tostring({})
local mostRecent,additional,pendingAttempt,commandBusy
local function accountStore()
    if type(app.saved)=="table" then return app.saved end
    if type(CraftDejaDB)=="table" then return CraftDejaDB end
end
local function characterStore()
    if type(app.character)=="table" then return app.character end
end
local function chronologicallyLater(a,b)
    if type(a)~="table" then return b end
    if type(b)~="table" then return a end
    if a.localSession and a.localSession==b.localSession and safeNumber(a.serial) and safeNumber(b.serial) then
        return a.serial>=b.serial and a or b
    end
    if safeNumber(a.at) and safeNumber(b.at) and a.at~=b.at then return a.at>b.at and a or b end
    -- Without comparable timestamps, prefer the unassigned refusal over old character prices.
    return a
end
local function latestStart()
    local char,account=characterStore(),accountStore()
    if mostRecent and (mostRecent.owner==char or not mostRecent.owner) then return mostRecent.value end
    return chronologicallyLater(account and rawget(account,"nativeAHActiveStart"),char and rawget(char,"nativeAHActiveStart"))
end
local function persistStart(entry,field)
    if not entry then return end
    local store=entry.owner or accountStore()
    if not store or rawget(store,field)==entry.value then return end
    local ok,err=pcall(function()store[field]=entry.value end)
    if not ok then entry.value.storageFailure=failure("SavedVariables."..field,"successful write",nil,err) end
end
local function plainTable(value)
    return type(value)=="table" and getmetatable(value)==nil
end
local function activeWriteTarget(character)
    if not plainTable(character) then
        return nil,failure("SavedVariables.report","plain character table",character)
    end
    local cache=rawget(character,"nativeAHActiveTrace")
    if cache==nil then return nil end
    local schema=type(cache)=="table" and rawget(cache,"schema")
    if schema~=1 then return nil,failure("SavedVariables.schema",1,type(cache)=="table" and schema or cache) end
    if not plainTable(cache) then return nil,failure("SavedVariables.report","plain schema-1 table",cache) end
    for _,field in ipairs({"report","attempt"}) do
        local value=rawget(cache,field)
        if value~=nil and not plainTable(value) then return nil,failure("SavedVariables."..field,"plain table",value) end
    end
    return cache
end
local function saveAttempt(attempt,character)
    local cache,problem=activeWriteTarget(character)
    if problem then error(problem.check.." unavailable") end
    if cache then rawset(cache,"attempt",attempt)
    else rawset(character,"nativeAHActiveTrace",{schema=1,attempt=attempt}) end
end
local function flushDiagnostics()
    local char=characterStore()
    if mostRecent and (not mostRecent.owner or mostRecent.owner==char) then persistStart(mostRecent,"nativeAHActiveStart") end
    if additional and (not additional.owner or additional.owner==char) then persistStart(additional,"nativeAHActiveExtraStart") end
    if pendingAttempt and pendingAttempt.owner==char then
        local ok=pcall(saveAttempt,pendingAttempt.value,char)
        if ok then pendingAttempt=nil end
    end
end
local function visibleAttempt()
    if pendingAttempt and pendingAttempt.owner==characterStore() then return pendingAttempt.value end
    local cache=activeCache()
    return cache and rawget(cache,"attempt")
end
local function extraStart()
    local parent=latestStart()
    if type(parent)~="table" or not parent.attemptID then return end
    local char,account=characterStore(),accountStore()
    local function matching(value)
        if type(value)=="table" and value.parentAttemptID==parent.attemptID then return value end
    end
    if additional and (additional.owner==char or not additional.owner) then
        local current=matching(additional.value)
        if current then return current end
    end
    return chronologicallyLater(matching(account and rawget(account,"nativeAHActiveExtraStart")),
        matching(char and rawget(char,"nativeAHActiveExtraStart")))
end
local function displayFailure(problem)
    if type(problem)~="table" or type(problem.check)~="string" then return end
    local text=problem.check
    if type(problem.target)=="string" then text=text.." ["..problem.target.."]" end
    local de=app.lang()=="de"
    local actual=problem.actual
    if actual==nil then actual=problem.actualType end
    text=text..(de and " · erwartet=" or " · expected=")..tostring(problem.expected)
        ..(de and " · tatsächlich=" or " · actual=")..tostring(actual).." ("..tostring(problem.actualType)..")"
    if type(problem.error)=="string" then text=text.." · "..problem.error end
    print("CraftDeja AH · "..text)
end
local function displayStart(start)
    if type(start)~="table" then return end
    local key=start.itemKey
    local text=start.keyText
    if not text and type(key)=="table" then
        text=table.concat({tostring(key.itemID),tostring(key.itemLevel),tostring(key.itemSuffix),tostring(key.battlePetSpeciesID)},"/")
    end
    print("CraftDeja AH · "..tostring(start.phase).." · id="..tostring(start.attemptID).." · itemID="..tostring(start.requestedItemID)..
        " · ItemKey="..tostring(text or key).." · time="..tostring(start.at).." · sent="..tostring(start.sent)
        ..(start.outcome and " · "..tostring(start.outcome) or ""))
    displayFailure(start.failure)
    displayFailure(start.clockFailure)
    displayFailure(start.storageFailure)
end
local function startReport(raw,extra)
    serial=serial+1
    local itemID=tonumber(raw)
    if not itemID or itemID~=itemID or math.abs(itemID)==math.huge then itemID=nil end
    local at=app.try(time)
    local stamp=app.try(GetTime)
    local start={requestedItemID=itemID,at=safeNumber(at) and at or nil,clock=safeNumber(stamp) and stamp or nil,
        sent=false,phase="checking",localSession=session,serial=serial,attemptID=tostring(safeNumber(at) and at or "?")..":"..session..":"..serial}
    local entry={owner=characterStore(),value=start}
    if extra then
        local parent=latestStart()
        start.parentAttemptID=parent and parent.attemptID
        additional=entry
    else
        mostRecent=entry
    end
    return start
end
local function refuse(start,code,problem)
    if start then
        start.phase="refused";start.outcome=code;start.endedAt=app.try(time);start.failure=problem
    end
    pcall(say,code)
    if start then pcall(displayStart,start) else pcall(displayFailure,problem) end
end
local function show(active)
    local cache
    if active then cache=activeCache()
    elseif app.character then cache=app.character.nativeAHTrace end
    local r=type(cache)=="table" and rawget(cache,"schema")==1 and rawget(cache,"report")
    if active then
        local start=latestStart()
        if not plainTable(start) or type(start.phase)~="string" then
            say((r or start) and "damaged" or "empty");return
        end
        if start.phase~="finished" or start.outcome~="done" then
            local known=start.phase=="armed" or start.phase=="checking" or start.phase=="refused" or start.phase=="finished"
            if not known or (start.phase=="finished" and type(start.outcome)~="string")
                or (type(r)=="table" and rawget(r,"attemptID")==start.attemptID) then say("damaged")
            else displayStart(start) end
            return
        end
        if not app.nativeAHValidateActiveReport(start,visibleAttempt(),r,requestID) then say("damaged");return end
    end
    local invalid=active and "damaged" or "empty"
    if not plainTable(r) or r.diagnosticOnly~=true or r.attribution~="unverified" or
        not safeNumber(r.at) or not safeNumber(r.count) or type(r.clientFull)~="boolean" then say(invalid);return end
    local lines={}
    if safeNumber(r.publishedAt) and safeNumber(r.readEndedAt) then
        lines[#lines+1]={"observedAt",r.at,"readEndedAt",r.readEndedAt,"publishedAt",r.publishedAt}
    end
    if r.kind~="browse" then
        if (r.kind~="item" and r.kind~="commodity") or type(r.requestKey or r.key)~="string" or
            not safeNumber(r.quantity) or not plainTable(r.sample) then say(invalid);return end
        lines[#lines+1]={"requestKey",r.requestKey or r.key or "-","observed",r.itemID or r.observedKey or "-","Σ",r.quantity}
        for i=1,math.min(12,#r.sample) do
            local row=r.sample[i]
            if not plainTable(row) or not safeNumber(row.id) or not safeNumber(row.quantity)
                or (row.price~=nil and not safeNumber(row.price)) or
                (row.ownerQuantity~=nil and not safeNumber(row.ownerQuantity)) then say(invalid);return end
            lines[#lines+1]={row.id,row.quantity,row.price or "-",row.ownerQuantity or "-"}
        end
    end
    -- Capture the small displayed projection before print or formatting can call back into addons.
    local summary={at=r.at,code="done",count=r.count,clientFull=r.clientFull}
    say("unverified")
    display(summary)
    for _,line in ipairs(lines) do print(unpack(line)) end
end
local readers={"IsThrottledMessageSystemReady","GetBrowseResults","HasFullBrowseResults",
    "GetNumItemSearchResults","HasFullItemSearchResults","GetItemSearchResultsQuantity","GetItemSearchResultInfo",
    "GetNumCommoditySearchResults","HasFullCommoditySearchResults","GetCommoditySearchResultsQuantity","GetCommoditySearchResultInfo"}
local function traceSchema()
    local cache=app.character.nativeAHTrace
    if cache~=nil and (type(cache)~="table" or cache.schema~=1) then
        return "unavailable",failure("SavedVariables.schema",1,type(cache)=="table" and cache.schema or cache)
    end
end
local function makeKey(start)
    local rawKey,err=read("C_AuctionHouse.MakeItemKey",C_AuctionHouse.MakeItemKey,"ItemKey",requestID,0,0,0)
    start.itemKey=app.nativeAHKeySnapshot(rawKey)
    local text,keyError=app.nativeAHValidateKey(rawKey,requestID)
    if err or keyError then
        if keyError then keyError.target="C_AuctionHouse.MakeItemKey" end
        return nil,err or keyError
    end
    start.keyText=text
    return app.nativeAHKeySnapshot(rawKey)
end
local function startCommand(active,raw,start)
    if active and raw~=requestText then
        refuse(start,"unavailable",failure("command.itemID",requestText,raw));return
    end
    if not active then
        local why,problem=blocked(false,false)
        if not why then why,problem=traceSchema() end
        if why then refuse(start,why,problem);return end
    end
    local function requireType(name,value,expected)
        if type(value)==expected then return true end
        refuse(start,"unavailable",failure(name,expected,value))
    end
    if not requireType("C_AuctionHouse",C_AuctionHouse,"table")
        or not requireType("C_Timer.NewTimer",C_Timer and C_Timer.NewTimer,"function")
        or not requireType("hooksecurefunc",hooksecurefunc,"function") then return end
    if active then
        local sort=Enum and Enum.AuctionHouseSortOrder
        if not requireType("C_AuctionHouse.SendSearchQuery",C_AuctionHouse.SendSearchQuery,"function")
            or not requireType("C_AuctionHouse.HasSearchResults",C_AuctionHouse.HasSearchResults,"function")
            or not requireType("Enum.AuctionHouseSortOrder.Price",sort and sort.Price,"number") then return end
    end
    if not probe then
        local api={}
        for _,name in ipairs(readers) do
            if not requireType("C_AuctionHouse."..name,C_AuctionHouse[name],"function") then return end
            api[name]=C_AuctionHouse[name]
        end
        api.HasSearchResults=function(itemKey) return C_AuctionHouse.HasSearchResults(itemKey) end
        probe=app.newNativeAHProbe({api=api,now=function()return GetTime()end,wall=function()return time()end,context=context,blocked=blocked,
            reportContext=function()
                return table.concat({app.try(GetRealmName) or "?",app.try(UnitFactionGroup,"player") or "?",
                    app.try(GetRealZoneText) or "?"},"/")
            end,
            timer=function(...) return C_Timer.NewTimer(...) end,notify=display,listen=listen,
            makeKey=makeKey,preflight=function(character)
                if not rawequal(character,rawget(app,"character")) then
                    return "interrupted",failure("AH.context","same character",nil)
                end
                local _,problem=activeWriteTarget(character)
                if problem then return "unavailable",problem end
            end,
            isCommodity=function(itemKey)
                local id,pet=itemKey.itemID,itemKey.battlePetSpeciesID
                local info,err=read("C_AuctionHouse.GetItemKeyInfo",C_AuctionHouse.GetItemKeyInfo,"ItemKeyInfo",itemKey)
                if err or type(info)~="table" then return nil,err or failure("C_AuctionHouse.GetItemKeyInfo","table",info) end
                local returnedID,returnedPet=rawget(info,"itemID"),rawget(info,"battlePetSpeciesID")
                if returnedID~=nil and returnedID~=id then return nil,failure("C_AuctionHouse.GetItemKeyInfo.itemID",id,returnedID) end
                if returnedPet~=nil and returnedPet~=pet then return nil,failure("C_AuctionHouse.GetItemKeyInfo.battlePetSpeciesID",pet,returnedPet) end
                return rawget(info,"isCommodity")
            end,
            sendCheck=function()
                local send=type(C_AuctionHouse)=="table" and rawget(C_AuctionHouse,"SendSearchQuery")
                if type(send)~="function" then return failure("C_AuctionHouse.SendSearchQuery","function",send) end
                local sort=type(Enum)=="table" and rawget(Enum,"AuctionHouseSortOrder")
                local price=type(sort)=="table" and rawget(sort,"Price")
                if type(price)~="number" then return failure("Enum.AuctionHouseSortOrder.Price","number",price) end
                return nil,send,price
            end,
            send=function(itemKey,authorizedItemID,send,sortOrder)
                isolatedCommodity=authorizedItemID
                send(itemKey,{{sortOrder=sortOrder,reverseSort=false}},true,0,0)
            end,
            subject=function() return app.character end,
            saveAttempt=function(attempt,character)
                pendingAttempt={owner=character,value=attempt}
                saveAttempt(attempt,character)
                pendingAttempt=nil
            end,
            stageActiveReport=function(character)
                if not rawequal(character,rawget(app,"character")) then error("active trace character changed") end
                local cache,problem=activeWriteTarget(character)
                if problem then error(problem.check.." unavailable") end
                local shopping=rawget(app,"shopping")
                local bindings={{app,"character",character},{character,"nativeAHActiveTrace",cache},
                    {app,"shopping",shopping},{shopping,"epoch",visitEpoch},{shopping,"open",true}}
                if cache then
                    bindings[#bindings+1]={cache,"schema",1}
                    bindings[#bindings+1]={cache,"attempt",rawget(cache,"attempt")}
                    return cache,"report",nil,bindings
                end
                return character,"nativeAHActiveTrace",{schema=1},bindings
            end,
            commit=function(report,character)
                character.nativeAHTrace={schema=1,report=report}
            end})
    end
    local ok,reason,detail=probe.start(active or nil,start)
    if not ok then refuse(start,reason,detail) end
end

local function activeLog()
    local start=latestStart()
    displayStart(start)
    local completed=visibleAttempt()
    if type(completed)=="table" then
        if not start or completed.attemptID~=start.attemptID then
            print("CraftDeja AH · previous completed attempt · id="..tostring(completed.attemptID))
        end
        displayAttempt(completed)
        displayFailure(completed.storageFailure)
    end
    local extra=extraStart()
    if extra then print("CraftDeja AH · additional command");displayStart(extra) end
end
local function status()
    local start=latestStart()
    if probe and probe.running() then say(probe.state);displayStart(start)
    elseif start and start.phase=="refused" then displayStart(start)
    else say(probe and probe.state or "idle") end
    local extra=extraStart()
    if extra then print("CraftDeja AH · additional command");displayStart(extra) end
end
function app.nativeAHCommand(input)
    local cmd,raw=(input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    if cmd=="stop" then if probe then probe.stop() end;return end
    if cmd=="status" then flushDiagnostics();pcall(status);return end
    if cmd=="log" then
        flushDiagnostics()
        if raw=="active" then pcall(activeLog)
        elseif probe and probe.lastAttempt then pcall(displayAttempt,probe.lastAttempt)
        else for _,e in ipairs(probe and probe.log or {}) do pcall(display,e) end end
        return
    end
    if cmd=="show" then flushDiagnostics();pcall(show,raw=="active");return end
    local active=cmd=="query"
    if not active and (cmd~="start" or raw~="") then
        say("usage","/cdj ahscan start | query 2840 | stop | status | log [active] | show [active]");return
    end
    local busy=commandBusy or (probe and probe.running())
    if active and busy then
        local start=startReport(raw,true)
        refuse(start,"busy",failure("probe.state","idle",probe and probe.state))
        persistStart(additional,"nativeAHActiveExtraStart")
        return
    end
    if busy then pcall(say,"busy");return end
    commandBusy=true
    local start=active and startReport(raw,false) or nil
    local ok,err=pcall(startCommand,active,raw,start)
    commandBusy=false
    if not ok then
        if probe and probe.running() then probe.abort(failure("command.preflight","successful call",nil,err)) end
        refuse(start,"api_error",failure("command.preflight","successful call",nil,err))
    end
    if start then
        persistStart(mostRecent,"nativeAHActiveStart")
        if start.phase=="armed" and start.storageFailure and probe then probe.abort(start.storageFailure) end
    end
end
