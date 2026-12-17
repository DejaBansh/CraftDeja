-- SPDX-License-Identifier: MIT
-- Reuse the scanner-free B.1 client. Patch fixtures only, never addon code.
local f=assert(io.open(arg[0]:gsub("VerifyAdvisor514F.lua","Verify514B1.lua"),"rb"))
local code=f:read("*a");f:close()
local toc=assert(io.open(arg[1].."/CraftDejaForeverAHPhaseFive.toc"))
local version=assert(toc:read("*a"):match("## Version: ([^%s]+)"));toc:close()
code=code:gsub('1%.0%.0%-phase5%.14B%.1',version,1)
code=code:gsub("local frames,buttons,queue","local edits={}\nlocal frames,buttons,queue",1)
code=code:gsub("function b:SetScript", "function b:SetPoint(_,x)edits[x]=self end\n    function b:SetScript",1)
arg[7],arg[4]=arg[4],"phaseD"
local marker=assert(code:find("        local counts=J.counts",1,true))
local replay=[=[
local V,counts=app.skillView,J.counts
drain();panel:Hide()
local role=arg[7]
local keyFile=output..".goal"
npc,level,money=3348,78,99680
bags[765],bags[2447],bags[3371],bags[5997]=18,8,6,16
CraftDejaForeverAHPhaseFivePrices={schema=1,records={}}
app.resolveMarket=function() return "Forever/3/Normal/Horde" end
local prices={[765]=10,[2447]=10,[3371]=1,[5997]=5}
C_Item.IsItemDataCachedByID=function() return true end
C_Item.GetItemInfo=function(id)
    return "Model","|Hitem:"..id.."::::::::12:::::::|h[Model]|h",1,5,1,"Consumable","Elixir",
        20,"INVTYPE_NON_EQUIP_IGNORE",1,prices[id],0,0,0,0,nil,false,""
end
local normal=api.GetRecipeInfo
api.GetSelectedRecipeID=function()return 2331 end
api.GetRecipeInfo=function(id)
    local r=normal(id)
    r.craftable,r.disabled=true,false
    return r
end
visit("MERCHANT_SHOW");drain();visit("MERCHANT_CLOSED");drain()
if role=="seed" then
    C.goal(171,85)
    local out=assert(io.open(keyFile,"w"))
    for k,n in pairs(CraftDejaForeverAHPhaseFiveTests.skillSeries.goals) do out:write(k," ",n,"\n") end
    out:close()
    print("SYNTHETIC goal saved");return
end
assert(not C.goal(171))
local sv=CraftDejaForeverAHPhaseFiveTests.skillSeries
local file=assert(io.open(keyFile))
local key,n=file:read("*l"):match("^(%S+) (%d+)$");file:close()
sv.goals[key]=tonumber(n)
assert(C.goal(171)==85)
-- Seed one no-gain observation through the actual event path, then
-- resume the observed 18/8/6/16 state before displaying the plan.
app.captureLearning("skill")
bags[765],bags[2447],bags[3371],bags[5997]=19,9,7,15
action(16,18,8,6,78);drain()
assert(C.last and C.last.gain==0)
colorsCheck()
local function done()
    drain()
    assert(counts.failed==0 and counts.nativeSends==0 and #queue==0)
    return assert(V.current(),panel.next.text)
end
local function verify(i,mode,at)
    local d=done()
    assert(counts.completed==i and d.mode==mode and d.start==78 and d.goal==85 and d.scope=="Forever/3/Normal/Horde")
    assert(d.immediate==6 and d.recipe==7183 and d.product==5997 and d.action=="craft" and d.amount==6,d.action)
    assert(d.route.crafts==7 and d.missing==1 and d.single==3371 and d.probability=="insufficient")
    assert(d.headline==panel.next.text and panel.next.text:find("6 ") and panel.next.text:find("3371"))
    expect("advisor | 1 | "..d.version.." | craft | ready | 7183 | 6 | 1")
    expect("forecast | insufficient | 78 | descriptive | 1 | 0")
    if at then
        local l=d.route.lines[3371]
        assert(d.capital==20 and d.cash==20 and d.funds==0 and l.purchase==5 and l.quote.vendorRemainder==4)
        assert(d.route.resale.cost==nil and d.route.resale.npcProceeds==35)
        assert(d.npcOwned==146 and d.npcSpare==4 and d.npcDifference==127)
        expect("npc_inventory | 5997 | bags_separate | 80 | planned | 35 | combined_only | 115")
        expect("npc_flow | incremental | 35 | cash_difference | 15 | not_profit | true")
        expect("npc_compare | 146 | 20 | 35 | 4 | 127")
    else
        assert(not d.cash and not d.capital and not d.npcDifference and not d.route.resale.npcProceeds)
        expect("vendor | 3371 | historical")
    end
    for j=1,5 do click(tabX(j),161);assert(V.current()==d and panel.next.text==d.headline) end
    assert(counts.completed==i and money==99680 and bags[3371]==6 and bags[5997]==16 and app.skillSales.snapshot().net==0)
    print("PLAN",i,d.version,d.mode,d.action,d.immediate,d.missing,d.cash,d.npcDifference)
end
V.show();verify(1,"value")
for i,mode in ipairs({"cash","reliable","few","profit"}) do click(353,37);verify(1+i,mode) end
visit("MERCHANT_SHOW");verify(6,"profit",true)
click(575,37);verify(7,"profit",true)
visit("MERCHANT_CLOSED");verify(8,"profit")
click(353,37);verify(9,"value")
assert(#J.active.plans==9 and #J.active.compact==9)
if role=="nine" then
    panel:Hide();assert(V.homeText():find("6 "))
    visit("PLAYER_LOGOUT");drain()
    local session=J.active
    local out=assert(io.open(output,"wb"))
    out:write('CraftDejaForeverAHPhaseFiveTests = {\n')
    for _,k in ipairs({"header","plans","trainer","vendor","errors","actions","history","craft","sales","compact"}) do
        for _,block in ipairs(session[k] or {}) do
            for _,line in ipairs(block) do out:write(string.format("%q,\n",line)) end
        end
    end
    out:write('["summary"] = "'..session.summary..'",\n}\n');out:close()
    print("PASS A",locale);return
end
visit("MERCHANT_SHOW");verify(10,"value",true)
for _,n in ipairs({19,20,99680}) do
    money=n;emit("PLAYER_MONEY");local d=done()
    assert(d.funds==math.max(0,20-n) and d.immediate==6 and d.action=="craft")
end
local function hold(n)
    edits[394]:SetText("3371");edits[559]:SetText(tostring(n));click(639,435)
    return done()
end
local h=hold(2)
assert(h.immediate==4 and h.missing==3 and h.route.lines[3371].quote.vendorRemainder==2 and h.route.lines[3371].reserved==2)
h=hold(0);assert(h.immediate==6 and h.missing==1)
for _,p in ipairs({.5,.75,0}) do
    click(555,518);local d=done()
    if p>0 then
        local a,b,c,e=plan():match("illustration | unlimited_materials | 7183 | ([%d.]+) | (%d+) | (%d+) | (%d+)")
        assert(math.abs(tonumber(a)-7/p)<1e-8)
        assert((b..c..e)==(p==.5 and "171921" or "111213"))
    end
    for j=1,5 do click(555,485);assert(V.current()==d) end
    assert(d.action=="craft" and d.capital==20 and d.missing==1 and d.npcDifference==127)
    expect("forecast | insufficient | 78 | descriptive | 1 | 0")
    assert(app.skillSales.snapshot().net==0)
end
local before=counts.completed
for i=1,1000 do emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED");emit("UNIT_SPELLCAST_SUCCEEDED","other","x",7183) end
done();assert(counts.completed==before)
if role=="switch" then
    click(575,37)
    assert(not V.current())
    local focus=164
    local getBase,getList,getInfo=api.GetBaseProfessionInfo,api.GetAllRecipeIDs,api.GetRecipeInfo
    api.GetBaseProfessionInfo=function()
        if focus==171 then return getBase() end
        return {professionID=focus,professionName="fixture",skillLevel=50,maxSkillLevel=150,sourceCounter=9,skillModifier=0}
    end
    api.GetAllRecipeIDs=function()return focus==171 and getList() or P.ids(app.testCatalog[focus]) end
    api.GetRecipeInfo=function(id)
        if focus==171 then return getInfo(id) end
        return {recipeID=id,learned=true,name=app.recipeNames[id]}
    end
    C.goal(164,60)
    app.captureLearning("skill");V.captured()
    assert(panel.target.text=="60")
    focus=171;app.captureLearning("skill");V.captured()
    assert(panel.target.text=="85")
    click(353,37);click(353,37)
    panel.target:SetText("84");panel.target.scripts.OnTextChanged(panel.target,true)
    panel.target:SetText("86");panel.target.scripts.OnTextChanged(panel.target,true)
    click(tabX(4),161);click(151,435)
    local z=done()
    assert(z.mode=="reliable" and z.skill==171 and z.goal==86 and C.goal(171)==85)
    assert(counts.completed==before+1 and counts.cancelled==1 and panel.tabs[4].text:sub(1,1)==">")
    assert(z.headline==panel.next.text)
    panel:Hide();emit("BAG_UPDATE_DELAYED");drain()
    assert(not V.current() and #queue==0 and counts.completed==before+1)
    print("PASS B13 final intention only, no stale timer",locale);return
end
if role=="zero" then
    action(17,17,7,5,78)
    local z=done()
    assert(z.immediate==5 and z.missing==2 and z.start==78 and z.goal==85 and z.route.crafts==7)
    bags[3371]=0;money=19;emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED")
    z=done();assert(z.immediate==0 and z.action=="funds" and z.due==40 and z.shortCash==21)
    visit("MERCHANT_CLOSED");z=done();assert(z.action=="price" and z.reason=="historical")
    api.IsTradeSkillLinked=function()return true end
    emit("SKILL_LINES_CHANGED");drain();assert(not V.current() and panel.rows[1].text=="")
    print("PASS B3 B5 B9 B11 B12 B14 foreign and immediate shortage",locale)
    return
end
money=99660;bags[3371]=11;emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED")
local b=done()
assert(b.start==78 and b.missing==0 and b.immediate==7 and b.cash==0)
for i=1,7 do
    action(16+i,18-i,8-i,11-i,78+i);drain()
    if i<7 then
        local d=assert(V.current());assert(d.start==78+i and d.immediate==7-i and d.missing==0)
    end
end
assert(not V.current() and C.goal(171)==85 and panel.next.text:find(de and "erreicht" or "reached"))
assert(bags[765]==11 and bags[2447]==1 and bags[3371]==4 and bags[5997]==23)
assert(#queue==0 and counts.nativeSends==0 and counts.failed==0)
print("PASS B1 B2 manual purchase and seven singles reach target, no advice",locale)
]=]
assert(loadstring(code:sub(1,marker-1)..replay.."\nend end","@advisor"))()
