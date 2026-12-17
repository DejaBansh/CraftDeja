-- SPDX-License-Identifier: MIT
-- Integrated scenarios, plus an optional private 5.10 SavedVariables COPY.
local app,check,query=...
local W,H=app.watch,app.timeline
local now,market=1797342120,"Forever/3/Normal/Horde"
local key="765/5/0/0"
local instrument=market.."|"..key.."|C:unit|-"
if arg[6] then
    check("5.10 private copy: six instruments, memberships, category, immutable original",function()
        local env={}
        setfenv(assert(loadfile(arg[6])),env)()
        local orig=assert(env.CraftDejaForeverAHObservations)
        assert(orig.schema==1)
        local before=collectgarbage("count")
        local at=os.clock()
        CraftDejaForeverAHObservations=orig
        local t=assert(W.store(),H.error)
        local elapsed=os.clock()-at
        assert(orig.schema==1 and orig~=t and orig.history~=t.history)
        assert(t.migration.series==6 and t.migration.days==6 and t.active==orig.active and t.groups[t.active])
        local memberships=0
        for _ in pairs(t.stars.I765.groups) do memberships=memberships+1 end
        assert(memberships==2 and t.stars["C/456430514/1129276741"].signature)
        local expected={[765]={14,21,9624,34},[2840]={198,250,9654,65},[2447]={44,52,9227,33},
            [5997]={5,20,6380,27},[247754]={115,170,4453,33},[247755]={35,48,1671,21}}
        for _,v in pairs(t.history) do
            local id,scope=H.identity(v.id)
            local a=assert(H.series(t,v.id,now)[1])
            local b=expected[id]
            assert(scope==market and a.low==b[1] and a.median==b[2] and a.qty==b[3] and a.n==b[4] and a.open==a.low)
            assert(not H.trend({a},now,7).ready)
            expected[id]=nil
        end
        assert(not next(expected))
        print(("MODEL migration 6 rows %.3f ms heap delta %.1f KiB incl temporary tables"):format(elapsed*1000,collectgarbage("count")-before))
    end)
end
check("legacy unknown open, rollback on corruption, sparse daily OHLC, trends and scope",function()
    local slot=math.floor(now/86400)%35+1
    local v={id=instrument,source="detail_local",quality="complete_local_unverified",at=now,days={[slot]={now,15,20,17,7,3,10,19,"test"}}}
    local old={schema=1,nextGroup=1,stars={},groups={},filter={},profiles={},history={v}}
    CraftDejaForeverAHObservations=old
    local t=assert(W.store())
    assert(not H.series(t,instrument,now)[1].open and #H.series(t,instrument,now,"ticks")==0)
    local bad={schema=1,nextGroup=1,stars={},groups={},filter={},profiles={},history={v}}
    v.days[slot][2]=0
    CraftDejaForeverAHObservations=bad
    assert(not W.store() and CraftDejaForeverAHObservations==bad)
    bad.schema=12;assert(not W.store())
    CraftDejaForeverAHObservations=nil;t=W.store()
    for i=0,29 do
        if i~=16 then
            local at=now+i*86400
            local q=query(at)
            q.rows[2].unitCopper=20+i;q.rows[3].unitCopper=20+i
            assert(W.record(t,market,key,nil,q,at,"test")=="saved")
            q.updatedAt=at+1
            q.rows[2].unitCopper=i==27 and 9999 or 25+i;q.rows[3].unitCopper=q.rows[2].unitCopper
            assert(W.record(t,market,key,nil,q,at+1,"next")=="saved")
        end
    end
    local at=now+29*86400+2
    local days=H.series(t,instrument,at)
    local z=days[#days]
    assert(z.open==49 and z.low==54 and z.samples==2 and z.max==54 and z.min==49)
    assert(#days==29 and #H.series(t,instrument,at,"ticks")==4)
    for _,span in ipairs({7,14,30}) do
        local r=H.trend(days,at,span)
        assert(r.n==span-(span>=14 and 1 or 0) and r.outliers==1 and r.ready and r.thin and r.mean3)
        assert(r.delta==(54-r.first.low)/r.first.low*100 and r.volume==0)
        assert(not H.trend(days,at+10*86400,span).ready)
    end
    local badQuantity=query(at);badQuantity.quantity=15
    assert(W.record(t,market,key,nil,badQuantity,at,"test")=="incomplete")
    assert(W.record(t,market,"765/0/0/0",nil,query(at),at,"test")=="identity")
    assert(W.record(t,market,key,"item:123:1",query(at),at,"test")=="identity")
    assert(#H.series(t,instrument:gsub("C:unit","unknown"),at)==0)
end)

check("5.10 personal plan shares Silverleaf and adds Copper Bar, no archive promotion",function()
    CraftDejaForeverAHObservations=nil
    local t=W.store()
    local first=W.group("new",nil,"Herbs")
    local second=W.group("new",nil,"All")
    W.select(first);W.star(765);W.select(second);W.star(765);W.star(2840)
    local o={scope=market,at=now,build="71427",items={},watch={items={}}}
    local plan={expected={},overview=o}
    local ids={765,2447,5997,247754,247755}
    for _,id in ipairs(ids) do plan.expected[id]=id.."/5/0/0" end
    for _,id in ipairs({765,2840}) do o.items[id..(id==765 and "/5/0/0" or "/10/0/0")]={id=id,tiers={[15]=1}} end
    W.extend(plan,ids,market,now,5,function()end)
    assert(#ids==6 and ids[6]==2840 and t.outcome.shared==1 and t.outcome.free==23)
    local list={}
    for i,id in ipairs(ids) do list[i]={itemID=id,itemKey=plan.expected[id]} end
    W.finish(plan,{state="partial",nativeSends=6,stored=5,cleanup="complete",progress={remaining=0,completed=5}},list,
        {inspect=function(_,k)if k~=key then return query(now) end end},market,now,function()end)
    assert(t.outcome.saved==5 and #H.series(t,instrument,now)==0 and t.outcome.state=="partial")
end)
check("event-driven profile, stale source, login metadata, category lifecycle and open view refresh",function()
    local frames,events,after={},{},{}
    local function noop()end
    local width,height=800,600
    local function widget()
        local b={scripts={},shown=true}
        frames[#frames+1]=b
        function b:SetScript(name,fn)assert(name~="OnUpdate");self.scripts[name]=fn end
        function b:SetText(s)self.text=tostring(s)end
        function b:SetEnabled(v)self.enabled=v end
        function b:GetText()return self.text or "" end
        function b:Show()self.shown=true;if self.scripts.OnShow then self.scripts.OnShow() end end
        function b:Hide()self.shown=false;if self.scripts.OnHide then self.scripts.OnHide() end end
        function b:IsShown()return self.shown end
        function b:RegisterEvent(k)events[k]=self end
        function b:UnregisterEvent(k)events[k]=nil end
        function b:GetWidth()return width end
        function b:GetHeight()return height end
        function b:SetScale(v)assert(v<=1 and v>0)end
        b.CreateFontString=widget
        return setmetatable(b,{__index=function(_,k)if k:match("^Set") or k=="EnableMouse" or k=="RegisterForDrag" or k=="ClearFocus" then return noop end end})
    end
    local function emit(k,arg)local b=assert(events[k],k);b.scripts.OnEvent(b,k,arg)end
    local function flush()local q=after;after={};for _,fn in ipairs(q)do fn()end end
    local function find(s)
        for i=#frames,1,-1 do local b=frames[i];if b.shown and b.text and b.text:find(s,1,true) then return b end end
    end
    local function click(s)for i=#frames,1,-1 do local b=frames[i];if b.shown and b.text and b.text:find(s,1,true) and b.scripts.OnClick then b.scripts.OnClick(b);return end end;error(s) end
    UIParent=widget();CreateFrame=widget;C_Timer.After=function(_,fn)after[#after+1]=fn end
    GetServerTime=function()return now end
    GetLocale=function()return "deDE" end
    local changes,foreign,ready,learned=0,false,false,2
    local spells={7183,1245246,1245250}
    ProfessionsFrame={IsShown=function()return true end}
    C_TradeSkillUI={IsTradeSkillLinked=function()return foreign end,IsTradeSkillReady=function()return ready end,
        GetBaseProfessionInfo=function()return {professionID=171,skillLevel=1,maxSkillLevel=75,sourceCounter=1}end,
        GetAllRecipeIDs=function()changes=changes+1;return spells end,
        GetRecipeInfo=function(id)for i,v in ipairs(spells) do if id==v then return {recipeID=id,learned=i<=learned} end end end}
    local t=W.store()
    local root={overview={scope=market,at=now,build="71427",items={}}}
    CraftDejaForeverAHPhaseFivePrices=root
    local view=app.newWorkshop("test",function()return market,nil,nil,root.overview end,noop)
    local function forbidden()error("unexpected transport")end
    local state,reads={sends=0},0
    local function status()reads=reads+1;return state end
    local w=assert(loadfile(arg[1].."/WatchView.lua"));w("test",app)
    local readyName=false
    C_Item.GetItemInfo=function(id)if readyName then return "Kupferbarren" end end
    CraftDejaForeverAHPhaseFiveTests=CraftDejaForeverAHPhaseFiveTests or {}
    CraftDejaForeverAHPhaseFiveTests.levelPreference="cash"
    app.enableGuide(view,forbidden,status,noop)
    emit("TRADE_SKILL_SHOW");flush();assert(changes==0)
    ready=true
    for i=1,50 do emit("TRADE_SKILL_LIST_UPDATE") end
    assert(#after==1);flush()
    assert(changes==1 and app.learningProfile().yes==2)
    foreign=true;emit("TRADE_SKILL_SHOW");flush();assert(changes==1)
    foreign=false;learned=3;emit("NEW_RECIPE_LEARNED");flush()
    assert(app.learningProfile().yes==3 and app.learningProfile().pages[171].gaps[1251750]=="not_listed")
    emit("TRADE_SKILL_LIST_UPDATE");emit("TRADE_SKILL_CLOSE");flush();assert(changes==2)
    W.star(W.categories()[2])
    local cats=AuctionCategories
    AuctionCategories=nil;W.show()
    assert(find("Name ausstehend"))
    readyName=true;emit("ITEM_DATA_LOAD_RESULT",2840);flush();assert(find("Kupferbarren"))
    AuctionCategories=cats;emit("AUCTION_HOUSE_SHOW");flush()
    assert(find("Middle"))
    click("AH-Kategorien");assert(find("Root"),"tree root")
    for _,button in ipairs(frames) do if button.text=="+" and button.shown then button.scripts.OnClick(button);break end end
    assert(find("Middle"),"expanded")
    W.show(6)
    click("Kupferbarren")
    assert(find("Weitere aktuelle Beobachtungstage"),"history with a single day")
    click("14 Tage");assert(find("1 / 14"))
    W.show(4);t.outcome.saved=6
    view:finish("done","complete",true);assert(find("6 gespeichert"))
    t.outcome.saved=4;view:finish("partial","complete",true);assert(find("4 gespeichert"))
    app.home()
    assert(find("Übersicht"))
    -- A delayed ready transition must unlock an already open guide, without sending.
    local ah=C_AuctionHouse
    local bids,throttle=ah.HasFullBidResults,ah.IsThrottledMessageSystemReady
    ah.HasFullBidResults=function()return false end
    assert(app.guideReadiness()=="bids",app.guideReadiness())
    ah.HasFullBidResults=function()return true end
    ah.IsThrottledMessageSystemReady=function()return false end
    assert(app.guideReadiness()=="throttle")
    ah.IsThrottledMessageSystemReady=function()return true end
    assert(app.guideReadiness()=="ready")
    ah.HasFullBidResults,ah.IsThrottledMessageSystemReady=bids,throttle
    local oldTimer,alarm=C_Timer.NewTimer
    C_Timer.NewTimer=function(delay,fn)
        assert(not alarm,"duplicate timer")
        alarm={fn=fn,delay=delay,Cancel=function(self)if self==alarm then alarm=nil end end}
        return alarm
    end
    local function tick()local a=assert(alarm);alarm=nil;a.fn()end
    root.overview.at=now-901
    local journal=CraftDejaForeverAHPhaseFiveTests or {}
    local last=journal.lastReplicate
    journal.lastReplicate=nil
    state.open=true;state.block="bids"
    emit("AUCTION_HOUSE_SHOW");flush()
    local full=find("Marktübersicht aktualisieren")
    assert(not full.enabled and find("Gebotsdaten"))
    local n=reads
    for i=1,5 do tick()end
    assert(not alarm and reads==n+5)
    state.block="throttle";emit("BIDS_UPDATED");tick()
    assert(find("AH drosselt") and not full.enabled)
    state.block="ready";state.ready=true
    for i=1,20 do emit("AUCTION_HOUSE_THROTTLED_SYSTEM_READY") end
    tick();assert(full.enabled and not alarm)
    state.ready=false;state.block="bids";emit("AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED");tick()
    state.ready=true;state.block="ready";tick();assert(full.enabled)
    state.ready=false;state.block="bids";full.scripts.OnClick(full)
    local late=assert(alarm).fn
    local origSkill,opens=app.skillView,0
    app.skillView={show=function()opens=opens+1 end}
    click("BERUF SKILLEN")
    assert(opens==1 and not alarm and not events.BIDS_UPDATED)
    n=reads;late();assert(n==reads)
    app.skillView=origSkill
    if origSkill then
        local money,side,bag=GetMoney,UnitFactionGroup,app.bagCount
        GetMoney=function()return 320 end
        UnitFactionGroup=function()return "Horde" end
        app.bagCount=function(id)return id==3371 and 4 or 26 end
        local last
        origSkill.bind(view,forbidden,function()return false end,function(s)last=s end)
        origSkill.show()
        assert(find("Alchim") and find("1/75") and find("Wenig Zukaufgeld"))
        click("Berechnen")
        for i=1,50 do if alarm then tick() end end
        assert(last and last:match("Skill | step | 1 | 11 | 7183"),last)
        click("Material");assert(find("Taschen ohne Bank"))
        click("Vergleich")
        if origSkill.pages then
            assert(find("Hauptweg") and find("Verbrauch") and find("Zahlung"))
        else assert(find("Gleicher Zielskill")) end
        click("Preisbedarf");assert(find("Nur fehlende"))
        for i=1,40 do emit("BAG_UPDATE_DELAYED") end
        assert(find("Daten geändert") and not alarm)
        assert(#after==1);flush()
        for i=1,50 do if alarm then tick() end end
        assert(not alarm and find("Neu berechnen") and #after==0)
        view.running=true
        click("Neu berechnen");assert(find("Scan zuerst") and not alarm)
        view.running=false
        click("Zur Übersicht")
        local restore=app.L
        app.L=function(_,en)return en end
        assert(loadfile(arg[1].."/SkillView.lua"))("test",app)
        app.skillView.bind(view,forbidden,function()return false end,noop)
        local sheet=app.learningProfile().pages[171]
        sheet.level=75
        foreign=true
        app.skillView.show();click("Calculate")
        assert(find("75/75") and find("Yelmak"))
        sheet.level=1;foreign=false
        app.L,GetMoney,UnitFactionGroup,app.bagCount=restore,money,side,bag
    end
    C_Timer.NewTimer=oldTimer
    journal.lastReplicate=last;root.overview.at=now
    state.open=false;app.home()
    local n=#frames
    local at=os.clock()
    for i=1,200 do W.show(i%5+1);app.home() end
    assert(#frames==n and #after==0 and not events.ITEM_DATA_LOAD_RESULT)
    print(("MODEL 200 home / watch switches %.2f ms, %d UI doubles"):format((os.clock()-at)*1000,n))
    GetLocale=function()return "enUS"end;width,height=1920,1080
    w("test",app);W.show(1);assert(find("Favorites"))
    W.hide()
end)
