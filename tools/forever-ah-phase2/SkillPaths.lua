-- SPDX-License-Identifier: MIT
-- One projection and one cooperative budget for learned and optional routes.
local _,app=...
local X={}
app.skillPaths=X
local min,max,ceil,floor=math.min,math.max,math.ceil,math.floor
local function int(n) return type(n)=="number" and n>=0 and n%1==0 and n<=9007199254740991 end
local function copy(t)
    local result={}
    for k,v in pairs(t or {}) do result[k]=v end
    return result
end
local function count(t,k,n) t[k]=(t[k] or 0)+n end
local function pause(m,n)
    m.work=m.work+(n or 1)
    if m.work>=24 then m.work=0;coroutine.yield() end
end
local function cut(m,reason)
    m.limited=true
    count(m.cuts,reason,1)
end
local function spend(m)
    if m.expansions>=1600 then cut(m,"expansions");m.stop=true;return false end
    if m.sliceEnd and m.expansions>=m.sliceEnd then cut(m,"expansions");return false end
    m.expansions=m.expansions+1
    pause(m,6)
    return true
end
local kinds={trainer=true,owned=true,vendor=true,auction=true}
local function offer(m,r,a)
    local ctx=m.context
    if type(a)~="table" then return nil,"source" end
    if not kinds[a.kind] then return nil,a.kind=="drop" and "drop" or "source" end
    if r.listed~=true or r.learned~=false or r.restriction or r.blocked~="unlearned" or r.conflict then return nil,"status" end
    if a.spell~=r.id or a.skill~=m.skill or a.build~=ctx.build or not ctx.build or
        type(a.proof)~="string" or a.proof=="" or type(a.location)~="string" or a.location==""
        or not int(a.at) or not int(m.at) or a.at>m.at or m.at-a.at>600 then return nil,"evidence" end
    if a.requirementsMet~=true or not m.rankAt[a.rank] or not int(a.required) or a.required<r.required or a.required>=m.target or
        not int(a.level) or not int(ctx.level) or ctx.level<a.level or not ctx.faction or
        (a.faction~="Both" and a.faction~=ctx.faction) or not a.faction or
        a.reputationMet~=true or a.specializationMet~=true or
        (r.specialization and a.specialization~=r.specialization) then return nil,"requirements" end
    if (r.skill and a.skill~=r.skill) or a.disabled then return nil,"mapping" end
    if not int(a.fee) then return nil,"fee" end
    if a.available~=true or a.quantity~=1 or not int(a.cost) then return nil,"availability" end
    if a.kind=="trainer" then
        if a.template or a.cost~=0 or a.stock~=nil then return nil,"source" end
    else
        if not int(a.template) or a.template==0 or r.scroll~=a.template or a.usable~=true or
            a.bindingVerified~=true then return nil,"binding" end
        if a.kind=="owned" then
            local p=m.read(a.template)
            if a.cost~=0 or not int(a.value5) then return nil,"valuation" end
            if not int(p.bags) or not int(p.reserved) or p.bags<=p.reserved then return nil,"reserved" end
        else
            if not int(a.stock) or a.stock<1 or type(a.offerID)~="string" or #a.offerID==0 then return nil,"stock" end
            if a.kind=="auction" and (not m.scope or a.market~=m.scope or not m.stamp or a.at<m.stamp
                or a.tradable~=true or a.complete~=true or a.external~=true or a.basis~="single"
                or type(a.key)~="string" or not a.key:match("^"..a.template.."/[1-9]%d*/0/0$")
                or a.key~=a.requiredKey) then return nil,"auction" end
        end
    end
    local v=copy(a)
    if a.kind=="owned" then v.stock=nil;v.offerID=nil end
    v.id=r.id
    v.token=v.kind.."/"..(v.offerID or v.proof).."/"..r.id
    v.variable=(v.kind=="auction" or v.kind=="vendor") and v.fixedSupply==true
    return v
end

-- Every mutation is confined to a branch. Persistent trace nodes share only
-- sealed steps. Inventory and source balances are never shared for writing.
local sparseMaps={"stock","learn","templates","offers"}
local maps={"need","stock","used","owned","buy","learn","templates","offers"}
local function fork(s)
    local t=copy(s)
    for _,k in ipairs(maps) do t[k]=copy(s[k]) end
    return t
end
local function initial()
    local t={fee=0,purchases=0,held5=0,crafts=0,risk=0,unlockCount=0,routeKey=""}
    for _,k in ipairs(maps) do t[k]={} end
    return t
end
-- A borrowed prefix is copied only when it is actually continued. Offers
-- already fork below, including when several providers teach the same spell.
local function acquire(m,s,r,at,visit,borrowed)
    if r.info.learned or s.learn[r.id] then visit(borrowed and fork(s) or s);return end
    for _,a in ipairs(r.offers) do
        if m.stop then return end
        if m.sliceEnd and m.expansions>=m.sliceEnd then cut(m,"expansions");return end
        pause(m)
        local ok=at>=a.required and at>=m.rankAt[a.rank]
        if ok and a.kind=="owned" then
            local p=m.prices[a.template]
            ok=p.bags-p.reserved>(s.templates[a.template] or 0)+(s.owned[a.template] or 0)
        elseif ok and a.stock then ok=(s.offers[a.offerID] or 0)<a.stock end
        if ok then
            m.stage.unlocks=m.stage.unlocks+1
            local t=fork(s)
            t.learn[r.id]=a
            t.unlockCount=t.unlockCount+1
            if a.kind=="owned" then
                count(t.templates,a.template,1)
                t.held5=t.held5+a.value5
            elseif a.stock then count(t.offers,a.offerID,1) end
            t.purchases=t.purchases+a.cost
            t.fee=t.fee+a.fee
            t.routeKey=t.routeKey.."+"..a.token
            t.trace={prior=t.trace,learn=a,at=at}
            visit(t)
        end
    end
end
local function materials(m,s,r,at,batches,stack,depth,visit)
    -- Enumerate direct purchase and the possible number of grey crafts,
    -- including partial self-supply and distinct producers of one item.
    local function take(t,i)
        if m.stop then return end
        if i>#r.list then visit(t);return end
        pause(m,2)
        local id=r.list[i]
        local n=r.inputs[id]*batches
        local p=m.prices[id]
        count(t.need,id,n)
        local fromShelf=min(n,t.stock[id] or 0)
        -- Keep a second feasible choice: replace a necessary intermediate
        -- from freshly priced supply, retaining the already produced output.
        if m.mode=="profit" and fromShelf>0 and not m.seeding and not t.skipShelf and
            p.floor and p.floor>0 and p.curve and p.curve.lowest<p.floor and
            (p.bags or 0)<=p.reserved+(t.owned[id] or 0) and spend(m) then
            local alt=fork(t)
            count(alt.need,id,-n)
            alt.routeKey=alt.routeKey..'b'..id..'x'..n
            alt.skipShelf=true
            take(alt,i)
        end
        local replacing=t.skipShelf
        if replacing then fromShelf=0;t.skipShelf=nil end
        count(t.stock,id,-fromShelf);count(t.used,id,fromShelf)
        local owned=min(n-fromShelf,max(0,(p.bags or 0)-p.reserved-(t.owned[id] or 0)-(t.templates[id] or 0)))
        count(t.owned,id,owned)
        local left=n-fromShelf-owned
        local makers=not replacing and not m.seeding and m.providers[id]
        -- Same direct branch without allocating the recursive closure.
        if left==0 or not makers then
            if not m.stop then count(t.buy,id,left);take(t,i+1) end
            return
        end
        local function produce(v,missing,k)
            if m.stop then return end
            -- In bounded mode always consider the direct purchase first.
            if m.sliceEnd and missing>0 and makers and not stack[id] then
                local direct=fork(v)
                count(direct.buy,id,missing)
                take(direct,i+1)
            end
            if missing>0 and makers then
                if stack[id] then m.cycle=true;return end
                if depth>=5 then cut(m,"depth")
                else
                    for j=k,#makers do
                        local maker=makers[j]
                        pause(m)
                        if maker.grey<=at and maker.skill<=at then
                            local nextStack=copy(stack);nextStack[id]=true
                            for b=1,ceil(missing/maker.outputMin) do
                                if not spend(m) then return end
                                acquire(m,fork(v),maker,at,function(w)
                                    materials(m,w,maker,at,b,nextStack,depth+1,function(u)
                                        local produced=maker.outputMin*b
                                        count(u.stock,id,max(0,produced-missing))
                                        count(u.used,id,min(missing,produced))
                                        u.crafts=u.crafts+b
                                        u.trace={prior=u.trace,extra=maker.id,at=at,crafts=b,out=id}
                                        u.routeKey=u.routeKey.."m"..maker.id.."x"..b
                                        produce(u,max(0,missing-produced),j+1)
                                    end)
                                end)
                            end
                        end
                    end
                end
            end
            if m.sliceEnd and missing>0 and makers then return end
            count(v.buy,id,missing)
            take(v,i+1)
        end
        produce(t,left,1)
    end
    take(s,1)
end

-- Use the very same access checks, template accounting and grey subcrafts
-- for a single stochastic action. Only persistent balances cross decisions.
X.origin=initial
function X.branches(ctx,prior,r,at,visit)
    local s=initial()
    for _,k in ipairs({"owned","stock","templates","offers","learn"}) do s[k]=copy(prior[k]) end
    acquire(ctx,s,r,at,function(t)
        materials(ctx,t,r,at,1,{},0,visit)
    end)
end

local function better(a,b)
    if not b then return true end
    return app.skillEngine.routeBetter(a,b)
end
local function evaluate(m,s,r,at)
    if r.outputItem then count(s.stock,r.outputItem,r.outputMin) else s.noProduct=true end
    s.crafts=s.crafts+1
    local c=app.skillData.color(r.info,at)
    s.risk=s.risk+(c=="green" and 451 or c=="yellow" and 1 or 0)
    local q=m.account(m,s)
    local tuition=0
    for _,step in ipairs(m.rankEvents) do
        if step.confirmed and step.at<=at then tuition=tuition+step.cost end
    end
    q.tuition=tuition
    q.material5=q.ticks
    q.once5=(s.purchases+s.fee+tuition)*5+s.held5
    q.ticks=q.ticks+q.once5
    q.cash=q.cash+s.purchases+s.fee+tuition
    q.learning,q.acquisition,q.crafts,q.risk=s.fee,s.purchases,s.crafts,s.risk
    q.unknown=q.unknown or q.unpriced
    q.capital=not q.unpriced and q.cash or nil
    q.funds=q.capital and m.money and max(0,q.capital-m.money) or nil
    q.provisional=q.unpriced or (q.unknown and m.mode~="cash")
    q.priority=m.mode=="reliable" and s.risk or m.mode=="few" and s.crafts or 0
    q.net=m.mode=="cash" and q.cash or m.mode=="reliable" and s.risk or m.mode=="few" and s.crafts or q.ticks
    q.remaining,q.learn=s.stock,s.learn
    q.noProduct=s.noProduct
    if m.mode=="profit" then
        local e=app.skillResale
        e.close(m,q,s)
        if q.resale.open then m.openValue=true end
    end
    q.unlockCount=s.unlockCount
    q.target,q.start=at+1,m.start
    s.routeKey=s.routeKey.."/"..r.id
    q.routeKey=s.routeKey
    s.trace={prior=s.trace,recipe=r.id,at=at,cash=q.capital,ticks=not q.unknown and q.ticks or nil,color=c}
    s.quote=q;q.trace=s.trace
    return q
end

local function describe(q,m)
    if not q or q.segments then return end
    local path={}
    local node=q.trace
    while node do path[#path+1]=node;node=node.prior end
    q.segments,q.steps,q.extras,q.events,q.order={},{},{},{},{}
    local cash,ticks=0,0
    local split=false
    for j=#path,1,-1 do
        local p=path[j]
            pause(m)
        if p.learn or p.extra then q.order[#q.order+1]=p end
        if p.learn then q.events[#q.events+1]=p
        elseif p.extra then
            q.extras[#q.extras+1]={id=p.extra,at=p.at,crafts=p.crafts,out=p.out}
            split=true
        else
            local last=q.segments[#q.segments]
            if split or not last or last.recipe~=p.recipe then
                q.segments[#q.segments+1]={recipe=p.recipe,from=p.at,to=p.at+1,crafts=1}
                q.order[#q.order+1]=q.segments[#q.segments]
                q.steps[#q.steps+1]={recipe=p.recipe,startCash=cash,startTicks=ticks,yellow=0,green=0}
            else last.to=p.at+1;last.crafts=last.crafts+1 end
            split=false
            local step=q.steps[#q.steps]
            local color=p.color or 'unknown'
            step[color]=(step[color] or 0)+1
            step.cash=p.cash and step.startCash and p.cash-step.startCash or nil
            step.ticks=p.ticks and step.startTicks and p.ticks-step.startTicks or nil
            cash,ticks=p.cash,p.ticks
        end
    end
end

local function record(m,s,q)
    if q.funds==0 and (not m.funded or q.target>m.funded.target or q.target==m.funded.target and better(q,m.funded)) then m.funded=q end
    if q.target<m.target then
        local p=m.prefix
        if not p or q.target>p.target or q.target==p.target and better(q,p) then m.prefix=q end
        return
    end
    -- Equal recipe strings alone do not prove equal acquisition, inventory or capital.
    -- Compare every terminal quote immediately, including the protected seed.
    if m.reference and m.reference.routeKey==q.routeKey and not better(q,m.reference) then return end
    if m.mode=="profit" and q.funds==0 and not q.unknown and not q.resale.open then
        local v=m.materialRoute
        if not v or q.ticks<v.ticks or q.ticks==v.ticks and better(q,v) then m.materialRoute=q end
    end
    m.first=m.first or m.expansions
    m.firstTime=m.firstTime or m.timer()
    m.compared=m.compared+1
    if q.provisional or q.resale and q.resale.open then m.hasGap=true end
    if better(q,m.best) then m.alt=m.best;m.best=q
    elseif q.routeKey~=m.best.routeKey and better(q,m.alt) then m.alt=q end
    if q.funds==0 and better(q,m.affordable) then m.affordable=q end
    local field=s.unlockCount==0 and "baseline" or "newRoute"
    if better(q,m[field]) then m[field]=q end
    if m.hasUnlocks then m.final[#m.final+1]={learn=q.learn,cash=q.capital or q.cash,ticks=m.mode=="profit" and q.net or q.ticks,unpriced=q.unpriced,unknown=q.unknown} end
end
local function thresholds(m,closing)
    m.limits={}
    if not m.newRoute then return end
    local cash=m.mode=="cash"
    for _,id in ipairs(app.skillPlan.ids(m.newRoute.learn)) do
        for _,a in ipairs(m.choices[id]) do
        if a.variable then
            local limit={id=id,source=a.location,token=a.token,price=a.cost,cash=cash}
            m.limits[#m.limits+1]=limit
            local without,competitor,with,baseCash,matchedCash
            for _,q in ipairs(m.final) do
                pause(m)
                m.comparisons=m.comparisons+1
                if m.comparisons%128==0 and closing and closing() then
                    m.limits={};cut(m,"time");return
                end
                local doc=q.learn[id]
                if not q.unpriced and (cash or not q.unknown) then
                    local cost=cash and q.cash*5 or q.ticks
                    if not doc then without=min(without or math.huge,cost) end
                    if doc and a.token==doc.token then
                        local net,paid=cost-5*a.cost,q.cash-a.cost
                        if not with or net<with or net==with and paid<matchedCash then
                            with,matchedCash=net,paid
                        end
                        baseCash=min(baseCash or math.huge,paid)
                    elseif not competitor or cost<competitor then
                        competitor=cost
                        limit.other=doc
                    end
                end
            end
            limit.reachable=with~=nil
            limit.total5=with and with+5*a.cost
            limit.estimated=m.limited or m.hasGap
            if baseCash and m.money and not m.shared[a.template] then
                limit.budget=m.money-baseCash
                limit.samePath=m.money-matchedCash
            end
            if with and not m.shared[a.template] and not m.hasGap then
                if without then
                    limit.delta5=without-with
                    if limit.delta5>0 then limit.strict=ceil(limit.delta5/5)-1 end
                else limit.open=true end
                if competitor then
                    limit.competitor5=competitor-with
                    if limit.competitor5>0 then limit.bid=ceil(limit.competitor5/5)-1 end
                end
            else limit.open=true end
        elseif a.kind=="vendor" or a.kind=="auction" then m.noFixedPrice=true end
        end
    end
end
local function stateKey(m,s)
    -- Only merge equal future inventories, source commitments and accrued
    -- balances. Two equal skill levels alone tell nothing about continuation.
    local parts={s.risk,s.crafts,s.fee,s.purchases,s.held5,s.noProduct and 1 or 0}
    -- Every ingredient has a need entry. Reuse its order for the four
    -- balances instead of allocating and sorting four equivalent key lists.
    for _,id in ipairs(app.skillPlan.ids(s.need)) do
        parts[#parts+1]=id
        parts[#parts+1]=s.need[id]
        parts[#parts+1]=s.used[id]
        parts[#parts+1]=s.owned[id]
        parts[#parts+1]=s.buy[id]
        pause(m)
    end
    for _,k in ipairs(sparseMaps) do
        local map=s[k]
        parts[#parts+1]=k
        for _,id in ipairs(app.skillPlan.ids(map)) do
            local value=k=="learn" and map[id].token or map[id]
            if type(value)=="string" then value=#value..":"..value end
            parts[#parts+1]=id.."="..value
        end
        pause(m)
    end
    return table.concat(parts,";")
end
local function project(m,page,src)
    local ids=app.skillPlan.ids
    local function read(id)
        local p=m.prices[id]
        if p then return p end
        p=copy(src.read(id))
        p.cache={};p.reserved=p.reserved or 0
        if p.vendor then p.vendor=copy(p.vendor) end
        if p.curve then
            local curve=copy(p.curve)
            curve.tiers={}
            for i,t in ipairs(p.curve.tiers) do curve.tiers[i]=copy(t);pause(m) end
            p.curve=curve
        end
        if app.skillResale then app.skillResale.prepare(p,id,m,src) end
        m.prices[id]=p
        return p
    end
    m.read=read
    local possible,request={},{}
    for _,info in ipairs(page.rows) do
        pause(m,3)
        m.rows[info.id]=info
        local why=info.restriction or info.blocked
        if src.access and src.access.visit and src.access.visit.kind=="trainer" then
            local o=src.access.visit.bySpell and src.access.visit.bySpell[info.id]
            local v=src.access.visit
            if o and not v.error and o.skill==m.skill then
                m.sources[info.id]={row=o,location=v.location.." #"..v.npc.." · "..v.zone,at=v.at,kind="trainer"}
            end
        end
        local hints=src.access and src.access.hints
        local prior=hints and hints.trainer
        local hint=prior and hints.bySpell and hints.bySpell[info.id]
        if hint and not m.sources[info.id] and hint.skill==m.skill then
            m.sources[info.id]={row=hint,location=prior.location.." / "..prior.zone,kind="trainer",at=prior.at,historical=true}
        end
        if type(info.learned)~="boolean" then why="unknown"
        elseif info.learned==false and not why then why="status" end
        if (not why or why=="unlearned") and info.required and info.gray and info.yellow and info.green and
            info.required<m.target and (info.gray>m.start or info.output and info.units) then
            local choices={}
            if info.learned==false then
                local tokens={}
                local options=(src.evidence or {})[info.id] or {}
                if app.skillAccess and src.access then
                    options=app.skillAccess.options(m,info,src,options)
                end
                for _,a in ipairs(options) do
                    local v,reason=offer(m,info,a)
                    if v then
                        if tokens[v.token] then why="duplicate";choices={};break end
                        tokens[v.token]=true;choices[#choices+1]=v
                    else why=reason end
                    pause(m)
                end
                table.sort(choices,function(a,b)return a.token<b.token end)
                if #choices>0 then why=nil;m.hasUnlocks=true
                elseif why=="unlearned" and m.gaps[info.id] then why=m.gaps[info.id] end
            end
            if not why then
                local r={info=info,id=info.id,skill=info.required,grey=info.gray,green=info.green,yellow=info.yellow,
                    inputs=copy(info.ingredients),list=ids(info.ingredients),outputItem=info.units and info.output,
                    outputMin=info.units,offers=choices,estimate=0}
                possible[#possible+1]=r
                if r.grey>m.start then for _,item in ipairs(r.list) do request[item]=true end end
            elseif info.gray>m.start then
                m.open[info.id]=why
            end
        end
        if why then count(m.rejected,why,1) end
    end
    table.sort(possible,function(a,b)return a.id<b.id end)
    for pass=1,5 do
        local more=false
        for _,r in ipairs(possible) do
            if r.outputItem and request[r.outputItem] and r.grey<m.target then
                for _,id in ipairs(r.list) do if not request[id] then request[id]=true;more=true end end
            end
            pause(m)
        end
        if not more then break end
        if pass==5 then cut(m,"depth") end
    end
    for _,r in ipairs(possible) do
        if r.grey>m.start or request[r.outputItem] then
            if r.outputItem then read(r.outputItem) end
            for _,id in ipairs(r.list) do
                local p=read(id)
                r.estimate=r.estimate+(app.skillEngine.routeCurveCost(p,r.inputs[id]) or 1e12)
                pause(m,4)
            end
            if r.grey>m.start then
                m.recipes[r.id]=r;m.ordered[#m.ordered+1]=r
            end
            if r.outputItem and request[r.outputItem] and r.grey<m.target then
                local list=m.providers[r.outputItem] or {}
                list[#list+1]=r;m.providers[r.outputItem]=list
            end
            -- Material quotes and purchase documents have no common lot ID.
            -- Do not promise the same unit twice or consume a reserved template.
            m.choices[r.id]=r.offers
            for j=#r.offers,1,-1 do
                local a=r.offers[j]
                if a.template and request[a.template] then
                    m.open[r.id]="shared";m.hasGap=true;table.remove(r.offers,j)
                elseif a.template then
                    if m.templateUse[a.template] and m.templateUse[a.template]~=r.id then
                        m.shared[a.template]=true
                    end
                    m.templateUse[a.template]=r.id
                end
            end
        end
        pause(m)
    end
    table.sort(m.ordered,function(a,b)
        if a.estimate~=b.estimate then return a.estimate<b.estimate end
        return a.id<b.id
    end)
    m.read=nil
    m.requiredItems=request
end

-- Interval cover: direct procurement is always a structural branch (its
-- price may be unknown). A learned step never removes another learned
-- step. Cover each reachable interval before exploring optional unlocks.
local function protect(m)
    local s=initial()
    m.seeding=true
    local at=m.start
    while at<m.target do
        local chosen,finish,score
        for _,r in ipairs(m.ordered) do
            if r.info.learned and r.skill<=at and at<r.grey then
                local untilAt=min(m.target,r.grey)
                local cost=0
                for _,id in ipairs(r.list) do
                    local p=m.prices[id]
                    local units=r.inputs[id]*(untilAt-at)
                    local free=max(0,(p.bags or 0)-p.reserved-(s.owned[id] or 0))
                    cost=cost+(app.skillEngine.routeCurveCost(p,max(0,units-free)) or 1e12)
                end
                if not chosen or untilAt>finish or untilAt==finish and cost<score then
                    chosen,finish,score=r,untilAt,cost
                end
            end
            pause(m)
        end
        if not chosen then break end
        while at<finish do
            if not spend(m) then break end
            s=fork(s)
            materials(m,s,chosen,at,1,{},0,function(t)
                local q=evaluate(m,t,chosen,at)
                record(m,t,q)
                m.reference=q
            end)
            at=at+1
        end
        if m.stop then break end
    end
    m.seeding=nil
    m.seedWork=m.expansions
end

function X.search(m,page,src,account,timer,closing)
    m.timer=timer or function()return 0 end
    m.stages,m.discarded,m.maxChoices,m.merged={},0,0,0
    m.schema,m.work,m.expansions,m.compared=2,0,0,0
    m.open,m.cuts,m.ordered,m.final,m.shared,m.templateUse={},{},{},{},{},{}
    m.choices={}
    m.context={level=src.level,faction=src.faction,build=src.build}
    m.account=account
    project(m,page,src)
    protect(m)
    local bounded=false
    local front={initial()}
    for at=m.start,m.target-1 do
        if #front==0 or m.stop then break end
        local candidates={}
        for _,r in ipairs(m.ordered) do
            if r.skill<=at and at<r.grey then candidates[#candidates+1]=r end
            pause(m)
        end
        local before=m.expansions
        local quota=max(1,floor((1600-before)/(m.target-at)))
        local fan,unlock=0,0
        for _,r in ipairs(candidates) do
            local choices=0
            for _,a in ipairs(r.offers) do
                if at>=a.required and at>=m.rankAt[a.rank] then choices=choices+1 end
            end
            unlock=unlock+choices
            fan=fan+max(1,choices)
            for _,id in ipairs(r.list) do if m.providers[id] then fan=fan+#m.providers[id] end end
        end
        local prioritize=bounded or #front*fan>quota
        local stage={attempts=0,unlocks=0,at=at,incoming=#front,recipes=#candidates,offers=unlock,generated=0,merged=0,quota=quota}
        m.stage=stage
        m.maxChoices=max(m.maxChoices,#candidates)
        m.stages[#m.stages+1]=stage
        local byKey,nextList={},{}
        local function push(t,r)
            if not spend(m) then return end
            stage.generated=stage.generated+1
            local q=evaluate(m,t,r,at)
            record(m,t,q)
            if at+1==m.target then return end
            local key=stateKey(m,t)
            if not byKey[key] then nextList[#nextList+1]=key;byKey[key]=t
            else
                stage.merged=stage.merged+1
                if better(q,byKey[key].quote) then byKey[key]=t end
            end
        end
        m.sliceEnd=before+quota
        -- Round-robin across prefixes. Preserve a learned-only contender
        -- whenever narrowing is necessary. Never charge the budget per offer.
        if prioritize then
            for i,s in ipairs(front) do
                if s.unlockCount==0 then front[1],front[i]=front[i],front[1];break end
            end
            local first
            for i,r in ipairs(candidates) do if r.info.learned then first=i;break end end
            if first and first>1 then table.insert(candidates,1,table.remove(candidates,first)) end
            if first and m.hasUnlocks then
                for i,r in ipairs(candidates) do
                    if not r.info.learned and r.offers[1] and r.offers[1].required<=at then
                        if i>2 then table.insert(candidates,2,table.remove(candidates,i)) end
                        break
                    end
                end
            end
        end
        for _,r in ipairs(candidates) do
            for _,prev in ipairs(front) do
                if m.expansions-before>=quota then cut(m,"expansions");break end
                stage.attempts=stage.attempts+1
                acquire(m,prev,r,at,function(s)
                    materials(m,s,r,at,1,{},0,function(t)push(t,r)end)
                end,true)
                if m.stop then break end
                pause(m,2)
            end
            if m.stop then break end
            if m.expansions-before>=quota and r~=candidates[#candidates] then cut(m,"expansions");break end
        end
        front={}
        for _,k in ipairs(nextList) do front[#front+1]=byKey[k] end
        stage.work=m.expansions-before
        m.merged=m.merged+stage.merged
        if at+1<m.target and (#front*fan>floor((1600-m.expansions)/(m.target-at-1)) or stage.work>=quota) then bounded=true end
        if bounded and #front>6 then
            stage.trim=#front-6
            m.discarded=m.discarded+stage.trim
            cut(m,"width")
            table.sort(front,function(a,b)return better(a.quote,b.quote) end)
            local learned,extra
            for _,s in ipairs(front) do
                if s.unlockCount==0 then learned=learned or s else extra=extra or s end
            end
            if m.hasUnlocks and (m.mode=="cash" or m.mode=="value") then
                -- Keep distinct viable unlocks with low continuation costs.
                -- This only ranks the beam, never the final account.
                local picks,seen={},{}
                for _,s in ipairs(front) do
                    local q=s.quote
                    local last=m.recipes[s.trace.recipe]
                    local span=min(last.grey,m.target)-at-1
                    if not q.provisional and span>0 and s.learn[last.id] and not seen[last.id] then
                        seen[last.id]=true
                        local basis=m.mode=="cash" and q.cash or q.ticks/5
                        picks[#picks+1]={s=s,id=last.id,score=(basis+span*last.estimate)/(at+1-m.start+span)}
                    end
                    pause(m)
                end
                table.sort(picks,function(a,b)
                    if a.score~=b.score then return a.score<b.score end
                    return a.id<b.id
                end)
                for j=1,min(3,#picks) do
                    for i,s in ipairs(front) do
                        if s==picks[j].s then
                            if i>j+1 then front[j+1],front[i]=front[i],front[j+1] end
                            break
                        end
                    end
                end
            end
            -- Keep one liquidity hedge without widening the beam. A cheap
            -- economic prefix can consume the wallet before the final step.
            local liquid,economic,material
            if m.mode=="profit" then
                for _,s in ipairs(front) do
                    local cost=s.quote.capital
                    -- A fixed-price commitment can fall away on the next step
                    -- (e.g. the NPC exit overtakes a limited auction tier).
                    if s.quote.funds==0 and not s.quote.unknown and not s.quote.resale.open
                        and (not material or s.quote.ticks<material.quote.ticks) then material=s end
                    if cost and (not liquid or cost<liquid.quote.capital) then liquid=s end
                    -- Preserve one fully priced economic alternative even if its
                    -- prefix exceeds the wallet. Some goals have no funded route.
                    if cost and not s.quote.resale.open and (not economic or s.quote.net<economic.quote.net) then economic=s end
                end
            end
            for i=7,#front do front[i]=nil end
            local function retain(s,index)
                if not s then return end
                for _,old in ipairs(front) do if old==s then return end end
                front[index]=s
            end
            retain(learned,6);retain(extra,5);retain(liquid,4)
            -- Do not overwrite a funded low-consumption prefix with an
            -- unaffordable sale model. Reuse an existing slot, never widen.
            retain(economic,material==front[3] and 5 or 3)
        end
        stage.kept=#front
        coroutine.yield()
        if closing and closing() and at+1<m.target then cut(m,"time");break end
    end
    m.stage=nil
    m.bounded=bounded or m.limited
    m.searchWork=m.expansions-m.seedWork
    m.timer=nil
    m.comparisons=0
    thresholds(m,closing)
    m.final,m.account=nil,nil
    if not m.best then m.best=m.prefix;m.reason=m.limited and "limited" or "gap"
    elseif m.goal>m.target then m.reason="rank" end
    m.complete=m.best~=nil and m.best.target==m.goal
    m.optimal=m.mode~="profit" and m.complete and not m.limited and not m.hasGap and not m.best.provisional
    describe(m.best,m);describe(m.alt,m);describe(m.baseline,m);describe(m.newRoute,m);describe(m.affordable,m);describe(m.funded,m)
end
