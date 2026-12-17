-- SPDX-License-Identifier: MIT
-- Use the same profile capture, UI, inventory and NPC mocks against both ZIPs.
local file=assert(io.open(arg[0]:gsub("Verify514G.lua","VerifyAdvisor514F.lua"),"rb"))
local fixture=file:read("*a");file:close()
arg[0]=arg[0]:gsub("Verify514G.lua","VerifyAdvisor514F.lua")
local marker=assert(fixture:find('V.show();verify(1,"value")',1,true))
local probe=[=[
local g=V.enterHome~=nil
local modes={"value","cash","reliable","few","profit"}
local S=app.skillData
if role=="colors" then
    local samples={{2332,2456,40,55,70,110},{2334,2458,50,65,80,120},{2335,2459,60,75,90,130}}
    local function get(page,id)
        for _,r in ipairs(page.rows) do if r.id==id then return r end end
        error(id)
    end
    local page=S.page(171)
    assert(get(page,7183).currentColor=="green" and not get(page,7183).conflict)
    local blank={}
    S.observe(blank,2332,{recipeID=2334,learned=false,relativeDifficulty=1})
    assert(not blank.observed)
    S.observe(blank,2332,{recipeID=2332,learned=false});assert(blank.observed[2332].color==nil)
    for _,v in ipairs({false,0,1,2,3,"invalid"}) do
        S.observe(blank,2332,{recipeID=2332,learned=false,relativeDifficulty=v})
        assert(blank.observed[2332].color==S.bands[v] and blank.observed[2332].difficulty==v)
    end
    for _,test in ipairs(samples) do
        local id,item,req,y,green,gray=unpack(test)
        local row=get(page,id)
        assert(row.conflict and row.referenceOutput==item and row.required==req and row.yellow==y and row.green==green and row.gray==gray)
        assert(row.currentColor==S.bands[colors[id]] and not S.color(row,79))
        for _,cut in ipairs({y,green,gray}) do
            for n=cut-1,cut+1 do
                local c=S.color({required=req,yellow=y,green=green,gray=gray},n)
                assert(c==(n>=gray and "gray" or n>=green and "green" or n>=y and "yellow" or "orange"))
            end
        end
        if g then
            local sheet=app.learningProfile().pages[171]
            sheet.skillModifier=7
            local bonus=get(S.page(171),id)
            assert(bonus.effective==85 and bonus.atLevel==78 and bonus.conflict)
            sheet.skillModifier=0
            local r=app.testCatalog[171][id]
            local old=r.raw
            r.raw=id==2332 and {60,85,110} or {80,90,110}
            local same=get(S.page(171),id)
            assert(same.conflict and same.rangeSource=="raw_match" and not S.color(same,79))
            r.raw=old
        end
        for _,role in ipairs({"known","none","past","active","locked"}) do
            npc=3347
            local scan=A.scan("trainer")
            local offer={skill=171,spell=id,fee=50,profession=prof,required=req,state=role=="locked" and "unavailable" or "available",met=true}
            scan.rows={offer};scan.bySpell={[id]=offer}
            A.visit=(role=="active" or role=="locked") and scan or nil
            learned[id]=role=="known" or nil
            app.captureLearning("skill")
            for _,fix in ipairs({false,true}) do
                local original=colors[id]
                if fix then colors[id]=id==2332 and 2 or 1 end -- hypothetical agreement, tests only
                app.captureLearning("skill")
                for _,mode in ipairs(modes) do
                    local src=P.inputs(171,{})
                    if role=="past" then src.access.prior.trainer=scan;src.access.hints={trainer=scan,bySpell=scan.bySpell} end
                    local t=P.job(S.page(171),85,mode,src)
                    while not t.step(os.clock) do end
                    local result=assert(t.result,t.error)
                    local candidate=result.recipes[id]
                    local row=result.rows[id]
                    local best=assert(result.best)
                    local why=row.restriction or result.open[id] or (candidate and "eligible" or "other")
                    if not fix then assert(not candidate and why=="color_conflict")
                    elseif role=="none" or role=="past" or role=="locked" then assert(not candidate)
                    else assert(candidate,why) end
                    print("COLOR",id,role,mode,fix,why,best.routeKey,best.capital or "?")
                end
                colors[id]=original
            end
            learned[id]=nil
        end
    end
    print("PASS bands, evidence and strategy comparison")
    return
end
if role=="transfer" then
    V.show()
    assert(#queue==1)
    table.remove(queue,1).fn()
    assert(counts.started==1 and counts.completed==0)
    V.enterHome()
    local d=done()
    assert(d.immediate==6 and counts.started==1 and counts.cancelled==0)
    V.show();V.leaveHome()
    assert(V.current()==d)
    local prior=api.GetRecipeInfo
    api.GetRecipeInfo=function(id)local r=prior(id);r.craftable=nil;return r end
    assert(not V.current())
    emit("SKILL_LINES_CHANGED");local q=done()
    assert(q.action=="verify" and q.immediate==6)
    now=now+601;assert(not V.current())
    panel:Hide();V.enterHome()
    assert(done().version~=q.version)
    V.leaveHome()
    print("PASS pending handoff, client proof expires, timed invalidation")
    return
end
if role=="context" then
    local db=CraftDejaForeverAHPhaseFiveTests
    local function history()
        local p=P.inputs(171,{}).read(3371)
        return p.history and p.history.item.cost
    end
    assert(history()==20)
    local saved=db.skillHints
    db.skillHints=nil;assert(not history())
    db.skillHints={schema=999};assert(not history())
    db.skillHints=saved;assert(history()==20)
    local a=saved.visits[1]
    for _,k in ipairs({"owner","faction","scope","build"}) do
        local old=a[k];a[k]="another";assert(not history());a[k]=old
    end
    npc=9000;goods=0;visit("MERCHANT_SHOW");drain()
    assert(history()==20 and not P.inputs(171,{}).read(3371).vendor)
    visit("MERCHANT_CLOSED");drain()
    goods=6;npc=3348;shop[1][2]=30
    visit("MERCHANT_SHOW");drain();visit("MERCHANT_CLOSED");drain();assert(history()==30)
    stock=0;visit("MERCHANT_SHOW");drain()
    assert(not P.inputs(171,{}).read(3371).vendor)
    visit("MERCHANT_CLOSED");drain();assert(not history())
    npc=3347;visit("TRAINER_SHOW");drain()
    assert(A.visit and #A.visit.rows==17)
    visit("TRAINER_CLOSED");drain()
    assert(#A.snapshot().hints.trainer.rows==17 and not A.snapshot().visit)
    assert(A.snapshot().hints.bySpell[2332].fee==150)
    fees[5]=222;visit("TRAINER_SHOW");drain()
    assert(A.visit.bySpell[2332].fee==222)
    visit("TRAINER_CLOSED");drain()
    assert(A.snapshot().hints.bySpell[2332].fee==222)
    print("PASS contexts, legacy and future schema, last quote, 17 historical teacher rows")
    return
end
if role=="peak" then
    local total=0
    local add=J.block
    J.block=function(_,ver,prof,dist,why,mode,op)
        total=total+1
        add(({.030,.008,.016,.008001,.030})[total] or .001,ver,prof,dist,why,mode,op)
    end
    V.show();local first=done().version
    for i=2,341 do
        if i<=21 then click(575,37) else click(353,37) end
        done()
        if i==9 or i==21 or i==341 then
            assert(counts.completed==i and #J.active.plans==math.min(16,i) and #J.active.compact<=48)
            assert(counts.maxBlockNs==30000000 and counts.measuredBlocks==total and J.peak:match("^(%d+)")==tostring(first))
            assert(counts.measuredNs==92001000+(total-5)*1000000)
            assert(counts.above8ms==4 and counts.atLeast16ms==3)
            print("ROTATE",i,total,#J.active.compact,counts.plansRotated or 0,J.peak)
        end
    end
    assert(#J.active.compact==48 and counts.compactLostPlans>0)
    visit("PLAYER_LOGOUT");drain();assert(J.active.summary:find("maxBlockNs=30000000"))
    print("PASS peak")
    return
end
if role=="A" or role=="B" or role=="C" or role=="D" or role=="E" then
    V.show();local a=done();assert(a.immediate==6 and a.missing==1 and not a.cash)
    if role~="E" and role~="A" then
        money=99660;bags[3371]=11
        for i=1,1000 do emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED") end
        local b=done()
        assert(b.cash==0 and b.missing==0 and counts.completed==2)
    end
    if role=="C" or role=="D" or role=="E" then
        action(17,17,7,role=="E" and 5 or 10,role=="C" and 79 or 78)
    end
    local d=done()
    assert(d.recipe==7183 and d.route.crafts==(role=="C" and 6 or 7))
    assert(d.missing==(role=="E" and 2 or role=="A" and 1 or 0))
    if role=="E" then assert(d.immediate==5) end
    if role=="D" or role=="C" then assert(d.cash==0 and money==99660) end
    assert(app.skillSales.snapshot().net==0)
    print("STATE",role,d.start,d.route.crafts,d.immediate,d.missing,bags[5997],money)
    return
end
local title=de and "Elixier der schwachen Verteidigung" or "Elixir of Minor Defense"
app.recipeNames[7183]=title
app.captureLearning("skill")
if g then V.enterHome() else V.show() end
local a=done()
assert(a.immediate==6 and a.recipe==7183)
if g then
    assert(V.homeText():find(title,1,true) and V.homeText():find("3371"))
    V.show();V.leaveHome()
end
panel:Hide();now=now+83
if g then V.enterHome() end
V.show();if g then V.leaveHome() end
local b=done()
assert(b.route.routeKey==a.route.routeKey and counts.completed==(g and 1 or 2))
print("ENTER",now,a.version,b.version,counts.completed)
local function check(mode,live)
    local d=done()
    assert(d.mode==mode and d.immediate==6 and d.missing==1 and d.recipe==7183)
    for i=1,5 do
        click(tabX(i),161);assert(d==V.current())
        if g then
            assert(not panel.next.text:find("→",1,true))
            if i==2 then
                local row=panel.rows[6].text
                assert(row:find("Kor'geld",1,true),row)
                if live then assert(d.npcDifference==127 and d.npcOwned==146 and d.npcSpare==4 and d.cash==20 and d.headline:find("Kor'geld",1,true))
                else assert(not d.cash and not d.capital and not d.npcDifference) end
            end
        end
    end
    print("REPLAY",counts.completed,d.version,d.mode,d.cash or "?",d.immediate,d.missing)
end
for i=1,9 do click(353,37);check(modes[i%5+1]) end
for i=1,6 do click(555,518);check("profit") end
visit("MERCHANT_SHOW");check("profit",true)
click(575,37);check("profit",true)
visit("MERCHANT_CLOSED");check("profit")
click(353,37);check("value")
assert(counts.completed==(g and 20 or 21))
panel:Hide()
if g then V.enterHome();drain();assert(V.current() and counts.completed==20);V.leaveHome() end
assert(#queue==0 and counts.nativeSends==0)
print("PASS F21",locale,counts.completed)
]=]
assert(loadstring(fixture:sub(1,marker-1)..probe..fixture:sub((fixture:find("]=]",marker,true))),"@G"))()
