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
    if a.provisional~=b.provisional then return not a.provisional end
    if a.net~=b.net then return a.net<b.net end
    if a.cash~=b.cash then return a.cash<b.cash end
    if a.ticks~=b.ticks then return a.ticks<b.ticks end
    return (a.routeKey or "")<(b.routeKey or "")
end

-- The overview establishes identity ONLY. Quotes always come from validated native detail rows.
local function index(o)
    local keys={}
    for key,v in pairs(o.items or {}) do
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
    local scope=book and app.resolveMarket(root)
    local o=root and root.overview
    local active=scope and o and o.scope==scope and o.build==select(2,GetBuildInfo()) and o.source=="replicate" and type(o.at)=="number" and o.at<=now and now-o.at<=900
    local keys=active and index(o) or {}
    local faction=UnitFactionGroup("player")
    local function read(id)
        local k=keys[id]
        local value={bags=app.bagCount(id),reserved=reserved[id] or 0,scope=scope,cache={}}
        if id==3371 and app.vendorReagents[id][faction] then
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
                for _,r in ipairs(q.rows) do
                    if not r.containsAccount and not r.containsOwner and r.ownerQuantity==0 then rows[#rows+1]=r end
                end
                table.sort(rows,function(a,b)return a.unitCopper<b.unitCopper end)
                value.at,value.source=q.updatedAt,q.source
                if #rows>0 then value.curve=app.profit.skillCurve({rows=rows,updatedAt=q.updatedAt}) end
                if not value.curve then value.reason="depth" end
            end
        end
        return value
    end
    return {read=read,scope=scope,at=now,stamp=active and o.at,money=GetMoney(),skill=skill}
end
P.inputs=inputs

-- Charge an entire route once per ingredient. Marginal costs below are differences
-- of two cumulative quotes, never a new purchase of the same low tier.
local function account(m,s)
    local cash,ticks,ah,vendor=0,0,0,0
    local incomplete,unknown=false,false
    local lines={}
    for id,n in pairs(s.buy) do
        local p=m.prices[id]
        local need=n+(s.owned[id] or 0)
        local q=price(p,n)
        local economic=price(p,need)
        local reason
        if not q or not economic then reason=p.reason or "depth" end
        if not q or p.bags==nil then incomplete=true end
        if p.bags==nil then reason="bags" end
        if not economic then unknown=true else ticks=ticks+floor(economic.consumedCopper*5+.5) end
        if q then
            cash=cash+q.cost
            ah=ah+q.auctionCopper
            vendor=vendor+q.vendorCopper
        end
        lines[id]={total=s.need[id],owned=s.owned[id],self=s.used[id],buy=n,quote=q,value=economic,reason=reason}
    end
    return {cash=cash,ticks=ticks,vendor=vendor,ah=ah,lines=lines,unpriced=incomplete,unknown=unknown}
end
local function count(t,id,n) t[id]=(t[id] or 0)+n end
local function supply(m,s,id,n,at,make,stack,depth)
    s.calls=s.calls+1
    if s.calls>256 then s.cycle=true;return end
    if s.calls%32==0 then coroutine.yield() end
    count(s.need,id,n)
    local p=m.prices[id]
    local made=min(n,s.stock[id] or 0)
    count(s.stock,id,-made)
    count(s.used,id,made)
    local owned=min(n-made,max(0,(p.bags or 0)-p.reserved-(s.owned[id] or 0)))
    count(s.owned,id,owned)
    n=n-owned-made
    local r=make and n>0 and m.providers[id]
    if r and r.skill<=at and r.grey<=at and depth<5 then
        if stack[id] then s.cycle=true
        else
            stack[id]=true
            local batches=math.ceil(n/r.outputMin)
            for _,item in ipairs(r.list) do supply(m,s,item,r.inputs[item]*batches,at,true,stack,depth+1) end
            stack[id]=nil
            s.extras[#s.extras+1]={id=r.id,at=at,crafts=batches,out=id}
            count(s.used,id,n)
            count(s.stock,id,batches*r.outputMin-n)
            s.crafts=s.crafts+batches
            n=0
        end
    end
    count(s.buy,id,n)
end
function E.evaluateRoute(m,segments,make,details)
    local s={calls=0,need={},owned={},used={},buy={},stock={},crafts=0,extras={}}
    local risk,steps,prev=0,{}, {cash=0,ticks=0}
    for _,step in ipairs(segments) do
        local r=m.recipes[step.recipe]
        for _,id in ipairs(r.list) do supply(m,s,id,r.inputs[id]*step.crafts,step.from,make,{},0) end
        if s.cycle then m.cycle=true;return nil end
        if r.outputItem then count(s.stock,r.outputItem,step.crafts*r.outputMin) end
        s.crafts=s.crafts+step.crafts
        local green=max(0,step.to-max(step.from,r.green))
        local yellow=max(0,min(step.to,r.green)-max(step.from,r.yellow))
        risk=risk+green*451+yellow
        -- Cost the final basket in search. Only the displayed route needs
        -- intermediate ledgers for its per-step cost breakdown.
        if details then
            local current=account(m,s)
            steps[#steps+1]={recipe=r.id,cash=not current.unpriced and not prev.unpriced and current.cash-prev.cash or nil,
                ticks=not current.unknown and not prev.unknown and current.ticks-prev.ticks or nil,green=green,yellow=yellow}
            prev=current
        end
    end
    if not details then prev=account(m,s) end
    prev.risk,prev.crafts,prev.remaining,prev.extras=risk,s.crafts,s.stock,s.extras
    prev.segments,prev.steps,prev.mode=segments,steps,#s.extras>0 and "make" or "buy"
    prev.provisional=prev.unpriced or (prev.unknown and m.mode~="cash")
    prev.net=m.mode=="cash" and prev.cash or m.mode=="reliable" and risk or m.mode=="few" and s.crafts or prev.ticks
    prev.funds=not prev.unpriced and m.money and max(0,prev.cash-m.money) or nil
    return prev
end

local function prepare(page,target,mode,src)
    local m={start=page.level,cap=page.maximum,target=min(target,page.maximum),goal=target,mode=mode,skill=page.skill,
        page=page,stamp=src.stamp,at=src.at,scope=src.scope,money=src.money,prices={},providers={},recipes={},rows={},rejected={},
        width=6,maxExpansions=1600,collectPrefix=true,green=true}
    -- One successful craft per point is a scenario, not a measured probability.
    m.chance=function(r,at)
        local c=D.color(r.info,at)
        if c and c~="gray" then return 1,c end
    end
    if page.level>=page.maximum then m.reason="rank";return m end
    if target<=page.level or target%1~=0 or target>450 then m.reason="target";return m end
    local eligible={}
    for i,info in ipairs(page.rows) do
        local id=info.id
        m.rows[id]=info
        local why=info.blocked or (info.learned~=true and "learning")
        if why then count(m.rejected,why,1)
        elseif info.required<m.target and (info.gray>m.start or info.output and info.units) then
            local r={info=info,id=id,skill=info.required,grey=info.gray,yellow=info.yellow,green=info.green,
                inputs=info.ingredients,points=1,list=sorted(info.ingredients),outputItem=info.units and info.output,outputMin=info.units}
            local estimate=0
            for _,item in ipairs(r.list) do
                local p=m.prices[item]
                if not p then p=src.read(item);p.cache={};p.reserved=p.reserved or 0;m.prices[item]=p end
                estimate=estimate+(E.routeCurveCost(p,r.inputs[item]) or 1e12)
            end
            r.estimate=estimate
            if r.grey>m.start then eligible[#eligible+1]=r end
            if r.outputItem and r.grey<m.target then
                local prior=m.providers[r.outputItem]
                if not prior or estimate/r.outputMin<prior.estimate/prior.outputMin then m.providers[r.outputItem]=r end
            end
        end
        if i%10==0 then coroutine.yield() end
    end
    table.sort(eligible,function(a,b)return a.estimate<b.estimate or a.estimate==b.estimate and a.id<b.id end)
    -- Keep all small sets. In large professions retain competitive choices at each skill.
    if #eligible<=20 then for _,r in ipairs(eligible) do m.recipes[r.id]=r end
    else
        m.trimmed=true
        for at=m.start,m.target-1 do
            local picked={}
            for _,r in ipairs(eligible) do
                if r.skill<=at and at<r.grey then
                    local colour=D.color(r.info,at)
                    if colour and (picked[colour] or 0)<2 then count(picked,colour,1);m.recipes[r.id]=r end
                end
            end
            if at%4==0 then coroutine.yield() end
        end
    end
    return m
end

local function solve(page,goal,mode,src)
    local m=prepare(page,goal,mode,src)
    m.missing,m.scan={},{}
    if m.reason then return m end
    local search=E.newRouteSearch(m)
    while not E.advanceRouteSearch(search) do coroutine.yield() end
    if search.error and search.error~="no_complete_route" then error(search.error) end
    m.limited,m.compared,m.expansions=search.limited,search.compared,search.expansions
    m.best,m.alt=search.best or search.prefix,search.alternative
    if not search.best then m.reason="gap" elseif m.goal>m.target then m.reason="rank" end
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
        b.steps=E.evaluateRoute(m,b.segments,b.mode=="make",true).steps
        collect(b.lines)
    end
    if m.alt then collect(m.alt.lines) end
    for _,id in ipairs(sorted(m.recipes)) do
        local other={}
        for _,item in ipairs(m.recipes[id].list) do other[item]={} end
        collect(other)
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
                local p=m.prices[id] or src.read(id)
                local unit=p.curve and p.curve.lowest
                if unit and n<=p.curve.quantity and m.scope and (m.scope:match("/Horde$") or m.scope:match("/Alliance$")) then
                    credit=credit+n*(unit-floor(unit*5/100))
                else certain=false end
            end
        end
        if certain and credit>0 then b.sale=credit end
    end
    return m
end
function P.job(page,goal,mode,src)
    local t={blocks=0,elapsed=0,peak=0}
    t.thread=coroutine.create(function() t.result=solve(page,goal,mode,src) end)
    function t.cancel() t.thread=nil;t.error="cancelled" end
    function t.step(clock)
        if not t.thread then return true end
        local start=clock()
        for i=1,128 do
            local ok,err=coroutine.resume(t.thread)
            if not ok then t.error=tostring(err);t.thread=nil;break end
            if coroutine.status(t.thread)=="dead" then t.thread=nil;break end
            if clock()-start>=.0013 then break end
        end
        local dt=clock()-start
        t.blocks=t.blocks+1;t.elapsed=t.elapsed+dt;t.peak=max(dt,t.peak)
        if t.thread and (t.blocks>=600 or t.elapsed>=.7) then t.cancel();t.error="budget" end
        return not t.thread
    end
    return t
end

-- This is an explicit hand-off to Client.planHybrid, not a new scan or a retry.
function P.extend(plan,ids,scope,now,log)
    local m=P.pending
    local profile=app.learningProfile()
    local sheet=m and profile and profile.pages[m.skill]
    if not sheet or plan.overview.source~="replicate" or plan.overview.build~=select(2,GetBuildInfo()) or sheet.at~=m.page.at or sheet.level~=m.start or m.scope~=scope or m.stamp~=plan.overview.at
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
