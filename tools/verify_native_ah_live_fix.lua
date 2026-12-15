-- SPDX-License-Identifier: MIT
-- Lua 5.1, from the candidate worktree. Arguments: Build 71139 Shared UI and Alpha.5 source snapshot.
local ui,baseline=assert(arg[1]),assert(arg[2])
local function read(path)
    local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s
end
local s=read("tools/verify_native_ah_02c_fix_2.lua")
local chunk=assert(loadstring(s:sub(1,assert(s:find("local before,after",1,true))-1).."\nreturn new,old,key,tier"))
setfenv(chunk,setmetatable({arg={ui,baseline,"."}},{__index=_G}))
local new,old,key,tier=chunk()
local function liveKey()
    local k=key(2840)
    k.itemLevel=10
    return k
end
local function live(build)
    local c=build()
    local env=getfenv(c.app.nativeAHCommand)
    local original=env.AuctionHouseFrame
    local buy={}
    env.AuctionHouseFrameDisplayMode.Buy=buy
    original.GetDisplayMode=function()return buy end
    c.app.lang=function()return "de" end
    c.api.MakeItemKey=function(id,level,suffix,pet)
        assert(id==2840 and level==0 and suffix==0 and pet==0)
        return liveKey()
    end
    c.api.GetItemKeyInfo=function(k)assert(k.itemLevel==10);return {isCommodity=true}end
        c.api.SendSearchQuery=function(k,...)
        assert(k.itemLevel==10 and k.itemID==2840 and k.itemSuffix==0 and k.battlePetSpeciesID==0)
        -- The historical fixture hard-codes level zero inside its mock. Count directly here.
        c.sends=c.sends+1;c.sentKey=k
    end
    return c,env
end
local NewResults="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local Updated="COMMODITY_SEARCH_RESULTS_UPDATED"
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local price="COMMODITY_PRICE_UPDATED"
local function data(c,own)
    c.full=true;c.rows={tier(91,182,4)}
    c.rows[1].numOwnerItems=own or 0
    c.rows[1].containsOwnerItem=(own or 0)>0
    c.emit(NewResults,liveKey());c.emit(Updated,2840);c.advance(0)
end
do
    local c=live(old);c.query();c.advance(2)
    assert(c.sends==0 and c.chat[1]:find("Schnittstelle oder Daten fehlen",1,true) and not c.attempt())
    c=live(new);c.query();assert(c.app.character.nativeAHActiveStart.phase=="armed")
    c.advance(2);assert(c.sends==1 and c.sentKey.itemLevel==10)
    data(c);assert(c.report().requestKey=="2840/10/0/0" and c.report().attribution=="unverified")
    local a=c.app.character.nativeAHActiveStart
    assert(a.sent and a.outcome=="done" and a.requestedItemID==2840 and a.itemKey.itemLevel==10)
    print("Forever 71139 fixture: Alpha.5 refuses without send; Alpha.6 sends exact 2840/10/0/0 once and records matching diagnostic")
end
local cases=0
local function reject(check,inject,target,expectedError,raw)
    local c,e=live(new)
    local saved=c.app.character
    local oldReport={requestKey="OLD_REPORT"}
    saved.nativeAHActiveTrace={schema=1,report=oldReport}
    inject(c,e)
    c.app.nativeAHCommand(raw or "query 2840")
    local subject=c.app.character or c.app.saved
    local a=assert(subject.nativeAHActiveStart,check)
    assert(a.phase=="refused" and a.sent==false and type(a.at)=="number" and type(a.endedAt)=="number",check)
    assert(a.failure and a.failure.check==check,check.." -> "..tostring(a.failure and a.failure.check))
    assert(a.failure.expected~=nil and a.failure.actualType and (not target or a.failure.target==target),check)
    assert(not expectedError or (a.failure.error and a.failure.error:find(expectedError,1,true)),check)
    assert(c.sends==0 and c.more==0 and (not c.app.character or not c.attempt()),check)
    if saved.nativeAHActiveTrace.schema==1 then assert(saved.nativeAHActiveTrace.report==oldReport) end
    c.chat={};c.app.nativeAHCommand("log active")
    assert(table.concat(c.chat," "):find(check,1,true))
    c.chat={};c.app.nativeAHCommand("show active")
    local out=table.concat(c.chat," ")
    assert(out:find("sent=false",1,true) and not out:find("OLD_REPORT",1,true),check)
    cases=cases+1
end
reject("command.itemID",function()end,nil,nil,"query 2770")
reject("CraftDeja.character",function(c)c.app.character=nil;c.app.saved={}end)
reject("shopping.open",function(c)c.app.shopping.open=false end)
reject("AuctionHouseFrame",function(_,e)e.AuctionHouseFrame=nil end)
reject("AuctionHouseFrame.IsShown",function(_,e)e.AuctionHouseFrame.IsShown=function()return false end end)
reject("AuctionHouseFrame.IsShown",function(_,e)e.AuctionHouseFrame.IsShown=function()error("visibility error")end end,nil,"visibility error")
reject("C_AddOns.IsAddOnLoaded",function(_,e)e.C_AddOns=nil end)
for _,name in ipairs({"Auctionator","TradeSkillMaster"}) do
    reject("C_AddOns.IsAddOnLoaded",function(_,e)e.C_AddOns.IsAddOnLoaded=function(n)return n==name end end,name)
end
reject("C_AddOns.IsAddOnLoaded",function(_,e)e.C_AddOns.IsAddOnLoaded=function()error("load query error")end end,"Auctionator","load query error")
reject("InCombatLockdown",function(_,e)e.InCombatLockdown=function()return true end end)
for _,name in ipairs({"craftRefreshBusy","hasRecipeAHOffers","shoppingFresh"}) do
    reject(name,function(c)c.app[name]=function()return true end end)
end
for _,name in ipairs({"nativeCraftHandoff","mailOpen"}) do reject(name,function(c)c.app[name]=true end) end
for _,name in ipairs({"started","pendingScan"}) do reject("shopping."..name,function(c)c.app.shopping[name]=true end) end
for _,status in ipairs({"pending","quoted","uncertain"}) do
    reject("ahPurchase.transaction.status",function(c)c.app.character.ahPurchase={transaction={status=status}}end)
end
reject("AuctionHouseFrameDisplayMode.Buy",function(_,e)e.AuctionHouseFrameDisplayMode=nil end)
reject("AuctionHouseFrame.GetDisplayMode",function(_,e)e.AuctionHouseFrame.GetDisplayMode=function()return {}end end)
reject("BrowseResultsFrame",function(_,e)e.AuctionHouseFrame.BrowseResultsFrame=nil end)
reject("BrowseResultsFrame.GetNumBrowseResults",function(c)c.browse.browseResults={{}}end)
reject("BrowseResultsFrame.searchStarted",function(c)c.browse.searchStarted=true end)
reject("vendorPurchase.pending",function(c)c.app.vendorPurchase.pending=true end)
reject("C_AuctionHouse.HasFullBidResults",function(c)c.bidsFull=false end)
reject("C_AuctionHouse.HasFullBidResults",function(c)c.api.HasFullBidResults=function()error("bid getter")end end,nil,"bid getter")
reject("SavedVariables.schema",function(c)c.app.character.nativeAHActiveTrace={schema=12}end)
reject("C_Timer.NewTimer",function(_,e)e.C_Timer.NewTimer=nil end)
reject("hooksecurefunc",function(_,e)e.hooksecurefunc=false end)
reject("Enum.AuctionHouseSortOrder.Price",function(_,e)e.Enum.AuctionHouseSortOrder.Price=nil end)
local dependencies={
    "MakeItemKey","GetItemKeyInfo","HasSearchResults","SendSearchQuery",
    "IsThrottledMessageSystemReady","GetBrowseResults","HasFullBrowseResults",
    "GetNumItemSearchResults","HasFullItemSearchResults","GetItemSearchResultsQuantity","GetItemSearchResultInfo",
    "GetNumCommoditySearchResults","HasFullCommoditySearchResults","GetCommoditySearchResultsQuantity","GetCommoditySearchResultInfo"
}
for _,name in ipairs(dependencies) do reject("C_AuctionHouse."..name,function(c)c.api[name]=nil end) end
reject("C_AuctionHouse.MakeItemKey",function(c)c.api.MakeItemKey=function()error("key exception")end end,nil,"key exception")
reject("ItemKey",function(c)c.api.MakeItemKey=function()return nil end end,"C_AuctionHouse.MakeItemKey")
for _,field in ipairs({"itemID","itemLevel","itemSuffix","battlePetSpeciesID"}) do
    reject("ItemKey."..field,function(c)c.api.MakeItemKey=function()local k=liveKey();k[field]=nil;return k end end,"C_AuctionHouse.MakeItemKey")
end
reject("ItemKey.itemID",function(c)c.api.MakeItemKey=function()return key(2770)end end,"C_AuctionHouse.MakeItemKey")
reject("C_AuctionHouse.GetItemKeyInfo",function(c)c.api.GetItemKeyInfo=function()return nil end end)
reject("C_AuctionHouse.GetItemKeyInfo",function(c)c.api.GetItemKeyInfo=function()error("metadata exception")end end,nil,"metadata exception")
reject("C_AuctionHouse.GetItemKeyInfo.isCommodity",function(c)c.api.GetItemKeyInfo=function()return {isCommodity="true"}end end)
reject("C_AuctionHouse.IsThrottledMessageSystemReady",function(c)c.ready=false end)
for name,value in pairs({HasSearchResults=true,GetNumCommoditySearchResults=1,GetCommoditySearchResultsQuantity=1,HasFullCommoditySearchResults=true}) do
    reject("C_AuctionHouse."..name,function(c)c.api[name]=function()return value end end)
end
reject("C_AuctionHouse.HasSearchResults",function(c)c.api.HasSearchResults=function()error("cache exception")end end,nil,"cache exception")
reject("AH.context",function(_,e)e.GetRealmName=function()error("context exception")end end,nil,"context exception")
reject("CreateFrame",function(_,e)e.CreateFrame=function()error("frame exception")end end,nil,"frame exception")
reject("Frame.SetScript",function(_,e)local create=e.CreateFrame;e.CreateFrame=function(...)local f=create(...);f.SetScript=function()error("script exception")end;return f end end,nil,"script exception")
reject("RegisterEvent",function(c)c.rejectEvent="BIDS_UPDATED" end,"BIDS_UPDATED")
for _,operation in ipairs({"RegisterEvent","RegisterUnitEvent"}) do
    local event=operation=="RegisterEvent" and "AUCTION_HOUSE_CLOSED" or "UNIT_SPELLCAST_START"
    for _,mode in ipairs({"nil","false","error","number"}) do
        reject(operation,function(_,e)local create=e.CreateFrame;e.CreateFrame=function(...)
            local f=create(...);local register=f[operation]
            f[operation]=function(self,n,...)
                if n~=event then return register(self,n,...) end
                if mode=="error" then error("registration exception") end
                if mode=="number" then return 1 end
                if mode=="false" then return false end
            end
            return f
        end end,event,mode=="error" and "registration exception" or nil)
    end
end
for _,space in ipairs({"AH","TokenPublic","TokenUI"}) do
    local labels={AH="SendSearchQuery",TokenPublic="C_WowTokenPublic.BuyToken",TokenUI="C_WowTokenUI.StartTokenSell"}
    reject("hooksecurefunc",function(c,e)
        e.C_WowTokenPublic={BuyToken=function()end}
        e.C_WowTokenUI={StartTokenSell=function()end}
        local hook=e.hooksecurefunc
        local chosen=space=="AH" and c.api or (space=="TokenUI" and e.C_WowTokenUI or e.C_WowTokenPublic)
        e.hooksecurefunc=function(obj,n,fn)
            if chosen==obj and n==labels[space]:match("[^.]+$") then error("hook exception") end
            return hook(obj,n,fn)
        end
    end,labels[space],"hook exception")
end
for _,delay in ipairs({20,2}) do
    reject("C_Timer.NewTimer",function(_,e)local timer=e.C_Timer.NewTimer;e.C_Timer.NewTimer=function(t,fn)
        if t==delay then error("timer exception") end
        return timer(t,fn)
    end end,nil,"timer exception")
end
print(cases.." refusal cases: named persisted reason, expected/actual, target/exception where applicable, sent=false and old report hidden")
do
    local c,e=live(new)
    c.query()
    c.query();assert(c.app.character.nativeAHActiveStart.failure.check=="probe.state")
    c.advance(2);assert(c.sends==1 and c.app.character.nativeAHActiveStart.sent==false)
    c.app.nativeAHCommand("stop")
    c.query();assert(c.app.character.nativeAHActiveStart.failure.check=="session.sent" and c.sends==1)
    c,e=live(new);c.query();c.api.SendSearchQuery=nil;c.advance(2)
    assert(c.app.character.nativeAHActiveStart.sent==false and c.app.character.nativeAHActiveStart.failure.check=="C_AuctionHouse.SendSearchQuery")
end
do
    local c,e=live(new);local tokenCalls=0
    e.C_WowTokenUI={StartTokenSell=function()tokenCalls=tokenCalls+1 end}
    c.query();e.C_WowTokenUI.StartTokenSell("mock-guid");c.advance(2)
    assert(tokenCalls==1 and c.sends==0 and c.attempt().ended.signal=="C_WowTokenUI.StartTokenSell")
    c=live(new);c.query();c.advance(2);c.emit(price,183,732)
    local a=c.attempt();assert(a.ended.signal==price and a.ended.identity==nil and a.signalCounts[price]==1)
    c=live(new);c.query();c.advance(2);c.full=true;c.rows={tier(91,182,4)}
    c.rows[1].numOwnerItems=1;c.rows[1].containsOwnerItem=true;c.rows[1].totalNumberOfOwners=0
    c.emit(NewResults,liveKey());c.emit(Updated,2840);c.advance(0)
    assert(c.report().sample[1].sellerCount==0 and c.report().attribution=="unverified")
    print("A51 token call yields; A52 price is not an ID; A53 seller coverage stays unverified; A54 prior success hidden after refusal")
end

local function median(build)
    local times={}
    for i=1,7 do
        local c=build();c.query();c.advance(2)
        local before=#c.chat
        local t=os.clock()
        for _=1,10000 do c.emit(ready) end
        times[i]=(os.clock()-t)*1000
        assert(#c.chat==before and c.sends==1)
    end
    table.sort(times)
    return times[4]
end
local idle=new();assert(#idle.timers==0 and idle.sends==0 and not idle.emit(ready))
local a,b=median(old),median(new)
print(("Synthetic Ready burst, 10,000 signals, median of 7: Alpha.5 %.1f ms; Alpha.6 %.1f ms; both zero chat; idle zero timers/sends"):format(a,b))
