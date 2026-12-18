-- SPDX-License-Identifier: MIT
-- Two independent fixtures, identical inputs except the simulated client identity.
local dir,ref=arg[1],arg[2]=="H"
local prefix=arg[0]:match("^(.*[\\/])") or ""
local function part(file,stop)
    local f=assert(io.open(prefix..file,"rb"))
    local s=f:read("*a");f:close()
    return s:sub(1,assert(s:find(stop,1,true))-1)
end
local hits=0
local function forbidden() hits=hits+1;error("unexpected action") end
C_AuctionHouse=setmetatable({},{__index=function()return forbidden end})
BuyMerchantItem,BuyTrainerService,TakeInboxMoney=forbidden,forbidden,forbidden
GetCurrentRegion=function() return 3 end
WOW_PROJECT_CAMELOT,WOW_PROJECT_ID=18,18
local fixture=part("Verify514B1.lua",'bench("trainer17"')
local trials=part("VerifyAttempts514C.lua","local function last")
local function run(s)assert(loadstring(s,"@H1-probe"))()end
for _,b in ipairs({"71427","71346","71542","71543","70000"}) do
    TEST_BUILD=b
    EXPECT_ACCESS=b=="71427" or not ref and b=="71542"
    EXPECT_MARKET=EXPECT_ACCESS or b=="71346"
    run(fixture..[=[
    load("Market")
    GetBuildInfo=function()return "1.60.1",TEST_BUILD,"",16001 end
    CraftDejaForeverAHPhaseFivePrices={schema=1,records={}}
    local scope,why=app.resolveMarket(CraftDejaForeverAHPhaseFivePrices,"normal horde")
    assert((scope=="Forever/3/Normal/Horde")==EXPECT_MARKET)
    level=78;bags={[765]=17,[2447]=7,[3371]=10,[5997]=17};money=99660
    A.visit=A.scan("trainer")
    local src=P.inputs(171,{})
    local r=A.visit.bySpell[7836]
    assert(r.required==80 and r.state=="unavailable" and r.fee==250 and A.visit.npc==3347)
    local m={skill=171,gaps={},sources={},page={name=prof},start=78,paper={}}
    local choice=A.options(m,{id=7836,name=app.recipeNames[7836],referenceOutput=6370,required=80},src,{})
    assert(#choice==0 and (m.sources[7836]~=nil)==EXPECT_ACCESS)
    npc=3348;A.visit=A.scan("vendor")
    src=P.inputs(171,{})
    local o,w=A.material(src,3371)
    assert((o~=nil)==EXPECT_ACCESS,w)
    if o then assert(o.packCopper==20 and o.packQuantity==5) end
    C_Item.GetItemInfo=function()return "test","|Hitem:3371::::::::12:::::::|h[test]|h",1,1,1,"","",20,"",1,1,0,0,0 end
    local v,status=app.skillResale.vendor(3371,src)
    assert((v~=nil)==EXPECT_ACCESS,status)
    print(TEST_BUILD,scope or why,w,status,m.gaps[7836])
    if v then
        assert(v.unit==1 and v.available)
        C_Item.IsItemDataCachedByID=function()return false end
        assert(select(2,app.skillResale.vendor(3371,src))=="item_cache_missing")
        C_Item.IsItemDataCachedByID=function()return true end
        assert(app.skillResale.vendor(3371,src).unit==1)
        C_Item.GetItemInfo=nil
        assert(select(2,app.skillResale.vendor(3371,src))=="item_info_unavailable")
        C_Item.GetItemInfo=function()return "test","|Hitem:3371|h",1,1,1,"","",20,"",1,1,0,0,0 end
        local active=src.access.visit
        local other=TEST_BUILD=="71542" and "71427" or "71542"
        active.build=other
        assert(not A.material(src,3371) and not app.skillResale.vendor(3371,src).available)
        active.build=TEST_BUILD
        active.owner="another"
        assert(not A.material(src,3371) and not app.skillResale.vendor(3371,src).available)
        active.owner=src.access.owner
        active.scope="elsewhere"
        assert(not A.material(src,3371) and not app.skillResale.vendor(3371,src).available)
        active.scope=src.scope
        if TEST_BUILD=="71542" then
            npc=3347
            assert(not A.material(src,3371) and not app.skillResale.vendor(3371,src).available)
            npc=3348
            A.visit=A.scan("vendor")
            assert(not A.material(src,3371) and not app.skillResale.vendor(3371,src).available)
        end
        A.visit=nil
        local fresh=P.inputs(171,{})
        assert(not A.material(fresh,3371))
        assert(not app.skillResale.vendor(3371,fresh).available)
        local old=src.access.visit
        old.build=TEST_BUILD=="71542" and "71427" or "71542"
        assert(not A.material(src,3371) and not app.skillResale.vendor(3371,src).available)
    end
    assert(money==99660 and bags[3371]==10 and not learned[7836])
    ]=])
    CraftDejaForeverAHPhaseFiveTests=nil
    run(trials..[=[
    load("Market")
    level=78;build=TEST_BUILD
    start();done();make(0);advance(61)
    local row=root[field].last[1]
    print(build,row.status,row.reason)
    if EXPECT_ACCESS then
        assert(row.before==78 and row.recipe==7183 and row.product==5997 and row.gain==0 and row.status=="unchanged")
        start();make(1);done();advance(61)
        assert(root[field].last[2].gain==1 and #root[field].last==2)
    else assert(row.reason=="unverified_build" and not row.gain) end
    assert(#tasks==0)
    ]=])
end
if not ref then
    CraftDejaForeverAHPhaseFiveTests=nil
    run(trials..[=[
    load("Market")
    local original=GetBuildInfo
    local function invalid(v,b,ui)
        GetBuildInfo=function()return v,b,"",ui end
        for _,k in ipairs({"transport","vendor","trainer","attempt","value","market"}) do assert(not app.clientBuild(k)) end
        local m,e=app.resolveMarket({})
        assert(not m and e=="unsupported_client")
    end
    for _,v in ipairs({false,0,71542,"","71542.0"," 71542","071542","71542 ","abc",{},true}) do invalid("1.60.1",v,16001) end
    invalid("1.60.1",nil,16001);invalid("1.60.1","71542","16001");invalid("1.60.1","71542",16002)
    invalid("1.60.2","71542",16001);invalid(nil,"71542",16001)
    GetBuildInfo=nil;assert(not app.clientBuild("market"))
    GetBuildInfo=function()error("client")end;assert(not app.clientBuild("market"))
    GetBuildInfo=original;build="71542"
    WOW_PROJECT_ID=1;assert(not app.clientBuild("attempt"))
    WOW_PROJECT_ID=nil;assert(not app.clientBuild("market"))
    WOW_PROJECT_ID=18;WOW_PROJECT_CAMELOT=1;assert(not app.clientBuild("market"))
    WOW_PROJECT_CAMELOT=18
    assert(not app.clientBuild("transport") and not app.clientBuild("not_defined"))
    UnitFactionGroup=function()return "Horde" end
    local prices={schema=1,records={}}
    local observations
    CraftDejaForeverAHPhaseFivePrices=prices;CraftDejaForeverAHObservations=observations
    GetCurrentRegion=function()return "3" end;assert(not app.resolveMarket(prices))
    GetCurrentRegion=function()return 3 end
    assert(not app.resolveMarket(prices,"normal alliance"))
    assert(app.resolveMarket(prices,"normal horde")=="Forever/3/Normal/Horde")
    GetRealmName=function()return "PvP" end;assert(not app.resolveMarket(prices));GetRealmName=nil
    build="71427"
    load("PriceStore")
    load("Trends");load("Watch")
    observations=app.watch.store()
    app.watch.star(765,50)
    assert(observations.stars.I765.id==765)
    local q={updatedAt=995,status="recent_observation",quantity=10,rows={
        {unitCopper=14,quantity=4,ownerQuantity=0,containsAccount=false},
        {unitCopper=21,quantity=6,ownerQuantity=0,containsAccount=false}}}
    assert(app.watch.record(observations,"Forever/3/Normal/Horde","765/5/0/0",nil,q,1000,"fixture")=="saved")
    local histKey,histValue=next(observations.history)
    assert(histKey)
    local key="765/5/0/0"
    local scope="Forever/3/Normal/Horde"
    local rec={build="71427",scope=scope,itemID=765,itemKey=key}
    prices.records[scope.."\n"..key]=rec
    build="71542"
    local book=app.newNativeAHPriceStore(prices)
    assert(select(2,book.inspect(scope,key,100))=="unsupported_client")
    level=78;build="71427"
    assert(A.goal(171,85)==85)
    for i=1,2 do start();done();make(0);advance(61) end
    local data=root[field]
    local old=data.keys[1]
    assert(data.bins[old][0]==2 and old:find("/71427/",1,true))
    rec.build="71542";assert(select(2,book.inspect(scope,key,100))=="price_build_unknown")
    rec.build=nil;assert(select(2,book.inspect(scope,key,100))=="price_build_unknown")
    rec.build="71427"
    load("SkillSales")
    local previous=app.skillSales.open(root,owner,scope,"71427")
    previous.net=950
    build="71542"
    for i=1,2 do
        j.finish()
        load("Market");load("SkillAccess");load("SkillAttempts");load("SkillSales");load("Trends");load("Watch")
        j,A=app.skillSession,app.skillAttempts;j.start("model");event=A.event
        assert(A.goal(171)==85 and data.bins[old][0]==2 and #data.keys==1)
        assert(app.skillSales.open(root,owner,scope,build).net==0 and previous.net==950)
        assert(app.watch.store()==observations and observations.stars.I765.id==765 and rec.build=="71427")
        assert(observations.history[histKey]==histValue and #app.timeline.series(observations,histValue.id,1000)==1)
    end
    start();done();make(0);advance(61)
    assert(#data.keys==2 and data.bins[old][0]==2 and data.bins[data.keys[2]][0]==1)
    start();event("UNIT_SPELLCAST_INTERRUPTED","player",cast,id);advance(61)
    start();done();event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=2454,quantity=1});make(0);advance(61)
    assert(data.bins[data.keys[2]][0]==1 and #tasks==0)
    print("PASS owner/build, two restarts, 0/2 historical only, interrupted and unrelated result")
    ]=])
end
assert(hits==0)
print("PASS build comparison, no actions")
