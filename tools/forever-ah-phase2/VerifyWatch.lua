-- SPDX-License-Identifier: MIT
-- Run via Verify.lua PACKAGE phase5 OUTPUT none watch.
local app,model,boot,check=...
local W=app.watch
local now=1797313853
local scope="Forever/3/Normal/Horde"
local o={scope=scope,at=now,build="71427",items={},singles={}}
local function session()
    local m=model({series=true,profit=true,detailLevels={[999999]=10},expected={999999}})
    m.faction,m.side,m.build,m.wallTime="Horde","Horde","71427",now
    local cmd=boot(m)
    C_Item.GetItemInfo=function(id)return "A","item:"..id..":",2,10,5,nil,nil,nil,nil,123,nil,7,0,0 end
    return m,cmd
end
local m,cmd=session()
for _,version in ipairs({"59","510","511"}) do
check(version.." replay, original external tiers, learned catalogue, bag gaps and whole copper",function()
    local live,latest=version=="510",version=="511"
    local now=latest and 1797376633 or now
    local data,n={},0
    for line in io.lines("tools/forever-ah-phase2/Replay"..version..".txt") do
        local id,p,q=line:match("^(%d+) (%d+) (%d+)$");id=tonumber(id)
        local d=data[id] or {updatedAt=now,itemID=id,rows={}}
        d.rows[#d.rows+1]={quantity=tonumber(q),unitCopper=tonumber(p)}
        data[id]=d;n=n+1
    end
    assert(n==(latest and 258 or live and 213 or 154))
    local opts=app.hybridOptions("hybrid all")
    local selected,elixir={}
    for _,e in ipairs(app.selectProfitRecipes(app.testCatalog,"all")) do
        if e.id==7183 or e.id==1245250 or e.id==1245246 then
            selected[#selected+1]=e
            if e.id==7183 then elixir=e end
        end
    end
    assert(#selected==3 and elixir.output==5997)
    local plan=assert(app.profitPlan(opts,selected))
    local materials={}
    for id,d in pairs(data) do
        materials[#materials+1]={itemID=id,itemKey=id}
        d.ageSeconds=0;d.status="recent_observation"
        for _,r in ipairs(d.rows) do r.ownerQuantity=0;r.containsAccount=false end
    end
    local _,rows,book,settings=app.testProfit(plan,scope,{inspect=function(_,id)return data[id] end},materials,now,0,0)
    local expected=latest and {[7183]=-51,[1245250]=32,[1245246]=19}
        or {[7183]=-70,[1245250]=live and 3 or 15,[1245246]=live and 49 or 118}
    assert(#rows==3)
    for _,r in ipairs(rows) do assert(r.net==expected[r.recipeID]) end
    if latest then
        local group=W.group("new",nil,"A")
        local other=W.group("new",nil,"B")
        assert(W.select(group))
        local leaf=W.star(765)
        assert(leaf and W.star(2840) and W.select(other) and W.edit(leaf,"toggle") and W.select(group))
        local t=W.store()
        assert(t.stars[leaf].groups[group] and t.stars[leaf].groups[other])
        local ids={765,2447,5997,247754,247755}
        -- For shortlist identity use the first overview tier only (K for 765, R for 2840).
        local p={expected={},itemKeys={},overview={scope=scope,at=1797376372,build="71427",
            items={["765/5/0/0"]={id=765,tiers={[15]=20}},["2840/10/0/0"]={id=2840,tiers={[190]=32}}}}}
        for _,id in ipairs(ids) do p.expected[id]=id.."/5/0/0" end
        W.extend(p,ids,scope,now,#ids,print)
        local outcome=p.observation
        assert(#ids==6 and ids[6]==2840 and outcome.shared==1 and outcome.added==1 and outcome.free==23)
        -- Check every price row through the actual history reducer. No overview price may replace a detail.
        local observed={[765]={18,74,25021,55},[2447]={21,42,27800,62},[5997]={5,5,8761,26},
            [247754]={60,94,4810,41},[247755]={70,87,949,8},[2840]={185,217,10180,66}}
        local ages={7,5,4,3,1,0}
        for i,id in ipairs(ids) do
            local q=data[id]
            q.updatedAt=now-ages[i]
            q.itemKey=p.expected[id]
            q.quantity=0
            for _,r in ipairs(q.rows) do q.quantity=q.quantity+r.quantity end
            assert(W.record(t,scope,p.expected[id],nil,q,now,"511")=="saved")
            local v=W.series(t,t.history[i].id,now)[1]
            local e=observed[id]
            assert(v.at==q.updatedAt and v.low==e[1] and v.median==e[2] and v.qty==e[3] and v.n==e[4])
        end
        CraftDejaForeverAHObservations=nil
    end
    local stock={[765]=26,[2447]=16,[3371]=4}
    local payments=latest and {{1,0},{2,0},{3,0},{4,0},{5,17},{17,72},{20,152},{21,173},{22,194},{26,295},{27,334},{100,3506}}
        or {{1,0},{4,0},{5,17},{17,95},{20,live and 246 or 244},{21,live and 291 or 288},{22,live and 336 or 332},{100,live and 5154 or 5294},{27,live and 592 or 586}}
    for _,pair in ipairs(payments) do
        local crafts=pair[1]
        local order=assert(app.profit.order(app.profitPlan(opts,{elixir},false,crafts),book,settings))
        local shop=app.profit.replenish(order,book,settings,stock)
        local a=app.personalEconomy(order,shop,elixir.ingredients,stock,320,book,settings,100)
        assert(shop.cost==pair[2] and a.bags==4 and a.max==(latest and 26 or 21) and a.why=="money")
        for id,held in pairs(stock) do assert(shop.lines[id].need==math.max(0,crafts-held)) end
        if crafts==5 then assert(a.packs[3371].spare==4 and a.packs[3371].bought==5 and a.packs[3371].credit5==68) end
        if latest and crafts==1 then assert(a.value5==212 and a.net5==-187 and a.roi==-187/212 and math.abs(a.margin+7.48)<1e-12) end
        if version=="59" and crafts==1 then assert(a.value5==322 and a.net5==-282 and a.roi==-282/322 and a.margin==-7.05) end
        if crafts==100 then assert(order.fee==0 and order.gross==(version=="59" and 800 or 500)) end
        print("7183",crafts,shop.cost,a.value5,a.net5,a.max)
    end
    local complete=book.get;book.get=function(s,id)if id~=2447 then return complete(s,id) end end
    local p=app.profitPlan(opts,{elixir})
    local r=app.profit.order(p,book,settings)
    local a=app.personalEconomy(r,app.profit.replenish(r,book,settings,stock),elixir.ingredients,stock,320,book,settings,100)
    assert(a.max==16 and a.why=="depth" and not a.value5 and not a.net5)
end)
end
local function query(at)
    return {updatedAt=at,status="recent_observation",quantity=11,rows={
        {unitCopper=1,quantity=1,ownerQuantity=1,containsAccount=true},
        {unitCopper=25,quantity=4,ownerQuantity=0,containsAccount=false},
        {unitCopper=31,quantity=6,ownerQuantity=0,containsAccount=false}}}
end
check("markets, variants, same snapshot, unknown and 35 UTC days",function()
    local t=W.store()
    local function add(m,key,v,at,q)return W.record(t,m,key,v,q or query(at),at,"test") end
    local key="2840/10/0/0"
    assert(add(scope,key,nil,now)=="saved" and add(scope,key,nil,now)=="duplicate")
    assert(add("other",key,nil,now)=="saved" and add(scope,key,"item:2840:",now)=="saved")
    assert(add(scope,"2840/11/0/0",nil,now)=="saved")
    local q=query(now+1);q.latestAttempt="failed";assert(add(scope,key,nil,now+1,q)=="ineligible")
    local id=t.history[1].id
    assert(#t.history==4)
    for day=1,40 do
        local at=now+day*86400
        assert(add(scope,key,nil,at)=="saved" and add(scope,key,nil,at+1)=="saved")
    end
    local at=now+40*86400+1
    W.sweep(t,at)
    assert(#W.series(t,t.history[2].id,at)==0 and #W.series(t,t.history[2].id,at,"weeks")==1)
    local days=W.series(t,id,at)
    local v=days[35]
    assert(#days==35 and v.low==25 and v.qty==10 and v.n==2 and v.samples==2 and v.median==31)
    CraftDejaForeverAHObservations={schema=2};assert(W.store()==nil)
    CraftDejaForeverAHObservations=nil
end)
local match={classID=7,subClassID=0,inventoryType=1}
local child={name="Child",filters={match}}
AuctionCategories={{name="Root",filters={match},subCategories={{name="Middle",filters={match},subCategories={child}}}}}
C_Item.GetItemInfoInstant=function(id)return id,nil,nil,nil,nil,7,0 end
C_Item.GetItemInventoryTypeByID=function()return 1 end
check("nested categories, shared groups, filters, fairness and residual budget",function()
    local a,b=W.group("new",nil,"a"),W.group("new",nil,"b")
    assert(W.select(a))
    local tree=W.categories()
    for i=1,3 do assert(W.star(tree[i])) end
    local k=W.star(2840,120)
    assert(W.select(b) and W.edit(k,"toggle") and W.select(a))
    assert(W.group("rename",a,"c") and W.group("delete",b))
    local r={};W.attach(r);o.watch=r.watch
    for id=2840,2879 do
        assert(r.include(id));r.watchInfo(id)
        o.items[id.."/10/0/0"]={id=id,tiers={[10]=4}}
    end
    local t=W.store()
    assert(W.filter(3,0,0,false,0))
    local rows=W.project(t,o,scope,now)
    assert(#rows==40 and rows[1].reason=="filter")
    assert(W.filter(2,1,6,true,90))
    local p={overview=o,expected={},itemKeys={}}
    local ids={}
    W.extend(p,ids,scope,now,26,print)
    assert(#ids==3 and ids[1]==2840)
    local r2={};W.attach(r2);r2.include(2840);r2.variant(2840,"item:2840:1")
    assert(r2.watch.items[2840].variants["item:2840:1"])
    assert(W.edit(k,"drop") and W.star("item:2840:1"))
    for i=1,3 do assert(W.edit(tree[i].id,"drop")) end
    assert(W.project(t,o,scope,now)[1].reason=="variant")
    CraftDejaForeverAHObservations=nil
end)
check("watchscan: manual single send, cleanup, exact market, cached replay and no UI transport",function()
    for _,id in ipairs(app.catalogueIDs()) do assert(id~=999999) end
    assert(W.star(999999))
    CraftDejaForeverAHPhaseFivePrices=nil
    CraftDejaForeverAHPhaseFiveTests=nil
    local ah=m.host.api
    local live,calls=0,0
    function ah.ReplicateItems()calls=calls+1;m.hooks.ReplicateItems()end
    function ah.GetNumReplicateItems()return live end
    function ah.GetReplicateItemInfo(i)return nil,nil,10,nil,nil,nil,nil,nil,nil,250,nil,nil,nil,nil,nil,nil,999999,true end
    function ah.GetReplicateItemLink()return "item:999999:" end
    cmd("replicate 15")
    cmd(function()live=1;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(180)end)
    local root=CraftDejaForeverAHPhaseFivePrices
    assert(calls==1 and root.overview.watch.items[999999] and m.register==0 and m.liveAlarms()==0)
    for i=1,2 do
        m,cmd=session()
        m.wallTime=now+i*5
        cmd("watchscan");cmd(function()m.advance(90)end)
        local evidence=table.concat(CraftDejaForeverAHPhaseFiveTests[i+1],"\n")
        assert(m.sends==2-i and m.register==0 and m.liveAlarms()==0 and evidence:find(i==1 and "Watch 999999/10/0/0 | saved" or "Watch 999999/10/0/0 | archive",1,true),evidence:sub(-950))
    end
    local function widget()
        return setmetatable({CreateTexture=widget,CreateFontString=widget,GetStringHeight=function()return 100 end,
            GetWidth=function()return 800 end,GetHeight=function()return 600 end,SetScript=function(_,name)assert(name~="OnUpdate")end},
            {__index=function()return function()end end})
    end
    UIParent=widget();CreateFrame=widget;date=os.date
    for i=1,100 do
        GetLocale=function()return i%2==0 and "deDE" or "enUS" end
        cmd("watch")
    end
    assert(m.sends==0 and m.register==0 and m.liveAlarms()==0)
end)

check("load model: unique item index, overlapping groups, filters, daily ring and reload",function()
    local function kb()collectgarbage("collect");return collectgarbage("count")end
    local instant=0
    C_Item.GetItemInventoryTypeByID=function()return 1 end
    C_Item.GetItemInfoInstant=function(id)instant=instant+1;return id,nil,nil,nil,nil,7,0 end
    for _,n in ipairs({0,5,100,1000,8192}) do
        CraftDejaForeverAHObservations=nil
        local t=W.store()
        local a,b=W.group("new",nil,"one"),W.group("new",nil,"two")
        W.select(a)
        for id=1,math.min(1000,n) do assert(W.star(id)) end
        local broad=n==8192
        if broad then assert(W.star(W.categories()[1])) end
        W.select(b)
        for k in pairs(t.stars) do W.edit(k,"toggle") end
        local r={}
        local before=kb()
        local at=os.clock()
        W.attach(r)
        for i=1,242927 do if r.include then r.include(1+i%8192) end end
        local attach=(os.clock()-at)*1000
        local view={watch=r.watch,at=now,scope=scope,build="71427",items={}}
        for id=1,n do view.items[id.."/5/0/0"]={id=id,tiers={[15]=3}} end
        at=os.clock()
        local rows=W.project(t,view,scope,now)
        local project=(os.clock()-at)*1000
        assert(#rows==n and (not broad or instant==8192))
        at=os.clock()
        for i=1,500 do assert(W.project(t,view,scope,now)==rows) end
        local cached=(os.clock()-at)*1000
        at=os.clock()
        for i=1,10 do
            W.select(i%2==0 and a or b);W.filter(i%2,0,0,false,0)
            assert(#W.project(t,view,scope,now)==n)
        end
        print(("MODEL n=%d index+242927 probes=%.2f ms project=%.2f ms cached500=%.2f ms switch=%.2f ms heap=%.1f KiB incl inputs"):format(n,attach,project,cached,(os.clock()-at)*100,kb()-before))
    end
    CraftDejaForeverAHObservations=nil
    local t=W.store()
    W.project(t,nil,nil,now)
    W.sweep(t,now)
    local before=kb()
    for day=1,35 do
        local at=now+day*86400
        for id=1,512 do W.record(t,scope,id.."/5/0/0",nil,query(at),at,"test") end
    end
    local size=kb()-before
    local function serialize(v)
        if type(v)=="number" then return tostring(v) end
        if type(v)=="string" then return ("%q"):format(v) end
        local p={"{"}
        for k,value in pairs(v) do p[#p+1]="["..serialize(k).."]="..serialize(value).."," end
        p[#p+1]="}";return table.concat(p)
    end
    local beforeSave=os.clock()
    local body=serialize(t.history)
    local afterSave=os.clock()
    local copy=assert(loadstring("return "..body))()
    print(("MODEL full ring 512x35 heap %.1f KiB text %d bytes serialize %.1f ms reload %.1f ms"):format(size,#body,(afterSave-beforeSave)*1000,(os.clock()-afterSave)*1000))
    assert(#copy==512 and #W.series({history=copy},copy[1].id,now+35*86400)==35)
    copy,body=nil,nil
    for day=1,35 do
        local stamp=now+day*86400
        for id=513,2048 do W.record(t,scope,id.."/5/0/0",nil,query(stamp),stamp,"test") end
    end
    local heap=kb()
    local packed=serialize(t.history)
    local started=os.clock()
    local restored=assert(loadstring("return "..packed))()
    print(("MODEL 2048x35 total heap %.1f KiB delta %.1f KiB text %d bytes reload %.1f ms"):format(heap,heap-before,#packed,(os.clock()-started)*1000))
    assert(#restored==2048)
    local at=now+36*86400
    W.star(1)
    for i=1,88 do W.record(t,scope,(i+2048).."/1/0/0",nil,query(at),at,"test") end
    assert(t.history[1].id:find("|1/5/0/0|",1,true))
    assert(#t.history==2048 and t.evicted==88)
    for i=1,64 do W.sweep(t,at+105*86400) end
    assert(next(t.history)==nil)
end)
assert(loadfile("tools/forever-ah-phase2/Verify511.lua"))(app,check,query)
