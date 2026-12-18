-- SPDX-License-Identifier: MIT
local _, addon = ...
local LIMIT, DEFAULT_MAX_AGE = 64, 900
local SOURCE = "forever_native_diagnostic"

local function plain(value)
    return type(value)=="table" and getmetatable(value)==nil
end

local function timestamp(value)
    return type(value)=="number" and value>=0 and value<=9007199254740991 and value%1==0
end

local function validScope(scope)
    return type(scope)=="string" and #scope>0 and #scope<=128 and not scope:find("[%z%c]")
end

function addon.newNativeAHPriceStore(root)
    if not plain(root) or root.schema~=1 or not plain(root.records) then return nil,"unsupported_store" end
    local book={}
    local records=root.records
    local function recordKey(scope,key) return scope.."\n"..key end

    local function save(scope,item)
        local report=item.report
        if not plain(report) or report.kind~="commodity" or item.state~="valid" or not plain(item.completion)
            or item.completion.decision~="accepted" or not plain(item.dispatch)
            or item.dispatch.observedKey~=report.requestKey or item.dispatch.reportValidated~=true
            or not addon.nativeAHValidateActiveReport(item.start,item.attempt,report,item.id) then return false end

        local rows={}
        for i,row in ipairs(report.sample) do
            rows[i]={auctionID=row.id,unitCopper=row.price,quantity=row.quantity,ownerQuantity=row.ownerQuantity,
                containsOwner=row.containsOwner,containsAccount=row.containsAccount}
        end
        local saved=addon.phaseFourPriceBook.snapshot({
            itemID=report.itemID,itemKey=report.requestKey,updatedAt=report.observedAt,source=SOURCE,
            clientFull=report.clientFull,quantity=report.quantity,rows=rows,
        })
        if not saved or not timestamp(report.publishedAt) then return false end
        local key=recordKey(scope,saved.itemKey)
        local previous=records[key]
        if plain(previous) and timestamp(previous.updatedAt) and previous.updatedAt>=saved.updatedAt then return false end
        if previous==nil then
            local count,oldest,oldestAt=0,nil,math.huge
            for index,record in pairs(records) do
                count=count+1
                local at=plain(record) and timestamp(record.updatedAt) and record.updatedAt or -1
                if at<oldestAt then oldest,oldestAt=index,at end
            end
            if count>=LIMIT then
                if oldestAt>=saved.updatedAt then return false end
                records[oldest]=nil
            end
        end
        saved.scope=scope
        if addon.clientBuild then saved.build=addon.clientBuild("transport") end
        saved.publishedAt=report.publishedAt
        saved.attribution,saved.freshness="unverified","unverified"
        saved.attemptID=report.attemptID
        records[key]=saved
        return true
    end

    function book.accept(scope,result,now)
        if not validScope(scope) or not timestamp(now) or not plain(result) or result.terminal~=true
            or result.cleanupStatus~="complete" or result.omitted~=0 or not plain(result.items)
            or not timestamp(result.completed) or result.completed>(addon.profitPlan and 29 or 5) or not timestamp(result.remaining) then
            return nil,"invalid_scan"
        end
        local stored=0
        for i=1,result.completed do
            local item=result.items[i]
            if plain(item) and plain(item.report) and timestamp(item.report.publishedAt)
                and item.report.publishedAt<=now and save(scope,item) then stored=stored+1 end
        end
        local failed=result.items[result.completed+1]
        local failedKey=plain(failed) and plain(failed.start) and failed.start.keyText
        local excluded={}
        for _,limit in ipairs(result.limits or {}) do excluded[limit.itemKey]=true end
        root.lastRun={scope=scope,at=now,state=result.state,completed=result.completed,stored=stored,excluded=excluded,
            incomplete=result.remaining>0 or next(excluded)~=nil,failedItemID=plain(failed) and failed.id or nil,failedKey=failedKey or nil}
        return stored
    end

    function book.inspect(scope,key,now,maxAge)
        local id=addon.phaseFourPriceBook.itemIDForKey(key)
        local ageLimit=maxAge or DEFAULT_MAX_AGE
        if not validScope(scope) or not id or not timestamp(now) or not timestamp(ageLimit) then
            return nil,"invalid_lookup"
        end
        local stored=records[recordKey(scope,key)]
        if addon.clientBuild then
            local build=addon.clientBuild("transport")
            if not build then return nil,"unsupported_client" end
            if plain(stored) and stored.build~=build then return nil,"price_build_unknown" end
        end
        local detail=plain(stored) and addon.phaseFourPriceBook.snapshot(stored)
        local run=root.lastRun
        local matchingFailure=plain(run) and run.scope==scope and run.incomplete==true
            and ((run.failedItemID==id and (not run.failedKey or run.failedKey==key))
                or (plain(run.excluded) and run.excluded[key]==true))
        if not detail or detail.itemKey~=key or detail.source~=SOURCE or stored.scope~=scope then
            return nil,matchingFailure and "incomplete" or "missing_price"
        end
        detail.market=nil -- Realm and faction are observation context, not a Blizzard market identifier.
        detail.scope=scope
        detail.publishedAt=timestamp(stored.publishedAt) and stored.publishedAt or nil
        detail.attribution,detail.freshness="unverified","unverified"
        local age=now-detail.updatedAt
        detail.ageSeconds=age
        if not detail.clientFull then detail.status="incomplete"
        elseif age<0 then detail.status="future"
        elseif age>ageLimit then detail.status="stale"
        else detail.status="recent_observation" end
        if matchingFailure then detail.latestAttempt="incomplete" end
        return detail
    end

    -- Phase 5.5 read-only projection. No history writer or AH transport.
    -- Observation time stays fixed across cache hits. Only detached scalars leave the store.
    function book.historyCandidate(scope,key,now)
        local detail,reason=book.inspect(scope,key,now,600)
        if not detail then return nil,reason end
        if detail.latestAttempt then return nil,detail.latestAttempt end
        if detail.status~="recent_observation" then return nil,detail.status end
        local low,available=nil,0
        for _,tier in ipairs(detail.rows) do
            local units=tier.quantity-tier.ownerQuantity
            if not tier.containsAccount and units>0 then
                available=available+units
                low=math.min(low or tier.unitCopper,tier.unitCopper)
            end
        end
        if not low then return nil,"no_external_offers" end
        return {schema=1,scope=scope,itemKey=key,observedAt=detail.updatedAt,source=detail.source,
            lowestUnitCopper=low,externalUnits=available,listedUnits=detail.quantity,
            attribution=detail.attribution,freshness=detail.freshness,eligible=false}
    end

    function book.get(scope,key,now,maxAge)
        local detail,reason=book.inspect(scope,key,now,maxAge)
        if not detail then return nil,reason end
        if detail.status~="recent_observation" then return nil,detail.status end
        return nil,"diagnostic_only"
    end
    return book
end