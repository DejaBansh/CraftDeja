-- SPDX-License-Identifier: MIT
-- Session-only adapter. No AH access, no actions, no alternate SavedVariables.
local _,app=...
local S={limit=12}
app.skillData=S
local de=GetLocale and GetLocale()=="deDE"
local function L(a,b) if de then return a end return b end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return a,b,c,d end
end
local function positive(n) return type(n)=="number" and n>0 and n%1==0 end
local professions={
    [129]=L("Erste Hilfe","First Aid"), [164]=L("Schmiedekunst","Blacksmithing"),
    [165]=L("Lederverarbeitung","Leatherworking"), [171]=L("Alchimie","Alchemy"),
    [185]=L("Kochkunst","Cooking"), [186]=L("Bergbau","Mining"),
    [197]=L("Schneiderei","Tailoring"), [202]=L("Ingenieurskunst","Engineering"),
    [333]=L("Verzauberkunst","Enchanting"), [356]=L("Angeln","Fishing")
}
S.professions=professions
local labels={
    trainer=L("Lehrer","Trainer"),auto=L("Automatisch","Automatic"),vendor=L("Händler","Vendor"),
    quest="Quest",drop=L("Beute","Drop"),crafted=L("Herstellung","Crafting"),
    pickpocket=L("Taschendiebstahl","Pickpocket"),fishing=L("Angeln","Fishing"),container=L("Behälter","Container")
}
-- Same spell-specific corrections as src/Data/RecipeSourceCorrections.lua and src/Client.lua.
local camping={[1230117]=true,[1230161]=true,[1230656]=true}
local weaponsmith={[10003]=235,[10007]=220,[10011]=225,[10015]=235}
local bands={[0]="orange",[1]="yellow",[2]="green",[3]="gray"}
local function validBand(y,g,h)
    return positive(y) and positive(g) and positive(h) and y<=g and g<=h
end
local function band(y,g,h,n)
    if not validBand(y,g,h) or not positive(n) then return end
    if n>=h then return "gray" elseif n>=g then return "green" elseif n>=y then return "yellow" end
    return "orange"
end
function S.color(row,level)
    if not positive(level) or not positive(row.required) or level<row.required then return end
    if row.atLevel==level and row.currentColor then return row.currentColor end
    if not row.conflict then return band(row.yellow,row.green,row.gray,level) end
end

-- Reuse the exact GetRecipeInfo already obtained during owner-checked profile capture.
function S.observe(page,id,info)
    if type(info)~="table" or info.recipeID~=id or type(info.learned)~="boolean" then return end
    page.observed=page.observed or {}
    page.observed[id]={negative=info.learned==false,name=info.name,color=bands[info.relativeDifficulty],canSkillUp=info.canSkillUp,difficulty=info.relativeDifficulty,
        points=info.numSkillUps,clientRequired=info.requiredSkillRank,disabled=info.disabled,reason=info.disabledReason,
        limited=info.canCreateMultiple==false,
        unsupported=info.isDummyRecipe or info.isGatheringRecipe or info.isRecraft or info.isSalvageRecipe,
        enchant=info.isEnchantingRecipe,quality=info.supportsQualities}
end

local function schematic(o,id,s)
    if type(s)~="table" then return end
    if s.recipeID~=id or s.isRecraft then o.invalid=true;return end
    local ingredients={}
    for _,slot in ipairs(s.reagentSlotSchematics or {}) do
        if slot.required~=false then
            local choices=slot.reagents
            -- Do not silently select a reagent quality or charge optional slots.
            if slot.required~=true or slot.reagentType~=1 or not positive(slot.quantityRequired)
                or type(choices)~="table" or #choices~=1 or not positive(choices[1].itemID)
                or next(slot.variableQuantities or {}) then o.invalid=true;return end
            local item=choices[1].itemID
            ingredients[item]=(ingredients[item] or 0)+slot.quantityRequired
        end
    end
    if not next(ingredients) then o.invalid=true;return end
    o.ingredients=ingredients
    local ref=app.referenceOutputs[id]
    if s.recipeType==1 and not o.enchant and not o.quality and positive(s.outputItemID)
        and positive(s.quantityMin) and positive(s.quantityMax) and s.quantityMax>=s.quantityMin then
        if ingredients[s.outputItemID] or ref and ref[1]~=s.outputItemID then o.outputConflict=true;return end
        o.output,o.units,o.high=s.outputItemID,s.quantityMin,s.quantityMax
    end
end

S.bands,S.schematic=bands,schematic
-- Limit native lookups even on a profession with hundreds of learned recipes.
-- Product references only guide selection. Only a client schematic yields usable output.
function S.enrich(page,api)
    local observed=page.observed
    if page.skill==356 or not observed or not positive(page.level) then page.inspected=0;return end
    local records=app.testCatalog[page.skill]
    local needed,priority,ids={},{},{}
    for id,o in pairs(observed) do
        local r=records[id]
        if not o.negative and r and positive(r.skill) and (weaponsmith[id] or r.skill)<=page.level and not o.disabled and not o.unsupported and not o.limited and o.canSkillUp~=false
            and o.color~="gray" and (o.color or (r.grey or 0)>page.level) then
            priority[id]=2
            for item in pairs(r.ingredients or {}) do needed[item]=true end
        end
    end
    for id,o in pairs(observed) do
        local ref=app.referenceOutputs[id]
        if not o.negative and records[id] and ref and needed[ref[1]] and not o.disabled and not o.unsupported and not o.limited then
            priority[id]=priority[id] and 0 or 1
        end
        if priority[id] then ids[#ids+1]=id end
    end
    table.sort(ids,function(a,b)
        if priority[a]~=priority[b] then return priority[a]<priority[b] end
        local x,y=records[a].grey or 0,records[b].grey or 0
        if x~=y then return x<y end
        return a<b
    end)
    page.inspected=math.min(S.limit,#ids)
    for i=1,page.inspected do
        local id=ids[i]
        local o=observed[id]
        schematic(o,id,read(api.GetRecipeSchematic,id,false))
        local cooldown,daily,charges,maxCharges=read(api.GetRecipeCooldown,id)
        o.cooldown=type(cooldown)=="number" and (not positive(charges))
        o.limited=o.limited or daily or positive(maxCharges)
        local requirements=read(api.GetRecipeRequirements,id)
        if type(requirements)=="table" then
            o.requires={}
            for _,r in ipairs(requirements) do
                if r.met~=true then o.unmet=true end
                o.requires[#o.requires+1]={kind=r.type,name=r.name,met=r.met}
            end
        end
    end
end

local function materials(t)
    if type(t)~="table" or not next(t) then return false end
    for id,q in pairs(t) do if not positive(id) or not positive(q) then return false end end
    return true
end
local function rowFor(sheet,id,r)
    local o=sheet.observed and sheet.observed[id] or {}
    local ref=app.referenceOutputs[id]
    local source=app.accessData and app.accessData[id]
    local row={id=id,skill=sheet.skill,name=o.name or app.recipeNames[id] or L("Rezept ","Recipe ")..id,
        learned=sheet.values[id],gap=sheet.gaps and sheet.gaps[id],proof=sheet.proof and sheet.proof[id],
        required=weaponsmith[id] or r.skill,yellow=r.yellow,green=r.green,gray=r.grey,
        atLevel=sheet.level,currentColor=o.color,points=o.points,rangeSource=r.rangeVerified and "checked" or "reference",
        output=o.output,units=o.units,maxUnits=o.high,referenceOutput=ref and ref[1],referenceUnits=ref and ref[2],
        ingredients=o.ingredients or r.ingredients,materialsFromClient=o.ingredients~=nil,
        requires=o.requires,cooldown=o.cooldown,limited=o.limited,scroll=r.scroll,
        specialization=weaponsmith[id] and 9787 or nil,source=(source and source.categories) or r.sources}
    if weaponsmith[id] or id==10630 or id==10632 then row.source={"trainer"} end
    if camping[id] then row.required,row.yellow,row.green,row.gray=20,20,20,20;row.rangeSource="correction" end
    row.difficulty,row.canSkillUp=o.difficulty,o.canSkillUp
    row.clientRequired=o.clientRequired
    row.catalogColor=band(row.yellow,row.green,row.gray,sheet.level)
    if o.color and band(row.yellow,row.green,row.gray,sheet.level)~=o.color then
        local raw=r.raw
        if row.rangeSource=="reference" and raw and band(raw[1],raw[2],raw[3],sheet.level)==o.color then
            -- One matching sample cannot validate another set of breakpoints.
            row.rangeSource="raw_match"
        end
        row.conflict=true
        row.rawBand=raw and table.concat({tostring(raw[1]),tostring(raw[2]),tostring(raw[3])},"/")
        row.verified=r.rangeVerified==true
        row.effective=type(sheet.skillModifier)=="number" and sheet.level+sheet.skillModifier or nil
        row.effectiveColor=band(row.yellow,row.green,row.gray,row.effective)
    end
    local names={}
    for _,kind in ipairs(row.source or {}) do
        if labels[kind] then names[#names+1]=labels[kind] end
    end
    row.sourceHint=#names>0 and table.concat(names," / ") or L("Quelle offen","Source unknown")
    if row.specialization then row.sourceHint=row.sourceHint..L(" · Waffenschmied"," · Weaponsmith") end
    local why,note
    -- Independent gates: an acquisition document can only resolve learning.
    if sheet.skill==356 or o.unsupported then why,note="unsupported",L("Kein Herstellungsweg","Not a crafting route")
    elseif o.disabled then why,note="disabled",o.reason or L("Im Spiel gesperrt","Disabled by client")
    elseif o.cooldown or o.limited then why,note="limited",L("Abklingzeit oder begrenzte Herstellung","Cooldown or limited crafting")
    elseif o.unmet then
        why,note="requirement",L("Voraussetzung offen","Unmet requirement")
        for _,q in ipairs(o.requires) do if not q.met and q.name then note=note.." · "..q.name;break end end
    elseif o.invalid or not materials(row.ingredients) then why,note="ingredients",L("Reagenz oder Auswahl offen","Unknown reagent or choice")
    elseif not positive(row.required) or not validBand(row.yellow,row.green,row.gray) then why,note="unknown_skill",L("Skillgrenzen offen","Unknown skill thresholds")
    elseif row.conflict then why,note="color_conflict",L("Rezeptfarbe weicht ab","Difficulty conflicts with reference")
    elseif o.canSkillUp==false and o.color~="gray" and row.gray>sheet.level then why,note="no_skill",L("Kein Skillgewinn laut Client","Client reports no skill gain")
    elseif o.outputConflict or ref and row.ingredients[ref[1]] then why,note="output_conflict",L("Produkt weicht ab","Output mismatch")
    elseif not o.ingredients then note=L("Zutaten laut Katalog","Catalog reagents")
    elseif row.rangeSource~="checked" then note=L("Farbgrenzen laut Katalog","Catalog difficulty bands") end
    row.restriction=why
    if row.learned==nil then
        why,note="unknown",L("Lernstand offen","Learning status unknown").." · "..row.sourceHint
        if id==1251750 and row.gap=="not_listed" then
            note=L("Nicht gelistet. Ältere Daten melden Entfernung, aktuell offen.","Not listed. Older data flags removal, current status unknown.")
        end
    elseif row.learned==false and not why then
        why,note="unlearned",L("Nicht erlernt","Not learned").." · "..row.sourceHint
        row.listed=o.negative==true -- only exact negative GetRecipeInfo on a list member
    end
    row.blocked,row.note=why,note
    return row
end

local function nextRank(skill,maximum)
    local faction,character=read(UnitFactionGroup,"player"),read(UnitLevel,"player")
    if skill==185 and maximum==225 then
        return L("Ab Stufe 35 Quest 6610 bei Dirge in Gadgetzan prüfen.","At level 35 check quest 6610 with Dirge in Gadgetzan.")
    end
    for _,r in ipairs(app.trainerLocations or {}) do
        if skill==r.profession and maximum==r.fromCap and (r.side=="Both" or r.side==faction) then
            local name=de and r.nameDE or r.name
            local target=r.book and (L("Buch ","Book ")..r.book.." · "..name) or name
            local level=r.level>0 and (L("Stufe ","Level ")..r.level.." · ") or ""
            if positive(character) and character<r.level then level=L("Zuerst Stufe ","First reach level ")..r.level.." · " end
            return level..target..L(" · Rang bis "," · Cap ")..r.toCap..L(" · Kosten prüfen"," · Check fee"),r
        end
    end
    return L("Nächsten Rang und Kosten beim Lehrer prüfen.","Check next rank and fee with trainer.")
end
function S.page(skill)
    local profile=app.learningProfile()
    local sheet=profile and profile.pages[skill]
    local catalog=app.testCatalog[skill]
    if not sheet or not catalog or not positive(sheet.level) or not positive(sheet.maximum) then return nil end
    local result={skill=skill,name=sheet.name or professions[skill],level=sheet.level,maximum=sheet.maximum,
        modifier=sheet.skillModifier,at=sheet.at,source=sheet.source,rows={}}
    result.nextRank,result.rank=nextRank(skill,sheet.maximum)
    for id,r in pairs(catalog) do result.rows[#result.rows+1]=rowFor(sheet,id,r) end
    table.sort(result.rows,function(a,b)return a.id<b.id end)
    return result
end
