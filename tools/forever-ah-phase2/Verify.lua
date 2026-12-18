-- SPDX-License-Identifier: MIT
local packageDir=arg[1]
local phase5Package=arg[2]=="phase5"
local phase4Package=arg[2]=="phase4" or phase5Package
local phase3Package=arg[2]=="phase3" or phase4Package
local activation=arg[2]=="activation" or phase3Package
local app={}
assert(loadfile(packageDir and packageDir.."/Probe.lua" or "src/NativeAHProbe.lua"))("PhaseTwo",app)
if packageDir then assert(loadfile(packageDir.."/Core.lua"))("PhaseTwo",app)
else
    app.makeQueue=dofile("tools/NativeAHQueue.lua")
    app.makeAdapter=dofile("tools/ForeverAHAdapter.lua")
end
local dir=packageDir or "tools/forever-ah-phase2/CraftDejaForeverAHPhaseTwo"
assert(loadfile(dir.."/Diagnostic.lua"))("PhaseTwo",app)
if phase4Package then
    assert(loadfile(dir.."/Market.lua"))("PhaseTwo",app)
    assert(loadfile(dir.."/PriceStore.lua"))("PhaseTwo",app)
    GetRealmName=function()return "TestRealm" end
    UnitFactionGroup=function()return "Alliance" end
end
if phase5Package then
    assert(loadfile(dir.."/VendorReagents.lua"))("PhaseTwo",app)
    assert(loadfile(dir.."/Economy.lua"))("PhaseTwo",app)
    assert(loadfile(dir.."/ProfitTest.lua"))("PhaseTwo",app)
    assert(loadfile(dir.."/ItemAuctions.lua"))("PhaseTwo",app)
    date=os.date
    GetLocale=function()return "deDE" end
    local watch=loadfile(dir.."/Watch.lua")
    if watch then
        assert(loadfile(dir.."/Trends.lua"))("PhaseTwo",app)
        watch("PhaseTwo",app)
        assert(loadfile(dir.."/Guide.lua"))("PhaseTwo",app)
        assert(loadfile(dir.."/WatchView.lua"))("PhaseTwo",app) end
    if arg[5]~="workflow" or arg[6]~="old" then assert(loadfile(dir.."/Workshop.lua"))("PhaseTwo",app) end
    if loadfile(dir.."/SkillSearch.lua") then
        local modules={"SkillSearch","SkillData","SkillPlan","SkillView"}
        if loadfile(dir.."/SkillPaths.lua") then table.insert(modules,3,"SkillPaths") end
        if loadfile(dir.."/SkillAccess.lua") then table.insert(modules,3,"SkillAccess") end
        if loadfile(dir.."/SkillChance.lua") then
            table.insert(modules,5,"SkillChance")
            table.insert(modules,6,"SkillAttempts")
            if loadfile(dir.."/SkillPolicy.lua") then table.insert(modules,7,"SkillPolicy") end
        end
        if loadfile(dir.."/SkillResale.lua") then
            table.insert(modules,1,"SkillResale");table.insert(modules,2,"SkillSales")
        end
        for _,name in ipairs(modules) do
            assert(loadfile(dir.."/"..name..".lua"))("PhaseTwo",app)
        end
    end
end
local tests=0
local function check(name,fn)
    local ok,err=pcall(fn)
    assert(ok,name..": "..tostring(err))
    tests=tests+1
    print("ok "..name)
end
local SENT="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT"
local KEY="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local RESPONSE="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"
local UPDATE="COMMODITY_SEARCH_RESULTS_UPDATED"
local READY="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local CLOSE="AUCTION_HOUSE_CLOSED"
local function model(opts)
    opts=opts or {}
    local m={t=0,frames=0,sends=0,register=0,reads=0,peak=0,readsInCallback=0,alarms={},hooks={},closed=false,cache={}}
    local ids=opts.profit and {785,1251,2447,2455,2456,2581,2589,2592,2770,2771,2840,2841,2996,2997,3530,3531,3576,4305,4306,4338,4339,6450,6451,8544,8545,14047,14048,14529,14530} or opts.series and {2840,2770,2589,2835,2447} or {2840}
    local levels={[1251]=1,[2581]=12,[2840]=10,[2770]=10,[2589]=5,[2835]=5,[2447]=5}
    if opts.profit then for _,id in ipairs(ids) do levels[id]=levels[id] or 10 end end
    if opts.detailLevels then levels=opts.detailLevels end
    local function keyFor(id)return {itemID=id,itemLevel=levels[id],itemSuffix=0,battlePetSpeciesID=0} end
    local registered={}
    local frame={}
    function frame:SetScript(_,fn)
        self.handler=fn
        if fn then m.oldEvent=fn end
    end
    function frame:GetScript()return self.handler end
    function frame:RegisterEvent(e)
        if opts.failRegister==e then return false end
        registered[e]=true;m.register=m.register+1;return true
    end
    function frame:UnregisterAllEvents()
        if m.dispatching then error("physical removal during event") end
        if opts.failRemove then return end
        registered={}
        m.register=0
    end
    function frame:IsEventRegistered(e)return registered[e]==true end
    local depth=0
    local function run(fn,...)
        depth=depth+1
        fn(...)
        depth=depth-1
        if depth==0 then
            m.peak=math.max(m.peak,m.readsInCallback)
            m.readsInCallback=0
        end
    end
    function m.emit(e,...)
        if registered[e] and frame.handler then
            local prior=m.dispatching
            m.dispatching=true
            run(frame.handler,frame,e,...)
            m.dispatching=prior
        end
    end
    local function timer(delay,fn)
        local node={at=m.t+delay,fn=fn}
        function node:Cancel() if not opts.failCancel then self.cancelled=true end end
        function node:IsCancelled()return self.cancelled==true end
        m.alarms[#m.alarms+1]=node
        return node
    end
    function m.advance(target)
        local loops=0
        while true do
            local selected
            for _,node in ipairs(m.alarms) do
                if not node.fired and not node.cancelled and node.at<=target and (not selected or node.at<selected.at) then
                    selected=node
                end
            end
            if not selected then break end
            loops=loops+1;assert(loops<(opts.benchmark and 6000 or 500),"timer loop")
            m.t=math.max(selected.at,m.t);selected.fired=true
            run(selected.fn)
        end
        m.t=math.max(target,m.t)
    end
    function m.liveAlarms()
        local count=0
        for _,n in ipairs(m.alarms) do if not n.fired and not n.cancelled then count=count+1 end end
        return count
    end
    local function populate(id)
        local rows={}
        m.cache[id]=rows
        local multiplier=opts.series and m.sends or 1
        local oversized=id==7909 or opts.limitMode=="edges" and (m.sends==1 or m.sends==29)
        for i=1,(oversized and opts.limitCount or 46) do
            rows[i]={itemID=id,auctionID=i,quantity=2*multiplier,unitPrice=100*multiplier+i,numOwnerItems=0,
                containsOwnerItem=false,containsAccountItem=false,totalNumberOfOwners=1,owners={}}
        end
        -- Only pass 1 was exported for 8544. Reuse those six lots as a control.
        if opts.benchmark and id==8544 then
            local sample={{623944479,399,60},{603167564,400,2117},{602655055,401,41},
                {618534180,480,3},{614841935,200000,20},{603942447,390000,1}}
            m.cache[id]={}
            for i,lot in ipairs(sample) do
                local row=rows[i]
                row.auctionID,row.unitPrice,row.quantity=unpack(lot)
                m.cache[id][i]=row
            end
        end
        if opts.invalidRow then rows[46].quantity=-2 end
    end
    if opts.warm then populate(2840) end
    local ah={}
    function ah.SendSearchQuery(k,sort,sell)
        m.sends=m.sends+1
        local id=(opts.expected or ids)[opts.benchmark and (m.sends-1)%29+1 or m.sends]
        assert(id and k.itemID==id and k.itemLevel==levels[id] and k.itemSuffix==0 and k.battlePetSpeciesID==0)
        assert(m.readyAt==m.t and not m.notReady)
        assert(sort[1].sortOrder==0 and sort[1].reverseSort==false and sell==false)
        assert(m.register>20 and frame.handler and not m.visible)
        if not opts.sentAfter then m.emit(SENT) end
        local hook=m.hooks.SendSearchQuery
        if not opts.noPostHook then hook(k,sort,sell) end
        if opts.sentAfter then m.emit(SENT) end
        if opts.duringSend then opts.duringSend(m) end
        if opts.tail and m.sends==37 then timer(.0293,function()m.emit(UPDATE,opts.tail)end) end
        if opts.noResult then return end
        local function full()
            local resultID=opts.wrongKey and 2770 or (opts.crossItemKey and m.sends==2 and 2840 or id)
            m.emit(KEY,keyFor(resultID))
        end
        local function response() m.emit(RESPONSE) end
        local function update()
            populate(id)
            if id~=opts.single then m.emit(UPDATE,id);return end
            local key=keyFor(id)
            if opts.case=="suffix" then key.itemSuffix=12 end
            if opts.case=="foreign" then m.foreign("PostItem")
            elseif opts.case=="wrongType" then m.emit(UPDATE,id)
            elseif opts.case=="addedOnly" or opts.case=="good" and m.cacheUpdate then m.emit("ITEM_SEARCH_RESULTS_ADDED",key)
            else m.emit("ITEM_SEARCH_RESULTS_UPDATED",key,41) end
            m.cacheUpdate=true
        end
        local function deliver()
            if opts.earlyUpdate then update() end
            full();response()
            if opts.b19 then m.emit("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end
            if id~=opts.single then m.emit("COMMODITY_SEARCH_RESULTS_RECEIVED") end
            if not opts.earlyUpdate then update() end
        end
        if opts.limitCount and id==7909 then
            -- Relative event times from the recorded send/hook through READY.
            timer(.00024,full)
            timer(.1857,response)
            timer(.1858,function()m.emit("COMMODITY_SEARCH_RESULTS_RECEIVED")end)
            timer(.1860,update)
            timer(.1861,function()m.emit(READY)end)
            return
        end
        if opts.benchmark and m.sends==53 then
            assert(id==8544)
            timer(.1037,deliver)
            timer(.390,function()m.emit(READY)end)
            return
        end
        if opts.synchronous then deliver();assert(not m.visible) else timer(.083,deliver) end
        timer(.182,update)
        timer(.390,function()m.emit(READY)end)
    end
    function ah.MakeItemKey(id,l,s,p)
        assert(levels[id] and l==0 and s==0 and p==0)
        return app.nativeAHKeySnapshot(opts.key or keyFor(id))
    end
    function ah.GetItemKeyInfo(k)
        if opts.onMetadata then opts.onMetadata(m) end
        if k.itemID==opts.single then
            return {itemID=k.itemID,battlePetSpeciesID=0,itemName="Boots",quality=1,iconFileID=1,
                isPet=false,isCommodity=false,isEquipment=true}
        end
        return {itemID=k.itemID,battlePetSpeciesID=0,itemName="Copper Bar",quality=1,iconFileID=133216,
            isPet=false,isCommodity=true,isEquipment=false}
    end
    function ah.HasFullBidResults()return true end
    function ah.IsThrottledMessageSystemReady()
        if opts.onReady then opts.onReady(m) end
        m.readyAt=m.t
        return not opts.notReady and not m.notReady
    end
    function ah.HasSearchResults(key)return m.cache[key.itemID]~=nil end
    function ah.GetNumItemSearchResults(k)
        assert(k.itemID==opts.single and k.itemLevel==levels[k.itemID])
        return m.cache[k.itemID] and (opts.case=="limit" and 129 or 7) or 0
    end
    function ah.HasFullItemSearchResults(k)return m.cache[k.itemID]~=nil end
    function ah.GetItemSearchResultsQuantity(k)return m.cache[k.itemID] and 8 or 0 end
    function ah.GetItemSearchResultInfo(k,i)
        m.itemReads=(m.itemReads or 0)+1
        local link="item:2302:::::::::"
        if i==4 or opts.case=="changed" and m.itemReads>7 then link=link.."42" end
        if opts.case=="missing" and i==4 then link=nil end
        local price= i==1 and 9000 or 10
        if i==5 then price=nil end
        return {itemKey=keyFor(k.itemID),auctionID=i,quantity=i==3 and 2 or 1,buyoutAmount=price,
            minBid=1,itemLink=link,containsSocketedItem=i==6,containsOwnerItem=i==2,containsAccountItem=i==7 or (i==3 and opts.case=="good")}
    end
    function ah.GetNumCommoditySearchResults(id)return m.cache[id] and #m.cache[id] or 0 end
    function ah.HasFullCommoditySearchResults(id)
        if id==7909 and m.cache[id] and opts.limitCount then
            m.fullCalls=(m.fullCalls or 0)+1
            if opts.limitMode=="foreign" and m.fullCalls==2 then m.foreign("PostItem") end
            if opts.limitMode=="changed" and m.fullCalls==2 then table.remove(m.cache[id]) end
            if opts.limitMode=="limit" then return false end
        end
        return m.cache[id]~=nil and not opts.partial
    end
    function ah.GetCommoditySearchResultsQuantity(id)
        local rows=m.cache[id]
        if opts.benchmark and id==8544 and rows then return 2242 end
        return rows and #rows*rows[1].quantity or 0
    end
    function ah.GetCommoditySearchResultInfo(id,i)
        m.reads=m.reads+1;m.readsInCallback=m.readsInCallback+1
        assert(registered[CLOSE] and frame.handler,"physical observer lost before row read")
        if opts.onRow then opts.onRow(m,i) end
        return m.cache[id][i]
    end
    setmetatable(ah,{__index=function(_,name)
        if name:find("^Get") or name:find("^Has") then return nil end
        return function(...)if m.hooks[name] then m.hooks[name](...) end end
    end})
    local host={
        authorized=not opts.locked,phase3=opts.series,preflight=function()return not opts.refused end,api=ah,priceOrder=0,
        isEventValid=function()return true end,now=function()return m.t end,wall=function()return m.wallTime or 1796415928 end,
        frame=function()m.frames=m.frames+1;return frame end,hook=function(_,n,f)m.hooks[n]=f end,
        timer=timer,validTimer=function(h)return type(h)=="table" and type(h.IsCancelled)=="function" end,
        cancelTimer=function(h)h:Cancel();return h:IsCancelled()end,open=function()return not m.closed end,
        inCombat=function()return false end,inPurchase=function()return false end,
        prepareDetail=function(_,_,canSelect)
            if opts.beforeView then opts.beforeView(m) end
            if not canSelect() then return false end
            m.visible=not opts.noView
            return m.visible
        end,
        emptyBrowse=function()
            if m.sends==0 and opts.beforeSend then opts.beforeSend(m) end
            if opts.onBrowse then opts.onBrowse(m) end
            return not m.visible and not opts.invalidBrowse
        end,
    }
    m.host=host
    function m.foreign(name,...)ah[name](...)end
    m.diagnostic=app.newPhaseTwoDiagnostic(host)
    return m
end
local function verdict(m,state,sends,cleanup)
    local r=m.diagnostic.read()
    assert(r.state==state,tostring(r.state).." expected "..state.." after "..m.t..
        " queue="..(r.queue and table.concat((function()
            local out={}
            for _,e in ipairs(r.queue.log) do out[#out+1]=e.code.."/"..tostring(e.signal) end
            return out
        end)(),",") or "none"))
    assert(m.sends==sends and r.nativeSends==sends)
    assert(r.cleanup==cleanup)
    if cleanup=="complete" then assert(m.register==0) end
    if state~="done" or cleanup~="complete" then assert(not r.diagnosticPrices) end
    return r
end
for _,after in ipairs({false,true}) do
    check("46 complete tiers, SENT after hook="..tostring(after),function()
        local m=model({sentAfter=after})
        assert(m.diagnostic.start())
        m.advance(7)
        local r=verdict(m,"done",1,"complete")
        assert(r.diagnosticPrices.count==46 and r.diagnosticPrices.quantity==92 and #r.diagnosticPrices.sample==46)
        assert(m.peak<=40 and m.reads>=92 and r.registered==r.removed and m.liveAlarms()==0)
        m.oldEvent(nil,CLOSE);m.hooks.RequestMoreBrowseResults()
        for _,timer in ipairs(m.alarms) do timer.fn() end
        assert(m.diagnostic.read().clockReads==r.clockReads and not m.diagnostic.start())
    end)
end
check("Phase 2 reads the initial commodity response without opening the refresh-triggering pane",function()
    local paneRefreshes=0
    local m=model({beforeView=function(s)
        paneRefreshes=paneRefreshes+1
        s.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED")
        s.foreign("RefreshCommoditySearchResults",2840)
    end})
    assert(m.diagnostic.start());m.advance(7)
    local r=verdict(m,"done",1,"complete")
    assert(paneRefreshes==0 and not m.visible and r.nativeHook==1 and r.diagnosticPrices.count==46)
end)
check("early item update before other result evidence",function()
    local m=model({earlyUpdate=true,synchronous=true});assert(m.diagnostic.start());m.advance(7)
    verdict(m,"done",1,"complete")
end)
check("ambiguous b.19 browse update conservatively terminates",function()
    local m=model({b19=true});assert(m.diagnostic.start());m.advance(7)
    verdict(m,"foreign",1,"complete")
end)
check("nonempty Buy context, warm cache and wrong key cannot expose prices",function()
    for _,opts in ipairs({{invalidBrowse=true},{warm=true},{key={itemID=2840,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0}}}) do
        local m=model(opts);m.diagnostic.start();m.advance(7)
        local r=m.diagnostic.read()
        assert(m.sends==0 and not r.diagnosticPrices and r.cleanup=="complete")
    end
end)
check("outbound during native send authorization vetoes native send",function()
    local m=model({beforeSend=function(s)s.foreign("RequestMoreCommoditySearchResults",2840)end})
    assert(m.diagnostic.start());m.advance(7)
    verdict(m,"foreign",0,"complete")
end)
check("an independent same-item refresh still aborts before price publication",function()
    local m=model({onRow=function(s)
        if s.reads==1 then s.foreign("RefreshCommoditySearchResults",2840) end
    end})
    assert(m.diagnostic.start());m.advance(7)
    verdict(m,"foreign",1,"complete")
end)
check("foreign activity at last observation check invalidates result",function()
    local m=model({onBrowse=function(s)
        if s.reads>=92 then s.foreign("PlaceBid",1) end
    end})
    assert(m.diagnostic.start());m.advance(7)
    verdict(m,"foreign",1,"complete")
end)
check("missing post-hook and wrong key cannot authenticate result",function()
    for _,opts in ipairs({{noPostHook=true},{wrongKey=true}}) do
        local m=model(opts);assert(m.diagnostic.start());m.advance(7)
        verdict(m,"foreign",1,"complete")
    end
end)
check("malformed and incomplete cache never produce prices",function()
    for _,opts in ipairs({{invalidRow=true},{partial=true}}) do
        local m=model(opts);assert(m.diagnostic.start());m.advance(25)
        local r=m.diagnostic.read()
        assert(m.sends==1 and r.state~="done" and not r.diagnosticPrices and r.cleanup=="complete")
    end
end)
check("metadata getter with exception reaches exact metadata deadline first",function()
    local m=model({onMetadata=function(s)s.t=2;error("model late getter")end})
    m.diagnostic.start()
    verdict(m,"metadata_unavailable",0,"complete")
end)
for _,deadline in ipairs({3,20,70}) do
    check("late final UI getter enforces deadline "..deadline,function()
        local m=model({onBrowse=function(s)
            if s.reads>=92 then s.t=deadline==3 and 5.083 or deadline end
        end})
        assert(m.diagnostic.start());m.advance(80)
        verdict(m,deadline==3 and "unstable" or "timeout",1,"complete")
    end)
end
check("no response eventually ends with one send and no timers",function()
    local m=model({noResult=true});assert(m.diagnostic.start());m.advance(75)
    local r=m.diagnostic.read()
    assert(m.sends==1 and not r.diagnosticPrices and r.cleanup=="complete" and m.liveAlarms()==0)
end)
check("CLOSED waits for deferred removal and denies old callbacks",function()
    local m=model();assert(m.diagnostic.start());m.closed=true;m.emit(CLOSE)
    local pending=verdict(m,"stopped",0,"pending")
    assert(m.register>20 and not m.diagnostic.start())
    m.oldEvent(nil,KEY);m.hooks.QueryBids()
    assert(m.diagnostic.read().clockReads==pending.clockReads)
    m.advance(1)
    verdict(m,"stopped",0,"complete")
    assert(m.liveAlarms()==0)
end)
check("partial registration and refused removal suppress price publication",function()
    local failed=model({failRegister=KEY});assert(not failed.diagnostic.start())
    verdict(failed,"start_refused",0,"complete")
    local m=model({failRemove=true});assert(m.diagnostic.start());m.advance(7)
    verdict(m,"done",1,"failed")
    assert(m.register>0 and not m.diagnostic.start())
end)
check("selected client path permanently spends the first refusal",function()
    local m=model({refused=true});assert(not m.diagnostic.start())
    local ok,why=m.diagnostic.start();assert(not ok and why=="used" and m.frames==0)
    verdict(m,"start_refused",0,"complete")
end)
check("exact packaged slash enforces the artifact start mode",function()
    local oldPrint=print
    local messages={}
    SlashCmdList={}
    print=function(message)messages[#messages+1]=message end
    assert(loadfile(dir.."/Client.lua"))("PhaseTwo",app)
    local key=phase5Package and "CDJFOREVERPHFIVE" or phase4Package and "CDJFOREVERPHFOUR" or phase3Package and "CDJFOREVERPHTHREE" or "CDJFOREVERPHTWO"
    local handler=SlashCmdList[key]
    assert(_G["SLASH_"..key.."1"]==(phase5Package and "/cdj-ahphasefive" or phase4Package and "/cdj-ahphasefour" or phase3Package and "/cdj-ahphasethree" or "/cdj-ahphasetwo") and type(handler)=="function")
    if activation then
        assert(app.phaseTwoClientHost().authorized==true and #messages==0)
    else
        handler("start");handler("stop");handler("report")
        assert(#messages==3 and messages[1]:find("phase_2_locked",1,true))
    end
    print=oldPrint
end)
check("packaged client accepts only the neutral Buy context",function()
    local searchText=""
    local browse={searchStarted=false,browseResults={}}
    AuctionHouseFrameDisplayMode={Buy={},CommoditiesBuy={}}
    local mode=AuctionHouseFrameDisplayMode.Buy
    AuctionHouseFrame={SearchBar={SearchBox={GetText=function() return searchText end}},
        IsShown=function()return true end,GetDisplayMode=function()return mode end,
        GetBrowseResultsFrame=function()return browse end}
    local host=app.phaseTwoClientHost()
    assert(host.authorized==activation and host.emptyBrowse())
    searchText="not empty"
    assert(not host.emptyBrowse())
    searchText=""
    browse.searchStarted=true
    assert(not host.emptyBrowse())
    browse.searchStarted=false
    mode=AuctionHouseFrameDisplayMode.CommoditiesBuy
    assert(not host.emptyBrowse())
end)
if activation then
    local function bootClient(m)
        local host=m.host
        local messages={}
        C_AuctionHouse=host.api
        C_Item={RequestLoadItemDataByID=function(id)
            m.requested=m.requested or {}
            m.requested[id]=(m.requested[id] or 0)+1
        end}
        GetRealmName=function()if not m.realmMissing then return "TestRealm" end end
        GetRealmID=function()return m.realmID end
        GetCurrentRegion=function()return m.region or 3 end
        UnitGUID=function(unit)
            if unit=="player" then return m.player or "Player-1-123" end
            if not m.noNPC then return "Creature-0-1-2-3-456-123" end
        end
        UnitFactionGroup=function(unit)
            if unit=="npc" then return m.side or "Alliance" end
            if not m.factionMissing then return m.faction or "Alliance" end
        end
        C_Map={GetBestMapForUnit=function()return 42 end}
        C_GameRules={IsGameRuleActive=function(id)
            if m.noRules then return nil end
            if id==1 then return false end
            if id==2 then return m.rp==true end
            return m.pvp==true
        end}
        C_EventUtils={IsEventValid=host.isEventValid}
        C_Timer={NewTimer=host.timer}
        C_AddOns={
            GetNumAddOns=function()return 2 end,
            IsAddOnLoaded=function()return true end,
            GetAddOnInfo=function(i)return i==1 and "Blizzard_AuctionHouseUI" or "PhaseTwo" end,
        }
        GetBuildInfo=function()return "1.60.1",m.build or "71346",nil,16001 end
        GetTimePreciseSec,GetServerTime=host.now,host.wall
        InCombatLockdown=host.inCombat
        hooksecurefunc=host.hook
        Enum={AuctionHouseSortOrder={Price=0},GameRule={HardcoreRuleset=1,RPRuleset=2,PvPRuleset=3}}
        StaticPopup_FindVisible=function()return nil end
        AuctionHouseFramePopups={}
        AuctionHouseFrameDisplayMode={Buy={},CommoditiesBuy={}}
        local browse={searchStarted=false,browseResults={}}
        AuctionHouseFrame={
            BuyDialog={IsShown=host.inPurchase},
            SearchBar={SearchBox={GetText=function()return "" end}},
            IsShown=host.open,
            GetDisplayMode=function()
                return m.visible and AuctionHouseFrameDisplayMode.CommoditiesBuy or AuctionHouseFrameDisplayMode.Buy
            end,
            GetBrowseResultsFrame=function()return browse end,
            SelectBrowseResult=function()
                m.visible=true
                m.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED")
                m.foreign("RefreshCommoditySearchResults",2840)
            end,
        }
        CreateFrame=function(kind,_,parent,template)
            if kind=="Frame" and template==nil then return host.frame() end
            return setmetatable({SetText=function(_,value)m.export=value end},
                {__index=function()return function()end end})
        end
        assert(loadfile(dir.."/Client.lua"))("PhaseTwo",app)
        return function(command)
            local oldPrint=print
            print=function(message)messages[#messages+1]=message end
            local handler=phase5Package and SlashCmdList.CDJFOREVERPHFIVE or phase4Package and SlashCmdList.CDJFOREVERPHFOUR or phase3Package and SlashCmdList.CDJFOREVERPHTHREE or SlashCmdList.CDJFOREVERPHTWO
            local ok,err
            if type(command)=="function" then ok,err=pcall(command) else ok,err=pcall(handler,command) end
            print=oldPrint
            assert(ok,err)
            return messages[#messages]
        end,messages
    end
    if phase5Package and app.clientBuild and arg[5]=="passive" then
        for _,id in ipairs({"71542","71543","70000"}) do
            check("manual entry blocked on "..id,function()
                WOW_PROJECT_ID,WOW_PROJECT_CAMELOT=18,18
                local m=model({series=true,profit=true,benchmark=true})
                m.build=id
                local command=bootClient(m)
                local before=m.sends
                for _,input in ipairs({"start","replicate 15","benchmark","hybrid all","personal","watchscan","skillscan","sample"}) do
                    local message=command(input)
                    assert(message:find(id=="71542" and "passive" or "Client",1,true),message)
                end
                assert(before==0 and m.sends==0 and m.liveAlarms()==0 and next(m.hooks)==nil)
                WOW_PROJECT_ID,WOW_PROJECT_CAMELOT=nil,nil
            end)
        end
        return
    end
    if phase5Package and arg[5]=="watch" then
        assert(loadfile("tools/forever-ah-phase2/VerifyWatch.lua"))(app,model,bootClient,check)
        if app.skillPlan then
            check("skill price action shares the actual hybrid pipeline, profile and watch budget",function()
                local root={schema=1,records={},overview={at=5000,scope="Forever/3/Normal/Horde",build="71427",source="replicate",items={},singles={}}}
                local k="765/5/0/0"
                root.overview.items[k]={id=765}
                CraftDejaForeverAHPhaseFivePrices=root
                CraftDejaForeverAHObservations=nil
                local m=model({series=true,profit=true,expected={765},detailLevels={[765]=5}})
                m.faction,m.side,m.wallTime,m.build="Horde","Horde",5000,"71427"
                local cmd=bootClient(m)
                local sheet={skill=171,at=5000,level=1,maximum=75}
                local prior=app.learningProfile
                app.learningProfile=function()return {pages={[171]=sheet},yes=1,no=0,unknown=0,rows={},values={}} end
                app.bagCount=function()return 0 end
                GetMoney=function()return 320 end
                local P=app.skillPlan
                local src=P.inputs(171,{})
                sheet.rows={{id=7183,name="Model",required=1,yellow=55,green=75,gray=95,learned=true,ingredients={[765]=1}}}
                local function calculate()
                    local j=P.job(sheet,3,"value",P.inputs(171,{}))
                    while not j.step(os.clock) do end
                    return assert(j.result)
                end
                P.pending=calculate()
                assert(m.sends==0 and #P.pending.scan==1 and P.pending.best.unpriced)
                local old=app.learningReport
                app.learningReport=function()return "profile model" end
                cmd("skillscan")
                cmd(function()m.advance(50)end)
                cmd("report")
                assert(m.sends==1 and m.register==0 and m.liveAlarms()==0 and root.lastRun and root.lastRun.stored==1,m.export)
                local updated=calculate()
                assert(not updated.best.unpriced and updated.best.cash>0 and #updated.scan==0)
                cmd("skillscan");assert(m.sends==1)
                app.learningReport=old
                app.learningProfile=prior
            end)
        end
        if app.skillResale then
            check("profit: manual product request, cap 128, partial, interference, cleanup",function()
                local old=app.learningProfile
                local P=app.skillPlan
                local row={id=7183,name="Model",required=1,yellow=55,green=75,gray=95,learned=true,ingredients={[765]=1},output=7909,units=1}
                local page={skill=171,at=5000,level=1,maximum=75,rows={row},gaps={},source="model",status="complete",seen=1,total=1,yes=1,no=0,unknown=0,book=0}
                local scope="Forever/3/Normal/Horde"
                local key="7909/45/0/0"
                app.learningProfile=function()return {pages={[171]=page},owner="model",build="71427",usable=1,yes=1,no=0,unknown=0,rows={},values={}} end
                for _,v in ipairs({{128,"full","done"},{129,"full","partial"},{129,"changed","changed"},{153,"foreign","foreign"},{153,"limit","limit"}}) do
                    local root={schema=1,records={},overview={at=5000,scope=scope,build="71427",source="replicate",
                        items={["765/5/0/0"]={id=765},[key]={id=7909}},singles={}}}
                    CraftDejaForeverAHPhaseFivePrices=root
                    CraftDejaForeverAHObservations=nil
                    local m=model({series=true,profit=true,expected={765,7909},detailLevels={[765]=5,[7909]=45},limitCount=v[1],limitMode=v[2]})
                    m.faction,m.side,m.wallTime,m.build="Horde","Horde",5000,"71427"
                    local cmd=bootClient(m)
                    local job=P.job(page,3,"profit",P.inputs(171,{}))
                    while not job.step(os.clock) do end
                    P.pending=assert(job.result,job.error)
                    assert(m.sends==0 and table.concat(P.pending.scan,",")=="765,7909")
                    cmd("skillscan");cmd(function()m.advance(50)end);cmd("report")
                    local state=m.export:match("report.state%s+([%w_]+)")
                    assert(state==v[3] and m.sends==2 and m.register==0 and m.liveAlarms()==0 and m.peak<=40,tostring(state).." sends="..m.sends)
                    local saved=root.records[scope.."\n"..key]
                    assert(v[1]==128 and saved and #saved.rows==128 or v[1]>128 and not saved)
                end
                app.learningProfile=old
            end)
        end
        print("Targeted watch verification complete")
        os.exit(0)
    end
    if phase5Package then
        check("71346 replay: 5220 signals, metadata fills and token status during two local passes",function()
            local m=model({series=true,profit=true,benchmark=true})
            m.wallTime=1796414000
            local ah=m.host.api
            local sends,n,reads,first=0,0,0
            local schedule=m.host.timer
            m.host.timer=function(delay,fn)return schedule(delay==0 and .016 or delay,fn)end
            function ah.GetNumReplicateItems()return n end
            function ah.ReplicateItems()sends=sends+1;m.hooks.ReplicateItems()end
            function ah.GetReplicateItemInfo(i)
                first=first or m.t
                if i==260 then m.t=m.t+.002006 end
                assert(i==reads%n)
                reads=reads+1
                if reads%127==0 and reads<=5219*127 then m.emit("REPLICATE_ITEM_LIST_UPDATE") end
                if reads==666452 then m.emit("TOKEN_STATUS_CHANGED") end
                local id=i<2 and 8544 or i==2 and 2456 or 999
                local amount=i<2 and 20+i or 9
                return nil,nil,amount,nil,nil,nil,nil,nil,nil,amount*(i<2 and 401 or 15),nil,nil,nil,nil,nil,nil,id,reads>n
            end
            function ah.GetReplicateItemLink(i)return i<2 and "item:8544:" or "item:2456:" end
            local command=bootClient(m)
            command("replicate 15")
            command(function()
                n=337383
                m.advance(16.789350);m.emit("REPLICATE_ITEM_LIST_UPDATE")
                m.advance(610)
            end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local text=table.concat(tests[#tests],"\n")
            assert(sends==1 and reads==2*n and first>=16.789350+.75 and m.requested[8544]==1 and m.register==0 and m.liveAlarms()==0
                and text:find("Signale 5220") and text:find("Tokenstatus 1") and text:find("Endstand G1") and text:find("337383/337383")
                and text:find("R | 8544 | 401 | 41",1,true) and text:find("R | 2456 | 15 | 9",1,true)
                and text:find("cleanup=complete"),text:sub(1,800))
        end)
        check("Catalogue modes, no learned profession or tradeskill window needed",function()
            C_TradeSkillUI=nil
            local own={[129]={learned={[3275]=true},craftable={[3275]=true}}}
            local learned=app.selectProfitRecipes(app.testCatalog,"learned",own)
            assert(#learned==1 and learned[1].craftable)
            assert(#app.selectProfitRecipes(app.testCatalog,"professions",own)>=30)
            assert(#app.selectProfitRecipes(app.testCatalog,"learned")==0)
            local plan,ids=app.profitPlan()
            assert(#ids==29 and #plan.recipes==20 and plan.entries[1].craftable==nil)
        end)
        check("Phase 5.3 exact ZIP: cold, fully cached, one expired, market separation",function()
            CraftDejaForeverAHPhaseFivePrices=nil
            local m=model({series=true,profit=true})
            local command=bootClient(m)
            assert(m.sends==0 and command("sample"):find("started",1,true))
            command(function()m.advance(220)end);command("report")
            assert(m.export:find("report.state\tdone",1,true) and m.sends==29 and m.register==0 and m.liveAlarms()==0,m.export:sub(-1100))
            assert(m.export:find("report.stored\t29",1,true))
            command("profit")
            assert(m.export:find("Schwerer Leinenverband",1,true) and m.export:find("Kosten 1402",1,true),m.export)
            assert(m.export:find("29 neue AH · 0 Archiv · 20/20 berechnet",1,true))
            local elapsed=tonumber(m.export:match("berechnet · ([%d.]+)"))
            assert(elapsed>35 and elapsed<45,elapsed)
            print("Model seconds: "..elapsed)
            command("cache")
            command("profit 100 10")
            local tests=CraftDejaForeverAHPhaseFiveTests
            local evidence=table.concat(tests[#tests],"\n")
            assert(evidence:find("cleanup=complete") and evidence:find("profit 100 10") and evidence:find("Staffeln:"))
            command("cache")
            assert(m.export:find("Cache · 0 neue AH · 29 Archiv · 20/20 berechnet",1,true) and m.sends==29)
            assert(command("sample"):find("used",1,true))
            local warm=model({series=true,profit=true})
            command=bootClient(warm)
            command("sample");command("profit")
            assert(warm.sends==0 and warm.liveAlarms()==0 and warm.register==0 and warm.export:find("Archiv",1,true))
            local root=CraftDejaForeverAHPhaseFivePrices
            for _,quote in pairs(root.records) do
                if quote.itemID==2589 then quote.updatedAt=quote.updatedAt-601 end
            end
            local partial=model({series=true,profit=true,expected={2589}})
            command=bootClient(partial)
            command("sample");command(function()partial.advance(90)end);command("report")
            assert(partial.sends==1 and partial.export:find("report.reused\t28",1,true) and partial.export:find("report.state\tdone",1,true))
            partial.region=1
            assert(command("profit"):find("no_current_scan",1,true))
        end)
        if app.auctionPlan then
            check("5.6.3 no legacy 58-send benchmark",function()
                local m=model({series=true,profit=true})
                assert(bootClient(m)("benchmark"):find("gesperrt") and m.sends==0)
            end)
        else
        check("Benchmark: 2 serial rounds with 2589 tail after 2592 hook, warm repeat, no archive or restart",function()
            local m=model({series=true,profit=true,benchmark=true,tail=2589})
            local command=bootClient(m)
            command("benchmark")
            command(function()m.advance(750)end)
            command("benchmark")
            local tests=CraftDejaForeverAHPhaseFiveTests
            local evidence=table.concat(tests[#tests],"\n")
            assert(m.sends==58 and m.register==0 and m.liveAlarms()==0 and evidence:find("Bestätigt 0.50 s · konservativ 0.50 s",1,true)
                and evidence:find("Nachlauf nach Versand 1") and evidence:find("Stufe 2 | 0.50 s | voll 29/29",1,true) and evidence:find("cleanup=complete"),m.sends.." "..evidence:sub(-1500))
        end)
        check("Benchmark: stop or conflicting search ends all rounds",function()
            for _,stop in ipairs({true,false}) do
                local m=model({series=true,profit=true,benchmark=true})
                local command=bootClient(m)
                command("benchmark")
                command(function()m.advance(1.1)end)
                if stop then command("stop") else command(function()m.hooks.PostItem()end) end
                command(function()m.advance(800)end)
                local tests=CraftDejaForeverAHPhaseFiveTests
                local evidence=table.concat(tests[#tests],"\n")
                assert(m.sends==1 and m.register==0 and m.liveAlarms()==0 and evidence:find("Keine bestätigte") and evidence:find(stop and "stopped" or "foreign"),evidence:sub(-850))
            end
        end)
        check("Benchmark: non-predecessor still conflicts after hook",function()
            local m=model({series=true,profit=true,benchmark=true,tail=2447})
            local command=bootClient(m)
            command("benchmark")
            command(function()m.advance(500)end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            assert(m.sends==37 and m.register==0 and m.liveAlarms()==0 and table.concat(tests[#tests],"\n"):find("Benchmark foreign"))
        end)
        check("Benchmark stops at rejection, no confirmation or next send",function()
            local m=model({series=true,profit=true,benchmark=true,duringSend=function(m)
                if m.sends==30 then m.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED") end
            end})
            local command=bootClient(m)
            command("benchmark")
            command(function()m.advance(750)end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local evidence=table.concat(tests[#tests],"\n")
            assert(m.sends==30 and m.register==0 and m.liveAlarms()==0 and evidence:find("Keine bestätigte")
                and evidence:find("DROPPED") and evidence:find("cleanup=complete"),evidence:sub(-950))
        end)
        end
        check("Separate replicate sample: filter, aggregate, unknown link, account cooldown",function()
            local count=0
            for i=1,2 do
                local m=model({series=true,profit=true})
                local ah=m.host.api
                local rows=0
                function ah.GetNumReplicateItems()return rows end
                function ah.GetReplicateItemInfo(n)
                    return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,n==204 and 777 or 2840,true
                end
                function ah.GetReplicateItemLink(n)if n~=0 then return "item:2840:" end end
                function ah.ReplicateItems() count=count+1;m.hooks.ReplicateItems() end
                local command=bootClient(m)
                command("replicate 15")
                rows=205
                command(function()m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(160)end)
                local tests=CraftDejaForeverAHPhaseFiveTests
                local text=table.concat(tests[#tests],"\n")
                assert(count==1 and m.sends==0 and m.register==0 and m.liveAlarms()==0 and text:find("cleanup=complete")
                    and text:find(i==1 and "R | 2840 | 20 | 406" or "replicate_cooldown",1,true),text:sub(1,900))
            end
        end)
        check("Replica 352090: same-size update after 120, discard first generation",function()
            local m=model({series=true,profit=true,benchmark=true})
            m.wallTime=1796418000
            local ah=m.host.api
            local calls,n,g,reads=0,0,1,0
            function ah.GetNumReplicateItems()return n end
            function ah.ReplicateItems() calls=calls+1;m.hooks.ReplicateItems() end
            function ah.GetReplicateItemInfo(i)
                reads=reads+1
                if reads==121 then
                    g=2
                    m.emit("REPLICATE_ITEM_LIST_UPDATE")
                end
                local id=i==0 and 2447 or i==352089 and 2581 or 999
                if reads>121 and i<500 then m.t=m.t+0.00005 end
                return nil,nil,id==2447 and 20 or 7,nil,nil,nil,nil,nil,nil,g==1 and 200 or id==2447 and 20820 or 154,nil,nil,nil,nil,nil,nil,id,true
            end
            function ah.GetReplicateItemLink(i)return i==0 and "item:2447:" or "item:2581:" end
            local command=bootClient(m)
            command("replicate 15")
            command(function()
                m.advance(18.065);n=352090;m.emit("REPLICATE_ITEM_LIST_UPDATE")
                m.advance(610)
            end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local text=table.concat(tests[#tests],"\n")
            assert(calls==1 and reads==352090+100 and m.register==0 and m.liveAlarms()==0
                and text:find("changed/raw_page_1") and text:find("Endstand unbestätigt")
                and not text:find("R | ",1,true) and text:find("cleanup=complete"),text:sub(1,950))
        end)
        check("Replica: changed count or foreign hook cannot publish partial tiers",function()
            for _,foreign in ipairs({true,false}) do
                local m=model({series=true,profit=true})
                m.wallTime=1796420000+(foreign and 0 or 1000)
                local ah=m.host.api
                local n=0
                function ah.GetNumReplicateItems()return n end
                function ah.GetReplicateItemInfo()return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,2840,true end
                function ah.GetReplicateItemLink()return "item:2840:" end
                function ah.ReplicateItems()m.hooks.ReplicateItems()end
                local command=bootClient(m)
                command("replicate 15")
                command(function()
                    n=1;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(.9)
                    if foreign then m.hooks.ReplicateItems() else n=2 end
                    m.advance(610)
                end)
                local tests=CraftDejaForeverAHPhaseFiveTests
                local text=table.concat(tests[#tests],"\n")
                assert(not text:find("R | 2840",1,true) and text:find("Endstand unbestätigt")
                    and m.register==0 and m.liveAlarms()==0,text:sub(1,500))
            end
        end)
        check("Token status cannot mask changed AH context",function()
            local m=model({series=true,profit=true})
            m.wallTime=1797220000
            local ah=m.host.api
            local sends,reads=0,0
            function ah.ReplicateItems()sends=sends+1;m.hooks.ReplicateItems()end
            function ah.GetNumReplicateItems()return sends end
            function ah.GetReplicateItemInfo()reads=reads+1 end
            function ah.GetReplicateItemLink()end
            local command=bootClient(m)
            command("replicate 15")
            command(function()
                m.emit("REPLICATE_ITEM_LIST_UPDATE");m.visible=true;m.emit("TOKEN_STATUS_CHANGED")
                m.advance(610)
            end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local text=table.concat(tests[#tests],"\n")
            assert(sends==1 and reads==0 and m.register==0 and m.liveAlarms()==0
                and text:find("interrupted/token_context") and text:find("cleanup=complete"),text:sub(1,500))
        end)
        if not app.auctionPlan then
        check("Benchmark failure at #53 names the failing integrity check",function()
            local m=model({series=true,profit=true,benchmark=true})
            local calls=0
            m.host.wall=function()
                if m.sends==53 then
                    calls=calls+1
                    if calls==3 then return 1797213067 end
                end
                return 1797213068
            end
            local command=bootClient(m)
            command("benchmark")
            command(function()m.advance(500)end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local text=table.concat(tests[#tests],"\n")
            assert(m.sends==53 and m.register==0 and m.liveAlarms()==0 and text:find("Benchmark invalid")
                and text:find("integrity/published_before_read") and text:find("cleanup=complete"),text:sub(-1800))
        end)
        check("Optional conservative profile stays at 0.50 for both rounds",function()
            local m=model({series=true,profit=true,benchmark=true})
            local command=bootClient(m)
            command("benchmark 0.50")
            command(function()m.advance(500)end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local text=table.concat(tests[#tests],"\n")
            assert(m.sends==58 and m.register==0 and m.liveAlarms()==0
                and text:find("Bestätigt 0.50 s",1,true) and text:find("Stufe 2 | 0.50 s | voll 29/29",1,true))
        end)
        end
        check("5.6.3 mixed native path, typed events, matching buyout and exclusion controls",function()
            local old=CraftDejaForeverAHPhaseFivePrices
            local base=1797300000
            local levels={[2302]=8,[2318]=5,[2320]=5}
            local link="item:2302:::::::::"
            local function setup(m)
                m.wallTime=base
                m.build="71427"
                local cmd=bootClient(m)
                Enum.ItemBind={OnEquip=2,OnAcquire=1}
                C_Item.GetItemInfo=function()return "Boots",link,1,8,1,nil,nil,1,"INVTYPE_FEET",nil,12,4,2,2 end
                C_Item.GetDetailedItemLevelInfo=function()return 8 end
                return cmd
            end
            CraftDejaForeverAHPhaseFivePrices=nil
            local m=model({series=true,profit=true,detailLevels=levels,single=2302})
            local a=m.host.api
            local lots={{2302,1,8000},{2302,1,1,link.."42"},{2302,2,200},{2302,1,0},{2318,10,200},{2320,5,50}}
            local n=0
            function a.GetNumReplicateItems()return n end
            function a.ReplicateItems()m.hooks.ReplicateItems()end
            function a.GetReplicateItemInfo(i)
                local x=lots[i+1]
                return nil,nil,x[2],nil,nil,nil,nil,1,nil,x[3],nil,nil,nil,nil,nil,0,x[1],true
            end
            function a.GetReplicateItemLink(i)
                local x=lots[i+1]
                return x[4] or (x[1]==2302 and link or "item:"..x[1]..":")
            end
            local cmd=setup(m)
            cmd("replicate 15")
            cmd(function()n=#lots;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(8)end)
            local root=CraftDejaForeverAHPhaseFivePrices
            local s=root.overview.singles[2302]
            assert(s.low==8000 and s.hint==1 and s.variant==1 and s.stack==1 and s.bid==1 and not next(root.records))
            local function run(case)
                local o={series=true,profit=true,expected={2302,2318,2320},detailLevels=levels,single=2302,case=case}
                local t=model(o)
                local command=setup(t)
                t.wallTime=base+5
                local message=command("hybrid items all 165 0 0 100000 1")
                command(function()t.advance(90)end)
                local tests=CraftDejaForeverAHPhaseFiveTests
                local text=table.concat(tests[#tests],"\n")
                assert(t.register==0 and t.liveAlarms()==0 and text:find("cleanup=complete",1,true))
                assert(not app.newNativeAHPriceStore(root).inspect(root.overview.scope,s.key,base+10))
                return t.sends,text,message
            end
            for _,case in ipairs({"foreign","changed","suffix","limit","wrongType","addedOnly"}) do
                local sends,text,msg=run(case)
                local state=case=="limit" and "limit" or case=="changed" and "changed" or "foreign"
                assert(sends==1 and text:find("ENDE %d+ | "..state) and not text:find("|comparable|",1,true),case..tostring(msg)..text:sub(-720))
            end
            local sends,text=run("good")
            assert(sends==3 and text:find("Kosten 703 | Erlös 9000 | Gebühr 450 | Netto 7847",1,true)
                and text:find("Rezeptabdeckung 1/1",1,true) and text:find("1 vergleichbar",1,true)
                and text:find("Commodity 2 | Einzelauktionen 1",1,true) and text:find("cleanup=complete",1,true),text:sub(-1200))
            for _,why in ipairs({"own","variant","bid"}) do assert(text:find("|"..why.."|",1,true)) end
            if arg[6]~="old" then
                local mixedSends,mixed=run("mixed")
                assert(mixedSends==1 and mixed:find("multi_price_unknown") and mixed:find("Kosten 703 | Erlös ?",1,true))
            end
            for _,bind in ipairs({1,7,5}) do
                local get=C_Item.GetItemInfo
                C_Item.GetItemInfo=function()return "Boots",link,1,8,1,nil,nil,1,"INVTYPE_FEET",nil,12,4,2,bind end
                local r={}
                app.itemHint(r,2302,s.key,link,1,8000,true,false,0)
                assert(r.singles[2302].bind==(bind==5 and "unknown" or "bound"))
                C_Item.GetItemInfo=get
            end
            local calls,partial=run("missing")
            assert(calls==1 and partial:find("Rezeptabdeckung 0/1",1,true),partial:sub(-750))
            CraftDejaForeverAHPhaseFivePrices=old
        end)
        check("Hybrid: delayed metadata, two recipes share copper, exact key, cached and stale",function()
            local old=CraftDejaForeverAHPhaseFivePrices
            CraftDejaForeverAHPhaseFivePrices=nil
            local m=model({series=true,profit=true})
            local base=1797400000
            m.wallTime=base
            local a=m.host.api
            local lots={{2770,10},{2840,30},{2841,100},{3576,20},{2771,200},{2840,1}}
            local n,reads=0,0
            local make=a.MakeItemKey
            function a.MakeItemKey(id,...)
                m.emit("ITEM_KEY_ITEM_INFO_RECEIVED",id)
                return make(id,...)
            end
            function a.GetNumReplicateItems()return n end
            function a.ReplicateItems()m.hooks.ReplicateItems()end
            function a.GetReplicateItemInfo(i)
                reads=reads+1
                local lot=lots[i+1]
                return nil,nil,10,nil,nil,nil,nil,nil,nil,10*lot[2],nil,nil,nil,nil,nil,nil,lot[1],i~=5 and (i~=0 or reads>12)
            end
            function a.GetReplicateItemLink(i)if i~=5 then return "item:"..lots[i+1][1]..":" end end
            local cmd=bootClient(m)
            cmd("replicate 15")
            cmd(function()n=#lots;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(8)end)
            local root=CraftDejaForeverAHPhaseFivePrices
            local snap=root.overview
            assert(snap and reads==14 and not next(root.records))
            assert(snap.items["2840/10/0/0"].bad==1 and not snap.items["2840/10/0/0"].tiers[1])
            local function run(expected,at,region)
                local t=model({series=true,profit=true,expected=expected})
                t.wallTime=at;t.region=region
                local command=bootClient(t)
                command("hybrid all 186 0 0 1000 3")
                command(function()t.advance(90)end)
                assert(t.sends==#expected and t.register==0 and t.liveAlarms()==0,t.sends)
                local tests=CraftDejaForeverAHPhaseFiveTests
                return table.concat(tests[#tests],"\n")
            end
            assert(run({},base+2,1):find("overview_missing_or_stale"))
            local text=run({2770,2771,2840,2841,3576},base+10)
            assert(text:find("Vorauswahl 1/") and text:find("Kontrollen 2") and text:find("Vergleich 2657 | Vorauswahl Kontrolle (offen) | Detail Treffer",1,true) and text:find("Max 3") and text:find("report.reused%090",1,true) and text:find("2 × 2841"),text:sub(-950))
            assert(text:find("report.skipped",1,true) and text:find("Vergleich 3304 | Vorauswahl Kontrolle",1,true))
            local warm=run({},base+11)
            assert(warm:find("Detailplan neu 0 | Archiv 5",1,true) and warm:find("report.reused%095",1,true))
            local book=app.newNativeAHPriceStore(root)
            local key="2840/10/0/0"
            local sample=assert(book.historyCandidate(snap.scope,key,base+15))
            assert(sample.eligible==false and sample.observedAt==base+10 and sample.lowestUnitCopper==301
                and sample.externalUnits==276 and sample.scope==snap.scope and sample.itemKey==key)
            sample.lowestUnitCopper=0
            assert(book.historyCandidate(snap.scope,key,base+16).lowestUnitCopper==301)
            assert(not book.historyCandidate("Forever/1/Normal/Alliance",key,base+16))
            assert(not book.historyCandidate(snap.scope,key,base+611) and not root.history)
            assert(run({},base+901):find("overview_missing_or_stale"))
            CraftDejaForeverAHPhaseFivePrices=old
        end)
        check("Hybrid filters: profession, learned, budget and stepped input prices",function()
            GetProfessions=function()return 1 end
            GetProfessionInfo=function()return "Test",nil,20,nil,nil,nil,186 end
            C_TradeSkillUI={GetRecipeInfo=function(id)if id==2657 then return {recipeID=id,learned=true,craftable=false,disabled=false} end end}
            local plan=app.profitPlan(app.hybridOptions("hybrid learned 0 1 5 35 10"))
            local own=app.profitPlan(app.hybridOptions("hybrid professions"))
            GetProfessions,GetProfessionInfo,C_TradeSkillUI=nil,nil,nil
            assert(#own.entries>=17 and #plan.entries==1 and plan.entries[1].learned and plan.entries[1].craftable==false)
            local function assess()
                local quotes={[2770]={itemID=2770,updatedAt=1,rows={{quantity=2,unitCopper=10},{quantity=4,unitCopper=20}}},
                    [2840]={itemID=2840,updatedAt=1,rows={{quantity=20,unitCopper=100}}}}
                local _,rows=app.testProfit(plan,"Forever/3/Normal/Horde",{},nil,1,nil,nil,quotes)
                return rows[1]
            end
            assert(assess().profitableCrafts==2 and assess().net==85)
            plan.options.budget=40
            assert(assess().profitableCrafts==3)
            plan.options.margin=86
            assert(not assess().match)
        end)
        check("Phase 5.6 full catalogue: bounded cross-profession plan, missing and partial evidence",function()
            local plan,ids=app.profitPlan(app.hybridOptions("hybrid all"),nil,true)
            assert(#plan.entries==2025 and #ids==2382 and #app.catalogueIDs()==2434)
            local outputs,keys,skills={},{},{}
            local market="Forever/3/Normal/Horde"
            local overview={scope=market,source="replicate",at=100,items={}}
            for _,e in ipairs(plan.entries) do outputs[e.output]=true;skills[e.skill]=true end
            local n=0
            for _ in pairs(skills) do n=n+1 end
            assert(n==10)
            for _,id in ipairs(ids) do
                local k=id.."/1/0/0"
                keys[id]=k
                overview.items[k]={id=id,bad=0,tiers={[outputs[id] and 500 or 1]=100000}}
            end
            keys[2770]=nil
            overview.items[keys[2589]].bad=1
            local selected,targets,stats=app.shortlist(plan,market,overview,keys,101,{inspect=function()end})
            assert(selected and #targets<=29 and stats.deferred>0 and stats.controls<=2)
            assert(stats.partial>0 and stats.missing>0)
            local seen={}
            for _,id in ipairs(targets) do assert(keys[id] and not seen[id]);seen[id]=true end
            for _,e in ipairs(selected.entries) do
                assert(seen[e.output])
                for id in pairs(e.ingredients) do assert(id==3371 or seen[id]) end
            end
        end)
        check("5.6.1 cold keys: 4097 lots before later IDs, a single retry per tuple, isolation",function()
            local old=CraftDejaForeverAHPhaseFivePrices
            CraftDejaForeverAHPhaseFivePrices=nil
            local m=model({series=true,profit=true})
            m.wallTime=1797500000
            local a=m.host.api
            local n,reads,sends,checks=0,0,0,{}
            local tail={2840,2771,2841,3576,2589,2592}
            function a.GetNumReplicateItems()return n end
            function a.ReplicateItems()sends=sends+1;m.hooks.ReplicateItems()end
            local function item(i)return tail[i-4096] or 2770 end
            function a.GetReplicateItemInfo(i)
                reads=reads+1
                return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,item(i),reads>2*n and item(i)~=2589
            end
            function a.GetReplicateItemLink(i)
                if item(i)~=2589 then return "item:"..(item(i)==3576 and 2770 or item(i))..":" end
            end
            function a.GetItemKeyInfo(k)
                local id=k.itemID
                checks[id]=(checks[id] or 0)+1
                if checks[id]==1 or id==2841 or id==2840 and checks[id]==2 then return end
                return {itemID=id==2592 and 2589 or id,battlePetSpeciesID=0,isCommodity=id~=2771}
            end
            local cmd=bootClient(m)
            C_Item.DoesItemExistByID=function(id)return id~=785 end
            C_Item.IsItemDataCachedByID=function(id)return id==2447 end
            C_Item.GetItemInfo=function()return nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,1 end
            Enum.ItemBind={OnAcquire=1}
            GetFramerate=function()return 60 end
            cmd("replicate 15")
            cmd(function()n=4097+#tail;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(100)end)
            GetFramerate=nil
            local snap=assert(CraftDejaForeverAHPhaseFivePrices.overview,table.concat(CraftDejaForeverAHPhaseFiveTests[#CraftDejaForeverAHPhaseFiveTests],"\n"):sub(-750))
            assert(sends==1 and m.sends==0 and m.register==0 and m.liveAlarms()==0)
            assert(checks[2840]==3 and checks[2770]==2 and m.requested[2770]==1)
            assert(snap.items["2770/10/0/0"].tiers[20]==8194 and snap.items["2840/10/0/0"].tiers[20]==2)
            assert(snap.status[2771]=="non_commodity" and snap.status[2841]=="info_missing")
            assert(snap.status[3576]=="invalid_link" and snap.status[2592]=="identity_conflict")
            assert(snap.status[785]=="unknown_item" and snap.status[2447]=="bind_on_pickup" and snap.status[2450]=="no_listing")
            local raw=snap.items["2589/5/0/0"]
            assert(not next(raw.tiers) and raw.hints[20]==2 and not next(CraftDejaForeverAHPhaseFivePrices.records))
            CraftDejaForeverAHPhaseFivePrices=old
        end)
        if arg[5]~="reference" then
            check("5.6.2: stable key only, changed level and nonzero suffix quarantined",function()
                local old=CraftDejaForeverAHPhaseFivePrices
                CraftDejaForeverAHPhaseFivePrices=nil
                local m=model({series=true,profit=true})
                m.wallTime=1797600000
                local a=m.host.api
                local make,info=a.MakeItemKey,a.GetItemKeyInfo
                local ids,n,reads={2840,2770,2589,2589},0,0
                function a.GetNumReplicateItems()return n end
                function a.ReplicateItems()m.hooks.ReplicateItems()end
                function a.GetReplicateItemInfo(i)
                    return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,ids[i+1],true
                end
                function a.GetReplicateItemLink(i)return "item:"..ids[i+1]..":" end
                function a.MakeItemKey(id,...)
                    local k=make(id,...)
                    if id==2840 and reads>0 then k.itemLevel=11 end
                    if id==2770 then k.itemSuffix=123 end
                    return k
                end
                function a.GetItemKeyInfo(k)
                    reads=reads+1
                    return info(k)
                end
                local cmd=bootClient(m)
                cmd("replicate 15")
                cmd(function()n=#ids;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(100)end)
                local snap=assert(CraftDejaForeverAHPhaseFivePrices.overview)
                assert(snap.status[2840]=="key_changed" and snap.status[2770]=="identity_conflict")
                assert(reads==2 and snap.items["2589/5/0/0"].tiers[20]==4)
                for _,item in pairs(snap.items) do assert(item.id==2589) end
                assert(m.register==0 and m.liveAlarms()==0 and m.sends==0)
                CraftDejaForeverAHPhaseFivePrices=old
            end)
        end
        -- Optional 5.6.2 regression. Use the actual M multiplicities and P dependencies.
        -- The export lost the first level. Historical levels or stand-ins are model data only.
        if arg[4] and arg[5]=="key562" then
            check("5.6.2 live histogram: resolved key followed by a cold MakeItemKey",function()
                local hist,ids,recipes,levels={},{},{},{}
                for line in io.lines(arg[6]) do
                    local id,level=line:match("^M|(%d+)|[^|]+|%d+|%d+/(%d+)/0/0|")
                    if id then levels[tonumber(id)]=tonumber(level) end
                end
                levels[3824]=34 -- observed 5.6 detail
                local active,items,spells,affected,overlap,lost=false,0,0,0,0,0
                for line in io.lines(arg[4]) do
                    if line:match("^START ") then active=line:match("^START 1%.0%.0%-phase5%.6%.2 ") end
                    if active and line:match("^M|") then
                        local v={}
                        for x in line:gmatch("[^|]+") do v[#v+1]=x end
                        local id,count=tonumber(v[2]),tonumber(v[4])
                        assert(not hist[id] and #v==14)
                        local changed=v[3]=="key_changed"
                        if changed then
                            assert(v[11]==id.."/0/0/0" and (v[9]=="commodity" or v[9]=="non_commodity"))
                            lost=lost+count
                            if id~=3824 and levels[id] then overlap=overlap+1 end
                        end
                        local level=tonumber(v[11]:match("^%d+/(%d+)/"))
                        hist[id]={status=changed and v[9] or v[3],level=changed and (levels[id] or 1) or level,
                            signals=tonumber(v[13]),changed=changed,count=count,calls=0}
                        items=items+1
                        for i=1,count do ids[#ids+1]=id end
                    elseif active and line:match("^P|") then
                        local skill,spell,reason,gaps=line:match("^P|(%d+)|(%d+)|([^|]+)|(.+)$")
                        local ref=app.referenceOutputs[tonumber(spell)]
                        local rec=assert(app.testCatalog[tonumber(skill)][tonumber(spell)])
                        if not ref then assert(reason=="no_output_mapping")
                        elseif rec.ingredients[ref[1]] then assert(reason=="self_input")
                        else
                            local open={}
                            for id,why in gaps:gmatch("(%d+):([%w_]+)") do
                                local row=assert(hist[tonumber(id)])
                                assert(why==(row.changed and "key_changed" or row.status))
                                if row.status~="commodity" then open[#open+1]=id..":"..row.status end
                            end
                            if gaps:find("key_changed",1,true) then affected=affected+1 end
                            table.sort(open)
                            recipes[skill.."/"..spell]=#open>0 and table.concat(open,",") or "-"
                        end
                        spells=spells+1
                    end
                end
                assert(items==2434 and spells==2512 and #ids==155196 and affected==1994 and lost==116833 and overlap==334,
                    table.concat({items,spells,#ids,affected,lost,overlap},"/")) -- 331 commodity and three partial
                assert(levels[2840]==10)
                local m=model({series=true,profit=true,benchmark=true})
                local old=CraftDejaForeverAHPhaseFivePrices
                CraftDejaForeverAHPhaseFivePrices=nil
                m.wallTime=1797700000
                local schedule=m.host.timer
                m.host.timer=function(delay,fn)return schedule(delay==0 and 1/96.3 or delay,fn) end
                local a=m.host.api
                local n,reads,sends,extra=0,0,0,2359
                function a.GetNumReplicateItems()return n end
                function a.ReplicateItems()sends=sends+1;m.hooks.ReplicateItems()end
                function a.GetReplicateItemInfo(i)
                    reads=reads+1
                    local id=ids[i+1] or 99999999
                    local row=hist[id]
                    local full=reads>n
                    if full and reads<=2*n and row and not row.changed and row.status=="commodity" and extra>0 then
                        full=false;extra=extra-1
                    end
                    return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,id,full
                end
                function a.GetReplicateItemLink(i)return "item:"..ids[i+1]..":" end
                function a.MakeItemKey(id)
                    local row=hist[id]
                    local level=row.level
                    if row.calls<row.signals or row.changed and row.calls>row.signals then level=0 end
                    return {itemID=id,itemLevel=level,itemSuffix=0,battlePetSpeciesID=0}
                end
                function a.GetItemKeyInfo(k)
                    local row=hist[k.itemID]
                    row.calls=row.calls+1
                    if row.calls<=row.signals then m.emit("ITEM_KEY_ITEM_INFO_RECEIVED",k.itemID);return end
                    if row.status=="info_missing" then return end
                    local info={itemID=k.itemID,battlePetSpeciesID=0}
                    if row.status~="commodity_unknown" then info.isCommodity=row.status=="commodity" end
                    return info
                end
                local cmd=bootClient(m)
                collectgarbage("collect")
                local start=os.clock()
                cmd("replicate 15")
                cmd(function()n=333126;m.advance(20.362743);m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(610)end)
                local spent=os.clock()-start
                local tests=CraftDejaForeverAHPhaseFiveTests
                local after=tonumber(table.concat(tests[#tests],"\n"):match("replica_read | ([%d%.]+) s"))-20.362743
                local snap=assert(CraftDejaForeverAHPhaseFivePrices.overview)
                local keys,mapped,conflicts,wrong={},0,0,0
                for k,v in pairs(snap.items) do
                    assert(k==v.id.."/"..hist[v.id].level.."/0/0" and v.tiers[20]==2*hist[v.id].count)
                    keys[v.id]=k;mapped=mapped+1
                end
                for id,row in pairs(hist) do
                    if snap.status[id]=="key_changed" then conflicts=conflicts+1 end
                    if snap.status[id]~=row.status then wrong=wrong+1 end
                end
                local all=app.profitPlan(app.hybridOptions("hybrid all"),nil,true)
                local _,targets,stats=app.shortlist(all,snap.scope,snap,keys,snap.at+112,{inspect=function()end})
                local mismatch=0
                for _,e in ipairs(all.entries) do
                    if assert(recipes[e.skill.."/"..e.id])~=(stats.gaps[e.id] or "-") then mismatch=mismatch+1 end
                end
                print(("5.6.2 model M=%d P=%d changed=%d mapped=%d missing=%d different_gaps=%d 3449=%s rereads=%d frame_s=%.3f per100k=%.3f lua_s=%.3f"):format(
                    items,spells,conflicts,mapped,stats.missing,mismatch,stats.gaps[3449] or "-",reads-2*n,after,after*100000/n,spent))
                assert(sends==1 and m.sends==0 and m.register==0 and m.liveAlarms()==0 and #targets<=29 and reads-2*n==2359)
                assert(wrong==0 and mapped==822 and conflicts==0 and mismatch==0 and not stats.gaps[3449])
                CraftDejaForeverAHPhaseFivePrices=old
            end)
        end
        if arg[5]~="reference" then
            check("5.6.2.1: request, key event, 2840/10, cold fallback; zero alone cannot qualify",function()
                local old=CraftDejaForeverAHPhaseFivePrices
                CraftDejaForeverAHPhaseFivePrices=nil
                local m=model({series=true,profit=true})
                m.wallTime=1797800000
                local a=m.host.api
                local n,calls=0,0
                local ids={2840,2770,2840}
                function a.GetNumReplicateItems()return n end
                function a.ReplicateItems()m.hooks.ReplicateItems()end
                function a.GetReplicateItemInfo(i)
                    return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,ids[i+1],true
                end
                function a.GetReplicateItemLink(i)return "item:"..ids[i+1]..":" end
                function a.MakeItemKey(id,l,s,p)
                    assert(l==0 and s==0 and p==0)
                    if id==2840 then calls=calls+1 end
                    return {itemID=id,itemLevel=id==2840 and calls==2 and 10 or 0,itemSuffix=0,battlePetSpeciesID=0}
                end
                function a.GetItemKeyInfo(k)
                    if k.itemID==2840 and calls==1 then m.emit("ITEM_KEY_ITEM_INFO_RECEIVED",2840);return end
                    return {itemID=k.itemID,battlePetSpeciesID=0,isCommodity=true}
                end
                local cmd=bootClient(m)
                cmd("replicate 15")
                cmd(function()n=#ids;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(100)end)
                local snap=assert(CraftDejaForeverAHPhaseFivePrices.overview)
                assert(calls==3 and snap.items["2840/10/0/0"].tiers[20]==4)
                assert(snap.status[2770]=="key_unresolved" and not snap.items["2770/0/0/0"])
                local logs=CraftDejaForeverAHPhaseFiveTests
                assert(table.concat(logs[#logs],"\n"):find("|2840/0/0/0|2|1|2|2840/10/0/0|event|request_only",1,true))
                assert(m.register==0 and m.liveAlarms()==0 and m.sends==0)
                CraftDejaForeverAHPhaseFivePrices=old
            end)
        end
        if arg[5]=="limit" then
            -- Only the overview and first 14 send keys are observed. No detail
            -- count/full flag was exported for 7909. Inject those independently.
            local scope="Forever/3/Normal/Horde"
            local snap={scope=scope,at=1797270615,source="replicate",items={},status={}}
            local keys,hints,levels,observed={},{},{},{}
            local function tiers(tail)
                local t={}
                for p,n in tail:gmatch("|(%d+)=(%d+)") do t[tonumber(p)]=tonumber(n) end
                return t
            end
            local active,send
            for line in io.lines(arg[4]) do
                if line:match("^START ") then active=line:match("^START 1%.0%.0%-phase5%.6%.2%.1 ") end
                if active then
                    local id,status,count,key=line:match("^M|(%d+)|([^|]+)|(%d+)|([^|]+)")
                    if id then
                        id=tonumber(id)
                        snap.status[id]=status
                        if key~="-" then
                            keys[id]=key
                            levels[id]=assert(tonumber(key:match("^%d+/(%d+)/")))
                            snap.items[key]={id=id,bad=status=="commodity" and 0 or 1,tiers={}}
                        end
                    end
                    local k,tail=line:match("^K|([^|]+)|%d+(.*)$")
                    if k then snap.items[k].tiers=tiers(tail) end
                    local h,part=line:match("^H|(%d+)(.*)$")
                    if h then hints[tonumber(h)]=tiers(part) end
                    local i,p,q=line:match("^R | (%d+) | (%d+) | (%d+)")
                    if i then snap.items[keys[tonumber(i)]].tiers[tonumber(p)]=tonumber(q) end
                    if line:match("^report.trace%.%d+%.kind%s+send$") then send=true end
                    local value=line:match("^report.trace%.%d+%.value%s+(%d+/%d+/0/0)")
                    if send and value then observed[#observed+1]=value;send=false end
                end
            end
            for id,t in pairs(hints) do snap.items[keys[id]].hints=t end
            local plan=app.profitPlan(app.hybridOptions("hybrid all"),nil,true)
            local _,ids,stats=app.shortlist(plan,scope,snap,keys,1797270736,{inspect=function()end})
            assert(#ids==29 and stats.positive==229 and #observed==14 and observed[14]=="7909/45/0/0",
                table.concat({#ids,stats.positive,#observed,observed[14] or "-"},"/"))
            for i,k in ipairs(observed) do assert(keys[ids[i]]==k) end
            local function series(count,mode)
                local old=CraftDejaForeverAHPhaseFivePrices
                local root={schema=1,records={},overview=snap}
                CraftDejaForeverAHPhaseFivePrices=root
                local m=model({series=true,profit=true,expected=ids,detailLevels=levels,limitCount=count,limitMode=mode})
                m.faction,m.side,m.wallTime="Horde","Horde",1797270736
                local command=bootClient(m)
                command("hybrid all")
                command(function()m.advance(420)end)
                command("report")
                local export=m.export
                local state=export:match("report.state%s+([%w_]+)")
                local stored=tonumber(export:match("report.stored%s+(%d+)"))
                print(("7909/45/0/0 position=14 count=%d mode=%s state=%s sends=%d stored=%s peak=%d"):format(
                    count,mode,tostring(state),m.sends,tostring(stored),m.peak))
                assert(m.register==0 and m.liveAlarms()==0 and m.peak<=40 and export:find("report.cleanup\tcomplete",1,true))
                local key=scope.."\n"..observed[14]
                if count==128 then
                    assert(state=="done" and stored==29 and #root.records[key].rows==128)
                else
                    assert(not root.records[key] and root.lastRun.incomplete and root.records[scope.."\n"..observed[13]])
                    if mode=="edges" then
                        assert(state=="partial" and m.sends==29 and stored==26 and root.lastRun.excluded[observed[14]])
                        assert(export:find("report.progress.excluded\t3",1,true) and export:find("report.progress.remaining\t0",1,true))
                        assert(not root.records[scope.."\n"..observed[1]] and not root.records[scope.."\n"..keys[ids[29]]])
                    elseif mode=="full" then
                        assert(state=="partial" and m.sends==29 and stored==28 and root.records[scope.."\n"..keys[ids[15]]])
                    else
                        assert(state==mode and m.sends==14 and stored==13)
                    end
                    local logs=CraftDejaForeverAHPhaseFiveTests
                    local text=table.concat(logs[#logs],"\n")
                    assert(text:find("UNVOLLSTÄNDIG",1,true) and text:find("7909/45/0/0",1,true)
                        and text:find("Grenze 128 | beobachtet "..count,1,true))
                    command("profit")
                    assert(m.export:find("UNVOLLSTÄNDIG",1,true) and m.export:find("7909 missing_price",1,true))
                end
                CraftDejaForeverAHPhaseFivePrices=old
            end
            check("live plan #14: 128 at the boundary",function()series(128,"full")end)
            check("live plan #14: 129 complete rows never become prices",function()series(129,"full")end)
            check("live plan: isolated limits at first, middle and last position",function()series(129,"edges")end)
            check("live plan #14: changing count blocks transition",function()series(129,"changed")end)
            check("live plan #14: incomplete oversized header stops",function()series(153,"limit")end)
            check("live plan #14: foreign call during limit confirmation stops",function()series(153,"foreign")end)
        end
        if arg[5]=="lots" then
            check("5.6.2.2 replay: real ID multiplicities, synthetic links, bindings and unit lots",function()
                local ids,hist,n,use={}, {},0,false
                for l in io.lines(arg[4]) do
                    local v={}
                    if l:match("^START ") then use=l:find("START 1.0.0-phase5.6.2.2 ",1,true) end
                    if use and l:match("^M|") then
                        for s in l:gmatch("[^|]+") do v[#v+1]=s end
                        local id=tonumber(v[2])
                        hist[id]={partial=v[3]=="partial",single=v[3]=="non_commodity",level=v[3]~="missing_info" and tonumber(v[15]:match("^%d+/(%d+)/")),qty=tonumber(v[4])}
                    end
                end
                local sorted={}
                for id in pairs(hist) do sorted[#sorted+1]=id end
                table.sort(sorted)
                for _,id in ipairs(sorted) do
                    for i=1,hist[id].qty do ids[#ids+1]=id end
                end
                assert(#sorted==2434 and #ids<354771)
                local m=model({series=true,profit=true,benchmark=true})
                local old=CraftDejaForeverAHPhaseFivePrices
                CraftDejaForeverAHPhaseFivePrices=nil
                m.wallTime=1797900000
                local schedule=m.host.timer
                m.host.timer=function(delay,fn)return schedule(delay==0 and 1/92.2 or delay,fn) end
                local a=m.host.api
                local calls=0
                function a.GetNumReplicateItems()return n end
                function a.ReplicateItems()m.hooks.ReplicateItems()end
                function a.GetReplicateItemInfo(i)
                    calls=calls+1
                    return nil,nil,1,nil,nil,nil,nil,1,nil,100,nil,nil,nil,nil,nil,0,ids[i+1] or 99999999,true
                end
                function a.GetReplicateItemLink(i)return "item:"..ids[i+1]..":::::::::" end
                function a.MakeItemKey(id)
                    return {itemID=id,itemLevel=hist[id].level or 0,itemSuffix=0,battlePetSpeciesID=0}
                end
                function a.GetItemKeyInfo(k)
                    if hist[k.itemID].level then return {itemID=k.itemID,battlePetSpeciesID=0,isCommodity=not hist[k.itemID].single} end
                end
                local cmd=bootClient(m)
                function C_Item.GetItemInfo(id)
                    return "Test","item:"..id..":::::::::",1,hist[id].level,1,nil,nil,1,"",nil,2,4,0,0
                end
                function C_Item.GetDetailedItemLevelInfo(link)return hist[tonumber(link:match("item:(%d+)"))].level end
                collectgarbage("collect")
                local mem,start=gcinfo(),os.clock()
                cmd("replicate 15")
                cmd(function()n=354771;m.advance(37.805);m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(610)end)
                local spent,heap=os.clock()-start,gcinfo()-mem
                local snap=assert(CraftDejaForeverAHPhaseFivePrices.overview)
                local singles,lots,commodities,keys=0,0,0,{}
                for id,row in pairs(snap.singles or {}) do
                    assert(row.seen==hist[id].qty and row.hint==row.seen and row.low==100)
                    singles,lots=singles+1,lots+row.hint
                end
                for key,row in pairs(snap.items) do
                    assert(not hist[row.id].single)
                    keys[row.id]=key
                    commodities=commodities+1
                end
                assert(commodities==787 and calls==709542 and m.liveAlarms()==0 and m.register==0,commodities.."/"..calls)
                local candidates=0
                if app.auctionPlan then
                    assert(singles==824 and lots==51766)
                    local opts=app.hybridOptions("hybrid all")
                    opts.items=true
                    local plan=assert(app.profitPlan(opts,nil,true))
                    local selected,requests,stats=app.auctionPlan(plan,snap,keys,3371)
                    candidates=stats.controls+stats.deferred
                    assert(selected and #requests<=29 and (#selected.entries>5 or not stats.allocations) and candidates==790,candidates)
                    -- Reapply the partial flags from the original M evidence (lot prices above are synthetic).
                    for id,rec in pairs(hist) do if rec.partial then snap.status[id]="partial" end end
                    for id in pairs(snap.singles) do keys[id]=nil end
                    local _,_,split=app.auctionPlan(plan,snap,keys,3371)
                    assert(split.partial==433 and split.eligible-split.partial==357)
                end
                collectgarbage("collect")
                print(("5.6.3 replay C=%d NC=%d lots=%d candidates=%d lua_s=%.3f KiB_end=%d KiB_gc=%d"):format(
                    commodities,singles,lots,candidates,spent,heap,gcinfo()-mem))
                CraftDejaForeverAHPhaseFivePrices=old
            end)
        end

        if arg[5]=="workflow" then
            local review
            if arg[6]~="old" then review=assert(loadfile("tools/forever-ah-phase2/VerifyView.lua"))() end
            assert(loadfile("tools/forever-ah-phase2/VerifyWorkflow.lua"))(app,model,bootClient,check,arg[4],arg[6]=="old",arg[7],arg[3],review)
        end
        if arg[5]=="prices" then
            assert(loadfile("tools/forever-ah-phase2/VerifyPrices.lua"))(app,model,bootClient,check,arg[4],arg[6]=="old",arg[7])
        end
        if arg[5]=="budget" then
            assert(loadfile("tools/forever-ah-phase2/VerifyBudget.lua"))(app,model,bootClient,check,arg[4],arg[6]=="old")
        end
        if arg[5]=="pair" then
            assert(loadfile("tools/forever-ah-phase2/VerifyPair.lua"))(app,model,bootClient,check,arg[4],arg[6]=="old")
        end
        -- Optional A/B comparison using observed multiplicities, not invented live prices.
        if arg[4] and arg[5]~="key562" and arg[5]~="limit" and arg[5]~="lots" and arg[5]~="pair" and arg[5]~="budget" and arg[5]~="prices" and arg[5]~="workflow" then
            check("5.6.1 live histogram, simulated key delivery and stable lots",function()
                local hist,ids,total,seen={}, {},0,0
                for line in io.lines(arg[4]) do
                    local id,status,count,key,last=line:match("^M|(%d+)|([^|]+)|(%d+)|([^|]+)|[^|]+|[^|]+|[^|]+|([^|]+)$")
                    if id then
                        id=tonumber(id)
                        hist[id]={qty=2*tonumber(count),status=status,last=last,level=tonumber(key:match("^%d+/(%d+)/")) or (id==3824 and 34 or 1)}
                        for i=1,tonumber(count) do ids[#ids+1]=id end
                        if tonumber(count)>0 then seen=seen+1 end
                    end
                end
                assert(seen==1645 and #ids==153110,#ids)
                local m=model({series=true,profit=true,benchmark=true})
                local old=CraftDejaForeverAHPhaseFivePrices
                CraftDejaForeverAHPhaseFivePrices=nil
                m.wallTime=1797900000
                local schedule=m.host.timer
                m.host.timer=function(delay,fn)return schedule(delay==0 and 1/75.6 or delay,fn) end
                local a=m.host.api
                local reads,sends,lookups,extra,events=0,0,0,2156,0
                function a.GetNumReplicateItems()return total end
                function a.ReplicateItems()sends=sends+1;m.hooks.ReplicateItems()end
                function a.GetReplicateItemInfo(i)
                    reads=reads+1
                    local id=ids[i+1] or 99999999
                    local row=hist[id]
                    local full=reads>total
                    if full and reads<=2*total and row and row.last=="-" and row.status~="non_commodity" and extra>0 then
                        full=false;extra=extra-1
                    end
                    return nil,nil,2,nil,nil,nil,nil,nil,nil,40,nil,nil,nil,nil,nil,nil,id,full
                end
                function a.GetReplicateItemLink(i)return "item:"..ids[i+1]..":" end
                function a.MakeItemKey(id)
                    return {itemID=id,itemLevel=hist[id].level,itemSuffix=0,battlePetSpeciesID=0}
                end
                function a.GetItemKeyInfo(k)
                    local id=k.itemID
                    local row=hist[id]
                    row.calls=(row.calls or 0)+1
                    lookups=lookups+1
                    if row.calls==1 then
                        row.signal=m.t
                        -- Synchronous deliveries. Deduplicate two or three events per ID.
                        for j=1,events<1938 and 3 or 2 do
                            events=events+1
                            m.emit("ITEM_KEY_ITEM_INFO_RECEIVED",id)
                        end
                        return
                    end
                    if row.status=="info_missing" then
                        if id~=3824 or m.t-row.signal>.25 then return end
                    elseif row.last=="info_missing" and row.calls<3 then return end
                    return {itemID=id,battlePetSpeciesID=0,isCommodity=row.status~="non_commodity"}
                end
                local cmd=bootClient(m)
                collectgarbage("collect")
                local start=os.clock()
                cmd("replicate 15")
                cmd(function()total=321965;m.advance(29.610);m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(610)end)
                local spent=os.clock()-start
                local tests=CraftDejaForeverAHPhaseFiveTests
                local text=table.concat(tests[#tests],"\n")
                local elapsed=tonumber(text:match("replica_read | ([%d%.]+) s"))
                local snap=assert(CraftDejaForeverAHPhaseFivePrices.overview)
                local n=0
                for k,v in pairs(snap.items) do
                    n=n+1
                    assert(v.tiers[20]==hist[v.id].qty)
                end
                local got=snap.items["3824/34/0/0"]~=nil
                local after=elapsed-29.610
                print(("A/B model only: events=%d calls=%d rereads=%d mapped=%d 3824=%s frame_s=%.3f frame_s_per_100k=%.3f lua_s=%.3f"):format(
                    events,lookups,reads-2*total,n,tostring(got),after,after*100000/total,spent))
                assert(events==3936 and extra==0 and sends==1 and m.sends==0 and m.register==0 and m.liveAlarms()==0)
                for id in pairs(hist) do if hist[id].calls then assert(m.requested[id]==1) end end
                if arg[5]=="reference" then
                    assert(n==488 and not got and reads-2*total==117657)
                else
                    assert(got and n==489 and reads-2*total<3000)
                end
                CraftDejaForeverAHPhaseFivePrices=old
            end)
        end
        check("Phase 5.3 readiness refusal, cleanup and saved failure",function()
            CraftDejaForeverAHPhaseFivePrices=nil
            local m=model({series=true,profit=true})
            local command=bootClient(m)
            command("sample")
            command(function()m.advance(2.9);m.notReady=true;m.advance(100)end)
            local tests=CraftDejaForeverAHPhaseFiveTests
            local evidence=table.concat(tests[#tests],"\n")
            assert(m.sends==1 and m.register==0 and m.liveAlarms()==0 and evidence:find("not_ready") and evidence:find("cleanup=complete"),evidence:sub(1,300))
            if arg[3] then
                local file=assert(io.open(arg[3],"wb"))
                file:write("CraftDejaForeverAHPhaseFiveTests = {\n")
                for _,run in ipairs(tests) do
                    file:write("{\n")
                    for _,line in ipairs(run) do file:write(string.format("%q,\n",line)) end
                    file:write("},\n")
                end
                file:write("}\n");file:close()
            end
        end)
        check("Tier capacity, fees, ordering, thresholds, missing and stale quotes",function()
            local plan,ids=app.profitPlan()
            local materials={}
            for _,id in ipairs(ids) do materials[#materials+1]={itemID=id,itemKey=id} end
            local function inspect(_,id)
                if id==2592 then return nil,"missing_price" end
                if id==4306 then return {status="incomplete",ageSeconds=1} end
                if id==4338 then return {status="stale",ageSeconds=999} end
                local rows={{unitCopper=40,quantity=10,ownerQuantity=0}}
                if id==1251 then rows[1].unitCopper=198 end
                if id==2589 then rows={{unitCopper=4,quantity=1,ownerQuantity=0},{unitCopper=10,quantity=3,ownerQuantity=0},
                    {unitCopper=20,quantity=8,ownerQuantity=0}} end
                return {rows=rows,status="recent_observation",ageSeconds=1,updatedAt=99}
            end
            local book={inspect=inspect}
            local text,results,quotes,settings=app.testProfit(plan,"test/Horde",book,materials,100)
            local byID,planned={},{}
            for i,row in ipairs(results) do byID[row.recipeID]=row;planned[row.recipeID]=plan.recipes[i] end
            local rows={byID[3275],byID[3276]}
            assert(byID[2659].outputQuantity==2 and byID[2659].gross==80 and byID[2659].cost==80)
            assert(byID[2331].cost==97 and byID[2332].cost==137)
            local combined=app.profit.order({recipes={planned[2331],planned[2332]},rejected={}},quotes,settings)
            assert(combined.cost==217 and combined.purchaseLines[3371].quote.vendorRemainder==3)
            local cross=app.profit.order({recipes={planned[3276],planned[2963]},rejected={}},quotes,settings)
            assert(cross.cost==34 and cross.purchaseLines[2589].quote.auctionQuantity==4)
            assert(rows[1].fee==9 and rows[1].net==185 and rows[2].net==24 and rows[2].profitableCrafts==2)
            assert(text:find("Netto 185")<text:find("Netto 24") and text:find("incomplete") and text:find("missing_price") and text:find("stale"))
            assert(app.testProfit(plan,"test/Horde",book,materials,100,25,0):find("Treffer 1/20"))
            assert(app.testProfit(plan,"test/Horde",book,materials,100,0,95):find("Treffer 0/20"))
            assert(app.testProfit(plan,"test/Blackwater",book,materials,100):find("Treffer 0/20"))
        end)
        print("Native AH candidate cases: "..tests)
        return
    end
    check("activation is idle on load, AH show and a fresh UI; exact slash starts once and exports",function()
        local m=model({series=phase3Package})
        local command,messages=bootClient(m)
        m.emit("PLAYER_ENTERING_WORLD");m.emit("AUCTION_HOUSE_SHOW")
        command("report");command("stop");command("start extra");m.advance(10)
        assert(m.sends==0 and m.frames==0 and next(m.hooks)==nil and #m.alarms==0)
        assert(command("start"):find("started",1,true))
        assert(command("start"):find("used",1,true))
        local finished=command(function()m.advance(90)end)
        command("report")
        local sends=phase3Package and 5 or 1
        if phase3Package then
            local seconds=finished and finished:match("done · 5/5 Materialien · (%d+%.%d%d) s · Rückbau complete$")
            local duration=tonumber(m.export:match("report%.elapsed\t([%d%.]+)"))
            local completions=0
            for _,message in ipairs(messages) do if message:find("Rückbau",1,true) then completions=completions+1 end end
            assert(seconds and duration and tonumber(seconds)==tonumber(("%.2f"):format(duration)) and completions==1)
        end
        local header=phase4Package and "Phase 4\t1.0.0-phase4.3" or phase3Package and "Phase 3\t1.0.0-phase3.2" or "Phase 2\t1.0.0-activation.4"
        assert(m.sends==sends and not m.visible and m.liveAlarms()==0 and m.register==0)
        assert(m.export:find("CraftDeja Forever AH "..header.."\tForever 1.60.1 / 71346 / 16001",1,true)==1)
        assert(m.export:find("report.state\tdone",1,true) and m.export:find("report.cleanup\tcomplete",1,true)
            and m.export:find("report.nativeSends\t"..sends,1,true) and m.export:find("report.nativeHook\t"..sends,1,true))
        if phase3Package then
            local previous
            for index,id in ipairs({2840,2770,2589,2835,2447}) do
                local prefix="report.materials."..index.."."
                assert(m.export:find(prefix.."itemID\t"..id,1,true)
                    and m.export:find(prefix.."quantity\t"..(92*index),1,true)
                    and m.export:find(prefix.."lowestUnitPrice\t"..(100*index+1),1,true))
                local sent=tonumber(m.export:match("materials%."..index.."%.sentAt\t([%d%.]+)"))
                local done=tonumber(m.export:match("materials%."..index.."%.verifiedAt\t([%d%.]+)"))
                assert(sent and done and done>=sent and (not previous or sent-previous>=4-1e-8))
                previous=done
            end
            assert(m.export:find("report.progress.completed\t5",1,true))
            command("report 2447")
            assert(m.export:find("report.diagnosticPrices.requestKey\t2447/5/0/0",1,true)
                and m.export:find("report.diagnosticPrices.sample.46.price\t546",1,true)
                and m.export:find("report.diagnosticPrices.sample.46.quantity\t10",1,true))
        end
        assert(m.export:find("report.diagnosticPrices.count\t46",1,true))
        assert(command("start"):find("used",1,true))
        local fresh=model();bootClient(fresh);fresh.emit("AUCTION_HOUSE_SHOW");fresh.advance(80)
        assert(fresh.sends==0 and fresh.frames==0 and next(fresh.hooks)==nil and #fresh.alarms==0)
    end)
    if phase4Package then
        check("Phase 4 retains isolated prices across reload and an incomplete follow-up",function()
            CraftDejaForeverAHPhaseFourPrices=nil
            local scope="Forever/3/Normal/Alliance"
            local first=model({series=true})
            first.realmMissing=true
            local api=first.host.api
            local makeKey,metadata=api.MakeItemKey,api.GetItemKeyInfo
            api.MakeItemKey=function(id,...)
                local key=makeKey(id,...)
                if (id==2770 or id==2835) and (not (first.requested and first.requested[id]) or first.t<1) then
                    key.itemLevel=0
                end
                return key
            end
            api.GetItemKeyInfo=function(key)
                if key.itemLevel==0 then return nil end
                return metadata(key)
            end
            local command=bootClient(first)
            command("start");command(function()first.advance(.5)end);command("report")
            assert(first.export:find("report.state\tpreloading",1,true) and first.sends==0 and first.frames==0)
            for _,id in ipairs({2840,2770,2589,2835,2447}) do assert(first.requested[id]==1) end
            command(function()first.advance(90)end);command("report")
            assert(first.export:find("report.stored\t5",1,true),first.export)
            local root=CraftDejaForeverAHPhaseFourPrices
            local reload=model({series=true})
            reload.closed=true
            command=bootClient(reload);command("price 2770/10/0/0")
            assert(reload.sends==0 and reload.export:find("report.priceStatus\trecent_observation",1,true)
                and reload.export:find("report.storedPrice.rows.1.unitCopper\t201",1,true))
            local book=assert(app.newNativeAHPriceStore(root))
            local firstPrice=assert(book.inspect(scope,"2770/10/0/0",1796415928))
            local quote,reason=book.get(scope,"2770/10/0/0",1796415928)
            assert(quote==nil and reason=="diagnostic_only" and firstPrice.market==nil)
            local followup=model({series=true,crossItemKey=true})
            followup.wallTime=1796415930;command=bootClient(followup)
            command("start");command(function()followup.advance(90)end)
            local saved=assert(book.inspect(scope,"2770/10/0/0",1796415930))
            assert(saved.updatedAt==firstPrice.updatedAt and saved.rows[1].quantity==firstPrice.rows[1].quantity
                and saved.latestAttempt=="incomplete" and saved.attribution=="unverified" and saved.freshness=="unverified")
            assert(book.inspect(scope,"2770/10/0/0",1796416831).status=="stale")
            assert(not book.inspect("Forever/71346/OtherRealm/Alliance","2770/10/0/0",1796415930))
        end)
        check("Phase 4 manual neutral market survives restart without mixing rules, regions or characters",function()
            CraftDejaForeverAHPhaseFourPrices=nil
            local m=model({series=true})
            m.realmMissing,m.noRules,m.noNPC=true,true,true
            local command=bootClient(m)
            command("price 2840/10/0/0")
            assert(m.export:find("priceStatus\truleset_unknown",1,true))
            assert(command("market pvp neutral"):find("Forever/3/PvP/Blackwater",1,true))
            command("start");command(function()m.advance(90)end);command("report")
            assert(m.export:find("report.stored\t5",1,true))
            local reload=model({series=true})
            reload.noRules,reload.realmMissing,reload.closed=true,true,true
            command=bootClient(reload)
            command("price 2840/10/0/0")
            assert(reload.export:find("report.storedPrice.quantity\t92",1,true))
            reload.region=1
            assert(command("market"):find("ruleset_unknown",1,true))
            reload.region,reload.player=3,"Player-2-555"
            assert(command("market"):find("ruleset_unknown",1,true))
            reload.noRules,reload.pvp,reload.rp,reload.closed=false,true,true,false
            assert(command("market"):find("Forever/3/RP-PvP/Alliance",1,true))
            assert(command("market normal alliance"):find("market_conflict",1,true))
            command("price 2840/10/0/0")
            assert(reload.export:find("priceStatus\tmissing_price",1,true) and reload.sends==0)
        end)
        check("Phase 4 changed market cannot write",function()
            CraftDejaForeverAHPhaseFourPrices=nil
            local m=model({series=true})
            local command=bootClient(m)
            command("start");m.region=1;command(function()m.advance(90)end);command("report")
            assert(m.export:find("archiveStatus\tscope_changed",1,true))
            assert(next(CraftDejaForeverAHPhaseFourPrices.records)==nil)
        end)
        check("Phase 4 stops cold preload at its deadline without native work",function()
            local m=model({series=true})
            local metadata=m.host.api.GetItemKeyInfo
            m.host.api.GetItemKeyInfo=function(key)
                if key.itemID~=2770 then return metadata(key) end
            end
            local command=bootClient(m)
            command("start");command(function()m.advance(10)end);command("report")
            assert(m.export:find("report.state\titem_data_timeout",1,true) and m.export:find("report.cleanup\tcomplete",1,true))
            assert(m.sends==0 and m.frames==0 and m.liveAlarms()==0 and m.requested[2770]==1)
        end)
        check("Phase 4 diagnoses unknown market separately and does not archive",function()
            CraftDejaForeverAHPhaseFourPrices=nil
            local m=model({series=true})
            m.factionMissing=true
            local command=bootClient(m)
            command("start");command(function()m.advance(90)end);command("report")
            assert(m.sends==5 and m.export:find("report.state\tdone",1,true)
                and m.export:find("report.scopeStatus\tfaction_unknown",1,true)
                and m.export:find("report.archiveStatus\tfaction_unknown",1,true)
                and next(CraftDejaForeverAHPhaseFourPrices.records)==nil)
        end)
    end
    check("activation consumes a wrong-build refusal and a manual stop without sending",function()
        local wrong=model();wrong.build="71345"
        local command=bootClient(wrong)
        assert(command("start"):find("start_refused",1,true))
        wrong.build="71346"
        assert(command("start"):find("used",1,true) and wrong.frames==0 and wrong.sends==0 and next(wrong.hooks)==nil)
        local m=model();command=bootClient(m)
        assert(command("start"):find("started",1,true))
        local finished=command("stop")
        if phase3Package then assert(finished:find("stopped · 0/5 Materialien · 0.00 s · Rückbau complete",1,true)) end
        m.advance(90);command("report")
        assert(command("start"):find("used",1,true) and m.sends==0 and m.liveAlarms()==0 and m.register==0)
        assert(m.export:find("report.state\tstopped",1,true) and m.export:find("report.cleanup\tcomplete",1,true)
            and not m.export:find("report.diagnosticPrices",1,true))
    end)
end
check("Phase 2 quiet timer keeps its registration deadline despite a delayed handle",function()
    local preparing=536427.3577949
    local observedCallback=536429.3583378
    for _,early in ipairs({true,false}) do
        local m=model()
        m.t=preparing
        local register=m.host.timer
        local due,rearmed
        m.host.timer=function(delay,action)
            local handle=register(delay,action)
            if not due and delay==2 then
                due=handle.at
                -- The timer is already scheduled. Model a later handle return and quiet notification.
                m.t=m.t+.001
                handle.at=early and due-.0001 or observedCallback
            elseif early and due and m.t==due-.0001 then
                assert(not rearmed and delay==due-m.t)
                rearmed=handle
                handle.at=due-.00005
            end
            return handle
        end
        assert(m.diagnostic.start() and due==preparing+2)
        m.advance(preparing+7)
        if early then
            local r=verdict(m,"api_error",0,"complete")
            local entry=r.queue.log[#r.queue.log]
            assert(rearmed and rearmed.fired and entry.signal=="early quiet timer" and entry.at==due-.00005)
        else
            local r=verdict(m,"done",1,"complete")
            assert(observedCallback>=due and observedCallback<due+.001)
            assert(r.evidence.send.at==observedCallback and r.diagnosticPrices.count==46)
        end
        assert(m.liveAlarms()==0 and not m.diagnostic.start())
    end
end)
check("Phase 2 waits once before Ready and stops if foreign traffic interrupts the wait",function()
    local preparing=536427.3577949
    local entry,due,readyReturn=536429.3576949,536429.3577949,536429.3586949
    assert(entry<due and due<readyReturn)
    for _,foreign in ipairs({false,true}) do
        local readyCallsAtEntry=0
        local m=model({onReady=function(s)
            if s.t==entry then
                readyCallsAtEntry=readyCallsAtEntry+1
                s.t=readyReturn
            end
        end})
        m.t=preparing
        local register=m.host.timer
        local first,rearmed
        m.host.timer=function(delay,action)
            local handle=register(delay,action)
            if not first and delay==2 then
                first=handle
                assert(handle.at==due)
                handle.at=entry
            elseif first and m.t==entry then
                assert(not rearmed and delay==due-entry)
                rearmed=handle
            end
            return handle
        end
        assert(m.diagnostic.start() and first)
        m.advance(entry)
        local pending=m.diagnostic.read()
        assert(rearmed and rearmed.at==due and pending.nativeSends==0 and readyCallsAtEntry==0 and m.reads==0)
        first.fn() -- A late delivery of the original callback must not consume the replacement.
        assert(m.diagnostic.read().nativeSends==0 and not rearmed.cancelled)
        if foreign then
            m.foreign("RequestMoreBrowseResults")
            assert(rearmed:IsCancelled())
        end
        m.advance(preparing+7)
        local r=verdict(m,foreign and "foreign" or "done",foreign and 0 or 1,"complete")
        if not foreign then
            assert(rearmed.fired and r.evidence.send.at==due and r.diagnosticPrices.count==46)
        end
        assert(r.registered>0 and r.registered==r.removed and m.liveAlarms()==0 and not m.diagnostic.start())
    end
end)
if phase3Package then
    check("Phase 3 isolates only a preceding material's keyed update during transition",function()
        for _,kind in ipairs({"previous","other","malformed","outbound"}) do
            local m=model({series=true})
            local register=m.host.timer
            local delivered
            m.host.timer=function(seconds,callback)
                local handle=register(seconds,callback)
                if not delivered and m.sends==1 and seconds==2 then
                    delivered=true
                    m.cache[2840][1].unitPrice=1
                    if kind=="other" then
                        m.emit(UPDATE,2770)
                    elseif kind=="malformed" then
                        m.emit(UPDATE,2840,nil)
                    else
                        m.emit(UPDATE,2840)
                        if kind=="outbound" then m.foreign("RefreshCommoditySearchResults",2840) end
                    end
                end
                return handle
            end
            assert(m.diagnostic.start());m.advance(70)
            assert(delivered)
            local success=kind=="previous"
            local r=verdict(m,success and "done" or "foreign",success and 5 or 1,"complete")
            assert(#r.materials==(success and 5 or 1) and r.materials[1].lowestUnitPrice==101)
            if success then
                assert(r.materials[2].itemID==2770 and r.materials[2].lowestUnitPrice==201 and r.materials[2].quantity==184)
            end
            assert(m.liveAlarms()==0)
        end
    end)
    check("Phase 3 stops between materials when native Ready turns false",function()
        local m=model({series=true});assert(m.diagnostic.start())
        m.advance(3.5)
        assert(m.sends==1)
        m.notReady=true;m.advance(70)
        local r=verdict(m,"not_ready",1,"complete")
        assert(#r.materials==1 and r.materials[1].itemID==2840 and m.liveAlarms()==0)
    end)
    check("Phase 3 rejects an earlier item's full key on the next search",function()
        local m=model({series=true,crossItemKey=true});assert(m.diagnostic.start());m.advance(70)
        local r=verdict(m,"foreign",2,"complete")
        assert(#r.materials==1 and r.materials[1].itemID==2840 and not m.diagnostic.read(2770).diagnosticPrices
            and m.liveAlarms()==0)
    end)
end
print("Native AH candidate cases: "..tests)
