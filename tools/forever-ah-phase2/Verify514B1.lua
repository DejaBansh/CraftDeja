-- SPDX-License-Identifier: MIT
-- Lua 5.1. Only public IDs, observed NPC facts and an artificial player.
local dir,output,locale=assert(arg[1]),arg[2],arg[3] or "deDE"
local de=locale=="deDE"
local app={}
assert(loadfile(arg[1].."/Market.lua"))("Model",app)
local function load(k)assert(loadfile(dir.."/"..k..".lua"))("Simulation",app) end
GetLocale=function()return locale end
local now,money,npc,level=5000,99720,3347,75
GetServerTime=function()return now end
local testBuild=arg[8] or "71427"
if arg[8] then WOW_PROJECT_ID,WOW_PROJECT_CAMELOT=18,18 end
GetBuildInfo=function()return "1.60.1",testBuild,"",16001 end
UnitName=function()return npc==3347 and "Yelmak" or "Kor'geld" end
GetRealZoneText=function()return "Orgrimmar" end
UnitGUID=function(kind)return kind=="npc" and "Creature-0-0-0-0-"..npc.."-0" or "model" end
UnitLevel=function()return 10 end
UnitFactionGroup=function()return "Horde" end
GetMoney=function()return money end
local bags={[765]=26,[2447]=16,[3371]=4}
local bagReads=0
C_Item={GetItemCount=function(id)bagReads=bagReads+1;return bags[id] or 0 end}
for _,k in ipairs({"Economy","ProfitTest","VendorReagents","PriceStore","SkillSearch","SkillData","SkillPaths","SkillPlan","Guide"}) do load(k) end
if loadfile(dir.."/SkillPolicy.lua") then load("SkillPolicy") end
if loadfile(dir.."/SkillResale.lua") then load("SkillResale");load("SkillSales") end
local c=io.open(dir.."/SkillChance.lua")
if c then c:close();load("SkillChance");load("SkillAttempts") end
local function bench(label,n,fn)
    collectgarbage("collect")
    local h=gcinfo()
    local t=os.clock()
    for i=1,n do fn() end
    local dt=(os.clock()-t)*1000/n
    local busy=gcinfo()
    collectgarbage("collect")
    print(("MODEL %s n=%d avg_ms=%.4f heap_KiB=%d before_GC=%d after_GC=%d"):format(label,n,dt,h,busy,gcinfo()))
end
bench("access-index",10,function()load("SkillAccess")end)
local A,P,J=app.skillAccess,app.skillPlan,app.skillSession
local prof=de and "Alchimie" or "Alchemy"
local ids={2329,3170,1230564,1249630,2332,1249633,2334,7836,7179,3171,7841,3173,1249631,3176,7837,3177,7845}
local products={2454,3382,279956,249409,2456,249410,2458,6370,5996,3383,6372,3385,249430,3388,6371,3389,6373}
local skills={15,15,20,40,40,40,50,80,90,90,100,120,120,125,130,130,140}
local fees={50,50,100,150,150,150,250,250,450,500,1000,1500,1500,1500,1000,2000,3000}
local learned={[7183]=true,[2331]=true}
local list={7183,2331}
for _,id in ipairs(ids) do list[#list+1]=id end
ProfessionsFrame={IsShown=function()return true end}
C_TradeSkillUI={
    GetBaseProfessionInfo=function()return {professionID=171,professionName=prof,skillLevel=level,maxSkillLevel=150,sourceCounter=1}end,
    GetAllRecipeIDs=function()return list end,
    GetRecipeInfo=function(id)return {recipeID=id,learned=not not learned[id],name=app.recipeNames[id]}end}
local function pos(i)return (i-1)%17+1 end
local n,state,bad,other,wrong,met=17,nil,false,nil,nil,true
GetNumTrainerServices=function()return n end
GetTrainerServiceInfo=function(i)
    i=pos(i)
    return wrong or app.recipeNames[ids[i]],state or (i<=7 and "available" or "unavailable"),134836,0,"Elixiere"
end
GetTrainerServiceCost=function(i)return fees[pos(i)] end
GetTrainerServiceSkillReq=function(i)return other or prof,skills[pos(i)],met end
GetTrainerServiceItemLink=function(i)if not bad then return "item:"..products[pos(i)] end end
local shop={{3371,20,5},{3372,200,5},{8925,2500,5},{18256,30000,5},{5642,1800,1},{13478,13000,1}}
local goods,stock,extra=6,-1,false
GetMerchantNumItems=function()return goods end
local function product(i)return shop[(i-1)%6+1] end
GetMerchantItemLink=function(i)return "|Hitem:"..product(i)[1]..":0|h[Model]|h"end
C_MerchantFrame={GetItemInfo=function(i)
    local r=product(i)
    return {itemID=r[1],price=r[2],stackCount=r[3],hasExtendedCost=extra,isPurchasable=true,numAvailable=stock}
end}
local function solve(single,strategy)
    app.captureLearning("skill")
    local page=app.skillData.page(171)
    if single then
        local chosen
        for _,r in ipairs(page.rows)do if r.id==single then chosen=r end end
        page.rows={assert(chosen)}
    end
    local t=P.job(page,85,strategy or "value",P.inputs(171,{}))
    while not t.step(os.clock) do end
    return assert(t.result,t.error),t
end
bench("trainer17",100,function()A.scan("trainer")end)
n=510;bench("trainer510",10,function()A.scan("trainer")end);n=17
npc=3348;bench("vendor6",100,function()A.scan("vendor")end)
goods=504;bench("vendor504",10,function()A.scan("vendor")end);goods=6
local v=A.scan("vendor")
A.visit=v
local m=solve()
print("MODEL vendor",#v.rows,"payment",m.best.cash,"unknown",m.best.unpriced,"step",m.best.segments[1].recipe)
npc=3347;A.visit=A.scan("trainer")
print("MODEL trainer",#A.visit.rows,"resolved first",A.visit.rows[1].spell)
A.visit=nil
bench("same-input-two-recipes",60,function()solve()end)
if not J then return end
assert(m.best.capital==40 and not m.optimal)
assert(m.best.lines[3371].value.consumedCopper==40)
for i,r in ipairs(v.rows)do
    assert(r.item==shop[i][1] and r.cost==shop[i][2] and r.pack==shop[i][3] and r.state=="listed")
    if i<=4 then assert(r.material and not r.spell) end
end
assert(#v.rows==6 and v.rows[5].spell==6624 and v.rows[6].spell==17554)
assert(m.best.segments[1].recipe==7183 and m.best.unknown and not m.best.unpriced and m.best.cash==40)
local a=m.best.lines[3371]
assert(a.total==10 and a.owned==4 and a.buy==6 and a.quote.vendorPacks==2 and a.quote.vendorQuantity==10 and a.quote.vendorRemainder==4)
for _,n in ipairs({0,1,4,5,6,9,10,11,100}) do
    local q=app.profit.skillQuote(nil,m.prices[3371].vendor,n)
    assert(q.cost==math.ceil(n/5)*20 and q.vendorRemainder==q.vendorQuantity-n)
end
npc=3348;stock=5;A.visit=A.scan("vendor")
local offer=P.inputs(171,{}).read(3371).vendor
local q=app.profit.skillQuote(app.profit.skillCurve({rows={{unitCopper=3,quantity=1}}}),offer,6)
assert(q.cost==23 and q.vendorPacks==1 and q.auctionQuantity==1)
stock=0;A.visit=A.scan("vendor");assert(not P.inputs(171,{}).read(3371).vendor)
stock=-1;extra=true;A.visit=A.scan("vendor");assert(not P.inputs(171,{}).read(3371).vendor)
extra=false
print("PASS six vendor offers, depth, bundles 0..100, mixed sources, unknown value and 40 cash")
npc=3347;A.visit=A.scan("trainer")
for i,id in ipairs(ids) do
    local r=A.visit.rows[i]
    assert(r.spell==id and r.product==products[i] and not r.item and r.fee==fees[i] and r.required==skills[i],id)
end
local function only()
    A.visit=A.scan("trainer")
    return solve(2329)
end
local trained=only()
assert(trained.best and trained.best.learning==50 and #trained.best.events==1 and trained.best.crafts==10)
assert(trained.best.events[1].learn.required==15)
assert(trained.best.unpriced and not trained.best.capital and trained.sources[2329].row.fee==50)
state="unavailable";assert(not only().best);state=nil
met=false;assert(not only().best);met=true
other="Cooking";assert(not only().best);other=nil
bad=true;assert(not only().best);bad=false
wrong="unrelated";assert(not only().best);wrong=nil
learned[2329]=true;assert(only().best.learning==0);learned[2329]=nil
local getter=GetTrainerServiceItemLink
GetTrainerServiceItemLink=function(i)return i==1 and "|Henchant:2329|h[name]|h" or getter(i) end
assert(only().best.learning==50)
GetTrainerServiceItemLink=getter
fees[1]=nil;assert(not only().best);fees[1]=50
table.remove(list,3);assert(not only().best);table.insert(list,3,2329)
local projectBefore=app.skillProject
local old=app.referenceOutputs[3170]
app.referenceOutputs[3170]={2454,1};load("SkillAccess")
assert(app.skillAccess.scan("trainer").rows[1].mapping=="ambiguous_output")
app.referenceOutputs[3170]=old;app.skillAccess=A;app.skillSession=J;app.skillProject=projectBefore
print("PASS 17 item links, acquisition 50 once, conflict, unavailable, unknown, ambiguous, missing link, "..locale)

local frames,buttons,queue={}, {}, {}
local function noop()end
local function widget()
    local b={scripts={}}
    frames[#frames+1]=b
    function b:SetScript(k,fn)assert(k~="OnUpdate");self.scripts[k]=fn end
    function b:SetText(s)self.text=tostring(s)end
    function b:GetText()return self.text end
    function b:IsShown()return self.shown end
    function b:Show()self.shown=true;self.scripts.OnShow() end
    function b:Hide()self.shown=false;self.scripts.OnHide() end
    return setmetatable(b,{__index=function(_,k)if k:match("^Set") or k:match("Event$") then return noop end end})
end
local panel
CreateFrame=widget
app.widgets={button=function(_,x,y,_,_,click)local b=widget();buttons[x.."/"..y]=click;return b end,
    panel=function()panel=widget();return panel end,text=widget}
local function later(_,fn)
    local t={fn=fn,Cancel=function(self)self.stopped=true end}
    queue[#queue+1]=t
    return t
end
C_Timer={After=later,NewTimer=later}
local clock=0
GetTimePreciseSec=function()clock=clock+.0002;return clock end
local function drain()
    local steps=0
    while #queue>0 do
        steps=steps+1;assert(steps<1000)
        local t=table.remove(queue,1)
        if not t.stopped then t.fn() end
    end
end
local function click(x,y)assert(buttons[x.."/"..y])()end
local function emit(...)panel.scripts.OnEvent(panel,...)end
local function visit(event)A.frame.scripts.OnEvent(A.frame,event)end
local function tabX(i) return 18+(i-1)*(app.skillResale and 150 or 188) end
local function tab(i,p)
    assert(panel.tabs[i].text:sub(1,1)==">" and tonumber(panel.num.text:match("^%d+"))==p,panel.num.text)
end
local function log(s,area)
    J.write(area or (s:find("^Skill | %d") and "plans" or "errors"),s)
end
local view={}
local function forbidden()error("unexpected AH transport")end
load("SkillView")
app.skillView.bind(view,forbidden,function()return false end,log)
A.visit=nil
A.install(log,"1.0.0-phase5.14B.1")
visit("PLAYER_LOGIN")
app.captureLearning("skill")
app.skillView.show()
if arg[4]=="timing" or arg[4]=="phaseD" or arg[4]=="series" or arg[4]=="reportB" then
    local C=app.skillAttempts
    local function confirm(n)
        panel.target:SetText(tostring(n))
        click(575,37);drain()
        assert(C.goal(171)==n)
    end
    local api=C_TradeSkillUI
    local read=api.GetBaseProfessionInfo
    api.GetBaseProfessionInfo=function()local b=read();b.skillModifier=0;return b end
    list[#list+1]=2335
    local colors={[7183]=2,[2332]=1,[2334]=0,[2335]=0}
    api.GetRecipeInfo=function(id)
        return {recipeID=id,name=app.recipeNames[id],learned=not not learned[id],
            relativeDifficulty=colors[id],canSkillUp=true,numSkillUps=1}
    end
    api.GetRecipeSchematic=function(id)
        if id~=7183 then return end
        local slots={}
        for _,id in ipairs({765,2447,3371}) do slots[#slots+1]={required=true,reagentType=1,quantityRequired=1,reagents={{itemID=id}}} end
        return {recipeID=id,outputItemID=5997,recipeType=1,quantityMin=1,quantityMax=1,reagentSlotSchematics=slots}
    end
    local function colorsCheck()
        local seen=0
        for _,r in ipairs(app.skillData.page(171).rows) do
            if colors[r.id] and r.id~=7183 then
                assert(r.conflict and not r.learned and r.catalogColor==(r.id==2332 and "green" or "yellow"),r.id.."/"..tostring(r.learned).."/"..tostring(r.conflict).."/"..tostring(r.catalogColor))
                seen=seen+1
            end
        end
        assert(seen==3)
    end
    local function action(i,a,b,c,after)
        local k="model-"..i
        C.event("UNIT_SPELLCAST_START","player",k,7183)
        C.event("UNIT_SPELLCAST_SUCCEEDED","player",k,7183)
        emit("UNIT_SPELLCAST_SUCCEEDED","player",k,7183)
        C.event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=5997,quantity=1})
        bags[765],bags[2447],bags[3371],bags[5997]=a,b,c,i
        C.event("BAG_UPDATE_DELAYED");emit("BAG_UPDATE_DELAYED")
        if after~=level then level=after;C.event("SKILL_LINES_CHANGED");emit("SKILL_LINES_CHANGED") end
        assert(panel.rows[1].text=="" and panel.info.text=="")
    end
    if arg[4]=="timing" then
        local function bench78(visit)
            A.visit=visit
            bench(visit and "78-vendor" or "78-history",50,function()
                local m,t=solve()
                assert(m.complete and m.best.crafts==7)
                print("EACH",visit and "visit" or "prior",t.elapsed*1000,t.blocks,t.p50*1000,t.p95*1000,t.peak*1000,m.expansions)
            end)
        end
        panel:Hide()
        npc=3348;level=78;bags[765],bags[2447],bags[3371],money=18,8,6,99680
        visit("MERCHANT_SHOW");drain()
        local snapshot=A.visit
        visit("MERCHANT_CLOSED");drain()
        bench78(nil);bench78(snapshot)
        print("PASS 78 timing")
        return
    end
    if arg[4]=="phaseD" then
        local function plan()
            return table.concat(J.active.plans[#J.active.plans],"\n")
        end
        local function expect(t)
            assert(plan():find(t,1,true),t.."\n"..plan():sub(1,1400))
        end
        local counts=J.counts
        drain()
        assert((counts.started or 0)==0 and not C.goal(171))
        panel:Hide()
        -- Two independently attested receipt amounts. No inference about
        -- the order of game messages across the disconnect.
        npc=3348;bags[3371]=0
        for i=1,2 do
            local record=A.scan("vendor")
            local offer=record.rows[1]
            assert(offer.item==3371 and offer.pack==5 and offer.cost==20)
            money=money-offer.cost;bags[3371]=bags[3371]+offer.pack
            assert(bags[3371]==i*5 and money==99720-i*20)
        end
        level=77;bags[765],bags[2447],bags[5997]=22,12,0
        npc=3348;visit("MERCHANT_SHOW");drain();visit("MERCHANT_CLOSED");drain()
        C.goal(171,85)
        app.captureLearning("skill");app.skillView.captured();drain()
        assert((counts.started or 0)==0)
        app.skillView.show()
        for i=1,9 do app.skillView.captured() end
        drain()
        assert(counts.completed==1 and panel.target.text=="85")
        expect("trigger | initial")
        click(tabX(2),161);click(151,435);tab(2,2)
        action(1,21,11,9,77)
        action(2,20,10,8,77)
        action(3,19,9,7,78)
        assert(counts.started==1);drain()
        assert(counts.completed==2 and C.last.status=="aggregate" and C.last.gain==1 and C.last.resolved==0)
        expect("actual | 77 | 78 | 85 | 8 | 3 | 1 | 0 | 3")
        tab(2,2);colorsCheck()
        assert(panel.next.text:find(de and "Kein Zukauf nötig" or "No purchases needed",1,true),panel.next.text)
        action(4,18,8,6,78);drain()
        assert(counts.completed==3 and C.last.actions==1 and C.last.gain==0)
        expect("actual | 77 | 78 | 85 | 8 | 4 | 1 | 1 | 3")
        expect("consumed | 3371 | 4 | 6")
        expect("step | 78 | 85 | 7183 | 7")
        expect("payment | 0 | true | 1")
        assert(panel.next.text:find(de and "Bis 85 (+1) fehlt 1 x " or "To 85 (+1) missing 1 x ",1,true)
            and panel.next.text:find("3371",1,true),panel.next.text)
        assert(panel.info.text:find(de and "Materialwert offen" or "Material value unknown",1,true))
        expect("forecast | insufficient")
        expect("policy | value | D")
        tab(2,2)
        local m=solve()
        assert(m.best.unpriced and not m.best.capital and m.prices[3371].vendorState=="historical")
        assert(m.forecast.first.n==1 and m.forecast.first.k==0 and not m.forecast.mean)
        assert(m.best.lines[3371].buy==1 and m.best.lines[3371].owned==6)
        visit("MERCHANT_SHOW");drain()
        expect("payment | 20 | false | 0")
        assert(panel.next.text:find("3371",1,true) and panel.info.text:find(de and "Zukauf 20k" or "cash 20c",1,true))
        local p,k=solve()
        local a=p.best.lines[3371].quote
        assert(a.vendorQuantity==5 and a.vendorRemainder==4 and p.best.capital==20 and p.money==99680)
        print("MODEL 78-85",k.elapsed*1000,k.blocks,k.p50*1000,k.p95*1000,k.peak*1000,p.expansions)
        click(555,518);drain()
        expect("policy | value | C")
        expect("illustration | unlimited_materials | 7183 | 14")
        expect("payment | 20 | false | 0")
        click(555,518);drain();expect("assumed+1 | 0.75")
        click(555,518);drain();expect("policy | value | D")
        local initial=counts.completed
        local startReads=bagReads
        for i=1,1000 do emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED") end
        drain()
        assert(counts.completed==initial and #queue==0 and counts.nativeSends==0)
        print("BURST 1000 money + 1000 bag, inventory reads",bagReads-startReads,"replans",counts.completed-initial)
        local modes=app.skillResale and 5 or 4
        for i=1,modes do
            click(353,37);drain()
            if i==4 and modes==5 then
                assert(CraftDejaForeverAHPhaseFiveTests.levelPreference=="profit")
                expect("resale | profit");expect("payment | 20 | false | 0")
                local w=solve(7183,"profit")
                local offer=w.best.lines[3371]
                assert(w.complete and w.best.crafts==7 and w.best.capital==20 and w.best.resale.open)
                assert(not w.best.resale.cost and w.best.resale.rows[5997].npc==0 and w.best.resale.unknown==7)
                assert(offer.buy==1 and offer.quote.vendorQuantity==5 and offer.quote.vendorRemainder==4)
                assert(w.best.lines[765].owned==7 and w.best.lines[2447].owned==7)
                local info=C_Item.GetItemInfo
                C_Item.GetItemInfo=function(id)
                    if id==5997 then return "Model","|Hitem:5997:0|h",1,1,1,"","",20,"",1,35,0,0,0 end
                end
                local modeled=solve(7183,"profit")
                assert(modeled.best.resale.net==245 and modeled.best.capital==20 and modeled.best.resale.open)
                C_Item.GetItemInfo=info
                print("W PASS 78/150 to 85, 7 actions, 6 in bags, cash 20, surplus 4, proceeds open")
                click(tabX(5),161)
                for j=1,tonumber(panel.num.text:match("(%d+)$")) do click(20,435) end
                tab(5,1)
                assert(panel.rows[2].text:find(de and "Gewinnweg" or "profit forecast",1,true))
            end
        end
        assert(counts.completed==initial+modes and CraftDejaForeverAHPhaseFiveTests.levelPreference=="value")
        panel:Hide();app.skillView.show()
        panel.target:SetText("89");panel.target.scripts.OnTextChanged(panel.target,true)
        app.skillView.captured();drain()
        assert(panel.target.text=="89" and C.goal(171)==85 and counts.completed==initial+modes)
        panel:Hide()
        view.running=true;app.skillView.show();drain();assert(counts.completed==initial+modes)
        view.running=false;app.skillView.captured();drain()
        assert(counts.completed==initial+modes+1 and #queue==0 and counts.nativeSends==0)
        print("PASS P | 77-78 aggregate, 78-78 zero, initial + edits, tabs, reserved budget, modes, history vs vendor, no transport",locale)
        return
    end
    if arg[4]=="reportB" then
        level=76;bags[765],bags[2447],bags[3371],bags[5997]=25,15,3,1
        panel:Hide();app.captureLearning("skill");app.skillView.show()
        assert(panel.target.text=="86" and not C.goal(171))
        confirm(86);colorsCheck()
        action(2,24,14,2,76)
        action(3,23,13,1,77)
        action(4,23,13,0,77)
        assert(J.counts.started==1 and C.busy())
        bags[765],bags[2447]=22,12
        drain()
        assert(J.counts.completed==2 and panel.target.text=="86" and C.last.gain==1)
        assert(J.counts.nativeSends==0 and C.last.status=="aggregate")
        print("PASS B 76->77 goal 86, 2 completed plans",locale,panel.next.text)
        return
    end
    confirm(85);colorsCheck()
    action(1,25,15,3,76);drain();colorsCheck()
    assert(panel.target.text=="85" and J.counts.completed==2,panel.next.text)
    panel:Hide();app.skillView.show()
    assert(panel.target.text=="85")
    confirm(85)
    click(tabX(2),161)
    local prior=J.counts.started
    action(2,24,14,2,76)
    action(3,23,13,1,77)
    action(4,23,13,0,77)
    for i=1,11 do emit("TRADE_SKILL_LIST_UPDATE") end
    assert(J.counts.started==prior and C.busy())
    bags[765],bags[2447]=22,12
    drain();colorsCheck()
    assert(J.counts.completed==prior+1 and panel.target.text=="85",panel.next.text)
    assert(C.last.status=="aggregate" and C.last.gain==1 and panel.result.text:find("3 "))
    tab(2,1)
    npc=3348;visit("MERCHANT_SHOW");drain();visit("MERCHANT_CLOSED");drain()
    assert(panel.target.text=="85")
    confirm(100)
    panel.target:SetText("1");panel.target.scripts.OnTextChanged(panel.target,true);drain()
    assert(C.goal(171)==100)
    for _,v in ipairs({77,100,101}) do
        level=v;panel:Hide();app.captureLearning("skill");app.skillView.show()
        assert(panel.target.text=="100")
        if level>=100 then assert(panel.next.text:find(de and "erreicht" or "reached")) end
    end
    assert(J.counts.nativeSends==0)
    print("PASS goals, A/B UI, one final replan, no mixed recommendation, colors 75/76/77",locale)
    return
end
if arg[4]=="scenario" then
    app.skillAttempts.lookup=function()return app.skillChance.scenario(.5) end
    click(575,37);drain()
    assert(J.counts.started==1)
    local lines=table.concat(J.active.plans[1]," ")
    assert(lines:find("hypothetical") and lines:find("reserve | 95 | 28"))
    for i=1,5 do click(555,485) end
    assert(J.counts.started==1 and J.counts.nativeSends==0)
    print("PASS hypothetical end-to-end",locale)
    return
end
click(575,37);drain()
local counts=J.counts
assert(counts.completed==1 and counts.started==1)
click(tabX(2),161);click(151,435);tab(2,2)
if app.skillChance then
    for i=1,5 do click(555,485);tab(2,2) end
    local skillText=panel.reserve.text
    assert(skillText:find(de and "Modell" or "Model"))
    assert(J.active.plans[1][1]:find("Skill | 171"))
end
for i=1,100 do emit("BAG_UPDATE_DELAYED");emit("UNIT_SPELLCAST_SUCCEEDED","player","cast",999999) end
assert(#queue==1);drain();tab(2,2)
bags[999999]=1;emit("BAG_UPDATE_DELAYED");drain()
assert(counts.started==1 and counts["event.BAG_UPDATE_DELAYED"]==101 and counts.irrelevant>=201)
bags[765]=25;money=money-1
emit("BAG_UPDATE_DELAYED");emit("PLAYER_MONEY");emit("UNIT_SPELLCAST_SUCCEEDED","player","cast",7183)
drain();tab(2,2);assert(counts.started==2)
emit("UNIT_SPELLCAST_SUCCEEDED","player","cast",7183);drain()
assert(counts.started==2)
visit("TRAINER_SHOW");drain();tab(2,2)
local started=counts.started
visit("TRAINER_UPDATE");drain();assert(counts.started==started)
visit("TRAINER_SHOW");drain();assert(counts.started==started)
click(tabX(3),161)
-- H moves the long provider directory to the separate source pages.
if panel.source then click(335,485) end
for i=2,4 do
    click(151,435);tab(3,i)
    money=money+1;emit("PLAYER_MONEY");drain();tab(3,i)
end
click(tabX(2),161);tab(2,2)
click(tabX(3),161);tab(3,4)
click(575,37);drain();tab(3,4)
click(tabX(4),161);tab(4,1)
visit("TRAINER_CLOSED");drain();tab(4,1)
npc=3348;visit("MERCHANT_SHOW");drain();tab(4,1)
started=counts.started;visit("MERCHANT_UPDATE");drain();assert(counts.started==started)
click(tabX(3),161);assert(tonumber(panel.num.text:match("^%d+"))<=tonumber(panel.num.text:match("%d+$")))
visit("MERCHANT_CLOSED");drain()
assert(not P.inputs(171,{}).read(3371).vendor)
level=76;started=counts.started;emit("SKILL_LINES_CHANGED");drain();assert(counts.started==started+1)
click(575,37);click(575,37);drain();assert(counts.cancelled==1)
click(575,37);panel.target:SetText("86");panel.target.scripts.OnTextChanged(panel.target,true)
drain();assert(panel.target.text=="86" and counts.cancelled==2)
click(575,37);money=money-3;emit("PLAYER_MONEY");drain()
assert(counts.cancelled==3 and counts.started==counts.completed+counts.cancelled)
view.running=true;click(575,37);drain();view.running=false
goods=504;visit("MERCHANT_SHOW")
table.remove(queue,1).fn()
assert(#queue>0);visit("MERCHANT_CLOSED");drain();assert(not A.visit)
visit("MERCHANT_SHOW");drain()
assert(A.visit.blocks>1 and #A.visit.rows==504)
print("MODEL large vendor blocks",A.visit.blocks)
visit("MERCHANT_CLOSED");npc=3347;n=510;visit("TRAINER_SHOW");drain()
assert(A.visit.blocks>1 and #A.visit.rows==510)
print("MODEL large trainer blocks",A.visit.blocks)
visit("TRAINER_CLOSED")
assert(#queue==0)
print("PASS event burst, irrelevant bags, casts, purchase, skill, NPC, stable tabs/pages, cancel, edit, stale, idle")
local t=counts.started
bench("UI-session100",100,function()click(575,37);drain()end)
assert(counts.started==t+100 and counts.started==counts.completed+counts.cancelled)
t=counts.started
bench("events100",100,function() for i=1,100 do emit("BAG_UPDATE_DELAYED")end;drain() end)
assert(counts.started==t)
bench("journal1000",1000,function()J.write("actions","model action")end)
if app.skillAttempts then
    -- Feed the actual listener and journal in the UI fixture. Deliberately
    -- synthetic output, never written to the game.
    local event
    for _,w in ipairs(frames) do
        if w~=panel and w~=A.frame and w.scripts.OnEvent then event=w.scripts.OnEvent end
    end
    local get=C_TradeSkillUI.GetBaseProfessionInfo
    C_TradeSkillUI.GetBaseProfessionInfo=function()local b=get();b.skillModifier=0;return b end
    C_TradeSkillUI.GetRecipeInfo=function(id)return {recipeID=id,learned=true,relativeDifficulty=2,canSkillUp=true} end
    C_TradeSkillUI.GetRecipeSchematic=function(id)
        local slots={}
        for _,id in ipairs({765,2447,3371}) do slots[#slots+1]={required=true,reagentType=1,quantityRequired=1,reagents={{itemID=id}}} end
        return {recipeID=id,outputItemID=5997,recipeType=1,quantityMin=1,quantityMax=1,reagentSlotSchematics=slots}
    end
    event(nil,"UNIT_SPELLCAST_START","player","model",7183)
    for _,id in ipairs({765,2447,3371}) do bags[id]=bags[id]-1 end
    bags[5997]=1
    event(nil,"UNIT_SPELLCAST_SUCCEEDED","player","model",7183)
    event(nil,"BAG_UPDATE_DELAYED")
    drain()
    assert(counts["craft.unchanged"]==1 and counts.started==t+(app.skillAttempts.busy and 1 or 0),counts.started.." vs "..t)
end
if app.skillSales then
    app.skillSales.install()
    GetNumBuybackItems=function()return 1 end
    GetBuybackItemInfo=function()return "PRIVATE",2,123,3 end
    GetBuybackItemLink=function()return "item:5997" end
    app.skillSales.frame.scripts.OnEvent(nil,"MERCHANT_UPDATE")
end
visit("PLAYER_LOGOUT")
local s=J.active
assert(#s.header==1 and #s.vendor==2 and #s.trainer==2 and #s.plans==16 and counts["omitted.plans"]>0 and s.summary)
print("PASS session",counts.started,counts.completed,counts.cancelled,counts.events,counts.coalesced,s.summary)
if output then
    local f=assert(io.open(output,"wb"))
    f:write('CraftDejaForeverAHPhaseFiveTests = {\n"CDJ5|START legacy",\n"CDJ5|ENDE old",\n')
    for _,k in ipairs({"header","plans","trainer","vendor","errors","actions","history","craft","sales"})do
        for _,block in ipairs(s[k] or {}) do
            for _,line in ipairs(block) do f:write(string.format("%q,\n",line)) end
        end
    end
    f:write('["summary"] = "'..s.summary..'",\n}\n')
    f:close()
end
