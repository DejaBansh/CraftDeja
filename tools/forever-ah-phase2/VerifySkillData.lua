-- SPDX-License-Identifier: MIT
-- Lua 5.1, from project root. Optional argv[1] = unzipped addon folder.
local packageDir=arg[1]
local tools="tools/forever-ah-phase2"
local function init(locale)
    GetLocale=function()return locale end
    UnitFactionGroup=function()return "Horde" end
    UnitLevel=function()return 9 end
    UnitGUID=function()return "model-1" end
    GetBuildInfo=function()return "1.60.1","71427" end
    GetServerTime=function()return 1797376621 end
    ProfessionsFrame={IsShown=function()return true end}
    local app={}
    local function file(name) assert(loadfile(name..".lua"))("Simulation",app) end
    if packageDir then file(packageDir.."/Economy")
    else
        for _,name in ipairs({"Catalog","Names_de","Names_en","TrainerLocations"}) do file("src/Data/"..name) end
        app.testCatalog=app.catalog
        app.recipeNames=app.names[locale=="deDE" and "de" or "en"]
        app.accessData={}
        for _,catalog in pairs(app.catalog) do for spell in pairs(catalog) do app.accessData[spell]={} end end
        file("src/Data/ForeverRecipeSources")
        file(tools.."/ForeverOutputs")
    end
    file((packageDir or tools).."/ProfitTest")
    file((packageDir or tools).."/SkillData")
    return app
end
local app=init("deDE")
local s=app.skillData
local function get(page,id)
    for _,r in ipairs(page.rows) do if r.id==id then return r end end
    error("missing "..id)
end
-- Current original report describes the aggregate skill page. The client calls are model data.
local liveIDs={[7183]=true,[1245246]=true,[1245250]=true}
local function model(app,skill,level,maximum,known)
    local list={}
    for id in pairs(app.testCatalog[skill]) do if id~=1251750 then list[#list+1]=id end end
    C_TradeSkillUI={
        GetBaseProfessionInfo=function()return {professionID=skill,skillLevel=level,maxSkillLevel=maximum,sourceCounter=9} end,
        GetAllRecipeIDs=function()return list end,
        GetRecipeInfo=function(id)
            if id~=1251750 then return {recipeID=id,learned=known==true or known[id]==true} end
        end
    }
    return C_TradeSkillUI
end
model(app,171,75,75,liveIDs)
local profile,status=app.captureLearning("event")
local sheet=profile.pages[171]
assert(status=="partial" and sheet.seen==194 and sheet.total==195 and sheet.yes==3 and sheet.no==191 and sheet.unknown==1)
local page=s.page(171)
assert(page.level==75 and page.maximum==75 and page.rank.level==10 and page.rank.toCap==150 and page.nextRank:find("Stufe 10"))
local gap=get(page,1251750)
assert(gap.gap=="not_listed" and gap.learned==nil and gap.blocked=="unknown" and gap.required==180)
assert(gap.scroll==250996 and gap.referenceOutput==250952 and gap.ingredients[3369]==2 and gap.ingredients[8845]==3 and gap.ingredients[8925]==1)
assert(get(page,2329).learned==false and get(page,2329).blocked=="unlearned")
local r=get(page,7183)
assert(r.learned==true and not r.blocked and r.referenceOutput==5997 and not r.output)
assert(s.color(r,1)=="orange" and s.color(r,55)=="yellow" and s.color(r,75)=="green" and s.color(r,95)=="gray" and not r.chance)
UnitGUID=function()return "model-2" end
assert(s.page(171)==nil)

-- Only uniquely mapped client quantities may become intermediate stock.
local function slot(item,n) return {required=true,reagentType=1,quantityRequired=n,reagents={{itemID=item}}} end
local function check(change)
    local api=model(app,197,5,75,{[2963]=true})
    local sc={recipeType=1,recipeID=2963,outputItemID=2996,quantityMin=1,quantityMax=2,reagentSlotSchematics={slot(2589,2)}}
    api.GetRecipeSchematic=function(id,recraft)assert(id==2963 and not recraft);return sc end
    change(sc,api)
    assert(app.captureLearning())
    return get(s.page(197),2963)
end
local bolt=check(function()end)
assert(bolt.output==2996 and bolt.units==1 and bolt.maxUnits==2 and bolt.ingredients[2589]==2 and bolt.materialsFromClient)
assert(check(function(sc)sc.outputItemID=2997 end).blocked=="output_conflict")
assert(check(function(sc)sc.recipeID=2964 end).blocked=="ingredients")
assert(check(function(sc)sc.reagentSlotSchematics[1].reagents[2]={itemID=2592} end).blocked=="ingredients")
assert(check(function(_,api)api.GetRecipeCooldown=function()return 10,false,0,0 end end).blocked=="limited")
assert(check(function(_,api)api.GetRecipeRequirements=function()return {{type=1,name="Tool",met=false}} end end).blocked=="requirement")
assert(check(function(_,api)api.GetRecipeInfo=function(id)return {recipeID=id,learned=id==2963,relativeDifficulty=3} end end).blocked=="color_conflict")
local mismatch=check(function(_,api)
    api.GetRecipeInfo=function(id)return {recipeID=id,learned=id==2963,relativeDifficulty=3,canSkillUp=false,numSkillUps=1} end
end)
if not packageDir or loadfile(packageDir.."/SkillChance.lua") then
    assert(mismatch.currentColor=="gray" and mismatch.catalogColor~="gray" and mismatch.difficulty==3)
    assert(mismatch.points==1 and mismatch.canSkillUp==false and mismatch.blocked=="color_conflict")
    assert(s.color(mismatch,mismatch.atLevel)=="gray" and not s.color(mismatch,mismatch.atLevel+1))
end
-- A grey provider remains useful even in a long learned recipe list.
local busy=model(app,197,50,75,true)
local checked=0
busy.GetRecipeSchematic=function(id)
    checked=checked+1
    if id==2963 then return {recipeType=1,recipeID=id,outputItemID=2996,quantityMin=1,quantityMax=1,
        reagentSlotSchematics={slot(2589,2)}} end
end
assert(app.captureLearning())
assert(checked==12 and get(s.page(197),2963).output==2996,"missed bolt for learned cloth recipes")
local english=init("enUS")
model(english,171,75,75,liveIDs)
assert(english.captureLearning())
assert(english.skillData.page(171).nextRank:find("level 10"))
assert(get(english.skillData.page(171),7183).name~=get(page,7183).name)

-- Matrix of structural coverage independent of the model's learning flags.
print("profession;rows;core;partial;unresolved;hasSource;checkedBands;referenceOutput;enriched")
local total,lines=0,0
local totals={0,0,0,0,0,0,0}
for _,skill in ipairs({129,164,165,171,185,186,197,202,333,356}) do
    local api=model(app,skill,5,75,true)
    local reads=0
    local function count()reads=reads+1 end
    api.GetRecipeSchematic,api.GetRecipeRequirements,api.GetRecipeCooldown=count,count,count
    local p=assert(app.captureLearning())
    local data=s.page(skill)
    assert(reads==3*p.pages[skill].inspected and reads<=36)
    local core,partial,unresolved,source,verified,product=0,0,0,0,0,0
    for _,row in ipairs(data.rows) do
        if row.source and #row.source>0 then source=source+1 end
        if row.rangeSource=="checked" then verified=verified+1 end
        if row.referenceOutput then product=product+1 end
        if skill==356 or not next(row.ingredients) or not row.required or not s.color(row,row.required) or row.required>=row.gray then
            unresolved=unresolved+1
        elseif row.referenceOutput and row.referenceUnits and not row.ingredients[row.referenceOutput] then core=core+1
        else partial=partial+1 end
        if row.id==10007 then assert(row.specialization==9787 and row.required==220) end
        if row.id==1230117 then assert(row.gray==20 and row.required==20) end
    end
    assert(core+partial+unresolved==#data.rows)
    total=total+#data.rows
    lines=lines+1
    print(table.concat({skill,#data.rows,core,partial,unresolved,source,verified,product,reads/3},";"))
    for i,n in ipairs({#data.rows,core,partial,unresolved,source,verified,product}) do totals[i]=totals[i]+n end
end
assert(total==2512 and lines==10)
print("all;"..table.concat(totals,";"))
assert(totals[2]==1847 and totals[3]==347 and totals[4]==318 and totals[5]==2079)
print("PASS: profile, rank, eligibility, provenance, colors, client reagents/outputs, limits, DE/EN, catalog")
