-- SPDX-License-Identifier: MIT
-- Simulated Blizzard frame dispatch with the actual packaged Client.lua.
local path=arg[1] or "tools/forever-ah-phase1/CraftDejaForeverAHPhase1"
local function environment(version,otherAddon)
    local c={now=100,clockReads=0,nativeCalls=0,frames={},buttons={},hooks={},timers={},readiness=0}
    local frameMethods={}
    local function noop()end
    function frameMethods:SetText(s)self.text=s end
    function frameMethods:SetScript(event,fn)self.scripts[event]=fn end
    function frameMethods:GetScript(event)return self.scripts[event]end
    function frameMethods:RegisterEvent(event)
        self.registered[event]=true
        return true
    end
    function frameMethods:IsEventRegistered(event)return self.registered[event]==true end
    function frameMethods:UnregisterAllEvents()
        self.registered={}
        if c.duringUnregister then c.duringUnregister(self) end
    end
    function frameMethods:CreateFontString()return setmetatable({},{__index=frameMethods})end
    function frameMethods:Show()self.shown=true end
    function frameMethods:IsShown()return self.shown==true end
    for _,name in ipairs({"SetSize","SetPoint","SetFrameStrata","SetWidth","SetHeight","SetJustifyH",
        "SetFontObject","SetMultiLine","SetAutoFocus","SetScrollChild","SetFocus","HighlightText"}) do
        frameMethods[name]=noop
    end
    CreateFrame=function(kind,_,parent)
        local f=setmetatable({scripts={},registered={},parent=parent},{__index=frameMethods})
        if kind=="Button" then c.buttons[#c.buttons+1]=f
        elseif kind=="EditBox" then c.edit=f
        elseif kind=="Frame" then
            f.TitleText=setmetatable({},{__index=frameMethods})
            c.frames[#c.frames+1]=f
        end
        return f
    end
    UIParent={};ChatFontNormal={};SlashCmdList={};AuctionHouseFrame=nil
    GetTimePreciseSec=function()c.clockReads=c.clockReads+1;return c.now end
    GetBuildInfo=function()return version or "1.60.1","71346","Dec",16001 end
    GetLocale=function()return "deDE" end
    time=function()return 1796825130 end
    C_AddOns={
        GetNumAddOns=function()return 2 end,
        GetAddOnInfo=function(i)
            return i==1 and "CraftDejaForeverAHPhase1" or (otherAddon or "Blizzard_AuctionHouseUI")
        end,
        IsAddOnLoaded=function()return true end,
    }
    C_Timer={NewTimer=function(delay,callback)
        local timer={active=true,delay=delay,fire=callback}
        c.timers[#c.timers+1]=timer
        function timer:Cancel()self.active=false end
        function timer:IsCancelled()return not self.active end
        return timer
    end}
    hooksecurefunc=function(thing,method,cb)
        assert(thing==C_AuctionHouse and type(thing[method])=="function")
        assert(not c.hooks[method]);c.hooks[method]=cb
    end
    local reads={
        IsThrottledMessageSystemReady=function()c.readiness=c.readiness+1;return true end,
        HasFullBidResults=function()c.readiness=c.readiness+1;return true end,
    }
    -- Any native action executed by either addon Lua file trips this independent spy.
    C_AuctionHouse=setmetatable(reads,{__index=function()
        return function()c.nativeCalls=c.nativeCalls+1;error("unexpected native transport call",0)end
    end})
    local ns={}
    assert(loadfile(path.."/Driver.lua"))("CraftDejaForeverAHPhase1",ns)
    local newDriver=ns.newPassiveDriver
    ns.newPassiveDriver=function(port)
        local driver=newDriver(port)
        if not c.driver then c.driver=driver; c.revokeBinding=function()port.endpoint.owner={}end end
        return driver
    end
    assert(loadfile(path.."/Client.lua"))("CraftDejaForeverAHPhase1",ns)
    assert(#c.timers==0 and next(c.hooks)==nil and c.clockReads==0)
    SlashCmdList.CDJAHPHASEONE()
    assert(#c.buttons==9 and #c.timers==0 and next(c.hooks)==nil)
    function c.click(label)
        for _,button in ipairs(c.buttons) do
            if button.text==label then button:GetScript("OnClick")(button);return end
        end
        error(label.." not present")
    end
    function c.fireCleanup()
        for _,timer in ipairs(c.timers) do
            if timer.delay==0 and timer.active then
                timer.active=false
                timer.fire()
            end
        end
    end
    local dispatchDepth=0
    function c.emit(event,...)
        dispatchDepth=dispatchDepth+1
        for _,frame in ipairs(c.frames) do
            if frame:IsEventRegistered(event) then
                local fn=assert(frame:GetScript("OnEvent"))
                fn(frame,event,...)
            end
        end
        dispatchDepth=dispatchDepth-1
        if dispatchDepth==0 and not c.manualCleanup then c.fireCleanup() end
    end
    function c.report(...)
        c.click("Bericht anzeigen")
        for _,part in ipairs({...}) do assert(c.edit.text:find(part,1,true),part) end
        return c.edit.text
    end
    return c
end

local c=environment()
c.click("Passiv starten")
assert(#c.frames==3 and #c.timers==1)
local independent,regular=c.frames[2],c.frames[3]
assert(independent:IsEventRegistered("AUCTION_HOUSE_SHOW") and regular:IsEventRegistered("AUCTION_HOUSE_SHOW"))
c.hooks.QueryBids()
c.emit("AUCTION_HOUSE_SHOW")
c.click("Zweiten Besitzer prüfen")
c.click("Bereitschaft lesen")
assert(c.readiness==2)
c.duringUnregister=function(frame)
    if frame==regular then
        assert(not frame:IsEventRegistered("AUCTION_HOUSE_NEW_RESULTS_RECEIVED"))
        assert(independent:IsEventRegistered("AUCTION_HOUSE_NEW_RESULTS_RECEIVED"))
        c.emit("AUCTION_HOUSE_NEW_RESULTS_RECEIVED",{itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0})
    end
end
c.click("Übergabe prüfen")
assert(not regular:IsEventRegistered("AUCTION_HOUSE_CLOSED"))
assert(independent:IsEventRegistered("AUCTION_HOUSE_CLOSED"))
c.emit("AUCTION_HOUSE_CLOSED")
local original=c.report("reason=passive_observed","afterDetach=true","second_owner","value=busy","ownAHCalls=0",
    "clockQualified=false","cleanup=complete","2840/10/0/0","origin=client_unqualified")
assert(not independent:IsEventRegistered("AUCTION_HOUSE_CLOSED") and not c.timers[1].active)
local calls=c.clockReads
c.hooks.SendSearchQuery({itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0})
c.hooks.QueryBids()
c.timers[1].fire()
assert(c.report()==original and c.clockReads==calls and c.nativeCalls==0)
c.click("Nachlauf messen")
assert(c.report("laterObservation=")~=original)
print("PASS packaged UI handoff, tracked native-hook dispatch and inert tail callbacks")

c=environment()
c.click("Passiv starten")
c.emit("AUCTION_HOUSE_SHOW")
c.click("Besitz entziehen")
c.report("reason=binding_lost","cleanup=complete","ownAHCalls=0")
assert(c.nativeCalls==0)
print("PASS packaged UI actual owner token revocation")

c=environment()
c.click("Uhr beobachten")
assert(#c.frames==1 and #c.timers==4 and next(c.hooks)==nil)
for _,timer in ipairs(c.timers) do
    c.now=100+timer.delay
    timer.active=false
    timer.fire()
end
c.report("reason=clock_observed","clockQualified=false","deadline_seconds/metadata","deadline_seconds/stability",
    "deadline_seconds/item","deadline_seconds/queue","rowGetters=0")
assert(c.nativeCalls==0)
print("PASS packaged UI clock study with four one-shot callbacks")

for _,target in ipairs({"wrong_client","extra_addon","open_ah"}) do
    c=environment(target=="wrong_client" and "1.60.2" or nil,target=="extra_addon" and "OtherAddon" or nil)
    if target=="open_ah" then AuctionHouseFrame={IsShown=function()return true end} end
    c.click("Passiv starten")
    assert(#c.frames==1 and #c.timers==0 and next(c.hooks)==nil and c.nativeCalls==0)
    print("PASS packaged UI start gate "..target)
end

local function againRefused(c,label)
    local before=c.clockReads
    c.click(label)
    assert(#c.timers==0 and #c.frames==1 and next(c.hooks)==nil and c.clockReads==before and c.nativeCalls==0)
end

c=environment()
AuctionHouseFrame={IsShown=function()return true end}
c.click("Passiv starten")
c.report("reason=ah_open","cleanup=complete")
AuctionHouseFrame=nil
againRefused(c,"Uhr beobachten")
print("PASS F804 open AH refusal also locks the other mode")

c=environment("1.60.2")
c.click("Passiv starten")
c.report("reason=client")
GetBuildInfo=function()return "1.60.1","71346","Dec",16001 end
againRefused(c,"Passiv starten")
print("PASS F804 client mismatch cannot be retried after client getter changes")

c=environment()
local call=0
GetBuildInfo=function()call=call+1;error("first getter failure",0)end
c.click("Passiv starten")
c.report("reason=preflight_error","first getter failure")
againRefused(c,"Passiv starten")
assert(call==1)
print("PASS F804 getter failure consumes the session permission")

c=environment()
local get=GetBuildInfo
GetBuildInfo=function()
    c.click("Uhr beobachten")
    return get()
end
c.click("Passiv starten")
assert(#c.timers==1 and #c.frames==3)
c.click("Stopp")
c.report("reason=stopped")
print("PASS F804 reentrant cross-mode start installs exactly one observation")

c=environment()
get=GetBuildInfo
GetBuildInfo=function()
    c.click("Stopp")
    return get()
end
c.click("Passiv starten")
c.report("reason=stopped")
againRefused(c,"Uhr beobachten")
print("PASS F804 reentrant stop during preflight remains terminal")print("PASS 11 client-binding scenarios")

-- This table classifies every subscription and post-hook in Client.lua independently
-- of its policy tables. Use physically registered frame dispatch, including detach.
local eventGroups={
    interrupted_event={
        "ITEM_SEARCH_RESULTS_ADDED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","PLAYER_REGEN_DISABLED",
        "AUCTION_HOUSE_SHOW_ERROR","AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
        "COMMODITY_PURCHASE_SUCCEEDED","COMMODITY_PURCHASE_FAILED","AUCTION_HOUSE_PURCHASE_COMPLETED",
        "AUCTION_HOUSE_AUCTION_CREATED","AUCTION_CANCELED",
        "ITEM_SEARCH_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","BIDS_UPDATED","OWNED_AUCTIONS_UPDATED",
        "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT","AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED",
    },
    session_ended={"PLAYER_ENTERING_WORLD","PLAYER_LOGOUT"},
}
local hookGroups={
    native_more={"RequestMoreBrowseResults","RequestMoreCommoditySearchResults","RequestMoreItemSearchResults"},
    transaction_or_refresh={
        "RefreshCommoditySearchResults","RefreshItemSearchResults","ReplicateItems","PlaceBid",
        "StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase",
        "PostItem","PostCommodity","CancelAuction",
    },
    unexpected_outbound={
        "SendBrowseQuery","SendSearchQuery","SendSellSearchQuery","SearchForItemKeys","SearchForFavorites",
        "QueryBids","QueryOwnedAuctions",
    },
}
local openEvent,closeEvent="AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED"
local update="COMMODITY_SEARCH_RESULTS_UPDATED"
local controlKey={itemID=2840,itemLevel=10,itemSuffix=0,battlePetSpeciesID=0}
local otherKey={itemID=999,itemLevel=70,itemSuffix=2,battlePetSpeciesID=5}
local malformedKey={itemID="2840"}
local payloads={{},{2840},{controlKey},{otherKey},{malformedKey,"extra"}}
local reports=0
local observedEvents={[openEvent]=true,[closeEvent]=true}
local function conflictMatrix(groups,isHook)
    for reason,names in pairs(groups) do
        for _,name in ipairs(names) do
            if not isHook then observedEvents[name]=true end
            for _,args in ipairs(payloads) do
                for _,position in ipairs({"before_witness","after_witness","after_detach"}) do
                    local t=environment()
                    local function miss()
                        if isHook then
                            assert(t.hooks[name])(unpack(args))
                        else
                            assert(t.frames[2]:IsEventRegistered(name))
                            t.emit(name,unpack(args))
                        end
                    end
                    t.click("Passiv starten")
                    t.emit(openEvent)
                    local listener=t.frames[3]
                    t.duringUnregister=function(frame)
                        if frame~=listener then return end
                        if position=="before_witness" then miss() end
                        t.emit(update,2840)
                        if position=="after_witness" then miss() end
                    end
                    t.click("Übergabe prüfen")
                    if position=="after_detach" then miss() end
                    t.emit(closeEvent)
                    t.report("verdict="..reason,"reason="..reason,"conflictName="..name,
                        "handoffProof=open","cleanup=complete","afterDetach=false","ownAHCalls=0",
                        "duringDetach="..tostring(position~="before_witness"),
                        "conflictLane="..(isHook and "hook" or "independent"))
                    assert(t.nativeCalls==0 and not t.timers[1].active)
                    reports=reports+1
                end
            end
        end
    end
end
conflictMatrix(eventGroups,false)
conflictMatrix(hookGroups,true)
print(("PASS F805 %d argument and ordering combinations for registered conflicts"):format(reports))

local observations={
    {"AUCTION_HOUSE_NEW_RESULTS_RECEIVED",controlKey},
    {"AUCTION_HOUSE_THROTTLED_SYSTEM_READY"},
    {"COMMODITY_SEARCH_RESULTS_UPDATED",2840},
    {"COMMODITY_SEARCH_RESULTS_ADDED",2840},
    {"AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"},
    {"COMMODITY_SEARCH_RESULTS_RECEIVED"},
    {"ITEM_KEY_ITEM_INFO_RECEIVED",2840},
}
for index,row in ipairs(observations) do
    local name=row[1];observedEvents[name]=true
    local t=environment()
    t.click("Passiv starten");t.emit(openEvent)
    t.duringUnregister=function(frame)if frame==t.frames[3] then t.emit(unpack(row)) end end
    t.click("Übergabe prüfen");t.emit(closeEvent)
    t.report(index<=4 and "verdict=passive_observed" or "verdict=handoff_unverified",
        index<=4 and "duringDetach=true" or "duringDetach=false","name="..name,"ownAHCalls=0")
    assert(t.nativeCalls==0)
end
local all=environment()
all.click("Passiv starten")
for k in pairs(all.frames[2].registered) do assert(observedEvents[k],k);observedEvents[k]=nil end
assert(next(observedEvents)==nil)
all.click("Stopp")
print("PASS F805 entire registered event set classified, with four witnesses and three raw observations")

for _,name in ipairs({openEvent,closeEvent}) do
    for _,extra in ipairs({true,false}) do
        local t=environment();t.click("Passiv starten")
        if name==closeEvent then
            t.emit(openEvent)
            t.duringUnregister=function(frame)if frame==t.frames[3] then t.emit(update,2840) end end
            t.click("Übergabe prüfen")
        end
        t.emit(name,extra and 42 or nil)
        t.report("verdict=invalid_event_signature","conflictName="..name,"afterDetach=false","handoffProof=open")
        assert(t.nativeCalls==0)
    end
end
print("PASS F806 four malformed lifecycle marks including explicit nil")
