-- AH-NATIVE-02C review only. Lua 5.1, from the feature worktree.
-- Argument 1 is the extracted build-71139 Blizzard_AuctionHouseUI/Shared folder.
-- Only mock C APIs are available to these modules. No game process is used.
local ui = assert(arg[1], "expected the build-71139 Shared UI folder")
local item = 2840
local signal = "AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local detail = "COMMODITY_SEARCH_RESULTS_UPDATED"
local ready = "AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local function key(id)
    return {itemID=id,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0}
end
local function tier(id,price,quantity)
    return {itemID=item,auctionID=id,unitPrice=price,quantity=quantity,numOwnerItems=0,
        containsOwnerItem=false,containsAccountItem=false}
end
local function noop() end
local function fixture()
    local c={now=100,timers={},rows={},full=false,ready=true,sends=0,more=0,reads=0,chat={}}
    local app={character={},characterKey="test",shopping={open=true,epoch=1},vendorPurchase={},
        words={en={},de={}},lang=function() return "en" end,craftRefreshBusy=noop,hasRecipeAHOffers=noop,
        shoppingFresh=function() return c.shoppingFresh end,caption=function(id) return id end,
        purchasePending=noop,purchaseBudget=function(_,_,n)return n end}
    local env=setmetatable({}, {__index=_G})
    local api={}
    env.C_AuctionHouse=api
    env.print=function(...) local s={};for i=1,select("#",...) do s[i]=tostring(select(i,...)) end
        c.chat[#c.chat+1]=table.concat(s," ") end
    env.GetTime=function()return c.now end
    env.time=function()return 100000+math.floor(c.now) end
    env.UnitFactionGroup=function()return "Horde" end
    env.GetRealZoneText=function()return "City" end
    env.GetRealmName=function()return "Realm" end
    env.InCombatLockdown=noop
    env.C_AddOns={IsAddOnLoaded=noop}
    env.Enum={AuctionHouseSortOrder={Price=0}}
    env.AuctionHouseFrameDisplayMode={Buy=1}
    env.CreateFromMixins=function()return {} end
    env.CreateIndexRangeDataProvider=function(n)return n end
    env.ScrollBoxConstants={RetainScrollPosition=1}
    local function loadModule(path)
        setfenv(assert(loadfile(path)),env)("CraftDeja",app)
    end
    loadModule(ui.."/Blizzard_AuctionHouseItemList.lua")
    loadModule(ui.."/Blizzard_AuctionHouseBrowseResultsFrame.lua")
    local browse=setmetatable({browseResults={}}, {__index=env.AuctionHouseBrowseResultsFrameMixin})
    browse.ItemList=setmetatable({isInitialized=true,IsShown=function()return true end,SetState=noop,
        searchStartedFunc=function()return browse.searchStarted end,
        getNumEntries=function()return #browse.browseResults end,
        ScrollBox={ScrollToBegin=noop,SetDataProvider=noop,GetDataIndexEnd=function()return 1 end}},
        {__index=env.AuctionHouseItemListMixin})
    env.AuctionHouseFrame={IsShown=function()return true end,GetDisplayMode=function()return 1 end,BrowseResultsFrame=browse}
    api.GetBrowseResults=function()return c.browseRows or {} end
    api.HasFullBrowseResults=function()return false end
    api.RequestMoreBrowseResults=function()c.more=c.more+1 end
    api.MakeItemKey=key
    api.GetItemKeyInfo=function(k)return {isCommodity=k.itemID==item} end
    api.HasSearchResults=function()return #c.rows>0 end
    api.GetNumCommoditySearchResults=function()return #c.rows end
    api.HasFullCommoditySearchResults=function()return c.full end
    api.GetCommoditySearchResultsQuantity=function()local n=0;for _,r in ipairs(c.rows)do n=n+r.quantity end;return n end
    api.GetCommoditySearchResultInfo=function(_,i)c.reads=c.reads+1;return c.rows[i] end
    api.GetNumItemSearchResults=api.GetNumCommoditySearchResults
    api.HasFullItemSearchResults=api.HasFullCommoditySearchResults
    api.GetItemSearchResultsQuantity=api.GetCommoditySearchResultsQuantity
    api.GetItemSearchResultInfo=api.GetCommoditySearchResultInfo
    api.IsThrottledMessageSystemReady=function()if c.throwReady then error("ready")end;return c.ready end
    api.SendSearchQuery=function(k,sorts,split,lo,hi)
        if c.passive then return end
        assert(k.itemID==item and k.itemLevel==0 and k.itemSuffix==0 and k.battlePetSpeciesID==0)
        assert(#sorts==1 and sorts[1].sortOrder==env.Enum.AuctionHouseSortOrder.Price and sorts[1].reverseSort==false)
        assert(split==true and lo==0 and hi==0);c.sends=c.sends+1
        if c.throwSend then error("mock send") end
    end
    env.hooksecurefunc=function(obj,name,hook)local raw=obj[name];obj[name]=function(...)raw(...);hook(...)end end
    env.CreateFrame=function()return {
        SetScript=function(_,_,fn)c.listener=fn end,RegisterEvent=function()return true end,
        RegisterUnitEvent=function()return true end,UnregisterAllEvents=noop} end
    env.C_Timer={NewTimer=function(delay,fn)
        local t={due=c.now+delay,fn=fn,Cancel=function(self) self.off=true end}
        c.timers[#c.timers+1]=t;return t
    end}
    function c.advance(dt)
        c.now=c.now+dt
        local i=1
        while i<=#c.timers do
            local t=c.timers[i];i=i+1
            if t.due<=c.now and not t.off then t.off=true;t.fn() end
        end
    end
    loadModule("src/Start.lua")
    app.lang=function()return "en" end
    loadModule("src/AuctionBridge.lua")
    loadModule("src/NativeAHProbe.lua")
    loadModule("src/NativeAHClient.lua")
    c.app,c.api,c.browse=app,api,browse
    function c.query()app.nativeAHCommand("query 2840")end
    function c.event(e,...)c.listener(nil,e,...)end
    function c.data(rows)c.rows=rows;c.full=true;c.event(signal,key(item));c.event(detail,item);c.advance(0)end
    function c.report()return app.character.nativeAHActiveTrace and app.character.nativeAHActiveTrace.report end
    return c
end
local function sent()
    local c=fixture();c.query();c.advance(2);assert(c.sends==1);return c
end
do
    local c=fixture()
    c.browse:OnBrowseSearchStarted()
    c.query();c.now=101.8;c.ready=false
    for _,suffix in ipairs({"QUEUED","SENT","RESPONSE_RECEIVED"}) do
        c.event("AUCTION_HOUSE_THROTTLED_MESSAGE_"..suffix)
    end
    c.ready=true;c.event(ready);c.advance(0.21)
    assert(c.sends==1 and c.browse.searchStarted and #c.browse.browseResults==0)
    print("C01 prior Blizzard search plus pre-send throttle traffic: sends=1")
end
do
    local c=sent();c.browseRows={{itemKey=key(item)}}
    c.browse:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    c.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED");c.query()
    assert(c.sends==1 and c.more==1 and #c.browse.browseResults==1 and not c.report())
    print("71139 default list handler, partial singleton: scanner=1, UI RequestMore=1, list=1")
end
do
    local c=sent();c.app.nativeAHCommand("stop");c.shoppingFresh=true
    local plan={rows={{id=item,buy=2},{id=2770,buy=4}}}
    local offer=c.app.ahBuyStatus(plan)
    assert(offer.disabled and offer.body==c.app.caption("ah_experiment_isolated") and not c.app.nativeAHExperimentalCommodity(2770))
    print("C02 mixed purchase plan: first copper row blocks following ore")
end
do
    local c=sent();local r=tier(91,182,4)
    r.containsAccountItem="false";r.containsOwnerItem=nil;c.data({r})
    assert(c.report().sample[1].containsAccount=="false" and c.report().sample[1].containsOwner==nil)
    print("C03 malformed ownership accepted: string false and missing owner")
end
do
    local c=sent()
    for i=1,30 do c.event(ready) end
    c.event("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
    c.chat={};c.app.nativeAHCommand("log")
    local s=table.concat(c.chat,"\n");assert(#c.chat==24 and not s:find("MESSAGE_DROPPED") and not s:find("One query armed"))
    print("C04 saved in-memory log: 24 records, no quiet or drop name")
end
do
    local c=sent();c.ready=false;c.data({tier(91,182,4)})
    assert(not c.report());c.rows[1].unitPrice=999;c.now=c.now+7;c.ready=true;c.event(ready)
    local r=assert(c.report())
    assert(r.sample[1].price==182 and r.observedAt==r.readEndedAt and r.publishedAt-r.readEndedAt==7)
    assert(r.itemID==item and r.requestKey=="2840/0/0/0" and r.attribution=="unverified" and r.freshness=="unverified")
    print("late same-key pair accepted only as diagnostic; settling preserves earlier price/time")
end
do
    local c=sent();c.ready=false;c.data({tier(1,182,1)});c.throwReady=true
    assert(pcall(c.event,ready) and not c.report())
    c.app.nativeAHCommand("status");assert(c.chat[#c.chat]:find("Could not read"))
    print("D04 throwing Ready getter: handled, no publication")
end
do
    local c=fixture();c.app.nativeAHCommand("start")
    c.app.nativeAHCommand("stop");c.query();c.throwSend=true;c.advance(2)
    c.event("AUCTION_HOUSE_CLOSED");c.event("AUCTION_HOUSE_SHOW");c.app.nativeAHCommand("stop")
    c.app.nativeAHCommand("start");c.app.nativeAHCommand("stop")
    c.query();assert(c.sends==1 and not c.report() and c.app.nativeAHExperimentalCommodity(item))
    print("passive first, throw on active send, close/open and retry: sends=1")
end
do
    local c=sent();local rows={}
    for i=1,128 do rows[i]=tier(i,100+math.floor(i/2),2) end
    rows[1].numOwnerItems=1;rows[1].containsOwnerItem=true;c.data(rows)
    local r=assert(c.report());assert(r.count==128 and #r.sample==128 and r.quantity==256 and c.reads==256)
    c.chat={};c.app.nativeAHCommand("show active");assert(#c.chat==16)
    print("boundary: 128 records, 256 row reads, 12 displayed, 256 total units")
end

-- These inputs independently exercise the four previous review findings and
-- the active cache boundaries through the command adapter.
for _,settling in ipairs({false,true}) do
    local c=fixture();c.passive=true;c.app.nativeAHCommand("start")
    local k=key(16252);c.api.SendSearchQuery(k)
    c.full=true;c.rows={{itemKey=k,auctionID=11,buyoutAmount=3300,quantity=2}}
    c.ready=not settling;c.event("ITEM_SEARCH_RESULTS_UPDATED",k)
    if settling then c.advance(0) end
    c.event("ITEM_SEARCH_RESULTS_UPDATED",k,11);c.advance(0);c.ready=true;c.event(ready)
    local r=assert(c.app.character.nativeAHTrace.report)
    assert(r.kind=="item" and r.observedKey=="16252/0/0/0" and not c.report())
end
print("D01 passive item selection during reading and settling: both commit")
do
    local c=fixture();c.passive=true;c.app.nativeAHCommand("start")
    local k=key(item);k.itemSuffix=77;c.api.SendSearchQuery(k)
    c.rows={tier(91,182,4)};c.full=true;c.event("ITEM_SEARCH_RESULTS_UPDATED",k)
    assert(c.reads==0);c.event(detail,item);c.advance(0)
    local r=assert(c.app.character.nativeAHTrace.report)
    assert(r.itemID==item and not r.observedKey and r.requestKey=="2840/0/77/0")
    print("D03 variant separately labelled; incorrect result type ignored")
end
do
    local c=sent();c.event(detail,item);c.event(signal,key(item));c.advance(0)
    assert(not c.report() and c.reads==0)
    c.rows={tier(7,180,4)};c.full=true;c.event(detail,item);c.advance(0)
    assert(c.report().quantity==4 and c.sends==1)
    local t=sent();t.now=120;t.data({tier(9,999,2)});assert(not t.report() and t.sends==1)
    local e=sent();e.data({});assert(not e.report() and e.reads==0)
    print("partial then complete, exact deadline and full empty: conservative handling")
end
do
    local c=sent()
    -- Change a field between chunks by advancing just the first scheduled read.
    c.full=true;c.rows={tier(9,181,4)};c.event(detail,item);c.event(signal,key(item))
    local first=c.timers[#c.timers];assert(first.due==c.now);first.off=true;first.fn()
    c.rows[1].unitPrice=999;c.advance(0);assert(not c.report() and c.reads==2)
    print("price changed between passes at fixed quantity and count: no report")
end

do
    local c=sent()
    -- Two real cache states in the fixture, (101,101) and (202,202).
    -- The reported pair (101,202) never existed in either state.
    for i=1,41 do c.rows[i]=tier(i,101,1) end
    c.full=true;c.event(detail,item);c.event(signal,key(item))
    local function stepWith(price)
        c.rows[1].unitPrice=price;c.rows[41].unitPrice=price
        local t=c.timers[#c.timers];assert(not t.off and t.due==c.now)
        t.off=true;t.fn()
    end
    stepWith(101);stepWith(202);stepWith(101);stepWith(202)
    local r=assert(c.report())
    assert(r.sample[1].price==101 and r.sample[41].price==202 and r.freshness=="unverified")
    print("two-pass ABA at 40/41 boundary: mixed observation remains unverified")
end
