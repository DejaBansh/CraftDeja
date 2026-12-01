-- SPDX-License-Identifier: MIT
local _,app=...
local words={de={travel_title='Wie möchtest du weitermachen?',travel_skill='%s · Skill %d → %d',travel_local='Vor Ort weitermachen',
    travel_go='Reise wählen',travel_recommended='Empfohlen · kein Rezeptumweg',travel_detour='Rezept in %s holen',
    travel_cash='Voraussichtlich %s ausgeben',travel_saving='Ca. %s sparen · zusätzlicher Weg',
    travel_required='Für diesen Abschnitt wird ein neues Rezept benötigt.',travel_ah='Suche %s im Auktionshaus. Preisgrenze: %s.',
    travel_continue='Nächster Abschnitt bis Skill %d · %s'},en={travel_title='How would you like to continue?',travel_skill='%s · Skill %d → %d',
    travel_local='Continue locally',travel_go='Choose travel',travel_recommended='Recommended · no recipe detour',
    travel_detour='Get the recipe in %s',travel_cash='Estimated spending: %s',travel_saving='Save about %s · extra travel',
    travel_required='A new recipe is needed for this part of the route.',travel_ah='Look up %s at the auction house. Price limit: %s.',
    travel_continue='Next segment to skill %d · %s'}}
for lang,rows in pairs(words)do for k,v in pairs(rows)do app.words[lang][k]=v end end

local function ceiling(r,p)
    local limit=math.min(p.cap,r.grey or p.skill+1)
    if r.rangeConflict then limit=math.min(limit,p.skill+1)end
    if not app.options.green and r.green then limit=math.min(limit,r.green)end
    if r.craftLimit then limit=math.min(limit,p.skill+r.craftLimit*(r.points or 1))end
    return limit
end
local function candidate(snapshot,r)
    local p=snapshot.profile
    local quote=snapshot.quotes[r.id]
    if not quote or r.disabled or r.noSkill or r.cooldown or r.craftLimit==0 or not app.canRecommend(r)then return end
    local chance,colour,estimated=app.probability(r,p.skill,true)
    if chance<=0 or colour=='green'and not app.options.green then return end
    return {recipe=r,quote=quote,chance=chance,colour=colour,estimated=estimated,needsLearning=not r.learned,
        unitSkill=(quote.netCost or quote.cost)/(chance*(r.points or 1)),greenExtra=colour=='green'}
end
local function inputs(c,crafts)
    local need={}
    for _,row in ipairs(c.quote.inputs or {})do need[row.item]=(need[row.item]or 0)+row.amount*crafts end
    return need
end
local function cash(c,p,target)
    local attempts=app.expectedCraftAttempts(c.recipe,p.skill,target)
    if not attempts or c.recipe.craftLimit and attempts>c.recipe.craftLimit then return end
    local cost=0
    local prices=inputs(c,attempts)
    for item,total in pairs(prices)do
        local inventory=app.inventoryFor(item)
        if not inventory or inventory.total==nil then return end
        local buy=math.max(0,total-inventory.total-app.confirmedMail(item))
        if buy>0 then
            local unit=app.unitPrice(item,{})
            local vendor=app.vendorPrice(item)
            if not unit or not app.shoppingPricesCurrent() and unit~=vendor then return end
            cost=cost+buy*unit
        end
    end
    return cost
end
local function sameStop(known,source,attempts)
    if not known or not attempts or source.kind~='vendor'then return false end
    for item,count in pairs(inputs(known,attempts))do
        local inventory=app.inventoryFor(item)
        local vendor=app.vendorPrice(item)
        if vendor and (not inventory or (inventory.total or 0)+app.confirmedMail(item)<count) and app.unitPrice(item,{})==vendor then
            local stop=app.nearestMerchant(item)
            if stop and stop.npc==source.id then return true end
        end
    end
    return false
end
local function direct(d,c,target)
    local copy=app.copy(d)
    copy.current=c;copy.stop=target;copy.followup=nil;copy.travelOverride=true
    return copy
end
local function routeFor(d)
    local order=app.currentRouteOrder()
    if order and (d.routeOrder or order.active and order.owner==app.characterKey and order.profession==d.profile.id)then return order end
end
local function purchaseAlternative(source,item,localStop)
    if source.kind~='vendor' or not item or not app.routeTransferable(item) or not app.shoppingPricesCurrent()then return end
    local fee=app.observedRecipeVendorPrice(item,source.id)
    local limit=app.recipeBuyLimit(fee,localStop)
    local live=app.shopping.livePrices and app.shopping.livePrices[item]
    local price=live and live.unit or app.shopping.prices[item]
    if limit and price and price>0 and price<=limit then return limit,price end
end
function app.planRecipeTravel(d)
    if not d or not app.active or not d.current or not d.profile or app.isPoison() or app.productionEnabled()then return d end
    local p=d.profile
    if p.skill>=p.cap then return d end
    local goal=app.shopping.goal=='manual' and app.planningTarget()or p.cap
    local order=routeFor(d)
    if goal and order and order.target then goal=math.min(goal,order.target)end
    if not goal or goal<=p.skill then return d end
    local snapshot=d.snapshot
    local key=table.concat({app.characterKey or '',p.id,order and order.id or d.routeOrder or '',app.shopping.goal or 'next'},':')
    local held=app.recipeTravelChoices and app.recipeTravelChoices[key]
    if held and p.skill<held.target and held.target<=goal then
        local r=app.active.recipes[held.recipe]
        snapshot=snapshot or app.marketView(app.active)
        local c=r and candidate(snapshot,r)
        if c and ceiling(r,p)>=held.target then
            local result=direct(d,c,held.target)
            result.travelDestination=not r.learned and held.source or nil
            result.travelDeferred=held.deferred
            return result
        end
    end
    if held then app.recipeTravelChoices[key]=nil end
    local follow=d.followup
    local learn=d.current.needsLearning and d.current or follow and follow.level<=p.skill and follow.candidate.needsLearning and follow.candidate
    if not learn then return d end
    local r=learn.recipe
    local item=app.accessInfo(r).item or r.scroll
    if item then
        local stock=app.inventoryFor(item)
        if stock and (stock.total or 0)>0 or app.confirmedMail(item)>0 then return d end
    end
    local source,phase=app.recipeSourceTarget(r)
    if phase or not app.requiresRecipeDetour(source,app.locationContext())then return d end
    snapshot=snapshot or app.marketView(app.active)
    local known=d.current.recipe.learned and d.current or app.selectionAt(snapshot,p.skill,true)
    local target,attempts
    if known then
        target=math.min(ceiling(known.recipe,p),goal)
        local band=known.recipe.yellow and known.recipe.yellow>p.skill and known.recipe.yellow or known.recipe.green
        if band and band>p.skill then target=math.min(target,band)end
        if target>p.skill then attempts=app.expectedCraftAttempts(known.recipe,p.skill,target)end
        if not attempts or known.recipe.craftLimit and attempts>known.recipe.craftLimit then known=nil end
    end
    local shared=sameStop(known,source,attempts)
    local ah,ahPrice=purchaseAlternative(source,item,shared)
    if ah and not known then
        local result=direct(d,learn,d.stop)
        result.travelAuction={item=item,limit=ah}
        return result
    end
    if shared then return d end
    if not known then
        local result=app.copy(d);result.travelRequired=r.id
        return result
    end
    local comparable=math.min(target,ceiling(r,p))
    local result=direct(d,known,target)
    result.travelDeferred=r.id
    if comparable<=p.skill then return result end
    local remote=learn.quote and learn or candidate(snapshot,r)
    local fee=source.kind=='vendor' and item and app.observedRecipeVendorPrice(item,source.id)
    if not fee and source.kind=='trainer'then
        local acquisition=app.acquisitionQuote(r)
        if acquisition.known and acquisition.source=='trainer'then fee=acquisition.cost end
    end
    local nearCost=cash(known,p,comparable)
    local farCost=remote and (fee or ahPrice) and cash(remote,p,comparable)
    if ah and nearCost and farCost and nearCost>=farCost+ahPrice then
        local auction=direct(d,remote,comparable)
        auction.travelAuction={item=item,limit=ah}
        return auction
    end
    if fee and nearCost and farCost and nearCost>farCost+fee then
        result.stop=comparable
        result.travelChoice={scope=key,key=key..':'..known.recipe.id..':'..r.id..':'..source.map..':'..source.id..':'..comparable,
            from=p.skill,target=comparable,localRecipe=known.recipe,remoteRecipe=r,source=source,
            localCost=nearCost,remoteCost=farCost+fee}
    end
    return result
end

function app.chooseRecipeTravel(choice,travel)
    local current=app.decision and app.decision.travelChoice
    if not choice or not current or current.key~=choice.key or app.craftRefreshBusy()or app.purchasePending()
        or app.nativeCraftHandoff or app.vendorPurchase.pending then return false end
    local recipe=travel and current.remoteRecipe or current.localRecipe
    app.recipeTravelChoices=app.recipeTravelChoices or {}
    app.recipeTravelChoices[current.scope]={recipe=recipe.id,target=current.target,source=travel and current.source or nil,
        deferred=not travel and current.remoteRecipe.id or nil}
    app.flowLog('recipe.travel_choice',{recipe=recipe.id,travel=travel,target=current.target,map=current.source.map})
    app.refresh(false);app.refreshNextStep(true)
    local d=app.decision
    if travel and d and d.travelDestination and d.current.recipe.id==recipe.id then
        local marked=app.showGuideMapTarget(d.travelDestination)
        if app.nextStepWindow then app.nextStepWindow.marked=marked end
    end
    return true
end

local function option(popup,x,travel)
    local card=CreateFrame('Frame',nil,popup,'BackdropTemplate')
    card:SetSize(265,180);card:SetPoint('TOPLEFT',x,-86)
    card:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
    card:SetBackdropColor(.13,.091,.063,.95)
    card:SetBackdropBorderColor(travel and .41 or .72,travel and .30 or .55,travel and .21 or .32,1)
    card.icon=card:CreateTexture(nil,'ARTWORK');card.icon:SetSize(28,28);card.icon:SetPoint('TOPLEFT',14,-17)
    card.recipe=app.createLabel(card,15,50,-16,201,{.99,.92,.79});card.recipe:SetHeight(40)
    card.path=app.createLabel(card,12,14,-59,237,{.87,.76,.59});card.path:SetHeight(33)
    card.cost=app.createLabel(card,12,14,-96,237);card.cost:SetHeight(34)
    local button=app.createButton(card,12,-135,241,'',function()
        local choice=popup.choice
        if app.chooseRecipeTravel(choice,travel)then popup:Hide()end
    end)
    card.action=button;button.recipeTravelAction=not travel
    app.styleCTAButton(button,not travel)
    button:SetHeight(37)
    if button.label then button.label:SetHeight(32)end
    return card
end

function app.updateRecipeTravelPopup(guide,task)
    local popup=app.recipeTravelWindow
    local choice=app.decision and app.decision.travelChoice
    if not choice or not guide:IsVisible() or app.unifiedView or app.try(InCombatLockdown)or
        app.purchasePending()or app.craftRefreshBusy()or app.nativeCraftHandoff or app.vendorPurchase.pending
        or task.levelBlocked or task.kind=='scan'or task.kind=='loading'or task.kind=='cooking_fire'then
        if popup then popup:Hide()end
        return
    end
    if guide.recipeTravelSeen==choice.key and not (popup and popup:IsShown())then return end
    if not popup then
        popup=app.createWindow('CraftDejaRecipeTravel',584,286);app.recipeTravelWindow=popup
        popup:SetFrameStrata('DIALOG');popup:SetFrameLevel(110)
        app.applyProfessionTheme(popup,app.active.profile.id)
        popup.section=app.createLabel(popup,13,20,-59,544,{.86,.75,.58});popup.section:SetHeight(22)
        popup.near=option(popup,20,false);popup.far=option(popup,299,true)
        popup.onDismiss=function()app.chooseRecipeTravel(popup.choice,false)end
    end
    popup.choice=choice
    local zone=app.try(C_Map and C_Map.GetMapInfo,choice.source.map)
    popup.title:SetText(app.caption('travel_title'))
    popup.section:SetText(app.caption('travel_skill',app.professionName(app.active.profile.id),choice.from,choice.target))
    popup.near.recipe:SetText(app.recipeName(choice.localRecipe))
    if popup.near.recipeID~=choice.localRecipe.id then
        popup.near.recipeID=choice.localRecipe.id;popup.near.icon:SetTexture((app.craftDisplay(choice.localRecipe)))
    end
    popup.near.path:SetText(app.caption('travel_recommended'))
    popup.near.cost:SetText(app.caption('travel_cash',app.money(choice.localCost)))
    popup.near.action:SetText(app.caption('travel_local'))
    popup.far.recipe:SetText(app.recipeName(choice.remoteRecipe))
    if popup.far.recipeID~=choice.remoteRecipe.id then
        popup.far.recipeID=choice.remoteRecipe.id;popup.far.icon:SetTexture((app.craftDisplay(choice.remoteRecipe)))
    end
    popup.far.path:SetText(app.caption('travel_detour',zone and zone.name or choice.source.name or '?'))
    popup.far.cost:SetText(app.caption('travel_saving',app.money(choice.localCost-choice.remoteCost)))
    popup.far.action:SetText(app.caption('travel_go'))
    if guide.recipeTravelSeen~=choice.key then
        guide.recipeTravelSeen=choice.key
        app.workshopFit(popup,popup:GetWidth(),popup:GetHeight(),app.options.scale)
        popup:Show()
        app.workshopReady(popup.near.action,true,choice.key)
    end
end
