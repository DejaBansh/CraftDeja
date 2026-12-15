-- SPDX-License-Identifier: MIT
-- Explicitly offline. An unresolved market uses its own partition, with no quote path.
local priceBook = {}
local MAX_INTEGER = 9007199254740991
local MAX_ROWS = 128

local function integer(value, minimum)
    return type(value) == "number" and value >= minimum and value <= MAX_INTEGER and value % 1 == 0
end

local function text(value)
    return type(value) == "string" and #value > 0 and #value <= 128
end

local function fullKey(value)
    if not text(value) then return end
    local id,level,suffix,pet = value:match("^([1-9]%d*)/(%d+)/(%d+)/(%d+)$")
    if not id then return end
    local fields = {id,level,suffix,pet}
    for _, field in ipairs(fields) do
        if (#field > 1 and field:sub(1,1) == "0") or not integer(tonumber(field),0) then return end
    end
    return tonumber(id)
end

local function snapshot(record)
    if type(record) ~= "table" or getmetatable(record) ~= nil
        or not integer(record.itemID,1) or fullKey(record.itemKey) ~= record.itemID
        or (record.market ~= nil and not text(record.market))
        or (record.source ~= "simulation" and record.source ~= "offline_diagnostic"
            and record.source ~= "forever_native_diagnostic")
        or not integer(record.updatedAt,0) or (record.clientFull ~= true and record.clientFull ~= false)
        or not integer(record.quantity,0) or type(record.rows) ~= "table" or getmetatable(record.rows) ~= nil
        or #record.rows > MAX_ROWS then return end
    local count, total, auctions, rows = 0,0,{},{}
    for index, row in pairs(record.rows) do
        if not integer(index,1) or index > #record.rows or type(row) ~= "table" or getmetatable(row) ~= nil
            or not integer(row.auctionID,1) or auctions[row.auctionID]
            or not integer(row.unitCopper,1) or not integer(row.quantity,1) or row.quantity > record.quantity-total
            or not integer(row.ownerQuantity,0) or row.ownerQuantity > row.quantity
            or row.containsOwner ~= (row.ownerQuantity>0) or type(row.containsAccount) ~= "boolean"
            then return end
        auctions[row.auctionID], count, total = true,count+1,total+row.quantity
        rows[index] = {auctionID=row.auctionID, unitCopper=row.unitCopper, quantity=row.quantity,
            ownerQuantity=row.ownerQuantity, containsOwner=row.containsOwner, containsAccount=row.containsAccount}
    end
    if count ~= #record.rows or (record.clientFull and total ~= record.quantity) then return end
    table.sort(rows, function(a,b)
        if a.unitCopper ~= b.unitCopper then return a.unitCopper < b.unitCopper end
        return a.auctionID < b.auctionID
    end)
    return {itemKey=record.itemKey, itemID=record.itemID, market=record.market, updatedAt=record.updatedAt,
        source=record.source, clientFull=record.clientFull, quantity=record.quantity, rows=rows}
end

priceBook.snapshot = snapshot
priceBook.itemIDForKey = fullKey

function priceBook.new(limit)
    assert(integer(limit,1), "expected a record limit")
    local entries, count = {},0
    local book = {}
    function book.put(record)
        local saved = snapshot(record)
        if not saved then return false,"invalid" end
        local scope = saved.market or false
        local partition = entries[scope]
        local previous = partition and partition[saved.itemKey]
        if previous and previous.source ~= saved.source then return false,"source_conflict" end
        if previous and previous.updatedAt >= saved.updatedAt then return false,"out_of_order" end
        if not previous and count == limit then return false,"capacity" end
        if not partition then partition = {}; entries[scope] = partition end
        if not previous then count = count+1 end
        partition[saved.itemKey] = saved
        return true
    end

    function book.get(market, key, now, maxAge)
        if not text(market) then return nil,"market_unknown" end
        if not fullKey(key) then return nil,"item_key_unknown" end
        if not integer(now,0) or not integer(maxAge,0) then return nil,"invalid_clock" end
        local partition = entries[market]
        local record = partition and partition[key]
        if not record then
            local unresolved = entries[false]
            return nil,unresolved and unresolved[key] and "market_unknown" or "missing_price"
        end
        if record.source ~= "simulation" then return nil,"diagnostic_only" end
        if record.updatedAt > now then return nil,"future_price" end
        if now-record.updatedAt > maxAge then return nil,"stale_price" end
        if not record.clientFull then return nil,"partial_price" end
        local rows = {}
        for _, row in ipairs(record.rows) do
            -- Account-owned offers are excluded in full when the non-owned amount is uncertain.
            if not row.containsAccount and not row.containsOwner then rows[#rows+1] = {unitCopper=row.unitCopper, quantity=row.quantity} end
        end
        return {itemID=record.itemID, updatedAt=record.updatedAt, rows=rows, source=record.source, market=market}
    end

    function book.prune(before)
        assert(integer(before,0), "expected a timestamp")
        for scope, partition in pairs(entries) do
            for key, record in pairs(partition) do
                if record.updatedAt < before then partition[key],count = nil,count-1 end
            end
            if next(partition) == nil then entries[scope] = nil end
        end
        return count
    end
    return book
end

return priceBook
