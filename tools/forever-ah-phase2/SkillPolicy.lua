-- SPDX-License-Identifier: MIT
-- Stochastic shortest paths on the same sealed inputs as SkillPaths.
-- No price lookups, timers, account writes or random sampling.
local _,app=...
local S,X={},app.skillPaths
app.skillPolicy=S
local min,max,ceil,abs=math.min,math.max,math.ceil,math.abs
local function finite(n) return type(n)=="number" and n==n and abs(n)<math.huge end
local function copy(t)
    local r={}
    for k,v in pairs(t or {}) do r[k]=v end
    return r
end
local function inc(t,k,v) t[k]=(t[k] or 0)+v end
local function ids(t) return app.skillPlan.ids(t) end
local function key(parts,t)
    for _,k in ipairs(ids(t)) do
        local v=t[k]
        if v~=0 then
            local x=type(v)=="table" and v.token or tostring(v)
            parts[#parts+1]=k.."="..#x..":"..x
        end
    end
    parts[#parts+1]="/"
end
local function identity(level,s)
    local parts={level}
    for _,k in ipairs({"owned","stock","learn","templates","offers","ah","packs","spare","basis"}) do
        key(parts,s[k])
    end
    return table.concat(parts,";")
end

-- Contract for a versioned, reviewed provider. No live rule registered.
function S.scenario(p)
    if not finite(p) or p<0 or p>1 then return end
    return {grade="C",explicit=true,source="what_if",scope="iid_+1",assumption=p,
        distribution=function() return {[0]=1-p,[1]=p} end}
end
local function authorized(m,q)
    if type(q)~="table" or type(q.distribution)~="function" or type(q.source)~="string" or
        q.source=="" or type(q.scope)~="string" or q.scope=="" then return false end
    if q.grade=="C" then return q.explicit==true end
    if not m.context.build or m.context.build~=q.build or q.reviewed~=true or
        type(q.matches)~="function" or type(q.proof)~="string" or q.proof=="" then return false end
    if q.grade=="A" then return true end
    return q.grade=="B" and q.independent==true and finite(q.n) and q.n%1==0 and q.n>=40
        and finite(q.lo) and finite(q.hi) and q.lo>=0 and q.hi<=1 and q.hi>q.lo
        and q.hi-q.lo<=.25 and type(q.method)=="string" and q.method~=""
end
local function distribution(m,q,r,at)
    if q.grade~="C" and not q.matches(m,r.info,at) then return end
    local d=q.distribution(r.id,at,r.info,m)
    if type(d)~="table" then return end
    local sum,n=0,0
    for g,p in pairs(d) do
        if not finite(g) or g<0 or g>450 or g%1~=0 or not finite(p) or p<0 or p>1 then return end
        sum=sum+p;if p>0 then n=n+1 end
    end
    if abs(sum-1)>1e-12 or n>16 then return end
    local z=d[0] or 0
    if q.grade=="B" and (1-z<q.lo or 1-z>q.hi) then return end
    local list={zero=z}
    for _,g in ipairs(ids(d)) do
        if d[g]>0 then list[#list+1]={gain=g,p=d[g]/sum} end
    end
    -- Optional conditional yield law. Only an explicit/qualified provider
    -- may replace the guaranteed minimum. Split before evaluating any tier.
    if m.mode=="profit" and q.yields and r.outputItem then
        local joint={}
        for _,e in ipairs(list) do
            local ys=q.yields(r.id,at,e.gain)
            if type(ys)~="table" then return end
            local total=0
            for units,p in pairs(ys) do
                if not finite(units) or units%1~=0 or units<r.outputMin or units>(r.info.maxUnits or r.outputMin)
                    or not finite(p) or p<=0 or #joint>=16 then return end
                total=total+p
                joint[#joint+1]={gain=e.gain,p=e.p*p,units=units}
            end
            if abs(total-1)>1e-12 then return end
        end
        list=joint
    end
    list.zero=z/sum
    return list
end

-- Equality for a fixed number of successes with repeatable linear terms.
-- No inventory, tiers or alternative continuation may be folded into this ratio.
function S.threshold(base,unit,fee,successes)
    if not finite(base) or not finite(unit) or not finite(fee) or not finite(successes)
        or successes%1~=0 or successes<1 or unit<=0 or fee<0 or base<=fee then return end
    local p=successes*unit/(base-fee)
    if finite(p) then return p end
end
local function marginal(p,n,qty)
    if qty==0 then return 0 end
    if not p.curve or p.curve.quantity<n+qty then return end
    local f=app.profit.skillQuote
    return f(p.curve,nil,n+qty).cost-f(p.curve,nil,n).cost
end

-- Replacement ledger (not an order): value units including bags once,
-- priced at successive tiers or a comparable fraction of a pack.
local function replacement(p,used,qty)
    local v,c=p.vendor,p.curve
    if not v then return marginal(p,used,qty),used+qty end
    local unit=v.packCopper/v.packQuantity
    if not c and v.unlimited then return qty*unit,0 end
    if not p.policySplit then
        local lo,hi=0,c and #c.tiers or 0
        while lo<hi do
            local mid=ceil((lo+hi)/2)
            if c.tiers[mid].unit>unit then hi=mid-1 else lo=mid end
        end
        p.policySplit=lo>0 and c.tiers[lo].quantity or 0
    end
    local split=p.policySplit
    local packs=v.unlimited and math.huge or v.stockPacks*v.packQuantity
    local function total(x)
        local supply=min(max(0,x-split),packs)
        local price=marginal(p,0,x-supply)
        return price and price+unit*supply
    end
    local before,after=total(used),total(used+qty)
    return before and after and after-before,v.unlimited and min(split,used+qty) or used+qty
end
local function abort(c,why)
    c.reason=why
    error(c,0)
end
local function step(c,n)
    c.ops=c.ops+(n or 1)
    if c.ops>=20 then
        c.ops=0
        if c.closing and c.closing() then abort(c,"budget") end
        coroutine.yield()
    end
end
local function spend(c)
    if c.expansions>=1600 or c.stop then abort(c,"expansions") end
    c.expansions=c.expansions+1
    step(c,8)
end
local function reject(c,k)
    inc(c.out.reject,k,1)
    c.out.discarded=c.out.discarded+1
end
local function split(c,node,r,b,dist,visit)
    local m,prior=c.m,node.s
    local items=ids(b.buy)
    local tuition,cap=0,m.cap
    for _,rank in ipairs(m.rankEvents) do
        if rank.confirmed and rank.at<=node.level then
            cap=rank.to
            if rank.to>node.rank then tuition=tuition+rank.cost end
        end
    end
    local base=b.fee+b.purchases+tuition
    local s={owned=b.owned,stock=b.stock,learn=b.learn,offers=b.offers,templates=b.templates,
        ah=copy(prior.ah),packs=copy(prior.packs),spare=copy(prior.spare),basis=copy(prior.basis)}
    if r.outputItem and m.requiredItems[r.outputItem] and m.mode~="profit" then inc(s.stock,r.outputItem,r.outputMin) end
    local demand,bought,paidAH,paidPacks={},{},{},{}
    local function buy(i,cash,value)
        if i>#items then
            spend(c)
            if not value and (m.mode=="value" or m.mode=="profit") then reject(c,"valuation");return end
            local a={id=r.id,cash=cash,value=value,fee=base,rank=tuition,training=b.fee,template=b.purchases,
                document=not prior.learn[r.id] and b.learn[r.id] or nil,
                actions=1+b.crafts,fail=dist.zero,need=copy(demand),units=copy(bought),
                ah=copy(paidAH),packs=copy(paidPacks),unlock=b.routeKey,arcs={},cap=cap}
            visit(s,a)
            return
        end
        step(c,3)
        local id=items[i]
        local p=m.prices[id]
        if not p.bags then reject(c,"bags");return end
        if p.vendorState=="reference" and c.out.grade~="C" then reject(c,"provisional");return end
        local vendor=p.vendor
        local amount=b.buy[id]
        local need=amount+(b.owned[id] or 0)-(prior.owned[id] or 0)
        demand[id]=need
        local cost,index=replacement(p,prior.basis[id] or 0,need)
        if m.mode=="profit" and amount<need and p.floor then
            local boughtValue=replacement(p,prior.basis[id] or 0,amount)
            local bound
            cost,bound=app.skillResale.basis(p,need-amount,amount,cost,boughtValue)
            if bound then reject(c,"valuation");return end
        end
        s.basis[id]=index
        local rest=(prior.spare[id] or 0)-amount
        local size=vendor and vendor.packQuantity or 1
        local spent,ordered=prior.ah[id] or 0,prior.packs[id] or 0
        local lower=vendor and max(0,ceil((-rest-(p.curve and p.curve.quantity or 0)+spent)/size)) or 0
        local upper=vendor and min(max(0,ceil(-rest/size)),vendor.unlimited and math.huge or vendor.stockPacks-ordered) or 0
        local offered=false
        for count=lower,upper do
            local take=max(0,-rest-count*size)
            local quote=marginal(p,spent,take)
            if quote then
                offered=true
                s.ah[id]=spent+take
                s.spare[id]=rest+take+count*size
                if vendor and not vendor.unlimited then s.packs[id]=ordered+count end
                bought[id],paidAH[id],paidPacks[id]=take+count*size,take,count
                buy(i+1,cash+quote+(count>0 and count*vendor.packCopper or 0),value and cost and value+cost)
            end
        end
        if not offered then reject(c,"supply") end
    end
    buy(1,base,base+b.held5/5)
end

local function graph(c,q)
    local m,out=c.m,c.out
    local levels,seen,queue={},{},{}
    local function intern(level,rank,s)
        local k=rank.."|"..identity(level,s)
        local node=seen[k]
        if node then out.hits=out.hits+1;return node end
        if #queue>=1600 then abort(c,"states") end
        local frozen=copy(s)
        for _,id in ipairs({"ah","packs","spare","basis"}) do frozen[id]=copy(s[id]) end
        local group=levels[level] or {}
        node={s=frozen,level=level,rank=rank,no=#queue+1,choices={},loss=0}
        queue[#queue+1]=node
        seen[k]=node
        levels[level]=group
        group[#group+1]=node
        out.states=#queue
        return node
    end
    local first=X.origin()
    first.ah,first.packs,first.spare,first.basis={},{},{},{}
    local root=intern(m.start,m.cap,first)
    local i=1
    while i<=#queue do
        local node=queue[i]
        i=i+1
        for _,r in ipairs(m.ordered) do
            step(c)
            if r.skill<=node.level and node.level<r.grey then
                local d=distribution(m,q,r,node.level)
                if not d then reject(c,"unknown")
                elseif d.zero>=1 then reject(c,"blocked")
                elseif 1-d.zero<1e-8 then abort(c,"precision")
                else
                    local made=false
                    X.branches(c,node.s,r,node.level,function(b)
                        made=true
                        split(c,node,r,b,d,function(s,a)
                            local profit=m.mode=="profit"
                            if profit and not r.outputItem then reject(c,"output");return end
                            a.self=0
                            local proceeds,penalty,deposit=0,0,0
                            for _,e in ipairs(d) do
                                step(c,4)
                                local nextLevel=min(node.level+e.gain,a.cap,m.goal)
                                if profit then
                                    s.stock=copy(b.stock)
                                    inc(s.stock,r.outputItem,e.units or r.outputMin)
                                    app.skillResale.transition(m,node.s,s,a,r,nextLevel==node.level and 1 or 0)
                                    if a.uncertain then out.unpricedSales=true end
                                    proceeds=proceeds+e.p*a.proceeds
                                    penalty=penalty+e.p*a.penalty
                                    deposit=deposit+e.p*a.exposure
                                end
                                local nextNode
                                if nextLevel<m.goal then nextNode=intern(nextLevel,a.cap,s) end
                                if nextNode==node then a.self=a.self+e.p end
                                a.arcs[#a.arcs+1]={p=e.p,node=nextNode,gain=e.gain,exposure=a.exposure}
                            end
                            if profit then
                                a.proceeds,a.penalty,a.exposure=proceeds,penalty,deposit
                                a.loss=a.value-proceeds+penalty
                                -- Discount the remaining upside by the probability of progress.
                                -- A profitable failure loop cannot buy a better priority.
                                if a.loss<0 and a.fail>0 then
                                    local extra=-a.loss*a.fail
                                    a.penalty=a.penalty+extra
                                    a.loss=a.loss+extra
                                end
                            end
                            a.loss=a.loss or m.mode=="few" and a.actions or m.mode=="cash" and a.cash or
                                m.mode=="reliable" and a.fail or a.value
                            node.choices[#node.choices+1]=a
                        end)
                    end)
                    if c.stop then abort(c,"expansions") end
                    if not made then reject(c,"access") end
                end
            end
        end
    end
    return root,levels
end

-- Skills never decrease. Within a level, remove actions with a positive
-- chance of stranding the player. All remaining actions have positive drift.
local function viable(c,group)
    local changed=true
    while changed do
        changed=false
        for _,v in ipairs(group) do
            if not v.dead then
                local any=false
                for _,a in ipairs(v.choices) do
                    step(c)
                    if not a.dead then
                        for _,e in ipairs(a.arcs) do
                            if e.node and e.node.dead then
                                a.dead=true;reject(c,"stranded");break
                            end
                        end
                        any=any or not a.dead
                    end
                end
                if not any then v.dead=true;changed=true end
            end
        end
    end
end
local fields={"actions","cash","value","fail","fee","training","rank","template"}
local profitFields={"actions","cash","value","fail","fee","training","rank","template","proceeds","exposure","penalty"}
local function eval(v,a,field)
    local total=a[field]
    if total==nil then return end
    for _,e in ipairs(a.arcs) do
        local n=e.node
        if n and n~=v then
            local x=n[field]
            if x==nil then return end
            total=total+e.p*x
        end
    end
    return total/(1-a.self)
end
local function choose(v,a,b)
    if not b then return true end
    if abs(a.score-b.score)>1e-10 then return a.score<b.score end
    -- Stable tie. Do not privilege the last observed or generated path.
    if a.penalty and a.fail~=b.fail then return a.fail<b.fail end
    if a.cash~=b.cash then return a.cash<b.cash end
    if a.id~=b.id then return a.id<b.id end
    return a.unlock<b.unlock
end
local function solveLevel(c,group)
    viable(c,group)
    local contraction=0
    for _,v in ipairs(group) do
        for _,k in ipairs(c.m.mode=="profit" and profitFields or fields) do v[k]=0 end
        for _,a in ipairs(v.choices) do
            if not a.dead then
                contraction=max(contraction,(a.fail-a.self)/(1-a.self))
            end
        end
    end
    -- First find a policy. Then evaluate *all* its moments, including for
    -- equal-cost actions whose continuation is not the primary objective.
    for phase=1,2 do
        for iter=1,256 do
            local delta=0
            c.out.sweeps=c.out.sweeps+1
            for _,v in ipairs(group) do
                if not v.dead then
                    if phase==1 then
                        local best
                        for _,a in ipairs(v.choices) do
                            if not a.dead then
                                step(c,2)
                                a.score=eval(v,a,"loss")
                                if not finite(a.score) then abort(c,"precision") end
                                if choose(v,a,best) then best=a end
                            end
                        end
                        delta=max(delta,abs((v.loss or 0)-best.score))
                        v.best,v.loss=best,best.score
                    else
                        step(c,4)
                        for _,k in ipairs(c.m.mode=="profit" and profitFields or fields) do
                            local new=eval(v,v.best,k)
                            if new and not finite(new) then abort(c,"precision") end
                            if new==nil and v[k] then delta=math.huge
                            elseif new then delta=max(delta,abs(new-(v[k] or 0))) end
                            v[k]=new
                        end
                    end
                end
            end
            if contraction==0 or delta<=1e-11*(1-contraction) then break end
            if iter==256 then abort(c,"convergence") end
        end
    end
end

local function increase(dst,src,scale)
    for k,n in pairs(src) do inc(dst,k,n*scale) end
end
local function envelope(dst,src)
    for k,n in pairs(src) do dst[k]=max(dst[k] or 0,n) end
end
local function fits(limit,demand)
    for k,n in pairs(demand) do if n>(limit[k] or 0) then return false end end
    return true
end
local function forward(c,root,q)
    local o,m=c.out,c.m
    local layers={[0]={{p=1,node=root,need={},ah={},packs={},fee=0,cash=0}}}
    local need,ah,packs={},{},{}
    local fees,done,work,active,exposure=0,0,0,1,0
    o.q,o.plans,o.expected,o.expectedUnits,o.cdf={},{},{},{},{}
    o.residual,o.coverage,o.withinWallet,o.fromBags=1,0,0,0
    local function plan(k,t)
        local reserve={need=copy(need),cash=fees+exposure,exposure=exposure,units={},covered=done,at=t,fee=fees}
        for id in pairs(need) do
            step(c)
            local p=m.prices[id]
            local u=ah[id] or 0
            local n=packs[id] or 0
            reserve.units[id]=u+(n>0 and n*p.vendor.packQuantity or 0)
            reserve.cash=reserve.cash+marginal(p,0,u)+(n>0 and n*p.vendor.packCopper or 0)
        end
        reserve.short=m.money and max(0,reserve.cash-m.money)
        o.plans[k]=reserve
    end
    for t=0,256 do
        local layer=layers[t] or {}
        layers[t]=nil
        local terminal=0
        for _,path in ipairs(layer) do
            step(c,4)
            work=work+1;active=active-1
            if work>12000 then o.tail="work";return end
            if not path.node then
                terminal=terminal+path.p
                envelope(need,path.need);envelope(ah,path.ah);envelope(packs,path.packs)
                fees=max(fees,path.fee);exposure=max(exposure,path.exposure or 0)
                if path.cash==path.fee then o.fromBags=o.fromBags+path.p end
                if q.supply and fits(q.supply,path.need) then o.coverage=o.coverage+path.p end
                if m.money and path.cash<=m.money then o.withinWallet=o.withinWallet+path.p end
                if not o.minimumCash or path.cash<o.minimumCash then o.minimumCash=path.cash end
            else
                local a=path.node.best
                local finish=t+a.actions
                if finish<=256 then
                    local dst=layers[finish] or {}
                    layers[finish]=dst
                    local req,h,p=copy(path.need),copy(path.ah),copy(path.packs)
                    increase(req,a.need,1);increase(h,a.ah,1);increase(p,a.packs,1)
                    increase(o.expected,a.need,path.p);increase(o.expectedUnits,a.units,path.p)
                    local fee,cash=path.fee+a.fee,path.cash+a.cash
                    local parts={fee,cash}
                    key(parts,req);key(parts,h);key(parts,p)
                    local suffix=table.concat(parts,";")
                    for _,e in ipairs(a.arcs) do
                        local locked=(path.exposure or 0)+(e.exposure or 0)
                        local id=(e.node and e.node.no or 0)..":"..locked..":"..suffix
                        local z=dst[id]
                        if not z then
                            if active>=1500 then o.tail="width";return end
                            z={node=e.node,p=0,need=req,ah=h,packs=p,fee=fee,cash=cash+(e.exposure or 0),exposure=locked}
                            active=active+1
                            dst[#dst+1]=z;dst[id]=z
                        end
                        z.p=z.p+path.p*e.p
                    end
                end
            end
        end
        done=min(1,done+terminal)
        o.cdf[t]=done
        o.residual=1-done
        if terminal>0 and not o.minimum then o.minimum=t;plan("min",t) end
        if done>0 and t>=ceil(o.actions-1e-10) and not o.plans.mean then plan("mean",t) end
        for _,pct in ipairs({80,90,95}) do
            if not o.q[pct] and done>=pct/100 then o.q[pct]=t;plan(pct,t) end
        end
        if active==0 or o.residual<1e-12 then break end
    end
    if o.residual>1e-12 then o.tail="horizon" end
end

local function solve(c,q)
    local m,out=c.m,c.out
    local root,levels=graph(c,q)
    for level=m.goal-1,m.start,-1 do
        if levels[level] then solveLevel(c,levels[level]) end
    end
    if root.dead then
        out.status=out.reject.unknown and "unknown" or (out.reject.supply or out.reject.valuation or
            out.reject.bags or out.reject.provisional or out.reject.access) and "open" or "blocked"
        return
    end
    out.status="model"
    for _,k in ipairs(c.m.mode=="profit" and profitFields or fields) do out[k]=root[k] end
    out.first=root.best.id
    out.immediate=root.best.cash
    if m.mode=="profit" then
        out.netValue=not out.unpricedSales and root.value-root.proceeds or nil
        -- Supply and funding remain path-specific. Never turn a mean into a guarantee.
        out.exposureOnly=true
    end
    out.short=m.money and max(0,out.immediate-m.money)
    out.cost=root.loss
    out.firstNeed=root.best.need
    out.firstBuy=root.best.units
    out.firstFee=root.best.fee
    out.unlock=root.best.unlock
    out.routes={}
    -- Fixed first purchase versus another first source of the SAME recipe.
    -- Both continuations already know it. Altering this price cannot change
    -- their future expenses. No extrapolation to policies which buy it later.
    local doc=root.best.document
    for _,a in ipairs(root.choices) do
        if (m.mode=="value" or m.mode=="cash") and doc and doc.variable and not m.shared[doc.template]
            and not a.dead and a.id==root.best.id and a.document and a.document.token~=doc.token then
            local tie=a.score-root.loss+doc.cost
            if not out.priceTie or tie<out.priceTie then
                out.priceTie=tie
                out.competitor=a.document.token
                if tie>1e-7 then out.strict=ceil(tie-1e-7)-1 end
            end
        end
        if not a.dead and a~=root.best and (not out.other or a.score<out.other) then
            out.other=a.score;out.alternative=a.id
        end
    end
    local n=root
    for i=1,32 do
        local a=n.best
        local row={level=n.level,id=a.id,fail=a.fail,fee=a.fee,cash=a.cash}
        out.routes[i]=row
        local best
        for _,e in ipairs(a.arcs) do
            if e.gain==0 then row.retry=e.node and e.node.best.id
            elseif not best or e.p>best.p then best=e end
        end
        n=best and best.node
        if not n then break end
    end
    forward(c,root,q)
    if m.mode=="profit" then
        -- An unbounded geometric tail is not a production instruction.
        -- Never present it as a financial forecast beyond the resolved horizon.
        if out.tail or out.actions>256 then out.netValue=nil;out.forecastOpen=true end
    end
end
local function compute(m,q,closing)
    local out={status="unknown",grade="D",states=0,hits=0,sweeps=0,discarded=0,reject={},expansions=0}
    if not authorized(m,q) then return out end
    out.grade,out.source,out.scope,out.assumption=q.grade,q.source,q.scope,q.assumption
    out.n,out.lo,out.hi,out.method=q.n,q.lo,q.hi,q.method
    out.build,out.proof=m.context.build,q.proof
    if m.target~=m.goal then out.status="rank";return out end
    local c={m=m,out=out,stage={unlocks=0},work=0,ops=0,cuts={},prices=m.prices,
        mode=m.mode,providers=m.providers,rankAt=m.rankAt,expansions=m.expansions,closing=closing}
    local job=coroutine.create(function() solve(c,q) end)
    while coroutine.status(job)~="dead" do
        if closing and closing() then c.reason="budget";break end
        local ok,err=coroutine.resume(job)
        if not ok then
            if err~=c then c.reason="error";out.error=tostring(err):sub(1,120) end
            break
        end
        if coroutine.status(job)~="dead" and coroutine.running() then coroutine.yield() end
    end
    out.expansions=c.expansions-m.expansions
    out.cut=c.reason or c.cycle and "cycle" or c.limited and "depth" or nil
    if c.reason then out.status="limited" end
    out.partial=out.cut or m.hasGap or out.reject.unknown or out.reject.bags or out.reject.valuation or out.reject.provisional or nil
    return out
end
-- A local sensitivity statement only. Never extrapolate the first tier
-- as a promise of future supply. No paid unlocks or reusable outputs here.
local function sensitivity(m)
    local low,high
    for i,r in ipairs(m.ordered) do
        if i>48 then break end
        if r.info.learned and r.skill<=m.start and r.grey>m.start and not r.info.conflict and
            not (r.outputItem and m.requiredItems[r.outputItem]) then
            local cost=0
            for _,id in ipairs(r.list) do
                local p=m.prices[id]
                local n=replacement(p,0,r.inputs[id])
                if not n or p.vendorState=="reference" or m.providers[id] then cost=0;break end
                cost=cost+n
            end
            if cost>0 then
                if not low or low.cost>cost then low={id=r.id,cost=cost} end
                if not high or high.cost<cost then high={id=r.id,cost=cost} end
            end
        end
        if i%6==0 and coroutine.running() then coroutine.yield() end
    end
    if low and low.cost<high.cost then
        return {a=high.id,b=low.id,p=S.threshold(high.cost,low.cost,0,1)}
    end
end
local function illustration(m,p,closing)
    local b=m.best
    if not b or not m.complete or #b.segments~=1 or #b.extras>0 or #b.events>0 or m.goal-m.start>32 then return end
    local steps={}
    for i=1,m.goal-m.start do
        local s=app.skillChance.scenario(p)
        s.recipe=b.segments[1].recipe
        steps[i]=s
    end
    local f=app.skillChance.solve(steps,closing)
    if f.status=="model" then return {q=f.q,minimum=f.minimum,actions=f.mean,id=steps[1].recipe} end
end
function S.attach(m,src,closing)
    if m.mode~="profit" and (not closing or not closing()) then m.sensitivity=sensitivity(m) end
    local model=src.policy or (S.provider and S.provider.grade~="C" and S.provider)
    if model and model.grade=="C" and model.explicit and model.scope=="iid_+1"
        and model.assumption and app.skillChance and (not closing or not closing()) then
        m.illustration=illustration(m,model.assumption,closing)
    end
    m.policy=compute(m,model,closing)
    m.totalExpansions=m.expansions+m.policy.expansions
    if m.mode~="profit" and m.policy.grade~="C" and m.policy.status=="model" and not m.policy.cut and m.policy.short==0 then
        m.adaptive=m.policy
    end
end
