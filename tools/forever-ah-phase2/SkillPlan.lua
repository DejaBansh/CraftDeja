-- SPDX-License-Identifier: MIT
-- Private adapter for the existing route search. No transport and no write access to player prices.
local _,app=...
local P,E,D={},app.skillEngine,app.skillData
app.skillPlan=P
local floor,min,max=math.floor,math.min,math.max
local function sorted(t)
    local list={}
    for id in pairs(t) do list[#list+1]=id end
    table.sort(list)
    return list
end
P.ids=sorted
local function price(p,n)
    if not p then return nil end
    local q=p.cache[n]
    if q==nil then
        q=app.profit.skillQuote(p.curve,p.vendor,n) or false
        p.cache[n]=q
    end
    return q or nil
end
function E.routeCurveCost(p,n)
    local q=price(p,n)
    return q and q.cost
end
function E.routeFinite(x) return type(x)=="number" and x==x and math.abs(x)<math.huge end
function E.routeBetter(a,b)
    if a.finance and b.finance and a.finance~=b.finance then return a.finance<b.finance end
    if a.provisional~=b.provisional then return not a.provisional end
    if a.unpriced~=b.unpriced then return not a.unpriced end
    if a.provisional then
        if a.missingUnits~=b.missingUnits then return a.missingUnits<b.missingUnits end
        if a.priority~=b.priority then return a.priority<b.priority end
        if a.cash~=b.cash then return a.cash<b.cash end
        if a.unlockCount~=b.unlockCount then return (a.unlockCount or 0)<(b.unlockCount or 0) end
        -- Do not order uncertain paths by a sum that omits unknown prices.
        return a.routeKey<b.routeKey
    end
    if a.net~=b.net then return a.net<b.net end
    if a.cash~=b.cash then return a.cash<b.cash end
    if a.ticks~=b.ticks then return a.ticks<b.ticks end
    if a.unlockCount~=b.unlockCount then return (a.unlockCount or 0)<(b.unlockCount or 0) end
    return (a.routeKey or "")<(b.routeKey or "")
end

-- The overview establishes identity ONLY. Quotes always come from validated native detail rows.
local function index(o,async)
    local keys,n={},0
    for key,v in pairs(o.items or {}) do
        n=n+1;if async and n%64==0 then coroutine.yield() end
        if type(v)=="table" and type(v.id)=="number" then
            local id=v.id
            if type(key)~="string" or not key:match("^"..id.."/[1-9]%d*/0/0$") or keys[id]~=nil then
                keys[id]=false
            else keys[id]=key end
        end
    end
    return keys
end
local function inputs(skill,reserved)
    local now=GetServerTime()
    local root=CraftDejaForeverAHPhaseFivePrices
    local book=root and app.newNativeAHPriceStore(root)
    local scope,marketReason
    if book then scope,marketReason=app.resolveMarket(root) end
    local o=root and root.overview
    local active=scope and o and o.scope==scope and o.build==select(2,GetBuildInfo()) and o.source=="replicate" and type(o.at)=="number" and o.at<=now and now-o.at<=900
    local keys
    local run=root and root.lastRun
    local wallet=GetMoney()
    local access=app.skillAccess and app.skillAccess.snapshot()
    local function fresh()
        if access and access.visit and access.visit.kind=="vendor" then
            if select(2,GetBuildInfo())~=access.visit.build then return false end
            if book then
                local current,why=app.resolveMarket(root)
                if current~=scope or why~=marketReason then return false end
            end
        end
        return not access or app.skillAccess.current(access)
    end
    local expires=active and o.at+900 or now+600
    local function valid()
        local current=GetServerTime()
        return fresh() and current>=now and current<=expires and root==CraftDejaForeverAHPhaseFivePrices and (not root or (root.overview==o and root.lastRun==run)) and GetMoney()==wallet
    end
    local faction=UnitFactionGroup("player")
    local src={access=access,scope=scope,marketReason=marketReason,at=now,stamp=active and o.at,money=wallet,skill=skill,valid=valid,
        level=UnitLevel and UnitLevel("player"),faction=faction,build=select(2,GetBuildInfo())}
    local observed={}
    local function trend(key)
        local h=app.timeline
        if not h or not scope or not key or not CraftDejaForeverAHObservations then return end
        local db=h.store()
        if db then
            local days=h.series(db,scope.."|"..key.."|C:unit|-",now)
            if #days>0 then return h.trend(days,now,14) end
        end
    end
    src.trend=trend
    function src.bagsChanged()
        for id,prior in pairs(observed) do if (app.bagCount(id) or false)~=prior then return true end end
        return false
    end
    local function read(id)
        if not keys then keys=active and index(o,coroutine.running()) or {} end
        local k=keys[id]
        local value={bags=app.bagCount(id),reserved=reserved[id] or 0,scope=scope,cache={}}
        observed[id]=value.bags or false
        if app.skillResale then
            value.npc,value.npcStatus,value.npcMeta=app.skillResale.vendor(id,src)
            src.npcChecks=(src.npcChecks or 0)+1
            if value.npcStatus=="item_cache_missing" then src.npcMiss=(src.npcMiss or 0)+1 end
        end
        if access then value.vendor,value.vendorState=app.skillAccess.material(src,id) end
        if value.vendorState then
            value.vendorUnknown=not value.vendor
        elseif id==3371 and app.vendorReagents[id][faction] then
            value.vendorState="reference"
            value.vendor={packCopper=floor(app.vendorReagents[id][faction]*5+.5),packQuantity=5,unlimited=true,updatedAt=now}
        elseif app.vendorReagents[id] then value.vendorUnknown=true end
        if not active then value.reason="overview_missing_or_stale"
        elseif k==false then value.reason="variant"
        elseif o.singles and o.singles[id] then value.reason="multi_price_unknown"
        elseif not k then value.reason="request_only"
        else
            value.key=k
            local q,why=book.inspect(scope,k,now,600)
            if not q then value.reason=why or "missing_price"
            elseif q.itemID~=id or q.itemKey~=k or q.scope~=scope or q.source~="forever_native_diagnostic" or not q.clientFull then value.reason="variant"
            elseif not app.recentInput(q,o.at) then
                value.reason=q.latestAttempt or (q.status~="recent_observation" and q.status or "stale")
            else
                local rows={}
                value.ownRows,value.ownUnits=0,0
                for _,r in ipairs(q.rows) do
                    if not r.containsAccount and not r.containsOwner and r.ownerQuantity==0 then rows[#rows+1]=r
                    else value.ownRows=value.ownRows+1;value.ownUnits=value.ownUnits+(r.ownerQuantity or 0) end
                end
                table.sort(rows,function(a,b)return a.unitCopper<b.unitCopper end)
                value.at,value.source=q.updatedAt,q.source
                expires=min(expires,q.updatedAt+600)
                value.externalRows=#rows
                if #rows>0 then value.curve=app.profit.skillCurve({rows=rows,updatedAt=q.updatedAt}) end
                if not value.curve then value.reason="depth" end
            end
        end
        return value
    end
    src.read=read
    return src
end
P.inputs=inputs

-- Charge an entire route once per ingredient. Marginal costs below are differences
-- of two cumulative quotes, never a new purchase of the same low tier.
local function account(m,s)
    local cash,ticks,ah,vendor=0,0,0,0
    local incomplete,unknown,estimated=false,false,false
    local lines={}
    local work,missingUnits,lowerBound=0,0,false
    for id,n in pairs(s.buy) do
        work=work+1
        if work%12==0 then coroutine.yield() end
        local p=m.prices[id]
        local need=n+(s.owned[id] or 0)
        local q=price(p,n)
        local economic=price(p,need)
        local reason
        if not q or not economic then reason=p.reason or "depth" end
        if not q or p.bags==nil then incomplete=true;missingUnits=missingUnits+n end
        if p.bags==nil then reason="bags" end
        local basis=economic and economic.consumedCopper
        if m.mode=="profit" then
            local bound
            basis,bound=app.skillResale.basis(p,s.owned[id] or 0,n,basis,q and q.consumedCopper)
            if bound then lowerBound=true;unknown=true end
        end
        if not basis then unknown=true else ticks=ticks+floor(basis*5+.5) end
        if q then
            cash=cash+q.cost
            ah=ah+q.auctionCopper
            vendor=vendor+q.vendorCopper
            if q.vendorPacks>0 and p.vendorState=="reference" then estimated=true end
        end
        lines[id]={total=s.need[id],owned=s.owned[id],self=s.used[id],buy=n,quote=q,value=economic,reason=reason}
    end
    return {cash=cash,lowerBound=lowerBound,estimated=estimated,missingUnits=missingUnits,ticks=ticks,vendor=vendor,ah=ah,lines=lines,unpriced=incomplete,unknown=unknown}
end
local function solve(page,goal,mode,src,timer,closing)
    local m={start=page.level,cap=page.maximum,target=min(goal,page.maximum),goal=goal,mode=mode,skill=page.skill,
        page=page,valid=src.valid,stamp=src.stamp,at=src.at,scope=src.scope,money=src.money,prices={},providers={},recipes={},rows={},rejected={},
        missing={},scan={},cuts={},limits={},schema=1,rankEvents={}}
    m.rankAt={[m.cap]=m.start};m.gaps={};m.sources={}
    if app.skillAccess then app.skillAccess.ranks(m,page,src) end
    if goal>m.target and #m.rankEvents==0 then m.rankEvents[1]={at=m.cap,confirmed=false,hint=page.nextRank} end
    if m.start>=m.cap and m.target<=m.cap then m.reason="rank";return m end
    if goal<=m.start or goal%1~=0 or goal>450 then m.reason="target";return m end
    app.skillPaths.search(m,page,src,account,timer,closing)
    local seen={}
    local function collect(lines)
        for _,id in ipairs(sorted(lines)) do
            local p=m.prices[id]
            local why=lines[id].reason or (not p.vendor and p.reason)
            if why and not seen[id] then
                seen[id]=true
                m.missing[#m.missing+1]={id=id,reason=why}
                if p.key and why~="depth" and why~="bags" and why~="variant" then m.scan[#m.scan+1]=id end
            end
        end
    end
    if m.best then
        local b=m.best
        collect(b.lines)
    end
    if m.alt then collect(m.alt.lines) end
    for i,id in ipairs(sorted(m.recipes)) do
        if i%16==0 then coroutine.yield() end
        local other={}
        for _,item in ipairs(m.recipes[id].list) do other[item]={} end
        collect(other)
    end
    if m.mode=="profit" and m.best then
        local function products(route)
            for _,id in ipairs(sorted(route.remaining)) do
                local p=m.prices[id]
                if route.remaining[id]>0 and not p.curve then
                    -- Retain all indispensable material requests first.
                    collect({[id]={reason=p.reason or "missing_price"}})
                end
            end
        end
        products(m.best)
        if m.alt then products(m.alt) end
    end
    -- Optional sale scenario. Only leftover confirmed output, with a matching
    -- detail already in the store. Never reduce required cash or add a search.
    local b=m.best
    if b then
        local credit=0
        local certain=true
        for _,s in ipairs(b.segments) do
            if not m.recipes[s.recipe].outputItem then certain=false end
        end
        for id,n in pairs(b.remaining) do
            if n>0 then
                local p=m.prices[id] or {}
                local unit=p.curve and p.curve.lowest
                if unit and n<=p.curve.quantity and m.scope and (m.scope:match("/Horde$") or m.scope:match("/Alliance$")) then
                    credit=credit+n*(unit-floor(unit*5/100))
                else certain=false end
            end
        end
        -- D comparison retained only as an explicit counterfactual.
        if certain and credit>0 then b.sale=credit;b.saleModelOnly=true end
        if app.skillResale then app.skillResale.details(m,b,src) end
        if app.skillChance and app.skillAttempts then
            local begin=timer()
            m.forecast=app.skillChance.evaluate(m,app.skillAttempts.lookup,closing)
            m.forecast.ms=(timer()-begin)*1000
        end
    end
    if app.skillPolicy then
        local begin=timer()
        app.skillPolicy.attach(m,src,closing)
        m.policy.ms=(timer()-begin)*1000
    end
    return m
end
function P.job(page,goal,mode,src)
    local t={blocks=0,elapsed=0,peak=0,durations={}}
    local activeClock,blockStart
    local function timer() return t.elapsed+activeClock()-blockStart end
    t.thread=coroutine.create(function() t.result=solve(page,goal,mode,src,timer,function()
        return t.blocks>=490 or t.elapsed>=.55
    end) end)
    function t.cancel(why) t.thread=nil;t.result=nil;t.error=why or "cancelled" end
    function t.step(clock)
        if not t.thread then return true end
        local start=clock()
        activeClock,blockStart=clock,start
        if src.valid and not src.valid() then t.cancel("changed");return true end
        if not t.thread then return true end
        for i=1,128 do
            local ok,err=coroutine.resume(t.thread)
            if not ok then t.cancel(tostring(err));break end
            if not t.thread then return true end
            if coroutine.status(t.thread)=="dead" then t.thread=nil;break end
            if clock()-start>=.0013 then break end
        end
        local dt=clock()-start
        t.blocks=t.blocks+1;t.elapsed=t.elapsed+dt;t.peak=max(dt,t.peak)
        t.durations[t.blocks]=dt
        if t.elapsed>=.7 or t.thread and t.blocks>=600 then t.cancel("budget") end
        if not t.thread then
            table.sort(t.durations)
            t.p50=t.durations[math.ceil(t.blocks*.5)]
            t.p95=t.durations[math.ceil(t.blocks*.95)]
            if src.valid and not src.valid() then t.cancel("changed") end
        end
        return not t.thread
    end
    return t
end

-- This is an explicit hand-off to Client.planHybrid, not a new scan or a retry.
function P.extend(plan,ids,scope,now,log)
    local m=P.pending
    local profile=app.learningProfile()
    local sheet=m and profile and profile.pages[m.skill]
    if not sheet or m.valid and not m.valid() or plan.overview.source~="replicate" or plan.overview.build~=select(2,GetBuildInfo()) or sheet.at~=m.page.at or sheet.level~=m.start or m.scope~=scope or m.stamp~=plan.overview.at
        or now<m.at or now-m.at>600 then return nil,"overview_missing_or_stale" end
    local keys=index(plan.overview)
    for _,id in ipairs(m.scan) do
        if #ids>=29 then break end
        if not keys[id] or keys[id]~=m.prices[id].key or (plan.overview.singles or {})[id] then return nil,"overview_key_changed" end
        plan.expected[id]=keys[id]
        ids[#ids+1]=id
    end
    log(("Skill Preise | %d/%d | zurückgestellt %d"):format(#ids,#m.scan,#m.scan-#ids))
    if #ids==0 then return nil,"no_watch_targets" end
    return true
end
