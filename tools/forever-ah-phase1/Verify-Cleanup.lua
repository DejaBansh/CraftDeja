-- SPDX-License-Identifier: MIT
-- Differential Client.lua boundary model. The nine original stimulus cases run on both ZIPs.
local directory=assert(arg[1],"Pass the extracted package directory")
local out=arg[2]
local legacy=arg[3]=="legacy"
local file=assert(io.open("tools/forever-ah-phase1/Verify-Client.lua","rb"))
local source=file:read("*a")
file:close()
local start=assert(source:find("local c=environment()",1,true))
local environment=assert(loadstring(source:sub(1,start-1).."\nreturn environment","@client-model"))()
arg[1]=directory

local function save(name,text)
    if not out then return end
    local output=assert(io.open(out.."/"..name..".tsv","wb"))
    assert(output:write(text))
    output:close()
end

local function contains(text,...)
    for i=1,select("#",...) do
        local part=select(i,...)
        assert(text:find(part,1,true),part)
    end
end

local cases={
    {"immediate","complete","complete"},
    {"deferred-native-removal","failed","complete"},
    {"stale-registration-view","failed","complete"},
    {"silent-refusal","failed","failed"},
    {"nil-registration-result","failed","failed","valueType=nil"},
    {"registration-read-exception","failed","failed","exception=read error"},
    {"detach-script-exception","failed","failed","exception=script error"},
    {"unregister-exception-after-removal","failed","failed","exception=unregister error"},
    {"sticky-script","failed","failed","valueType=function"},
}
local additional={
    {"invalid-typed-registration","failed","valueType=string"},
    {"late-read-exception","failed","exception=read error"},
    {"late-script-exception","failed","exception=GetScript error"},
    {"schedule-exception","failed","exception=schedule error"},
    {"missing-handle","failed","valueType=nil"},
    {"malformed-handle","failed","valueType=boolean"},
    {"inline","failed","inline_delivery"},
    {"inline-cancel-exception","failed","exception=cancel error"},
    {"missing-delivery","pending","cleanupConfirmation=pending"},
    {"late-delivery","complete","cleanupConfirmation=confirmed"},
    {"queue-timer-remove-refusal","failed","timer_queue=failed"},
    {"positive-witness","complete","handoffProof=witnessed"},
    {"conflict-on-independent","complete","verdict=interrupted_event"},
    {"logout-on-independent","complete","verdict=session_ended"},
    {"owner-loss-on-independent","complete","verdict=binding_lost"},
    {"stopped-outside","complete","cleanupConfirmation=not_required"},
}
if not legacy then
    for _,c in ipairs(additional) do cases[#cases+1]={c[1],nil,c[2],c[3]} end
end

local function countRegistrations(frame)
    local n=0
    for _ in pairs(frame.registered) do n=n+1 end
    return n
end

for index,case in ipairs(cases) do
    local name,old,expected,diagnostic=unpack(case)
    local client=environment()
    client.manualCleanup=true
    client.now=452094.2961145
    client.click("Passiv starten")
    local independent,regular=client.frames[2],client.frames[3]
    assert(countRegistrations(independent)==27 and countRegistrations(regular)==27)
    local methods=getmetatable(independent).__index
    local remove,get,clear,script=methods.UnregisterAllEvents,methods.IsEventRegistered,methods.SetScript,methods.GetScript
    local dispatch,requested,deferred=false,0,false
    local readsInside,readsAfter=0,0
    local timerFactory=C_Timer.NewTimer
    local attempted
    C_Timer.NewTimer=function(delay,callback)
        if delay~=0 then return timerFactory(delay,callback) end
        assert(dispatch and not attempted,"must request one timer while dispatch is on stack")
        attempted=callback
        if name=="schedule-exception" then error("schedule error",0) end
        if name=="missing-handle" then return nil end
        if name=="malformed-handle" then return true end
        local timer=timerFactory(delay,callback)
        if name=="inline" or name=="inline-cancel-exception" then callback() end
        if name=="inline-cancel-exception" then
            timer.Cancel=function()error("cancel error",0)end
        end
        return timer
    end
    if name=="queue-timer-remove-refusal" then client.timers[1].Cancel=function()end end
    function independent:SetScript(event,value)
        if value==nil and event=="OnEvent" and dispatch then
            if name=="detach-script-exception" then error("script error",0) end
            if name=="sticky-script" then return end
        end
        return clear(self,event,value)
    end
    function independent:GetScript(event)
        if name=="late-script-exception" and requested~=0 and not dispatch then error("GetScript error",0) end
        return script(self,event)
    end
    function independent:UnregisterAllEvents()
        assert(dispatch or name=="stopped-outside","Unregister issued a second time outside dispatch")
        requested=requested+1
        if name=="deferred-native-removal" then
            deferred=true
        elseif name~="silent-refusal" then
            remove(self)
        end
        if name=="unregister-exception-after-removal" then error("unregister error",0) end
    end
    function independent:IsEventRegistered(event)
        if requested>0 then
            if dispatch then readsInside=readsInside+1 else readsAfter=readsAfter+1 end
            if event=="AUCTION_HOUSE_CLOSED" then
                if name=="stale-registration-view" and dispatch then return true end
                if name=="nil-registration-result" then return nil end
                if name=="invalid-typed-registration" then return "false" end
                if name=="registration-read-exception" or (name=="late-read-exception" and not dispatch) then error("read error",0) end
            end
        end
        return get(self,event)
    end
    if name=="positive-witness" then
        client.duringUnregister=function(frame)
            if frame==regular then client.emit("COMMODITY_SEARCH_RESULTS_UPDATED",2840) end
        end
    end

    client.now=452099.9846303;client.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
    client.hooks.QueryBids(0,false)
    client.now=452100.0056149;client.emit("AUCTION_HOUSE_SHOW")
    client.now=452100.159533;client.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")
    client.emit("BIDS_UPDATED")
    client.now=452100.4780469;client.emit("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    client.now=452105.6316231;client.click("Bereitschaft lesen")
    client.click("Zweiten Besitzer prüfen")
    client.now=452126.9778871;client.click("Übergabe prüfen")
    assert(countRegistrations(regular)==0 and countRegistrations(independent)==27)
    local saved=assert(independent:GetScript("OnEvent"))
    client.now=452145.9030714
    if name=="stopped-outside" then
        client.click("Stopp")
    else
        dispatch=true
        if name=="conflict-on-independent" then client.emit("ITEM_SEARCH_RESULTS_ADDED",{itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0})
        elseif name=="logout-on-independent" then client.emit("PLAYER_LOGOUT")
        elseif name=="owner-loss-on-independent" then
            -- Obtain the real original port via a fixture-only reset at the
            -- first entry clock, then deliver on the independent path.
            client.revokeBinding()
            client.emit("AUCTION_HOUSE_CLOSED")
        else client.emit("AUCTION_HOUSE_CLOSED") end
        dispatch=false
    end
    local beforeReturn=countRegistrations(independent)
    if deferred then remove(independent) end
    assert(requested==1 and (readsInside==27 or name=="stopped-outside"))
    assert(beforeReturn==((name=="deferred-native-removal" or name=="silent-refusal") and 27 or 0))
    assert(countRegistrations(independent)==(name=="silent-refusal" and 27 or 0))
    assert(client.nativeCalls==0)
    local preliminary=client.report("ownAHCalls=0","priceReports=0")
    local clocks=client.clockReads
    local verdict=preliminary:match("\tverdict=([^\t\r\n]+)")
    if index<=9 then
        contains(preliminary,"verdict=handoff_unverified","handoffProof=open","detachBegin=14","detachConfirmed=15",
            "closeSequence=16","callbackCount=12","value=busy","afterDetach=true","duringDetach=false")
    end
    if legacy then
        contains(preliminary,"cleanup="..old)
    else
        local expectsPending=attempted and #client.timers==2 and name~="inline" and name~="inline-cancel-exception"
        if expectsPending then
            contains(preliminary,"cleanup=pending","cleanupConfirmation=pending","independent=confirming","timer_cleanup=active")
            assert(client.driver.checkContender()=="busy")
        end
        saved(independent,"AUCTION_HOUSE_CLOSED")
        client.hooks.QueryBids()
        client.timers[1].fire()
        assert(client.clockReads==clocks and preliminary==client.report() and client.nativeCalls==0)
        if name=="late-delivery" then client.now=client.now+120 end
        if name~="missing-delivery" then client.fireCleanup() end
        local after=client.report("cleanup="..expected,"verdict="..verdict)
        if diagnostic then contains(after,diagnostic) end
        assert(after:match("finishedAt=([^%s]+)")==preliminary:match("finishedAt=([^%s]+)") and client.clockReads==clocks)
        if name=="immediate" then save("pending",preliminary);save("complete",after) end
        if name=="silent-refusal" then save("failed",after) end
        if name=="positive-witness" then save("witnessed",after) end
        if name=="conflict-on-independent" then save("conflict",after) end
        if name=="stopped-outside" then save("stopped",after) end
        if expected~="pending" then
            local endpoint=expected=="complete" and "no_active_owner" or "quarantined"
            assert(client.driver.checkContender()==endpoint)
            local readCount=readsAfter
            if attempted then attempted();attempted() end
            assert(readCount==readsAfter and after==client.report() and client.nativeCalls==0)
        end
        if expectsPending and expected~="pending" then assert(readsAfter==27) end
        if not expectsPending and name~="stopped-outside" then assert(readsAfter==0) end
    end
    print(("PASS %s | cleanup=%s | registry before=%d after=%d | native sends=%d")
        :format(name,legacy and old or expected,beforeReturn,countRegistrations(independent),client.nativeCalls))
end
print(("PASS %d cleanup scenarios (%s)"):format(#cases,legacy and "Offline.4 baseline" or "Offline.5 candidate"))
