-- SPDX-License-Identifier: MIT
-- Offline preparation and projection. The caller owns the simulator and queue.
local scan = {}
local MAX_INTEGER = 9007199254740991
local BATCH_SIZE = 3

local function plain(value)
    return type(value) == "table" and getmetatable(value) == nil
end

local function positiveInteger(value)
    return type(value) == "number" and value >= 1 and value <= MAX_INTEGER and value % 1 == 0
end

local function denseArray(value)
    if not plain(value) then return false end
    local count = 0
    for key in next, value do
        if not positiveInteger(key) or key > #value then return false end
        count = count + 1
    end
    return count == #value
end

local function prepare(request,allowReference)
    if not plain(request) or not plain(request.recipe) or not positiveInteger(request.crafts) then
        return nil, "invalid_request"
    end
    local recipe, crafts = request.recipe, request.crafts
    if not positiveInteger(recipe.id) or recipe.complete ~= true
        or not denseArray(recipe.groups) or #recipe.groups == 0 then return nil, "invalid_recipe" end
    local planned = {recipeID=recipe.id, crafts=crafts, groups={}, learned=recipe.learned == true}
    local materials = {}
    for _, group in ipairs(recipe.groups) do
        if not plain(group) or not positiveInteger(group.amount) or not denseArray(group.choices)
            or #group.choices == 0 then return nil, "invalid_group" end
        local amount = group.amount * crafts
        if not positiveInteger(amount) then return nil, "quantity_overflow" end
        local choices, seen = {}, {}
        for _, id in ipairs(group.choices) do
            if not positiveInteger(id) then return nil, "invalid_item" end
            if not seen[id] then
                choices[#choices+1], seen[id] = id, true
                materials[id] = materials[id] or 0
            end
        end
        if #choices == 1 then
            local id = choices[1]
            if amount > MAX_INTEGER-materials[id] then return nil, "quantity_overflow" end
            materials[id] = materials[id]+amount
        end
        planned.groups[#planned.groups+1] = {quantity=amount, perCraft=group.amount, choices=choices}
    end
    if (recipe.outputFromClient == true or (allowReference and recipe.referenceOutput == true)) and positiveInteger(recipe.outputItemID)
        and positiveInteger(recipe.outputMin) and positiveInteger(recipe.outputMax)
        and recipe.outputMin <= recipe.outputMax then
        planned.output = {itemID=recipe.outputItemID, minPerCraft=recipe.outputMin, maxPerCraft=recipe.outputMax}
    end
    return planned, materials
end

local function merge(result, planned, materials)
    for id, quantity in pairs(materials) do
        local entry = result.items[id]
        if entry and quantity > MAX_INTEGER-entry.required then return false end
    end
    for id, quantity in pairs(materials) do
        local entry = result.items[id] or {itemID=id, required=0}
        entry.required, entry.material = entry.required+quantity, true
        result.items[id] = entry
    end
    if planned.output then
        local id = planned.output.itemID
        local entry = result.items[id] or {itemID=id, required=0}
        entry.output = true
        result.items[id] = entry
    end
    result.recipes[#result.recipes+1] = planned
    return true
end

-- `partial` is used by catalogue scans, where a missing recipe must not fail the whole profession.
function scan.plan(requests, commodityIDs, partial, allowReference)
    if not denseArray(requests) or not plain(commodityIDs) then return nil, "invalid_input" end
    local result = {recipes={}, items={}, batches={}, deferred={}, rejected={}}
    local seen = {}
    for _, request in ipairs(requests) do
        local planned, materials = prepare(request,allowReference)
        local reason
        if not planned then reason = materials
        elseif seen[planned.recipeID] then reason = "invalid_recipe"
        elseif not merge(result, planned, materials) then reason = "quantity_overflow"
        else seen[planned.recipeID] = true end
        if reason then
            if not partial then return nil, reason end
            local id = plain(request) and plain(request.recipe) and request.recipe.id
            result.rejected[#result.rejected+1] = {recipeID=positiveInteger(id) and id or nil, reason=reason}
        end
    end

    local eligible = {}
    for id, entry in pairs(result.items) do
        if commodityIDs[id] == true then eligible[#eligible+1] = id
        else result.deferred[#result.deferred+1] = id end
    end
    table.sort(result.deferred)
    table.sort(eligible, function(a,b)
        local aMaterial,bMaterial = result.items[a].material == true,result.items[b].material == true
        if aMaterial ~= bMaterial then return aMaterial end
        return a < b
    end)
    for index, id in ipairs(eligible) do
        local slot = math.floor((index-1)/BATCH_SIZE)+1
        local batch = result.batches[slot] or {}
        result.batches[slot] = batch
        batch[#batch+1] = id
    end
    return result
end

-- recipes is a full normalized profession map (the same shape as session.recipes).
-- Default to one craft. A per-recipe override can use a different run size.
function scan.profession(recipes, commodityIDs, quantities)
    if not plain(recipes) or (quantities ~= nil and not plain(quantities)) then return nil, "invalid_input" end
    local ids = {}
    for id in pairs(recipes) do
        if not positiveInteger(id) then return nil, "invalid_recipe_id" end
        ids[#ids+1] = id
    end
    table.sort(ids)
    local requests = {}
    for _, id in ipairs(ids) do
        local recipe = recipes[id]
        if not plain(recipe) or recipe.id ~= id then recipe = {id=id} end
        local crafts = 1
        if quantities and quantities[id] ~= nil then crafts = quantities[id] end
        requests[#requests+1] = {recipe=recipe, crafts=crafts}
    end
    return scan.plan(requests, commodityIDs, true)
end

-- Each selection line carries a normalized recipe ID and its own craft quantity.
function scan.order(recipes, selection, commodityIDs)
    if not plain(recipes) or not denseArray(selection) or #selection==0 then return nil,"invalid_order" end
    local requests = {}
    for _, line in ipairs(selection) do
        if not plain(line) or not positiveInteger(line.recipeID) then return nil,"invalid_order" end
        local recipe = recipes[line.recipeID]
        if not plain(recipe) or recipe.id~=line.recipeID then return nil,"invalid_order" end
        requests[#requests+1] = {recipe=recipe, crafts=line.crafts}
    end
    return scan.plan(requests,commodityIDs)
end

-- Consume a snapshot from the same offline queue that was started with this batch.
-- Unfinished items have no quote. Completed predecessors remain visible on abort.
function scan.collect(batch, result, validateReport)
    if not denseArray(batch) or #batch == 0 or #batch > BATCH_SIZE
        or not plain(result) or result.terminal ~= true or result.total ~= #batch
        or type(result.id) ~= "string" or result.id == "" or type(result.state) ~= "string"
        or type(validateReport) ~= "function" or not denseArray(result.items)
        or (result.completed ~= 0 and not positiveInteger(result.completed))
        or result.completed > #result.items or #result.items > result.completed+1
        or result.remaining ~= #batch-result.completed or #result.items > #batch
        or ((result.state == "done") ~= (result.completed == #batch)) then
        return nil, "invalid_batch_result"
    end
    local collected = {origin="offline", diagnosticOnly=true, queueID=result.id, state=result.state,
        cleanupStatus=result.cleanupStatus, observations={}, missing={}, rejected={}}
    local seen = {}
    for index, id in ipairs(batch) do
        if not positiveInteger(id) or seen[id] then return nil, "invalid_batch" end
        seen[id] = true
        local child = result.items[index]
        local attemptID = result.id.."/"..index
        if child and (not plain(child) or child.id ~= id or child.position ~= index or child.queueID ~= result.id
            or child.attemptID ~= attemptID or not plain(child.start) or child.start.attemptID ~= attemptID
            or not plain(child.completion)) then return nil, "invalid_item_result" end
        if index <= result.completed then
            if not child or child.state ~= "valid" or child.completion.decision ~= "accepted"
                or not validateReport(child.start, child.attempt, child.report, id) then
                return nil, "invalid_item_result"
            end
            local report, rows = child.report, {}
            local acceptedAt = child.completion.at
            if type(acceptedAt) ~= "number" or not (acceptedAt >= child.attempt.ended.at and acceptedAt < math.huge) then
                return nil, "invalid_item_result"
            end
            for i, row in ipairs(report.sample) do
                rows[i] = {auctionID=row.id, unitCopper=row.price, quantity=row.quantity,
                    ownerQuantity=row.ownerQuantity, containsOwner=row.containsOwner,
                    containsAccount=row.containsAccount, sellerCount=row.sellerCount}
            end
            collected.observations[id] = {itemID=id, itemKey=report.requestKey, attemptID=attemptID,
                observedAt=report.observedAt, acceptedAt=acceptedAt,
                clientFull=report.clientFull, attribution=report.attribution, freshness=report.freshness,
                quantity=report.quantity, rows=rows}
        else
            if child then
                if child.state ~= "invalid" or child.reason ~= result.state or child.completion.decision ~= "rejected" then
                    return nil, "invalid_item_result"
                end
                collected.rejected[id] = child.reason
            end
            collected.missing[#collected.missing+1] = id
        end
    end
    return collected
end

return scan
