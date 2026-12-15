-- SPDX-License-Identifier: MIT
-- Profit estimates on explicit simulation data. Each evaluation owns its demand and purchase allocation.
local profit = {}
local MAX_INTEGER = 9007199254740991
local MAX_CHOICES = 4096

local function integer(value, minimum)
    return type(value) == "number" and value >= minimum and value <= MAX_INTEGER and value % 1 == 0
end

local function prefix(quote)
    local tiers, quantity, total = {},0,0
    for _, row in ipairs(quote.rows) do
        local cost = row.quantity*row.unitCopper
        if not integer(cost,1) or cost > MAX_INTEGER-total then return end
        tiers[#tiers+1] = {quantity=quantity+row.quantity, cost=total+cost, unit=row.unitCopper}
        quantity,total = quantity+row.quantity,total+cost
    end
    return {tiers=tiers, quantity=quantity, updatedAt=quote.updatedAt, lowest=quote.rows[1] and quote.rows[1].unitCopper}
end

local function auctionCost(curve, quantity)
    if quantity == 0 then return 0 end
    if not curve or quantity > curve.quantity then return end
    local tiers = curve.tiers
    local lo, hi = 1,#tiers
    while lo < hi do
        local mid = math.floor((lo+hi)/2)
        if tiers[mid].quantity < quantity then lo = mid+1 else hi = mid end
    end
    local tier = tiers[lo]
    return tier.cost-(tier.quantity-quantity)*tier.unit
end

local function validOffer(vendor)
    return type(vendor) == "table" and integer(vendor.packQuantity,1) and integer(vendor.packCopper,1)
        and integer(vendor.updatedAt,0)
        and ((vendor.unlimited == true and vendor.stockPacks == nil)
            or ((vendor.unlimited == nil or vendor.unlimited == false) and integer(vendor.stockPacks,0)))
end

-- The cost is linear between auction-tier boundaries. Only roundings on either
-- side of a boundary and the stock endpoints can be optimal in whole packs.
local function cheapest(curve, vendor, quantity)
    local best
    local function try(packs)
        local vendorQuantity = packs == 0 and 0 or packs*vendor.packQuantity
        local vendorCost = packs == 0 and 0 or packs*vendor.packCopper
        if not integer(vendorQuantity,0) or not integer(vendorCost,0) then return end
        local auctionQuantity = math.max(0,quantity-vendorQuantity)
        local auction = auctionCost(curve,auctionQuantity)
        if auction and auction <= MAX_INTEGER-vendorCost and (not best or auction+vendorCost < best.cost) then
            local at = auctionQuantity > 0 and curve.updatedAt or nil
            if packs > 0 then at = math.min(at or vendor.updatedAt,vendor.updatedAt) end
            local leftover = math.max(0,vendorQuantity-quantity)
            local leftoverValue = packs > 0 and leftover/vendor.packQuantity*vendor.packCopper or 0
            best = {cost=auction+vendorCost, auctionCopper=auction, vendorCopper=vendorCost,
                vendorPacks=packs, vendorQuantity=vendorQuantity, vendorRemainder=leftover,
                remainderValue=leftoverValue, consumedCopper=auction+vendorCost-leftoverValue,
                auctionQuantity=auctionQuantity, updatedAt=at}
        end
    end
    try(0)
    if vendor then
        local step = vendor.packQuantity
        local maximum = math.ceil(quantity/step)
        if vendor.stockPacks then maximum = math.min(maximum,vendor.stockPacks) end
        local first = math.max(1,math.ceil((quantity-(curve and curve.quantity or 0))/step))
        if first <= maximum then
            try(first)
            if maximum ~= first then try(maximum) end
            for _, tier in ipairs(curve and curve.tiers or {}) do
                local lower = math.floor((quantity-tier.quantity)/step)
                if lower > first and lower < maximum then try(lower) end
                if lower+1 > first and lower+1 < maximum then try(lower+1) end
            end
        end
    end
    return best
end

local function available(source, demand)
    local auction = math.min(demand,source.curve and source.curve.quantity or 0)
    local vendor = source.vendor
    if not vendor then return auction end
    if vendor.unlimited then return demand end
    return auction+math.min(demand-auction,vendor.packQuantity*vendor.stockPacks)
end

local function materialPlan(recipes, lookup, combined)
    local demand, choices, choiceWidth = {},{},0
    local groups = {}
    local function addDemand(id, quantity)
        if quantity > MAX_INTEGER-(demand[id] or 0) then return false end
        demand[id] = (demand[id] or 0)+quantity
        return true
    end
    for _, recipe in ipairs(recipes) do
        for _, group in ipairs(recipe.groups) do
            if #group.choices == 1 then
                if not addDemand(group.choices[1],group.quantity) then return nil,"cost_overflow" end
            else
                local options = group.choices
                local key
                if combined then
                    options = {}
                    for i,id in ipairs(group.choices) do options[i]=id end
                    table.sort(options)
                    key = string.format("%.0f:",group.perCraft)..table.concat(options,",")
                end
                local entry = key and groups[key]
                if entry then
                    if recipe.crafts > math.floor(MAX_INTEGER/group.perCraft)-entry.crafts then return nil,"cost_overflow" end
                    entry.crafts = entry.crafts+recipe.crafts
                else
                    entry = {perCraft=group.perCraft, choices=options, crafts=recipe.crafts, assigned={}}
                    if key then groups[key]=entry end
                    choices[#choices+1] = entry
                    choiceWidth = choiceWidth+#options
                end
            end
        end
    end
    if choiceWidth > 128 and not combined then return nil,"search_limit" end

    local visited, best, partial, unknown, limited = 0,nil,nil,{},false
    -- Reuse quotes for repeated quantities across alternative assignments. The
    -- bounded search also bounds these per-order tables.
    local offers = {}
    local function purchase(id, quantity)
        local entry = offers[id]
        if not entry then entry={};offers[id]=entry end
        if entry[quantity] ~= nil then return entry[quantity] or nil end
        local source = lookup(id)
        local quote = cheapest(source.curve,source.vendor,quantity)
        entry[quantity] = quote or false
        return quote
    end
    local function witness()
        local result = {}
        if combined then
            for index,group in ipairs(choices) do
                local counts = {}
                for id,count in pairs(group.assigned) do counts[id]=count end
                result[index] = {perCraft=group.perCraft,crafts=group.crafts,byItem=counts}
            end
        end
        return result
    end
    local function evaluate()
        local total, consumed, shortage, oldest, priced = 0,0,0,nil,true
        for id, quantity in pairs(demand) do
            local source = lookup(id)
            local known = available(source,quantity)
            local remaining = quantity-known
            local quote = known>0 and purchase(id,known) or nil
            if remaining>0 then
                unknown[source.reason or "insufficient_stock"] = true
                shortage = shortage+remaining
            end
            if known>0 and (not quote or quote.cost > MAX_INTEGER-total) then
                unknown.cost_overflow = true
                priced = false
            elseif quote then
                if source.reason and source.expectsAH then unknown[source.reason] = true end
                total,consumed = total+quote.cost,consumed+quote.consumedCopper
                oldest = math.min(oldest or quote.updatedAt,quote.updatedAt)
            end
        end
        if not priced then return end
        local improved = shortage==0 and (not best or total<best.cost)
        local improvedPartial = shortage>0 and (not partial or shortage<partial.shortage or
            (shortage==partial.shortage and total<partial.knownPayment))
        if not improved and not improvedPartial then return end
        local lines = {}
        for id, quantity in pairs(demand) do
            local source = lookup(id)
            local known = available(source,quantity)
            local remaining = quantity-known
            lines[id] = {quantity=quantity, shortage=remaining, quote=known>0 and purchase(id,known) or nil,
                reason=remaining>0 and (source.reason or "insufficient_stock") or nil}
        end
        if improved then
            best = {cost=total, consumedCopper=consumed, lines=lines, updatedAt=oldest, assignments=witness()}
        else
            partial = {shortage=shortage, lines=lines, knownPayment=total,updatedAt=oldest,assignments=witness()}
        end
    end

    -- Seed a feasible candidate by assigning whole crafts against remaining
    -- stock. This never claims a global optimum or proves infeasibility.
    if combined and #choices>0 then
        local changes, seedValid = {},true
        for _, group in ipairs(choices) do
            local remaining = group.crafts
            local options = {}
            for _, id in ipairs(group.choices) do
                local previous = demand[id] or 0
                local nextAmount = previous+group.perCraft
                local nextQuote = nextAmount<=MAX_INTEGER and purchase(id,nextAmount)
                local prior = previous>0 and purchase(id,previous)
                if nextQuote and (previous==0 or prior) then
                    options[#options+1] = {id=id, marginal=nextQuote.cost-(prior and prior.cost or 0)}
                end
            end
            table.sort(options,function(a,b)
                if a.marginal ~= b.marginal then return a.marginal < b.marginal end
                return a.id < b.id
            end)
            for _, option in ipairs(options) do
                local id = option.id
                local previous = demand[id] or 0
                local room = available(lookup(id),math.min(MAX_INTEGER,previous+remaining*group.perCraft))-previous
                local assigned = math.min(remaining,math.max(0,math.floor(room/group.perCraft)))
                if assigned>0 and addDemand(id,assigned*group.perCraft) then
                    changes[#changes+1] = {id,previous}
                    group.assigned[id] = assigned
                    remaining = remaining-assigned
                end
                if remaining==0 then break end
            end
            -- Make unmet demand explicit even when the greedy seed could not allocate it.
            if remaining>0 then
                local id = group.choices[1]
                local previous = demand[id] or 0
                if not addDemand(id,remaining*group.perCraft) then seedValid=false; break end
                group.assigned[id] = (group.assigned[id] or 0)+remaining
                changes[#changes+1] = {id,previous}
            end
        end
        if seedValid then evaluate() end
        for _, group in ipairs(choices) do group.assigned={} end
        for i=#changes,1,-1 do
            local id, previous = changes[i][1],changes[i][2]
            demand[id] = previous>0 and previous or nil
        end
    end

    local function step()
        visited = visited+1
        if visited <= MAX_CHOICES then return true end
        limited = true
    end
    local search
    local function allocate(group, groupIndex, option, remaining)
        if not step() then return end
        if remaining == 0 then search(groupIndex+1); return end
        local id = group.choices[option]
        local previous = demand[id]
        local last = option == #group.choices
        -- A single craft uses one alternative. An order can split across crafts.
        for assigned = last and remaining or 0, remaining do
            local amount = assigned*group.perCraft
            if amount <= MAX_INTEGER-(previous or 0) then
                if amount > 0 then
                    demand[id],group.assigned[id] = (previous or 0)+amount,assigned
                end
                if last then search(groupIndex+1)
                else allocate(group,groupIndex,option+1,remaining-assigned) end
                demand[id],group.assigned[id] = previous,nil
            else
                if not step() then return end
                unknown.cost_overflow = true
            end
            if limited then return end
        end
    end
    search = function(index)
        if not step() then return end
        local group = choices[index]
        if group then allocate(group,index,1,group.crafts) else evaluate() end
    end
    if choiceWidth<=128 then search(1) else limited=true end
    if limited and not combined then return nil,"search_limit" end
    if not best then
        local reasons = {}
        for reason in pairs(unknown) do reasons[#reasons+1] = reason end
        table.sort(reasons)
        return nil,limited and "search_limit" or reasons[1] or "insufficient_stock",reasons,partial
    end
    -- Infeasible alternatives with known stock do not make a priced choice uncertain.
    unknown.insufficient_stock = nil
    best.pricedOptionsOnly = next(unknown) ~= nil
    best.optimality = limited and "bounded_candidate" or (best.pricedOptionsOnly and "priced_options_only" or "optimal")
    return best
end

function profit.saleFee(gross,sales,bps,round)
    local lot=gross/sales
    return sales*(math.floor(lot/10000)*bps+round((lot%10000)*bps/10000))
end

local function saleEstimate(recipe, lookup, settings)
    local row = {recipeID=recipe.recipeID, crafts=recipe.crafts, learned=recipe.learned==true, scenario="simulation"}
    local output = recipe.output
    if not output then row.saleStatus="output_unknown"; return row end
    if output.minPerCraft ~= output.maxPerCraft then row.saleStatus="variable_yield"; return row end
    local units = recipe.crafts*output.minPerCraft
    if not integer(units,1) then row.saleStatus="cost_overflow"; return row end
    row.outputQuantity = units
    local sale = lookup(output.itemID)
    if not sale.item or sale.item.kind ~= "commodity" then row.saleStatus="unsupported_output"; return row end
    if sale.item.tradeable ~= true then row.saleStatus="tradeability_unknown"; return row end
    if not sale.curve or not sale.curve.lowest then row.saleStatus=sale.reason or "missing_sale_price"; return row end
    row.saleUpdatedAt, row.saleUnit = sale.curve.updatedAt,sale.curve.lowest
    local gross = row.saleUnit*units
    if not integer(gross,1) then row.saleStatus="cost_overflow"; return row end
    row.gross = gross
    local bps = settings.feeBps
    if bps ~= nil then
        local round=settings.feeRounding=="floor" and math.floor or math.ceil
        -- Opt-in test convention. One individual auction per item, otherwise
        -- one sale of the produced batch per craft. Other callers retain order rounding.
        local sales = sale.item.individual and units or (settings.feePerCraft and recipe.crafts or 1)
        row.fee = profit.saleFee(gross,sales,bps,round)
        row.saleCount = sales
        row.feeSource = settings.feeSource
    end
    return row
end

local function economics(row, costs, deposit, loss)
    row.deposit, row.lostDeposit = deposit,loss
    if costs then
        row.cost, row.consumedCopper = costs.cost,costs.consumedCopper
        if deposit and deposit <= MAX_INTEGER-row.cost then row.capital = row.cost+deposit end
    end
    if row.saleUpdatedAt then row.updatedAt = math.min(row.updatedAt or row.saleUpdatedAt,row.saleUpdatedAt) end
    if row.gross and row.fee and row.cost and loss and loss <= MAX_INTEGER-row.cost then
        row.net = row.gross-row.fee-row.cost-loss
        row.economicNet = row.gross-row.fee-row.consumedCopper-loss
        row.margin = row.net/row.gross
    end
end

local function assess(recipe, lookup, settings)
    local row = saleEstimate(recipe,lookup,settings)
    local costs, reason, reasons, partial = materialPlan({recipe},lookup)
    economics(row,costs,settings.depositCopper,settings.lostDepositCopper)
    if not costs then
        row.status,row.availability,row.reasons = reason,reason=="insufficient_stock" and #reasons==1 and "insufficient" or "unproved",reasons
        row.purchaseLines = partial and partial.lines
        return row
    end
    row.materials,row.availability = {},"available"
    for id,line in pairs(costs.lines) do row.materials[id] = line.quote end
    row.updatedAt = math.min(row.updatedAt or costs.updatedAt,costs.updatedAt)
    row.quality = costs.pricedOptionsOnly and "priced_options_only" or "simulated"
    row.status = row.saleStatus or (row.fee==nil and "fee_unknown")
        or (row.lostDeposit==nil and "deposit_loss_unknown")
        or (row.net==nil and "cost_overflow")
        or (not recipe.learned and "learned_unconfirmed")
        or (row.net>0 and "profitable" or "not_profitable")
    return row
end

local function optionalInteger(value, maximum)
    return value == nil or (integer(value,0) and value <= maximum)
end

local function validate(settings)
    return type(settings)=="table" and type(settings.items)=="table" and type(settings.vendors)=="table"
        and integer(settings.now,0) and integer(settings.maxAge,0)
        and optionalInteger(settings.feeBps,10000)
        and (settings.feeBps==nil or (type(settings.feeSource)=="string" and settings.feeSource~=""))
        and optionalInteger(settings.depositCopper,MAX_INTEGER) and optionalInteger(settings.lostDepositCopper,MAX_INTEGER)
        and (settings.lostDepositCopper==nil or settings.depositCopper==nil or settings.lostDepositCopper<=settings.depositCopper)
end

local function makeLookup(book, settings)
    local cached = {}
    local function lookup(id)
        if cached[id] then return cached[id] end
        local item = settings.items[id]
        if type(item) ~= "table" then item = nil end
        local vendor = settings.vendors[id]
        local source = {item=item, expectsAH=item and item.kind == "commodity"}
        if validOffer(vendor) and vendor.updatedAt <= settings.now
            and settings.now-vendor.updatedAt <= settings.maxAge then source.vendor = vendor end
        if source.expectsAH then
            local quote, reason = book.get(settings.market,item.key,settings.now,settings.maxAge)
            if quote and quote.itemID ~= id then
                source.reason = "item_key_unknown"
            elseif quote then
                source.curve = prefix(quote)
                if not source.curve then source.reason = "cost_overflow" end
            else source.reason = reason end
        elseif not source.vendor then
            source.reason = not item and "item_data_missing"
                or (item.kind == "vendor" and "missing_vendor_price" or "unsupported_item")
        end
        cached[id] = source
        return source
    end

    return lookup
end

-- Consecutive positive marginal crafts. A whole vendor pack is paid at its first use.
local function capacity(recipe,row,lookup,settings)
    local inputs,high={},nil
    local packCost,packSize=0,nil
    local demand={}
    for _,group in ipairs(recipe.groups) do
        if #group.choices~=1 then return end
        local id=group.choices[1]
        demand[id]=(demand[id] or 0)+group.perCraft
    end
    for id,n in pairs(demand) do
        local source=lookup(id)
        if source.vendor then
            if source.curve or packSize or not source.vendor.unlimited or n~=1 then return end
            packSize,packCost=source.vendor.packQuantity,source.vendor.packCopper
        elseif source.curve then
            inputs[#inputs+1]={curve=source.curve,n=n}
            high=math.min(high or MAX_INTEGER,math.floor(source.curve.quantity/n))
        else return end
    end
    if not high then return end
    local proceeds=row.gross-row.fee-row.lostDeposit
    local function profitable(k,extra)
        local remaining=proceeds-extra
        for _,input in ipairs(inputs) do
            remaining=remaining-(auctionCost(input.curve,k*input.n)-auctionCost(input.curve,(k-1)*input.n))
        end
        return remaining>0
    end
    -- Search all crafts for the first unaffordable AH step, then only pack openings.
    local function lastPositive(count,step,extra)
        local low=0
        while low<count do
            local mid=math.ceil((low+count)/2)
            if profitable(1+(mid-1)*step,extra) then low=mid else count=mid-1 end
        end
        return low
    end
    local limit=lastPositive(high,1,0)
    if packSize then
        local packs=lastPositive(math.ceil(limit/packSize),packSize,packCost)
        limit=math.min(limit,packs*packSize)
    end
    if settings.maxCrafts then limit=math.min(limit,settings.maxCrafts) end
    if settings.budget then
        local low=0
        while low<limit do
            local mid=math.ceil((low+limit)/2)
            local cost=packSize and math.ceil(mid/packSize)*packCost or 0
            for _,input in ipairs(inputs) do cost=cost+auctionCost(input.curve,mid*input.n) end
            if cost<=settings.budget then low=mid else limit=mid-1 end
        end
    end
    return limit
end

function profit.rank(plan, book, settings)
    if not validate(settings) then return nil,"invalid_settings" end
    local lookup = makeLookup(book,settings)
    local summary = {ranked={}, rows={}, market=settings.market, scenario="simulation"}
    for _, recipe in ipairs(plan.recipes) do
        local row = assess(recipe,lookup,settings)
        if settings.showCapacity and recipe.crafts==1 and row.net then
            row.profitableCrafts=capacity(recipe,row,lookup,settings)
        end
        summary.rows[#summary.rows+1] = row
        if row.status == "profitable" then summary.ranked[#summary.ranked+1] = row end
    end
    for _, rejected in ipairs(plan.rejected) do
        summary.rows[#summary.rows+1] = {recipeID=rejected.recipeID,status=rejected.reason,scenario="simulation"}
    end
    table.sort(summary.ranked,function(a,b)
        if a.net ~= b.net then return a.net > b.net end
        if a.margin ~= b.margin then return a.margin > b.margin end
        return a.recipeID < b.recipeID
    end)
    return summary
end

local function addTiers(line,source)
    local remaining = line.quote and line.quote.auctionQuantity or 0
    local curve = source.curve
    local previous = 0
    line.auctionTiers = {}
    if remaining>0 then
        for _,tier in ipairs(curve.tiers) do
            local taken = math.min(remaining,tier.quantity-previous)
            line.auctionTiers[#line.auctionTiers+1] = {quantity=taken,unitCopper=tier.unit}
            previous,remaining = tier.quantity,remaining-taken
            if remaining==0 then break end
        end
    end
end

-- Reprice the remaining fixed input demand from the first available tier.
-- Never use the net payment to revalue the original order or its profit.
function profit.replenish(order, book, settings, stock)
    local lookup = makeLookup(book,settings)
    local lines,total,complete = {},0,next(order.purchaseLines)~=nil
    for id,full in pairs(order.purchaseLines) do
        local source = lookup(id)
        local line = {quantity=full.quantity,depth=available(source,MAX_INTEGER)}
        lines[id] = line
        local held = stock[id]
        if integer(held,0) then
            local need = math.max(0,full.quantity-held)
            local covered = available(source,need)
            line.held,line.need,line.covered,line.shortage = held,need,covered,need-covered
            if covered>0 then line.quote = cheapest(source.curve,source.vendor,covered) end
            addTiers(line,source)
            if need==0 then line.cost=0
            elseif covered==need and line.quote then line.cost=line.quote.cost end
            if not line.cost or total>MAX_INTEGER-line.cost then complete=false
            else total=total+line.cost end
        else complete=false end
    end
    return {lines=lines,cost=complete and total or nil}
end

-- settings.depositCopper and settings.lostDepositCopper apply per selected recipe line.
-- Order plans are built explicitly with scan.order and never reuse ranked costs.
function profit.order(plan, book, settings)
    if not validate(settings) then return nil,"invalid_settings" end
    if not plan or #plan.recipes==0 or #plan.rejected>0 then return nil,"invalid_order" end
    local lookup = makeLookup(book,settings)
    local row = {scenario="simulation", sales={}, knownGross=0, knownFee=0, unconfirmedRecipes=0}
    local missingGross, missingFee, overflow = 0,0,false
    for _, recipe in ipairs(plan.recipes) do
        local sale = saleEstimate(recipe,lookup,settings)
        row.sales[#row.sales+1] = sale
        if sale.saleUpdatedAt then row.updatedAt=math.min(row.updatedAt or sale.saleUpdatedAt,sale.saleUpdatedAt) end
        if not sale.learned then row.unconfirmedRecipes=row.unconfirmedRecipes+1 end
        if sale.gross then
            if sale.gross>MAX_INTEGER-row.knownGross then overflow=true
            else row.knownGross=row.knownGross+sale.gross end
        else missingGross=missingGross+1 end
        if sale.fee then
            if sale.fee>MAX_INTEGER-row.knownFee then overflow=true
            else row.knownFee=row.knownFee+sale.fee end
        else missingFee=missingFee+1 end
    end
    if not overflow and missingGross==0 then row.gross=row.knownGross end
    if not overflow and missingFee==0 then row.fee=row.knownFee end
    if overflow or missingGross==#plan.recipes then row.knownGross=nil end
    if overflow or missingFee==#plan.recipes then row.knownFee=nil end
    row.missingSales,row.missingFees=missingGross,missingFee

    local costs, reason, reasons, partial = materialPlan(plan.recipes,lookup,true)
    local priced = costs or partial
    local count = #plan.recipes
    local deposit = settings.depositCopper and settings.depositCopper*count
    local loss = settings.lostDepositCopper and settings.lostDepositCopper*count
    if not optionalInteger(deposit,MAX_INTEGER) then deposit=nil end
    if not optionalInteger(loss,MAX_INTEGER) then loss=nil end
    economics(row,costs,deposit,loss)
    row.purchaseLines = priced and priced.lines or {}
    row.assignments = priced and priced.assignments or {}
    for id,line in pairs(row.purchaseLines) do addTiers(line,lookup(id)) end
    row.stockShortage = partial and partial.shortage
    row.knownPayment = costs and costs.cost or (partial and partial.knownPayment)
    if priced and priced.updatedAt then row.updatedAt=math.min(row.updatedAt or priced.updatedAt,priced.updatedAt) end
    row.availability = costs and "available" or (reason=="insufficient_stock" and #reasons==1 and "insufficient" or "unproved")
    row.optimality = costs and costs.optimality or (reason=="search_limit" and "bounded_candidate" or nil)
    row.materialStatus,row.materialReasons = reason,reasons
    row.status = reason or (overflow and "cost_overflow") or (missingGross>0 and "missing_sale_price")
        or (missingFee>0 and "fee_unknown") or (loss==nil and "deposit_loss_unknown")
        or (row.net==nil and "cost_overflow") or (row.net<0 and (row.optimality=="optimal" and "order_loss" or "selection_loss"))
        or (row.unconfirmedRecipes>0 and "learned_unconfirmed")
        or (row.net==0 and "not_profitable" or "profitable")
    return row
end

return profit
