-- SPDX-License-Identifier: MIT
-- Line protocol used only by the local simulator server.
local _, create=assert(loadfile("tools/fixtures/OfflineAHProfitScenario.lua"))()
local session, ranks, previousOrder, previousKey
local evaluated={rank=0,order=0}

local function json(value)
    local kind=type(value)
    if kind=="string" then
        local escaped=value:gsub('[%z\1-\31\\"]',function(ch)
            if ch=='"' or ch=="\\" then return "\\"..ch end
            return ("\\u%04x"):format(ch:byte())
        end)
        return '"'..escaped..'"'
    end
    if kind=="number" then return ("%.17g"):format(value) end
    if kind=="boolean" then return tostring(value) end
    if kind~="table" then return "null" end
    local count=0
    local array=true
    for key in pairs(value) do
        count=count+1
        if type(key)~="number" or key<1 or key>#value or key%1~=0 then array=false end
    end
    local fields={}
    if array and count==#value then
        for _,item in ipairs(value) do fields[#fields+1]=json(item) end
        return "["..table.concat(fields,",").."]"
    end
    for key,item in pairs(value) do fields[#fields+1]=json(tostring(key))..":"..json(item) end
    return "{"..table.concat(fields,",").."}"
end

local function rank()
    if not ranks then
        local result=assert(session.rank())
        ranks={}
        evaluated.rank=evaluated.rank+1
        local function add(row)
            ranks[#ranks+1]={id=row.recipeID,de=session.names.de[row.recipeID],en=session.names.en[row.recipeID],
                cost=row.cost,net=row.net,margin=row.margin,capital=row.capital,status=row.status,quality=row.quality}
        end
        for _, row in ipairs(result.ranked) do add(row) end
        for _, row in ipairs(result.rows) do if row.status~="profitable" then add(row) end end
    end
    return {rows=ranks,evaluated=evaluated}
end

local function dispatch(action, argument)
    if action=="start" then
        if session then session.stop() end
        local profession,partial=argument:match("^(%d+) (%d)$")
        session=assert(create(tonumber(profession),1,partial=="1"))
        ranks,previousKey,previousOrder=nil,nil,nil
        evaluated={rank=0,order=0}
        return session.progress()
    end
    if not session then return {error="no_scan"} end
    if action=="step" then return session.step(.5) end
    if action=="stop" then return session.stop() end
    if session.progress().state=="scanning" then return {error="scan_active"} end
    if action=="list" then return rank() end
    if action=="order" then
        if argument~=previousKey then
            local selections={}
            for id,crafts in argument:gmatch("(%d+):(%d+)") do
                selections[#selections+1]={recipeID=tonumber(id),crafts=tonumber(crafts)}
            end
            local result, reason=session.order(selections)
            if not result then return {error=reason} end
            previousOrder,previousKey=result,argument
            evaluated.order=evaluated.order+1
        end
        return {order=previousOrder,evaluated=evaluated}
    end
    return {error="invalid_action"}
end

for line in io.lines() do
    local action,argument=line:match("^(%a+) ?(.*)$")
    local ok,result=pcall(dispatch,action,argument)
    if not ok then
        -- A failed bridge cannot advance the old simulation on a later request.
        if session then pcall(session.stop) end
        session=nil
        io.stderr:write(tostring(result).."\n")
        result={error="simulation_error"}
    end
    io.write(json(result),"\n")
    io.flush()
end
