-- SPDX-License-Identifier: MIT
local _,app=...
-- Only the legacy sample and benchmark keep their fixed baseline.
local baseline={[3275]=1251,[3276]=2581,[3277]=3530,[3278]=3531,[7928]=6450,
    [7929]=6451,[10840]=8544,[10841]=8545,[18629]=14529,[18630]=14530,
    [2963]=2996,[2964]=2997,[3839]=4305,[3865]=4339,[18401]=14048,
    [2657]=2840,[3304]=3576,[2659]=2841,[2331]=2455,[2332]=2456}
local products=app.referenceOutputs
local function usable(spell,record)
    local ref=products[spell]
    if not ref or not record.ingredients or not next(record.ingredients) then return false end
    for id,n in pairs(record.ingredients) do
        if id==ref[1] or n<1 or n%1~=0 then return false end
    end
    return true
end
function app.catalogueIDs()
    local seen,ids={},{}
    local function add(id)
        if not seen[id] then seen[id]=true;ids[#ids+1]=id end
    end
    for _,entries in pairs(app.testCatalog) do
        for spell,record in pairs(entries) do
            for id in pairs(record.ingredients) do add(id) end
            if products[spell] then add(products[spell][1]) end
        end
    end
    table.sort(ids)
    return ids
end
local VIAL=3371
function app.selectProfitRecipes(catalog,mode,character)
    local selected={}
    for profession,entries in pairs(catalog) do
        local own=character and character[profession]
        for spell,record in pairs(entries) do
            local known=own and own.learned and own.learned[spell]
            local include=mode=="all" or (mode=="professions" and own) or (mode=="learned" and known)
            if include and usable(spell,record) then
                selected[#selected+1]={id=spell,skill=profession,name=app.recipeNames[spell] or ("#"..spell),output=products[spell][1],units=products[spell][2],
                    ingredients=record.ingredients,learned=known,craftable=own and own.craftable and own.craftable[spell]}
            end
        end
    end
    table.sort(selected,function(a,b)return a.id<b.id end)
    return selected
end

local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok then return value end
end

-- One session, one player, observed pages only. Absence from a list proves nothing.
local profile
local function privatePage(api)
    for _,field in ipairs({"IsTradeSkillLinked","IsTradeSkillGuild","IsTradeSkillGuildMember","IsTradeSkillNPC","IsNPCCrafting"}) do
        if api[field] and read(api[field])~=false then return false end
    end
    return true
end
local function bookSpell(spell)
    return read(IsPlayerSpell,spell)==true or read(IsSpellKnown,spell)==true
end
function app.learningProfile()
    local player=read(UnitGUID,"player")
    local build=select(2,GetBuildInfo())
    if profile and (profile.owner~=player or profile.build~=build) then profile=nil end
    return profile
end
local function profession(api)
    if not privatePage(api) then return end
    local frame=ProfessionsFrame or TradeSkillFrame
    if not frame or read(frame.IsShown,frame)~=true then return end
    if api.IsDataSourceChanging and read(api.IsDataSourceChanging)~=false then return end
    if api.IsTradeSkillReady and read(api.IsTradeSkillReady)~=true then return end
    local base=read(api.GetBaseProfessionInfo)
    if type(base)~="table" or not app.testCatalog[base.professionID] then return end
    if type(base.skillLevel)~="number" or base.skillLevel<=0 or read(api.IsTradeSkillDataSourceChanging)==true then return end
    return base.professionID,base.sourceCounter,base
end

app.skillProfession=profession
function app.captureLearning(origin,valid)
    local api=C_TradeSkillUI or {}
    local player=read(UnitGUID,"player")
    local skill,epoch,base=profession(api)
    if not skill or not player or player=="" then return app.learningProfile(),"open_profession" end
    local list=read(api.GetAllRecipeIDs)
    local source="GetAllRecipeIDs"
    if type(list)~="table" or #list==0 then
        list=read(api.GetFilteredRecipeIDs)
        source="GetFilteredRecipeIDs"
    end
    if type(list)~="table" or #list==0 then source="no_list" end
    local page={skill=skill,level=base.skillLevel,maximum=base.maxSkillLevel,name=base.professionName,
        skillModifier=base.skillModifier,at=GetServerTime(),source=(origin or "manual").."/"..source.."+GetRecipeInfo/Spellbook",
        values={},proof={},gaps={},yes=0,no=0,total=0,seen=0,book=0}
    local p=app.learningProfile() or {owner=player,build=select(2,GetBuildInfo()),pages={}}
    local catalog=app.testCatalog[skill]
    local listed={}
    for _,id in ipairs(type(list)=="table" and list or {}) do
        if catalog[id] then listed[id]=true end
    end
    for id in pairs(catalog) do
        page.total=page.total+1
        -- A filtered list can omit learned recipes. Lookup only this profession's
        -- catalogue. A negative is usable exclusively for an actual list member.
        local info=read(api.GetRecipeInfo,id)
        local exact=type(info)=="table" and info.recipeID==id
        if listed[id] then page.seen=page.seen+1 end
        local fromInfo=exact and info.learned==true
        local fromBook=not fromInfo and bookSpell(id)
        if fromInfo or fromBook then
            if fromBook then page.book=page.book+1 end
            page.proof[id]=fromInfo and "GetRecipeInfo" or "IsPlayerSpell/IsSpellKnown"
            page.values[id]=true
            if fromInfo and app.skillData then app.skillData.observe(page,id,info,api) end
            page.yes=page.yes+1
        elseif listed[id] and exact and info.learned==false then
            page.values[id]=false
            if app.skillData then app.skillData.observe(page,id,info) end
            page.no=page.no+1
        elseif not listed[id] and p.pages[skill] and p.pages[skill].values[id]==true
            and not (exact and info.learned==false) and (source=="GetFilteredRecipeIDs" or source=="no_list") then
            page.proof[id]="session_positive"
            page.values[id]=true
            page.yes=page.yes+1
        else
            page.gaps[id]=not listed[id] and (source=="GetFilteredRecipeIDs" and "filtered_or_absent" or source=="no_list" and "list_unavailable" or "not_listed")
                or type(info)~="table" and "no_info" or not exact and "recipe_id_mismatch" or "learned_unknown"
        end
    end
    if app.skillData then app.skillData.enrich(page,api) end
    local current,stamp,latest=profession(api)
    if valid and not valid() then return nil,"profile_changed" end
    if current~=skill or stamp~=epoch or latest.skillLevel~=page.level or latest.maxSkillLevel~=page.maximum or player~=read(UnitGUID,"player") then
        profile=nil
        return nil,"profile_changed"
    end
    page.unknown=page.total-page.yes-page.no
    page.status=page.unknown==0 and "catalog_complete" or page.yes+page.no>0 and "partial" or "unready"
    profile=p
    p.pages[skill]=page
    p.values,p.rows,p.byID,p.yes,p.no,p.unknown,p.usable={}, {}, {},0,0,0,0
    for prof,sheet in pairs(p.pages) do
        p.no,p.unknown=p.no+sheet.no,p.unknown+sheet.unknown
        for id,known in pairs(sheet.values) do
            p.values[id]=known
            if known and not p.byID[id] then
                local record=app.testCatalog[prof][id]
                local ref=products[id]
                local row={id=id,skill=prof,proof=sheet.proof[id],name=app.recipeNames[id] or ("#"..id),ingredients=record.ingredients,
                    output=ref and ref[1],units=ref and ref[2],learned=true}
                if usable(id,record) then p.usable=p.usable+1
                else row.reason=not ref and "no_output_mapping" or "unsupported_inputs" end
                p.byID[id]=row
                p.rows[#p.rows+1]=row
                p.yes=p.yes+1
            end
        end
    end
    p.invalidPick=nil
    if not p.byID[p.pick] then p.pick=nil end
    if app.watch then app.watch.remember(p,page) end
    return p,page.status
end

function app.learningReport(p)
    if not p then return "Lernprofil | nicht erfasst" end
    local lines={}
    for skill,s in pairs(p.pages) do
        for id,why in pairs(s.gaps) do
            lines[#lines+1]=("Lernlücke | %d | %d | %s"):format(skill,id,why)
        end
        lines[#lines+1]=table.concat({"Berufsfenster",skill,s.at,s.source,s.status,"gelistet="..s.seen,
            "Katalog="..s.total,"ja="..s.yes,"nein="..s.no,"offen="..s.unknown,"davon Spellbook positiv="..s.book,
            "Skill="..tostring(s.level).."/"..tostring(s.maximum)}," | ")
    end
    table.sort(lines)
    table.insert(lines,1,table.concat({"Lernprofil",p.owner,p.build,"erlernt="..p.yes,"planbar="..p.usable,
        "Ziel="..(p.pick or "-"),"Beleg="..(p.pick and p.byID[p.pick].proof or "-")}," | "))
    return table.concat(lines,"\n")
end

function app.recipeKnowledge(spell)
    local p=app.learningProfile()
    if p and p.values[spell]~=nil then return p.values[spell] end
    local api=C_TradeSkillUI or {}
    local info=privatePage(api) and read(api.GetRecipeInfo,spell)
    if type(info)=="table" and info.recipeID==spell and info.learned==true then
        if type(info.craftable)=="boolean" and type(info.disabled)=="boolean" then
            return true,info.craftable and not info.disabled
        end
        return true
    end
    return bookSpell(spell) or nil
end

function app.bagCount(id)
    local n=read(C_Item and C_Item.GetItemCount or GetItemCount,id,false,false,false,false)
    if type(n)=="number" and n>=0 and n%1==0 then return n end
end

-- Integer fifths of copper for the tested five-vial reference. Quotes remain
-- whole copper. A reusable remainder is a model credit, never cash received.
function app.personalEconomy(order,shopping,ingredients,stock,cash,book,settings,limit)
    local result={packs={},limit=limit}
    local heldMax=math.huge
    local unknown=false
    for id,n in pairs(ingredients) do
        if stock[id]==nil then unknown=true
        else heldMax=math.min(heldMax,math.floor(stock[id]/n)) end
        local line=shopping.lines[id]
        local q=line and line.quote
        local vendor=settings.vendors[id]
        if vendor and vendor.packQuantity==5 and line and line.need then
            local packs=q and q.vendorPacks or 0
            local units=packs*5
            local remainder=q and q.vendorRemainder or 0
            result.packs[id]={packs=packs,units=units,bought=units+(q and q.auctionQuantity or 0),
                spare=remainder,credit5=remainder*vendor.packCopper,price=vendor.packCopper}
        end
    end
    if order.cost and order.cost<=1801439850948198 then
        local value=order.cost*5
        for id,line in pairs(order.purchaseLines) do
            local q=line.quote
            if q and q.vendorRemainder>0 then
                local v=settings.vendors[id]
                if not v or v.packQuantity~=5 then value=nil;break end
                value=value-q.vendorRemainder*v.packCopper
            end
        end
        result.value5=value
        if value and order.net and math.abs(order.net)<=1801439850948198-order.cost then
            result.net5=order.net*5+(order.cost*5-value)
            if value>0 then result.roi=result.net5/value end
            if order.gross and order.gross>0 then result.margin=result.net5/order.gross/5 end
        end
    end
    if unknown then result.why="bags";return result end
    result.bags=heldMax
    if cash==nil then result.why="gold";return result end
    -- Whole-pack minimum and increasing AH tiers give monotone cash demand.
    local function price(n)
        local lines={}
        for id,units in pairs(ingredients) do lines[id]={quantity=n*units} end
        return app.profit.replenish({purchaseLines=lines},book,settings,stock).cost
    end
    local lo,hi=math.min(limit,heldMax),limit
    while lo<hi do
        local mid=math.ceil((lo+hi)/2)
        local paid=price(mid)
        if paid and paid<=cash then lo=mid else hi=mid-1 end
    end
    result.max=lo
    if lo==limit then result.why="cap"
    elseif price(lo+1)==nil then result.why="depth"
    else result.why="money" end
    return result
end

local function characterRecipes(options,selection)
    local own={}
    if type(GetProfessions)=="function" and type(GetProfessionInfo)=="function" then
        local ok,indices=pcall(function()return {GetProfessions()} end)
        if not ok then indices={} end
        for _,index in pairs(indices) do
            local success,_,_,level,_,_,_,skill=pcall(GetProfessionInfo,index)
            if success and skill and level and level>0 then own[skill]={learned={}} end
        end
    end
    for skill,entries in pairs(app.testCatalog) do
        for spell in pairs(entries) do
            if (options.skill==0 or options.skill==skill) and products[spell] and (selection and selection[spell] or not selection and options.mode=="learned") then
                local known,craftable=app.recipeKnowledge(spell)
                if known then
                    own[skill]=own[skill] or {learned={}}
                    local profession=own[skill]
                    profession.learned[spell]=true
                    if craftable~=nil then
                        profession.craftable=profession.craftable or {}
                        profession.craftable[spell]=craftable
                    end
                end
            end
        end
    end
    return own
end

function app.hybridOptions(input)
    if input=="hybrid" then input="hybrid all" end
    if input:match("^hybrid %a+$") then input=input.." 0 0 0 0 100" end
    local mode,p,g,m,b,n=input:match("^hybrid (%a+) (%d+) (%d+) (%d+) (%d+) (%d+)$")
    if mode~="all" and mode~="professions" and mode~="learned" then return end
    p,g,m,b,n=tonumber(p),tonumber(g),tonumber(m),tonumber(b),tonumber(n)
    if p>9999 or g>1e12 or m>100 or b>1e12 or n<1 or n>100000 then return end
    return {mode=mode,skill=p,gain=g,margin=m,budget=b>0 and b or nil,maxCrafts=n}
end

function app.profitPlan(options,selection,indexOnly,crafts)
    if options and options.personal and not selection then
        local p=app.learningProfile()
        if not p then return nil,"open_profession" end
        if p.yes==0 then return nil,"no_confirmed" end
        options.pick=p.pick
        if p.pick and p.byID[p.pick].reason then return nil,p.byID[p.pick].reason end
        selection={}
        for _,e in ipairs(p.rows) do
            if not e.reason then selection[#selection+1]=e end
        end
    end
    local recipes=selection or app.selectProfitRecipes(app.testCatalog,options and options.mode or "all",
        options and characterRecipes(options))
    if not options then
        local sample={}
        for _,entry in ipairs(recipes) do if baseline[entry.id] then sample[#sample+1]=entry end end
        recipes=sample
    end
    if options and options.skill~=0 then
        local filtered={}
        for _,entry in ipairs(recipes) do
            if entry.skill==options.skill then filtered[#filtered+1]=entry end
        end
        recipes=filtered
    end
    if #recipes==0 then return nil,"no_supported_recipes" end
    if indexOnly then
        local items,ids={},{}
        for _,entry in ipairs(recipes) do
            items[entry.output]=true
            for id in pairs(entry.ingredients) do items[id]=true end
        end
        for id in pairs(items) do if id~=VIAL then ids[#ids+1]=id end end
        return {entries=recipes,options=options,items=items},ids
    end
    local requests,eligible={},{}
    for _,entry in ipairs(recipes) do
        local groups={}
        for id,amount in pairs(entry.ingredients) do
            groups[#groups+1]={amount=amount,choices={id}}
            eligible[id]=id~=VIAL
        end
        local output=entry.output
        eligible[output]=true
        requests[#requests+1]={crafts=crafts or 1,recipe={id=entry.id,learned=entry.learned,complete=true,groups=groups,
            outputItemID=output,outputMin=entry.units,outputMax=entry.units,referenceOutput=true}}
    end
    local plan=assert(app.scanPlan.plan(requests,eligible,false,true))
    local ids={}
    for id in pairs(plan.items) do if eligible[id] then ids[#ids+1]=id end end
    table.sort(ids)
    if not options then assert(#recipes==20 and #ids==29) end
    plan.options=options
    plan.entries=recipes
    return plan,ids
end

function app.testProfit(plan,scope,book,materials,now,minGain,minMargin,preview)
    local options=plan.options or {}
    minGain,minMargin=minGain or options.gain,minMargin or options.margin
    local recipes=plan.entries
    if not preview and plan.options then
        for _,entry in ipairs(recipes) do
            entry.learned,entry.craftable=app.recipeKnowledge(entry.id)
        end
    end
    local quotes,items,status=preview or {},{},{}
    for id in pairs(plan.items) do
        items[id]={kind="commodity",tradeable=true,key=id,individual=plan.itemKeys and plan.itemKeys[id]~=nil}
        status[id]="missing_price"
    end
    for _,item in ipairs(materials or {}) do
        local quote,reason
        if plan.itemKeys and plan.itemKeys[item.itemID] then
            quote,reason=item.single,item.singleReason or "no_verified_comparable"
        else quote,reason=book.inspect(scope,item.itemKey,now,plan.options and 600 or nil) end
        local id=item.itemID
        if quote then
            reason=quote.latestAttempt or quote.status
            if reason=="recent_observation" then
                local rows={}
                local overview=plan.overview and plan.overview.items[item.itemKey]
                if overview then
                    local actual={}
                    for _,tier in ipairs(quote.rows) do actual[tier.unitCopper]=(actual[tier.unitCopper] or 0)+tier.quantity end
                    local different=false
                    for price,qty in pairs(overview.tiers) do
                        if actual[price]~=qty then different=true end
                        actual[price]=nil
                    end
                    if overview.bad>0 or different or next(actual) then reason=reason.."/Übersicht abweichend oder lückenhaft" end
                end
                for _,tier in ipairs(quote.rows) do
                    if not tier.containsAccount and tier.quantity>tier.ownerQuantity then
                        rows[#rows+1]={quantity=tier.quantity-tier.ownerQuantity,unitCopper=tier.unitCopper}
                    end
                end
                if #rows>0 then quotes[id]={itemID=id,rows=rows,updatedAt=quote.updatedAt}
                else reason="no_external_offers" end
            end
            if quote.single then reason=reason.."/Einzelzeilen mit Menge 1 · Test" end
            reason=reason.." ("..quote.ageSeconds.."s"..(item.cached and ", Archiv" or "")..")"
        end
        status[id]=reason
    end
    local testBook={get=function(_,id)return quotes[id],status[id] end}
    local fee=scope:match("/(Horde)$") or scope:match("/(Alliance)$")
    local vendors={}
    items[VIAL]={kind="vendor"}
    status[VIAL]="Händlerpreis unbekannt"
    local rate=fee and app.vendorReagents[VIAL][fee]
    if rate then
        local pack=math.floor(rate*5+0.5)
        vendors[VIAL]={packQuantity=5,packCopper=pack,unlimited=true,updatedAt=now}
        status[VIAL]="Händlerreferenz "..pack.." Kupfer/5"
    end
    local settings={market=scope,items=items,vendors=vendors,now=now,maxAge=900,
        feeBps=fee and 500 or nil,feeRounding="floor",feePerCraft=true,feeSource="Forever faction estimate",
        lostDepositCopper=0,showCapacity=true,budget=options.budget,maxCrafts=options.maxCrafts}
    local result=app.profit.rank(plan,testBook,settings)
    local lines={"TEST · "..scope.." · native AH · Zuordnung und Frische unbestätigt",
        "Je Herstellung in Kupfer · "..(fee and "5% abgerundet je Einzelauktion bzw. je hergestelltem Commodity-Los (Annahme)" or "Gebühr unbekannt").." · keine Absatzprognose · Clienthinweis ohne Werkzeug-/Stationsprüfung, Gesamtbedarf vor Taschenabzug",
        "Max = einzeln profitable Herstellvorgänge je Rezept bei konstantem Angebotspreis · Referenz-Ausgabemengen"}
    local matches,other={},{}
    for i,row in ipairs(result.rows) do
        row.index=i
        if row.net and row.net>0 then
            if row.net>=(minGain or 0) and row.margin>=(minMargin or 0)/100
                and (not plan.options or (row.profitableCrafts or 0)>0) then
                row.match=true
                matches[#matches+1]=row
            end
        else
            other[#other+1]=row
        end
    end
    if preview then return nil,result.rows end
    table.sort(matches,function(a,b)
        if a.net~=b.net then return a.net>b.net end
        return a.recipeID<b.recipeID
    end)
    local function show(row)
        local recipe=plan.recipes[row.index]
        local inputs,details={},{}
        local output=recipe.output.itemID
        for _,group in ipairs(recipe.groups) do
            local id=group.choices[1]
            inputs[#inputs+1]=group.perCraft.." × "..id
            details[#details+1]=id.." "..status[id]
        end
        local entry=recipes[row.index]
        lines[#lines+1]=(plan.options and (entry.skill.." · "..(entry.craftable==true and "Client meldet herstellbar" or entry.craftable==false and "nicht herstellbar" or entry.learned and "erlernt, Herstellbarkeit offen" or entry.learned==false and "nicht erlernt" or "Lernstatus offen").." · ") or "")..entry.name.." · "..table.concat(inputs," + ").." → "..recipe.output.minPerCraft.." × "..output
        lines[#lines+1]=("Kosten %s | Erlös %s | Gebühr %s | Netto %s | Marge %s | Max %s"):format(
            row.cost or "?",row.gross or "?",row.fee or "?",row.net or "?",
            row.margin and ("%.1f%%"):format(100*row.margin) or "?",row.profitableCrafts or "?")
        lines[#lines+1]=table.concat(details," · ").." · Produkt "..status[output]
    end
    lines[#lines+1]=("Treffer %d/%d · ab %d Kupfer und %d%%"):format(#matches,#recipes,minGain or 0,minMargin or 0)
    if plan.checks then
        for _,row in ipairs(result.rows) do
            local before=plan.checks[row.recipeID]
            local blocked=status[plan.recipes[row.index].output.itemID]=="multi_price_unknown"
            lines[#lines+1]=("Vergleich %d | Vorauswahl %s | Detail %s | Netto %s"):format(row.recipeID,before,
                row.match and "Treffer" or row.net and "kein Treffer" or "offen",row.net or "?")
                ..(blocked and " | multi_price_unknown" or "")
        end
    end
    for _,row in ipairs(matches) do show(row) end
    if #other>0 then lines[#lines+1]="Verlust, kostendeckend oder unvollständig" end
    for _,row in ipairs(other) do show(row) end
    return table.concat(lines,"\n"),result.rows,testBook,settings
end

function app.recentInput(q,at)
    return q and q.status=="recent_observation" and not q.latestAttempt and q.quantity>0 and q.updatedAt>=at
end

-- Overview tiers are only a shortlist signal. Never expose them through the detail store.
function app.shortlist(plan,scope,overview,keys,now,book)
    if type(overview)~="table" or type(overview.items)~="table" or overview.scope~=scope or overview.source~="replicate" or type(overview.at)~="number"
        or now<overview.at or now-overview.at>900 then return nil,"overview_missing_or_stale" end
    if plan.options.items then
        if overview.build~=select(2,GetBuildInfo()) then return nil,"overview_build_mismatch" end
        return app.auctionPlan(plan,overview,keys,VIAL,book,now)
    end
    local quotes,valid,cached={},{},{}
    for id in pairs(plan.items) do
        local key=keys[id]
        local record=key and overview.items[key]
        if record and record.id==id then
            local rows={}
            -- Incomplete lots remain separate in the archive and never enter testProfit's detail store.
            local tiers=record.tiers
            if record.hints then
                tiers={}
                for p,n in pairs(record.tiers) do tiers[p]=n end
                for p,n in pairs(record.hints) do tiers[p]=(tiers[p] or 0)+n end
            end
            for price,quantity in pairs(tiers) do
                if type(price)=="number" and price>0 and price%1==0 and type(quantity)=="number"
                    and quantity>0 and quantity%1==0 then
                    rows[#rows+1]={unitCopper=price,quantity=quantity}
                end
            end
            table.sort(rows,function(a,b)return a.unitCopper<b.unitCopper end)
            if #rows>0 then
                quotes[id]={itemID=id,updatedAt=overview.at,rows=rows}
            end
        end
        if key then
            local q=book.inspect(scope,key,now,600)
            if q and q.status=="recent_observation" and not q.latestAttempt and q.quantity>0 and q.updatedAt>=overview.at then
                quotes[id]=nil
                cached[key]=q
                valid[#valid+1]={itemID=id,itemKey=key}
            end
        end
    end
    local snapshot={inspect=function(_,key)return cached[key] end}
    local eligible,uncertain={},{}
    local stats={missing=0,partial=0,positive=0,controls=0,deferred=0,reason={},gaps={}}
    for _,entry in ipairs(plan.entries) do
        local usable,unclear,gaps=true,false,{}
        local function inspect(id)
            if id==VIAL then return end
            local key=keys[id]
            local rec=key and overview.items[key]
            if not key or not cached[key] and (not quotes[id] or not rec or rec.bad>0) then
                if not key then usable=false else unclear=true end
                gaps[#gaps+1]=id..":"..(overview.status and overview.status[id] or (key and "partial" or "missing_key"))
            end
        end
        inspect(entry.output)
        for id in pairs(entry.ingredients) do inspect(id) end
        if #gaps>0 then table.sort(gaps);stats.gaps[entry.id]=table.concat(gaps,",") end
        stats.reason[entry.id]="missing_key"
        if usable then
            eligible[#eligible+1]=entry
            if unclear then uncertain[entry.id]=true;stats.partial=stats.partial+1 end
        else stats.missing=stats.missing+1 end
    end
    if #eligible==0 then return nil,"no_covered_recipe",stats end
    local hits,open,negative={},{},{}
    -- Keep only ranking scalars across batches, never thousands of shopping plans.
    for first=1,#eligible,32 do
        local group,materials={},{}
        for i=first,math.min(first+31,#eligible) do group[#group+1]=eligible[i] end
        local ready=app.profitPlan(plan.options,group)
        for _,item in ipairs(valid) do
            if ready.items[item.itemID] then materials[#materials+1]=item end
        end
        local _,rows=app.testProfit(ready,scope,snapshot,materials,now,nil,nil,quotes)
        for i,row in ipairs(rows) do
            local unclear=uncertain[row.recipeID] or not row.net
            stats.reason[row.recipeID]=row.match and "deferred" or not row.net and "no_quote_or_depth"
                or row.net<=0 and "not_profitable" or (row.profitableCrafts or 0)==0 and "capacity_or_budget"
                or row.net<plan.options.gain and "gain_filter" or "margin_filter"
            local list=row.match and hits or unclear and open or negative
            list[#list+1]={entry=group[i],recipeID=row.recipeID,match=row.match,net=row.net,uncertain=unclear}
        end
    end
    local function byProfit(a,b)
        if a.match and b.match and a.uncertain~=b.uncertain then return not a.uncertain end
        if a.net~=b.net then return (a.net or -math.huge)>(b.net or -math.huge) end
        return a.recipeID<b.recipeID
    end
    table.sort(hits,byProfit)
    table.sort(open,byProfit)
    table.sort(negative,byProfit)
    stats.positive=#hits
    local chosen,seen,checks,used={},{},{},0
    local function add(row,budget)
        local entry=row.entry
        local extra={}
        local function need(id)
            if id~=VIAL and not seen[id] then extra[#extra+1]=id end
        end
        need(entry.output)
        for id in pairs(entry.ingredients) do need(id) end
        if used+#extra>29 or #extra>budget or #chosen>=29 then return end
        for _,id in ipairs(extra) do seen[id]=true end
        used=used+#extra
        chosen[#chosen+1]=entry
        if row.match then stats.reason[entry.id]="selected"
        else stats.reason[entry.id]="control_"..stats.reason[entry.id] end
        checks[entry.id]=(row.match and "Treffer" or "Kontrolle")..(row.uncertain and " (offen)" or "")
        return #extra
    end
    -- At most two whole control recipes, together at most six extra keys.
    if hits[1] then add(hits[1],29) end
    local reserve=6
    for _,list in ipairs({open,negative}) do
        for _,row in ipairs(list) do
            local n=add(row,reserve)
            if n then reserve=reserve-n;stats.controls=stats.controls+1;break end
        end
    end
    for i=2,#hits do add(hits[i],29) end
    stats.deferred=#hits-#chosen+stats.controls
    if #chosen==0 then return nil,"no_candidates_or_insufficient_data",stats end
    local selected,ids=app.profitPlan(plan.options,chosen)
    selected.overview,selected.checks,selected.expected=overview,checks,keys
    return selected,ids,stats,cached
end
