-- SPDX-License-Identifier: MIT
-- Lua 5.1. Arguments: baseline source directory, candidate source directory,
-- Build 71139 Blizzard_AuctionHouseUI/Shared extraction.
local oldDir,newDir,blizzard=assert(arg[1]),assert(arg[2]),assert(arg[3])
local function read(path)
    local f=assert(io.open(path,"rb"))
    local s=f:read("*a");f:close()
    return s:gsub("\r\n","\n")
end
local function section(path,qualified)
    local s=read(blizzard.."/"..path)
    local a=assert(s:find("function "..qualified.."(",1,true),qualified)
    local _,b=assert(s:find("\nend\n",a,true))
    return s:sub(a,b)
end
local function key(id)
    return {itemID=id,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0}
end
local function row(id,q)
    return {itemKey=key(id),minPrice=12,totalQuantity=q or 4}
end
local function create(dir,legacy,quiet)
    local c={now=100,ready=true,full=true,rows={row(2840)},q=0,timers={},sends=0,guards=0}
    local app={try=function(f,...)
        if type(f)=="function" then local ok,x=pcall(f,...);if ok then return x end end
    end}
    local api={
        IsThrottledMessageSystemReady=function()return c.ready end,
        GetBrowseResults=function()return c.rows end,HasFullBrowseResults=function()return c.full end,
        GetNumCommoditySearchResults=function()return #c.rows end,HasFullCommoditySearchResults=function()return c.full end,
        GetCommoditySearchResultsQuantity=function()return c.q end,
        GetCommoditySearchResultInfo=function(_,i)return c.rows[i] end,
        GetNumItemSearchResults=function()return #c.rows end,HasFullItemSearchResults=function()return c.full end,
        GetItemSearchResultsQuantity=function()return c.q end,GetItemSearchResultInfo=function(_,i)return c.rows[i] end
    }
    api.SendBrowseQuery=function(q)c.sends=c.sends+1;c.p.outbound("SendBrowseQuery",q) end
    api.SendSearchQuery=function(k)c.sends=c.sends+1;c.p.outbound("SendSearchQuery",k) end
    api.RequestMoreBrowseResults=function()c.more=(c.more or 0)+1;c.p.outbound("RequestMoreBrowseResults") end
    assert(loadfile(dir.."/NativeAHProbe.lua"))("CraftDeja",app)
    c.p=app.newNativeAHProbe({
        api=api,now=function()return c.now end,wall=function()return 1000 end,
        blocked=function()c.guards=c.guards+1 end,context=function()return "market" end,market=function()return "market" end,isCommodity=function(k)return k.itemID==2840 end,
        instant=function(id)return id,nil,nil,nil,nil,7,1 end,
        listen=function()return true end,notify=function()end,commit=function(x)c.saved=x end,
        timer=function(delay,fn)
            local t={delay=delay,fn=fn,Cancel=function(self) self.off=true end}
            c.timers[#c.timers+1]=t
            return t
        end
    })
    local scope={label="class 7",kind="browse",filters={{classID=7}}}
    c.arm=function(k,kind,scopes)
        if legacy then
            local ok=c.p.start(scopes or {k and {kind=kind or "item",key=key(k),label=tostring(k)} or scope},k and "detail" or "categories")
            if ok then c.timers[#c.timers].fn() end
            return ok
        end
        local ok=c.p.start()
        if ok and quiet then
            if k then api.SendSearchQuery(key(k)) else api.SendBrowseQuery({searchString="",itemClassFilters=scope.filters}) end
        end
        return ok
    end
    c.flush=function()
        for _,t in ipairs(c.timers) do
            if t.delay==0 and not t.off and not t.ran then t.ran=true;t.fn() end
        end
    end
    c.browse=function()c.p.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED");c.flush() end
    return c,api
end

local function uiFixture(api)
    local listFile="Blizzard_AuctionHouseBrowseResultsFrame.lua"
    local buyFile="Blizzard_AuctionHouseItemBuyFrame.lua"
    local frameFile="Blizzard_AuctionHouseFrame.lua"
    local browseCode=section(listFile,"AuctionHouseBrowseResultsFrameMixin:OnEvent")
        ..section(listFile,"AuctionHouseBrowseResultsFrameMixin:UpdateBrowseResults")
        ..section(listFile,"AuctionHouseBrowseResultsFrameMixin:GetNumBrowseResults")
    local code=browseCode..section(frameFile,"AuctionHouseFrameMixin:SendBrowseQueryInternal")
        ..section(buyFile,"AuctionHouseItemBuyFrameMixin:OnEvent")
    local env=setmetatable({
        C_AuctionHouse=api,AuctionHouseBrowseResultsFrameMixin={},AuctionHouseFrameMixin={},AuctionHouseItemBuyFrameMixin={},
        BROWSE_SCROLL_OFFSET_REFRESH_THRESHOLD=tonumber(read(blizzard.."/"..listFile):match("local BROWSE_SCROLL_OFFSET_REFRESH_THRESHOLD = (%d+)")),
        AuctionHouseFrameDisplayMode={Buy=1},AuctionHouseSearchContext={AllFavorites=99},
        AreSortTypesLoaded=function()return true end,GetSortTypes=function()return {} end
    },{__index=_G})
    setfenv(assert(loadstring(code,"Build 71139 methods")),env)()
    local browse=setmetatable({browseResults={row(16252)},ItemList={
        SetRefreshCallback=function(self,fn)self.refresh=fn end,Reset=function()end,DirtyScrollFrame=function()end}},
        {__index=env.AuctionHouseBrowseResultsFrameMixin})
    local categories={IsWoWTokenCategorySelected=function()return false end,GetCategoryFilterData=function()return {{classID=9}} end}
    local frame=setmetatable({activeSearches={},GetCategoriesList=function()return categories end,SetDisplayMode=function()end},
        {__index=env.AuctionHouseFrameMixin})
    return browse,frame,env.AuctionHouseItemBuyFrameMixin
end
local function adapterChecks(dir)
    local c={clock=100,sends=0,registered={},timers={},amount=0}
    local app={words={de={},en={}},character={},characterKey="test",shopping={open=true},
        lang=function()return "en" end,craftRefreshBusy=function()return false end,
        shoppingFresh=function()return false end,purchasePending=function()end,
        flowLog=function()end,refreshNextStep=function()end,
        addConfirmedMaterial=function(_,n)c.amount=c.amount+n end,
        try=function(f,...)
            if type(f)=="function" then local ok,x=pcall(f,...);if ok then return x end end
        end}
    local api={IsThrottledMessageSystemReady=function()return true end,MakeItemKey=key,
        GetItemKeyInfo=function()return {isCommodity=false} end,
        GetBrowseResults=function()return {row(2840)} end,HasFullBrowseResults=function()return true end,
        GetNumItemSearchResults=function()return 1 end,HasFullItemSearchResults=function()return true end,
        GetItemSearchResultsQuantity=function()return 1 end,
        GetItemSearchResultInfo=function(k)return {itemKey=k,auctionID=21,quantity=1,buyoutAmount=30} end,
        GetNumCommoditySearchResults=function()return 0 end,HasFullCommoditySearchResults=function()return true end,
        GetCommoditySearchResultsQuantity=function()return 0 end,GetCommoditySearchResultInfo=function()end}
    api.SendBrowseQuery=function()c.sends=c.sends+1 end
    api.SendSearchQuery=function(k)
        c.sends=c.sends+1
        c.procurement(nil,"ITEM_SEARCH_RESULTS_UPDATED",k)
    end
    local safeFrame={GetDisplayMode=function()return 1 end,IsShown=function()return true end}
    local env=setmetatable({
        print=function()end,C_AuctionHouse=api,AuctionHouseFrame=safeFrame,AuctionHouseFrameDisplayMode={Buy=1},
        C_AddOns={IsAddOnLoaded=function()return false end},
        C_Item={GetItemInfoInstant=function(id)return id,nil,nil,nil,nil,7,1 end},
        C_Timer={NewTimer=function(delay,fn)
            c.timers[#c.timers+1]=fn
            return {Cancel=function()end}
        end},
        GetTime=function()return c.clock end,time=function()return 1000 end,
        InCombatLockdown=function()return false end,
        GetRealmName=function()return "Realm" end,UnitFactionGroup=function()return "Horde" end,GetRealZoneText=function()return "City" end,
        hooksecurefunc=function(obj,name,hook)local raw=obj[name];obj[name]=function(...)raw(...);hook(...)end end,
        CreateFrame=function()
            local f={}
            function f:SetScript(_,fn)
                if not c.procurement then c.procurement=fn else c.trace=fn end
            end
            function f:RegisterEvent(event)
                if event==c.fail then return false end
                c.registered[event]=true;return true
            end
            f.RegisterUnitEvent=f.RegisterEvent
            function f:UnregisterAllEvents()c.registered={} end
            return f
        end
    },{__index=_G})
    for _,name in ipairs({"Procurement","NativeAHProbe","NativeAHClient"}) do
        setfenv(assert(loadfile(dir.."/"..name..".lua")),env)("CraftDeja",app)
    end
    c.registered={}
    -- The exact old call can continue after false. The candidate must leave no subscription.
    c.fail="AUCTION_HOUSE_CLOSED"
    local manual=app.hasRecipeAHOffers and "start" or "detail 16252"
    app.nativeAHCommand(manual)
    local failedClosed=#c.timers==0 and not next(c.registered)
    app.nativeAHCommand("stop")
    c.fail=nil;c.timers={}
    local search={id=16252,key=key(16252),owner="test",auctions={[20]=1},price=77}
    for i=1,20 do
        local name=debug.getupvalue(c.procurement,i)
        if name=="recipeOffers" then debug.setupvalue(c.procurement,i,search);break end
    end
    -- detail was the old entry point; start arms the new observer for any actual query.
    app.nativeAHCommand(manual)
    if c.timers[1] then c.timers[1]() end
    assert(c.procurement and search.auctions[20]==1)
    local isolated=search.price==77 and not search.auctions[21] and c.sends==0
    c.procurement(nil,"AUCTION_HOUSE_PURCHASE_COMPLETED",21)
    isolated=isolated and c.amount==0
    c.procurement(nil,"AUCTION_HOUSE_PURCHASE_COMPLETED",20)
    isolated=isolated and c.amount==1
    app.nativeAHCommand("stop")
    app.character.nativeAHExperiment={schema=2,categories={coverage={{}}}}
    local displayed=pcall(app.nativeAHCommand,"show")
    return isolated,failedClosed,displayed
end
local function checks(dir,legacy)
    local result={}
    local c,api=create(dir,legacy,false)
    local ui,frame,itemBuy=uiFixture(api)
    frame:SendBrowseQueryInternal(3,"Rezepte",nil,nil,{})
    local first=c.sends
    assert(c.arm())
    if legacy then
        ui:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
        c.browse()
        result.R02=c.sends==first and ui.browseResults[1].itemKey.itemID==16252
    else
        local untouched=ui.browseResults[1].itemKey.itemID==16252 and c.sends==first and frame.activeSearches[3][2]=="Rezepte"
        frame:SendBrowseQueryInternal(4,"Kupfer",nil,nil,{})
        c.full=false
        ui:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
        c.p.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
        ui.ItemList.refresh(1)
        c.flush()
        result.R02=untouched and frame.activeSearches[4][2]=="Kupfer" and ui.browseResults[1].itemKey.itemID==2840
            and c.sends==first+1 and c.more==1 and not c.saved and c.p.state=="foreign"
    end
    c=create(dir,legacy,true);assert(c.arm());c.browse()
    result.R01=c.saved and c.saved.diagnosticOnly==true and c.saved.attribution=="unverified" and not c.saved.coverage
    c=create(dir,legacy,true);assert(c.arm(2840,"commodity"))
    local tier={itemID=2840,auctionID=77,quantity=4,unitPrice=12,numOwnerItems=0}
    c.rows={tier,tier};c.q=8;c.p.event("COMMODITY_SEARCH_RESULTS_UPDATED",2840);c.flush()
    result.R05=not c.saved and c.p.state=="invalid"
    c=create(dir,legacy,true);assert(c.arm());c.now=121;c.browse()
    result.R06=not c.saved and c.p.state=="timeout"
    c=create(dir,legacy,true);assert(c.arm(16252))
    local selections=0
    local buy={ItemList={SetSelectedEntryByCondition=function(_,predicate)
        assert(predicate({auctionID=5}));selections=selections+1
    end}}
    itemBuy.OnEvent(buy,"ITEM_SEARCH_RESULTS_UPDATED",key(16252),5)
    c.rows={{itemKey=key(16252),auctionID=5,quantity=1,buyoutAmount=3}};c.q=1
    c.p.event("ITEM_SEARCH_RESULTS_UPDATED",key(16252),5);c.flush()
    result.R07=selections==1 and not c.saved and c.p.state=="observing"
    c=create(dir,legacy,true);assert(c.arm());c.rows={}
    for i=1,41 do c.rows[i]=row(i) end
    c.p.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    if not legacy then c.timers[#c.timers].fn() end
    c.p.event("AUCTION_HOUSE_CLOSED")
    result.R08=not c.saved and c.arm()==true
    c=create(dir,legacy,true);assert(c.arm());c.rows={row(2840,0)};c.browse()
    result.R09=not c.saved and c.p.state=="invalid"
    c=create(dir,legacy,true);assert(c.arm());local before=c.guards
    for _=1,100 do c.p.event("UNIT_SPELLCAST_START","nameplate1") end
    result.R10=c.guards==before
    result.R03,result.R04,result.R11=adapterChecks(dir)
    return result,c.guards-before
end
local old,oldGuards=checks(oldDir,true)
local new,newGuards=checks(newDir,false)
for _,id in ipairs({"R01","R02","R03","R04","R05","R06","R07","R08","R09","R10","R11"}) do
    assert(not old[id] and new[id],id)
    print(id.." baseline=FAIL candidate=PASS")
end
print(("Guard calls for 100 alien casts: baseline=%d candidate=%d"):format(oldGuards,newGuards))
local function median(samples) table.sort(samples);return samples[math.ceil(#samples/2)] end
local function measure(dir,legacy,n)
    local times,heaps={},{}
    for sample=1,7 do
        collectgarbage("collect")
        local base=collectgarbage("count")
        local start=os.clock()
        local c=create(dir,legacy,true);assert(c.arm());c.rows={}
        for i=1,n do c.rows[i]=row(i) end
        local work=os.clock()
        c.browse()
        times[sample]=(os.clock()-work)*1000
        assert(c.saved)
        local report=c.saved
        c=nil
        collectgarbage("collect")
        heaps[sample]=collectgarbage("count")-base
        assert(report)
        assert(os.clock()>=start)
    end
    return median(times),median(heaps)
end
for _,n in ipairs({403,2000}) do
    local a,b=measure(oldDir,true,n)
    local x,y=measure(newDir,false,n)
    print(("%d rows, 7 runs, median CPU ms old=%.3f new=%.3f, retained KiB old=%.1f new=%.1f"):format(n,a,x,b,y))
end
