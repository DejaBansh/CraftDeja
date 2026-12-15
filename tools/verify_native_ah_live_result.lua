-- SPDX-License-Identifier: MIT
-- AH-NATIVE-02-LIVE-RESULT. Run from CraftDeja-4x with Build 71309 Shared UI as arg[1].
-- Provenance: reports/tests/ah-native-02-live-result/EVIDENCE.json and savedvariables-active-extract.txt.
-- The timestamps, event order, payloads, and 46/full header are live; every price and quantity below is synthetic.
local ui=assert(arg[1])
local f=assert(io.open("tools/verify_native_ah_02c_fix_2.lua","rb"))
local source=f:read("*a");f:close()
local stop=assert(source:find("local before,after",1,true))
local bootstrap=assert(loadstring(source:sub(1,stop-1).."\nreturn new,key,tier"))
setfenv(bootstrap,setmetatable({arg={ui,".","."}},{__index=_G}))
local build,key,tier=bootstrap()
local live={t0=96947.803,started=96951.398,sent=96953.398,first=96953.532,settling=96953.573,
    second=96953.903,laterReady=97111.698,wallStart=1796492909,wallEnd=1796492912}
local sent="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT"
local response="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"
local fullKey="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local received="COMMODITY_SEARCH_RESULTS_RECEIVED"
local updated="COMMODITY_SEARCH_RESULTS_UPDATED"
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local countNames={"GetNumCommoditySearchResults","HasFullCommoditySearchResults",
    "GetCommoditySearchResultsQuantity","GetCommoditySearchResultInfo"}
local function setup()
    local c=build()
    local e=getfenv(c.app.nativeAHCommand)
    local k=key(2840);k.itemLevel=10
    local buy={}
    e.AuctionHouseFrameDisplayMode.Buy=buy
    e.AuctionHouseFrame.GetDisplayMode=function()return buy end
    e.time=function()return c.wall end
    c.wall=1796492906;c.now=live.t0
    local getters=0
    for _,name in ipairs(countNames) do
        local get=c.api[name]
        c.api[name]=function(...)getters=getters+1;return get(...)end
    end
    c.api.MakeItemKey=function(id,level,suffix,pet)
        assert(id==2840 and level==0 and suffix==0 and pet==0)
        return k
    end
    c.api.SendSearchQuery=function(request,sorts,separate,lo,hi)
        assert(request.itemID==2840 and request.itemLevel==10 and request.itemSuffix==0 and request.battlePetSpeciesID==0)
        assert(#sorts==1 and sorts[1].sortOrder==0 and sorts[1].reverseSort==false and separate and lo==0 and hi==0)
        c.sends=c.sends+1
        assert(c.emit(sent))
    end
    function c.runAt(stamp)
        c.now=stamp;c.advance(0)
    end
    function c.beginResults()
        c.wall=live.wallStart;c.now=live.started;c.query()
        c.wall=1796492911;c.runAt(live.sent)
        assert(c.sends==1)
        c.now=live.first
        c.ready=false;c.full=true
        for i=1,46 do c.rows[i]=tier(i,100+i,2) end
        assert(c.emit(fullKey,k));assert(c.emit(response));assert(c.emit(received));assert(c.emit(updated,2840))
    end
    return c,function()return getters end,e
end
local expected={
    {"quiet",live.started},{"sent",live.sent,"SendSearchQuery"},{"event",live.sent,sent},
    {"event",live.first,fullKey},{"event",live.first,response},{"event",live.first,received},
    {"event",live.first,updated},{"reading",live.first},{"settling",live.settling},{"event",live.second,updated}
}
for _,mutation in ipairs({"none","price","quantity"}) do
    local c,getters=setup()
    c.beginResults();c.runAt(live.settling)
    assert(c.reads==92 and not c.report(),"both initial passes completed")
    if mutation=="price" then c.rows[1].unitPrice=199
    elseif mutation=="quantity" then c.rows[1].quantity=5 end
    local before=getters()
    c.wall=live.wallEnd;c.now=live.second
    assert(c.emit(updated,2840))
    local a=assert(c.attempt())
    assert(a.ended.code=="changed" and a.ended.signal==updated and a.ended.identity==2840)
    assert(a.ended.at==live.second and a.ended.sequence==11 and a.at==live.wallEnd)
    assert(a.lastResult.signal==updated and a.lastResult.at==live.second and a.lastResult.identity==2840)
    assert(a.readyCount==0 and a.omitted==0 and #a.events==#expected and a.signalCounts[updated]==2)
    assert(a.events[8].count==46 and a.events[8].clientFull==true)
    assert(c.app.character.nativeAHActiveStart.at==live.wallStart and c.app.character.nativeAHActiveStart.attemptID==a.attemptID)
    for i,want in ipairs(expected) do
        local entry=a.events[i]
        assert(entry.sequence==i and entry.code==want[1] and entry.at==want[2] and entry.signal==want[3],i)
    end
    assert(getters()==before and c.reads==92 and not c.report(),"no cache read on second event")
    c.ready=true;c.runAt(live.laterReady)
    assert(not c.emit(ready) and c.api.IsThrottledMessageSystemReady() and c.api.HasFullBidResults())
    assert(c.sends==1 and c.more==0)
    print("Second matching UPDATED, synthetic change="..mutation..": emitted changed, 0 later cache getters, no report, 1 send, 0 more")
end
do
    local c=setup()
    local original=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(id,i)
        local row=original(id,i)
        if c.reads==46 then c.rows[1].unitPrice=199 end
        return row
    end
    c.beginResults();c.runAt(live.settling)
    local a=assert(c.attempt())
    assert(a.ended.code=="changed" and a.ended.signal==nil and c.reads==47 and not c.report())
    assert(c.sends==1 and c.more==0)
    print("Control, silent mutation between read passes: changed from row comparison; no terminal event signal")
end
do
    local c,_,e=setup()
    setfenv(assert(loadfile(ui.."/Blizzard_AuctionHouseCommoditiesList.lua")),e)()
    local handlers=e.AuctionHouseCommoditiesListMixin
    local resets,dirty=0,0
    local list={Reset=function()resets=resets+1 end,DirtyScrollFrame=function()dirty=dirty+1 end}
    handlers.OnEvent(list,received)
    handlers.OnEvent(list,updated,2840)
    handlers.OnEvent(list,updated,2840)
    handlers.OnEvent(list,"COMMODITY_SEARCH_RESULTS_ADDED",2840)
    assert(list.resultsLoaded and resets==3 and dirty==1 and c.sends==0 and c.more==0)
    print("Build 71309 Blizzard list dispatch: RECEIVED and both UPDATED reset; ADDED marks dirty; no direct request in dispatch")
    -- The base scroll rendering and event bus are mocked, the commodity paging decision is original.
    e.AuctionHouseItemListMixin.RefreshScrollFrame=function()end
    e.AuctionHouseFrameMixin={Event={CommoditiesQuantitySelectionChanged="selection"}}
    list.isInitialized=true
    list.ScrollBox={GetDataIndexEnd=function()return 46 end}
    list.GetAuctionHouseFrame=function()return {TriggerEvent=function()end} end
    c.api.RequestMoreCommoditySearchResults=function(id)assert(id==2840);c.more=c.more+1 end
    handlers.RefreshScrollFrame(list)
    assert(c.more==0,"no item selected")
    list.itemID=2840
    for i=1,46 do c.rows[i]=tier(i,100+i,2) end
    c.full=true;handlers.RefreshScrollFrame(list);assert(c.more==0,"full results")
    c.full=false;handlers.RefreshScrollFrame(list);assert(c.more==1,"partial near end")
    print("Build 71309 original scroll-refresh rules: no item or full => 0 more; partial near end => 1 mocked more")
end
