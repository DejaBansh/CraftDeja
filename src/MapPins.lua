-- SPDX-License-Identifier: MIT
local _,app=...
local elapsed=0
local words={en={recipe_source_map='Show recipe source on map',recipe_source_missing='No compatible source with coordinates is recorded. Open the recipe details for its known sources.',recipe_source_reference='Reference location; check the recipe offer in game.',recipe_source_marked='Recipe source marked on the map.',recipe_source_coordinates='Use the source coordinates above.',recipe_source_learn='Learn %s at the source shown below.'},de={recipe_source_map='Rezeptquelle auf Karte zeigen',recipe_source_missing='Keine passende Rezeptquelle mit Koordinaten gespeichert. Die Rezeptdetails zeigen die bekannten Bezugsquellen.',recipe_source_reference='Referenzstandort; Rezeptangebot im Spiel pruefen.',recipe_source_marked='Rezeptquelle auf der Karte markiert.',recipe_source_coordinates='Nutze die Koordinaten der Rezeptquelle oben.',recipe_source_learn='Lerne %s bei der unten angezeigten Bezugsquelle.'}}
for lang,entries in pairs(words)do for k,v in pairs(entries)do app.words[lang][k]=v end end
app.words.de.recipe_source_check='Mögliche Quelle für %s. Angebot vor Ort prüfen.'
app.words.en.recipe_source_check='Possible source for %s. Check the offer on site.'
app.words.de.recipe_source_seen='Rezeptangebot bei einem Besuch erfasst.'
app.words.en.recipe_source_seen='Recipe offer recorded during a visit.'
app.words.de.recipe_source_buy='Kaufe das Rezept für %s beim angezeigten Händler.'
app.words.en.recipe_source_buy='Buy the recipe for %s from the vendor shown below.'
app.words.de.recipe_source_manual='Für %s brauchst du das Rezeptbuch. Prüfe im Auktionshaus, ob es angeboten wird. Die Details zeigen die bekannten Fundquellen.'
app.words.en.recipe_source_manual='You need the recipe item for %s. Check the auction house for it. Open details for known drop sources.'
app.words.de.recipe_source_unknown_teacher='Für %s ist kein passender Lehrerstandort hinterlegt. Prüfe die bekannten Quellen in den Details.'
app.words.en.recipe_source_unknown_teacher='No compatible trainer location is recorded for %s. Check the known sources in details.'
local function validLocation(v)
    return type(v.map)=='number'and v.map>0 and v.map<math.huge and v.map==math.floor(v.map)
        and type(v.x)=='number'and v.x>=0 and v.x<=100
        and type(v.y)=='number'and v.y>=0 and v.y<=100
end
-- Recipe-specific sources apply to every profession. A rank trainer is not
-- evidence that it teaches a particular recipe; never substitute one here.
function app.recipeSourceTarget(recipe)
    if not recipe then return nil end
    local faction=app.playerFaction()
    local context=app.locationContext()
    local best,bestPriority
    for _,source in ipairs(app.sourceList(recipe))do
        local kind=source.kind
        if (kind=='trainer'or kind=='vendor'or kind=='questgiver'or kind=='object')and validLocation(source)
            and (source.side=='Both'or faction and source.side==faction)then
            local priority=source.observed and 3 or source.recipeReference and 2 or 1
            if not best or priority>bestPriority or priority==bestPriority and app.locationBefore(source,best,context)then
                best,bestPriority=app.copy(source),priority
            end
        end
    end
    if best then best.recipeID=recipe.id;best.npc=best.id;best.name=app.sourceTitle(best)end
    return best
end
function app.recipeLearningTask(recipe)
    local access=app.accessInfo(recipe)
    local item=access.item or recipe.scroll
    if item and not recipe.learned then
        local stock=app.inventoryFor(item)
        local bags=app.try(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
        local where=bags and bags>0 and 'bag' or stock and (stock.total or 0)>0 and 'storage' or app.confirmedMail(item)>0 and 'mail'
        if where then
            return {kind='recipe_owned',key='recipe_owned:'..item..':'..where,recipe=recipe,item=item,body=app.caption('recipe_in_'..where,app.itemName(item))}
        end
    end
    local source=app.recipeSourceTarget(recipe)
    if not recipe.learned and item and not source and app.shopping.open and app.routeTransferable(item) then
        return {kind='recipe_auction',key='recipe_auction:'..item,recipe=recipe,item=item,
            body=app.caption('recipe_auction_body',app.itemName(item))}
    end
    local key='learn:'..recipe.id
    if source then key=key..':'..tostring(source.id)..':'..source.map..':'..source.x..':'..source.y end
    local snapshot=app.decision and app.decision.snapshot
    local assessment=snapshot and app.learningAssessment and app.learningAssessment(snapshot,recipe,snapshot.profile.skill)
    local costCheck=assessment and not assessment.known or app.acquisitionQuote and not app.acquisitionQuote(recipe).known
    local body=app.caption(source and (source.kind=='trainer' and not source.observed and 'recipe_source_check' or 'recipe_source_learn') or 'step_learn',app.recipeName(recipe))
    if source and source.kind=='vendor' then body=app.caption('recipe_source_buy',app.recipeName(recipe))end
    if not source then
        if item then body=app.caption('recipe_source_manual',app.recipeName(recipe))
        else
            for _,kind in ipairs(access.categories or recipe.sources or {})do
                if kind=='trainer'then body=app.caption('recipe_source_unknown_teacher',app.recipeName(recipe));break end
            end
        end
    end
    local pack,totals,goal=app.trainerPackingList(app.trainerTravelRoute(),source)
    if totals then
        local plan=app.trainerSupplyPlan(recipe,source,totals,goal)
        if plan then
            local task=app.nextStep(plan)
            if task and task.kind~='craft' then
                task.routePlan=plan;task.body=task.body..'\n'..pack
                return task
            end
        end
    end
    return {kind='learn',key=key,recipe=recipe,sourceTarget=source,needsCostCheck=costCheck,body=pack and (body..'\n'..pack) or body}
end
function app.showRecipeSource(recipe)
    local source=app.recipeSourceTarget(recipe)
    if not source then
        app.showDetails(recipe,false,true)
        return false
    end
    local marked=app.showGuideMapTarget(source)
    app.flowLog('recipe_source.mark',{recipe=recipe.id,npc=source.id,map=source.map,x=source.x,y=source.y,marked=marked})
    return marked
end
function app.showGuideMapTarget(target)
    if not target or not validLocation(target)then return false end
    local group=target.guideVendor and target.floor and app.try(C_Map and C_Map.GetMapGroupID,target.map)
    if group then
        for _,member in ipairs(app.try(C_Map.GetMapGroupMembersInfo,group)or {})do
            if member.floorIndex==target.floor and type(member.mapID)=='number' and member.mapID>0 then
                if member.mapID~=target.map then target=app.copy(target);target.map=member.mapID end
                break
            end
        end
    end
    if not WorldMapFrame then app.try(C_AddOns and C_AddOns.LoadAddOn,'Blizzard_WorldMap')end
    local marked=app.markMerchant(target)
    local map=WorldMapFrame
    if map then
        app.try(map.Show,map)
        app.try(map.SetMapID,map,target.map)
        local scroll=map.ScrollContainer
        if scroll and app.try(map.GetMapID,map)==target.map then
            local min=app.try(scroll.GetScaleForMinZoom,scroll)
            local max=app.try(scroll.GetScaleForMaxZoom,scroll)
            if type(min)=='number'and type(max)=='number'then
                app.try(scroll.InstantPanAndZoom,scroll,math.min(max,min*1.6),target.x/100,target.y/100,true)
            else app.try(scroll.SetPanTarget,scroll,target.x/100,target.y/100)end
        end
        app.updateMerchantMarker(1)
    end
    return marked
end
function app.setMerchantMarker(v)
    app.mapTarget={name=v.name,map=v.map,x=v.x,y=v.y,npc=v.npc,recipeID=v.recipeID,questID=v.questID,stationKey=v.stationKey,floor=v.floor,guideVendor=v.guideVendor}
    if app.character then app.character.mapTarget=app.copy(app.mapTarget)end
    return WorldMapFrame and type(WorldMapFrame.GetCanvas)=='function'or false
end
function app.updateMerchantMarker(delta)
    elapsed=elapsed+delta;if elapsed<.1 then return end;elapsed=0
    local v=app.mapTarget or app.character and app.character.mapTarget
    local map=WorldMapFrame
    if not v or not map or not map:IsShown()or app.try(map.GetMapID,map)~=v.map then
        if app.mapPin then app.mapPin:Hide()end;return
    end
    local canvas=app.try(map.GetCanvas,map)or map.ScrollContainer and map.ScrollContainer.Child
    if not canvas then return end
    local width,height=app.try(canvas.GetSize,canvas)
    if not width or not height or width<=0 or height<=0 then return end
    if not app.mapPin then
        local pin=CreateFrame('Button',nil,canvas);app.mapPin=pin;pin:SetSize(56,63)
        pin.logo=pin:CreateTexture(nil,'ARTWORK');pin.logo:SetAllPoints();pin.logo:SetTexture(app.uiPath('MapLogo'))
        pin.name=pin:CreateFontString(nil,'OVERLAY');pin.name:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',11,'OUTLINE')
        pin.name:SetPoint('BOTTOM',pin,'TOP',0,1);pin.name:SetTextColor(1,.95,.76)
        pin:SetScript('OnEnter',function(self)
            app.showTip(self,'CraftDeja - '..self.target.name,{app.merchantLocation(self.target),app.caption('map_pin_hint')})
        end);pin:SetScript('OnLeave',app.hideTip)
        pin:SetScript('OnClick',function()
            if app.try(IsControlKeyDown)then
                app.mapTarget=nil;if app.character then app.character.mapTarget=nil end;pin:Hide()
            end
        end)
    end
    local pin=app.mapPin
    if pin.target~=v then
        pin.target=v;pin.name:SetText(v.name or 'CraftDeja')
    end
    app.try(pin.SetParent,pin,canvas);app.try(pin.SetFrameLevel,pin,(app.try(canvas.GetFrameLevel,canvas)or 1)+1000)
    pin:ClearAllPoints();pin:SetPoint('BOTTOM',canvas,'TOPLEFT',width*v.x/100,-height*v.y/100)
    pin:Show()
end
