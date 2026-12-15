-- SPDX-License-Identifier: MIT
local addonName, addon = ...
local EVENTS={
    "AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","AUCTION_HOUSE_NEW_RESULTS_RECEIVED",
    "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY","AUCTION_HOUSE_THROTTLED_MESSAGE_SENT",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED","AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED","COMMODITY_SEARCH_RESULTS_RECEIVED",
    "COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED",
    "ITEM_KEY_ITEM_INFO_RECEIVED","BIDS_UPDATED","OWNED_AUCTIONS_UPDATED","PLAYER_REGEN_DISABLED",
    "ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED","COMMODITY_PURCHASE_SUCCEEDED",
    "COMMODITY_PURCHASE_FAILED","AUCTION_HOUSE_AUCTION_CREATED","AUCTION_CANCELED",
    "AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_SHOW_ERROR","PLAYER_ENTERING_WORLD","PLAYER_LOGOUT",
}
local HOOKS={
    "SendBrowseQuery","SendSearchQuery","SendSellSearchQuery","SearchForItemKeys","SearchForFavorites",
    "RequestMoreBrowseResults","RequestMoreCommoditySearchResults","RequestMoreItemSearchResults",
    "QueryBids","QueryOwnedAuctions","RefreshCommoditySearchResults","RefreshItemSearchResults","ReplicateItems",
    "PlaceBid","StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase",
    "PostItem","PostCommodity","CancelAuction",
}
local INTERRUPT={
    PlaceBid=true,StartCommoditiesPurchase=true,ConfirmCommoditiesPurchase=true,CancelCommoditiesPurchase=true,
    PostItem=true,PostCommodity=true,CancelAuction=true,ReplicateItems=true,
    RefreshCommoditySearchResults=true,RefreshItemSearchResults=true,
}

local function pack(...) return {count=select("#",...),...} end

local function cleanupCall(log,stage,name,event,fn,...)
    local result=pack(pcall(fn,...))
    local ok,value=result[1],result[2]
    local kind=type(value)
    log[#log+1]={stage=stage,name=name,event=event,ok=ok,returns=ok and result.count-1 or 0,
        valueType=kind,value=(kind=="nil" or kind=="boolean" or kind=="number") and tostring(value)
            or (kind=="string" and ok and value:sub(1,160) or "<"..kind..">"),
        exception=not ok and (kind=="string" and value:sub(1,160) or "<"..kind..">") or nil}
    return ok,value,result.count-1
end

local function listener(deliver,verifyAfterDispatch)
    local frame=CreateFrame("Frame")
    local dispatchDepth=0
    local function handler(_,event,...)
        if not deliver then return end
        dispatchDepth=dispatchDepth+1
        local ok,err=pcall(deliver,event,...)
        dispatchDepth=dispatchDepth-1
        if not ok then error(err,0) end
    end
    local function verify(log,stage)
        local ok,value,count=cleanupCall(log,stage,"GetScript",nil,frame.GetScript,frame,"OnEvent")
        local confirmed=ok and value==nil and count<=1
        for _,event in ipairs(EVENTS) do
            local read,registered=cleanupCall(log,stage,"IsEventRegistered",event,frame.IsEventRegistered,frame,event)
            if not read or registered~=false then confirmed=false end
        end
        return confirmed
    end
    return {
        enable=function()
            frame:SetScript("OnEvent",handler)
            for _,event in ipairs(EVENTS) do
                if frame:RegisterEvent(event)~=true or frame:IsEventRegistered(event)~=true then return false end
            end
            return true
        end,
        alive=function()
            if frame:GetScript("OnEvent")~=handler then return false end
            for _,event in ipairs(EVENTS) do if frame:IsEventRegistered(event)~=true then return false end end
            return true
        end,
        remove=function()
            deliver=nil
            local log={}
            local stage=dispatchDepth>0 and "in_dispatch" or "outside_dispatch"
            local cleared,_,clearReturns=cleanupCall(log,stage,"SetScript",nil,frame.SetScript,frame,"OnEvent",nil)
            local unregistered,_,unregisterReturns=cleanupCall(log,stage,"UnregisterAllEvents",nil,frame.UnregisterAllEvents,frame)
            local confirmed=verify(log,stage)
            if not cleared or not unregistered or clearReturns~=0 or unregisterReturns~=0 then return false,log end
            if dispatchDepth==0 or not verifyAfterDispatch then return confirmed,log end
            local function confirmAfterDispatch()
                local later={}
                if dispatchDepth~=0 then return false,later,"dispatch_still_active" end
                return verify(later,"after_dispatch"),later
            end
            return "pending",log,confirmAfterDispatch
        end,
    }
end

local function hooks(callback)
    -- Native secure hooks remain installed. They retain only this dispatch slot and a method name.
    local sink={}
    return {
        enable=function()
            for _,name in ipairs(HOOKS) do
                if type(C_AuctionHouse[name])~="function" then return false end
            end
            sink.deliver=callback
            for _,name in ipairs(HOOKS) do
                local method=name
                hooksecurefunc(C_AuctionHouse,method,function(...)
                    local deliver=sink.deliver
                    if deliver then deliver(method,...) end
                end)
            end
            return true
        end,
        remove=function()
            sink.deliver=nil
            return true
        end,
    }
end

local function allowed()
    local version,build,_,interface=GetBuildInfo()
    if version~="1.60.1" or tonumber(build)~=71346 or interface~=16001 then return false,"client" end
    if not C_AddOns or type(C_AddOns.GetNumAddOns)~="function" or type(C_AddOns.GetAddOnInfo)~="function"
        or type(C_AddOns.IsAddOnLoaded)~="function" or type(GetTimePreciseSec)~="function" then
        return false,"api"
    end
    for i=1,C_AddOns.GetNumAddOns() do
        if C_AddOns.IsAddOnLoaded(i) then
            local name=C_AddOns.GetAddOnInfo(i)
            if type(name)~="string" or (name~=addonName and not name:match("^Blizzard_")) then
                return false,"addon_set"
            end
        end
    end
    if AuctionHouseFrame and AuctionHouseFrame:IsShown() then return false,"ah_open" end
    return true
end

local function portFor(endpoint)
    local function wrapTimer(handle,logRemoval)
        if (type(handle)~="table" and type(handle)~="userdata")
            or type(handle.Cancel)~="function" or type(handle.IsCancelled)~="function" then return nil end
        if not logRemoval then return {remove=function()handle:Cancel();return handle:IsCancelled()==true end} end
        return {remove=function()
            local log={}
            local cancelled=cleanupCall(log,"cancel","Cancel",nil,handle.Cancel,handle)
            local read,value=cleanupCall(log,"cancel","IsCancelled",nil,handle.IsCancelled,handle)
            return cancelled and read and value==true,log
        end}
    end
    local function deferCleanup(callback)
        local log={}
        local ok,handle,count=cleanupCall(log,"schedule","NewTimer",nil,C_Timer.NewTimer,0,callback)
        if not ok or count~=1 then return nil,log end
        return wrapTimer(handle,true),log
    end
    return {
        origin="client_unqualified",clockName="GetTimePreciseSec",endpoint=endpoint,preflight=allowed,
        now=GetTimePreciseSec,memory=function()return collectgarbage("count")end,
        regular=listener,independent=function(deliver) return listener(deliver,true) end,
        hooks=hooks,interruptHook=INTERRUPT,
        timer=function(delay,callback) return wrapTimer(C_Timer.NewTimer(delay,callback)) end,
        deferCleanup=deferCleanup,
        clockProbe=function()local _,build=GetBuildInfo();return build end,
        ready=function()return C_AuctionHouse.IsThrottledMessageSystemReady()end,
        bids=function()return C_AuctionHouse.HasFullBidResults()end,
    }
end

local function reportText(run)
    local lines={"CraftDeja Forever AH Phase 1\t1.0.0-offline.5\tForever 1.60.1 / 71346 / 16001"}
    local function append(prefix,t)
        local fields={}
        for k,v in pairs(t) do
            if type(v)~="table" then
                fields[#fields+1]=tostring(k).."="..tostring(v):gsub("[%c]"," ")
            end
        end
        table.sort(fields)
        lines[#lines+1]=prefix.."\t"..table.concat(fields,"\t")
    end
    append("run",run)
    append("heap_kib",run.heap)
    append("resources",run.resources)
    for _,kind in ipairs({"metadata","stability","item","queue"}) do
        if run.boundaries[kind] then append("deadline_seconds/"..kind,run.boundaries[kind]) end
    end
    for index,row in ipairs(run.trace) do append("trace/"..index,row) end
    for index,row in ipairs(run.calls) do append("api_elapsed_seconds/"..index,row) end
    for index,row in ipairs(run.callbacks) do append("callback_elapsed_seconds/"..index,row) end
    for index,row in ipairs(run.cleanupCalls) do append("cleanup_api/"..index,row) end
    for _,row in ipairs(run.errors) do append("error",row) end
    return table.concat(lines,"\n")
end

local panel
local function openPanel()
    if panel then panel:Show();return end
    local getClock=GetTimePreciseSec
    local endpoint={session=("%.0f/%.6f"):format(time(),getClock and getClock() or 0),owner={}}
    local port=portFor(endpoint)
    local driver=addon.newPassiveDriver(port)
    local de=GetLocale()=="deDE"
    local function label(a,b) return de and a or b end
    panel=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
    panel:SetSize(610,470)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel.TitleText:SetText("CraftDeja · Forever AH Phase 1")
    local status=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    status:SetPoint("TOPLEFT",16,-36)
    status:SetWidth(578)
    status:SetJustifyH("LEFT")
    local function refresh(note)
        local state,cleanup=driver.status()
        status:SetText((note and note.."  |  " or "")..state..(cleanup and " / "..cleanup or ""))
    end
    local scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",16,-169)
    scroll:SetPoint("BOTTOMRIGHT",-33,16)
    local text=CreateFrame("EditBox",nil,scroll)
    text:SetFontObject(ChatFontNormal)
    text:SetMultiLine(true)
    text:SetAutoFocus(false)
    text:SetWidth(547)
    text:SetHeight(280)
    scroll:SetScrollChild(text)
    local function button(i,caption,action)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetSize(183,22)
        b:SetPoint("TOPLEFT",16+((i-1)%3)*194,-64-math.floor((i-1)/3)*31)
        b:SetText(caption)
        b:SetScript("OnClick",action)
    end
    local function start(mode)
        local _,reason=driver.start(mode)
        refresh(reason)
    end
    button(1,label("Passiv starten","Start passive"),function()start("observe")end)
    button(2,label("Uhr beobachten","Observe clock"),function()start("clock")end)
    button(3,label("Bereitschaft lesen","Read readiness"),function()driver.readiness();refresh()end)
    button(4,label("Zweiten Besitzer prüfen","Check second owner"),function()
        refresh(driver.checkContender())
    end)
    button(5,label("Übergabe prüfen","Check handoff"),function()driver.handoff();refresh()end)
    button(6,label("Besitz entziehen","Revoke ownership"),function()
        if driver.bindingCheck() then endpoint.owner={};driver.bindingCheck() end
        refresh()
    end)
    button(7,label("Stopp","Stop"),function()driver.stop();refresh()end)
    button(8,label("Nachlauf messen","Sample after end"),function()driver.markTail();refresh()end)
    button(9,label("Bericht anzeigen","Show report"),function()
        local result=driver.result()
        if result then text:SetText(reportText(result));text:SetFocus();text:HighlightText() end
        refresh()
    end)
    refresh()
end
SLASH_CDJAHPHASEONE1="/cdj-ahphase1"
SlashCmdList.CDJAHPHASEONE=openPanel
