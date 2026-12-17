-- SPDX-License-Identifier: MIT
-- Fixed policies only. One state per skill level, not per output unit.
local _,app=...
local C={levels={80,90,95}}
app.skillChance=C
local min,max,ceil=math.min,math.max,math.ceil
local function add(t,k,v) t[k]=(t[k] or 0)+v end
function C.sample(hist)
    local n,k=0,0
    for g,v in pairs(hist) do
        if type(g)~="number" or g%1~=0 or g<0 or g>450 or type(v)~="number" or v%1~=0 or v<0 then return end
        n=n+v
        if g>0 then k=k+v end
    end
    if n==0 or n>100000000 then return end
    local z,p=1.959963984540054,k/n
    local a=z*z/n
    local center=(p+a/2)/(1+a)
    local radius=z*math.sqrt((p*(1-p)+a/4)/n)/(1+a)
    local t={n=n,k=k,p=p,lo=max(0,center-radius),hi=min(1,center+radius),source="sample"}
    -- Local precision policy, conditional on complete context and independent trials.
    if n>=40 and 2*radius<=.25 and k>0 and k<n then
        t.dist={}
        for g,v in pairs(hist) do t.dist[g]=v/n end
    end
    return t
end

-- No registered Forever formula. A validated rule must explicitly identify its domain.
function C.rule(rule,state)
    if not rule or not rule.build or rule.build~=state.build or not rule.proof or not rule.matches(state) then return end
    return {source=rule.proof,dist=rule.compute(state)}
end
function C.scenario(p)
    return {source="hypothetical",dist=p and {[0]=1-p,[1]=p}}
end
local function work(i)
    if i%48==0 and coroutine.running() then coroutine.yield() end
end

-- Forward visit probabilities eliminate self loops. The finite prefix of the
-- first-passage CDF is exact up to floating point roundoff; never extrapolate.
function C.solve(steps,closing,meanOnly)
    local n=#steps
    if n<1 or n>450 then return {status="range"} end
    local r={status="unknown",q={},plans={},expected={},mean=0,steps=steps}
    local visit,least,parent={[1]=1},{[1]=0},{}
    local active,sole={},steps[1].recipe
    local jumps=false
    for i,s in ipairs(steps) do
        work(i)
        if visit[i] then
            if type(s.dist)~="table" or not s.source then return {status="unknown",at=i} end
            active[#active+1]=i
            if s.recipe~=sole then sole=false end
            local sum,pass=0,0
            for g,p in pairs(s.dist) do
                if type(g)~="number" or g<0 or g>450 or g%1~=0 or type(p)~="number" or p~=p or p<0 or p>1 then return {status="invalid"} end
                sum=sum+p
                if g>0 then pass=pass+p end
                if g>1 and p>0 then jumps=true end
            end
            if math.abs(sum-1)>1e-12 then return {status="invalid"} end
            if pass==0 then return {status="blocked",at=i} end
            if pass<1e-12 then return {status="precision"} end
            local weight=visit[i]/pass
            add(r.expected,s.recipe,weight)
            r.mean=r.mean+weight
            for g,p in pairs(s.dist) do
                if g>0 and p>0 then
                    local j=min(n+1,i+g)
                    add(visit,j,p*weight)
                    if not least[j] or least[i]+1<least[j] then least[j],parent[j]=least[i]+1,i end
                end
            end
        end
    end
    r.status,r.minimum,r.jumps="model",least[n+1],jumps
    if meanOnly then return r end
    local i=parent[n+1]
    r.plans.min={}
    while i do add(r.plans.min,steps[i].recipe,1);i=parent[i] end
    r.plans.mean={}
    for id,v in pairs(r.expected) do r.plans.mean[id]=ceil(v) end
    if sole then r.finish={};r.sole=sole end
    local a,b,hit,ops={[1]=1},{},0,0
    for t=1,2048 do
        local before=hit
        for i,mass in pairs(a) do
            for g,p in pairs(steps[i].dist) do
                ops=ops+1;work(ops)
                if ops>200000 or (ops%48==0 and closing and closing()) then r.cut="budget";return r end
                if p>0 then
                    if i+g>n then hit=hit+mass*p else add(b,i+g,mass*p) end
                end
            end
            a[i]=nil
        end
        if sole and hit>before then r.finish[t]=hit-before end
        a,b=b,a
        for _,k in ipairs(C.levels) do
            if not r.q[k] and hit>=k/100 then
                r.q[k]=t
                if sole then r.plans[k]={[sole]=t}
                else
                    -- Union bound across visited levels. A second valid bound is
                    -- t trials for EACH recipe, never split t by the mean mix.
                    local reserve={}
                    for j,index in ipairs(active) do
                        work(j)
                        local s=steps[index]
                        local fail=s.dist[0] or 0
                        local count=fail==0 and 1 or ceil(math.log((1-k/100)/#active)/math.log(fail))
                        add(reserve,s.recipe,count)
                    end
                    local over=false
                    for _,v in pairs(reserve) do if v>t then over=true end end
                    if over then for id in pairs(reserve) do reserve[id]=t end end
                    r.plans[k]=reserve;r.conservative=true
                end
            end
        end
        if r.q[95] and (not sole or hit>=1-1e-12) then return r end
    end
    r.cut="horizon"
    return r
end

local function demand(m,counts)
    local items={}
    for id,n in pairs(counts) do
        for item,qty in pairs(m.recipes[id].inputs) do add(items,item,n*qty) end
    end
    return items
end
-- Whole-route quote, separate from the expected economic value.
function C.purchase(m,b,counts)
    local cash=(b.learning or 0)+(b.acquisition or 0)+(b.tuition or 0)
    local t={lines={},once=cash}
    local open=false
    for id,n in pairs(demand(m,counts)) do
        local p=m.prices[id]
        local need=p and p.bags and max(0,n-max(0,p.bags-(p.reserved or 0)))
        local q=need and app.profit.skillQuote(p.curve,p.vendor,need)
        t.lines[id]={need=n,buy=need,free=p and p.bags and max(0,p.bags-(p.reserved or 0)),
            packs=q and q.vendorPacks,pack=p and p.vendor and p.vendor.packQuantity,vendor=q and q.vendorCopper,
            estimate=p and p.vendorState=="reference",units=q and q.vendorQuantity+q.auctionQuantity,left=q and q.vendorRemainder}
        if q then cash=cash+q.cost else open=true end
        if p and p.vendorState=="reference" and q and q.vendorPacks>0 then t.estimate=true end
    end
    if not open then t.cash=cash;t.short=m.money and max(0,cash-m.money) end
    return t
end

-- Exact expectation only on unlimited linear consumption curves. A pack is
-- charged proportionally here, in full in purchase(). Finite AH depth is not
-- extended beyond the last quote.
function C.cost(m,b,counts)
    local value=b.once5/5
    for id,n in pairs(demand(m,counts)) do
        local p=m.prices[id]
        local v=p and p.vendor
        if not v or not v.unlimited or v.stockPacks or p.curve or p.vendorState=="reference" then return end
        value=value+n*v.packCopper/v.packQuantity
    end
    return value
end

-- For one repeated recipe, integrate the actual whole-basket quote against
-- completion mass. Bound the omitted tail by buying one whole pack per unit.
local function expectedBasket(r,m,b,closing)
    if not r.finish then return end
    local bound,base=0,b.learning+b.acquisition+b.tuition
    for id,n in pairs(m.recipes[r.sole].inputs) do
        local p=m.prices[id]
        local v=p and p.vendor
        if not v or not v.unlimited or v.stockPacks or not p.bags or p.vendorState=="reference" then return end
        bound=bound+n*v.packCopper
    end
    local cash,used,left=base,0,{}
    local i=0
    for t,prob in pairs(r.finish) do
        i=i+1
        if i%4==0 then work(48);if closing() then return end end
        local basket=C.purchase(m,b,{[r.sole]=t})
        if not basket.cash then return end
        cash=cash+prob*(basket.cash-base)
        used=used+t*prob
        for id,line in pairs(basket.lines) do add(left,id,line.left*prob) end
    end
    local tail=max(0,r.mean-used)
    if tail*bound<.001 and tail<1e-7 then
        r.expectedCash,r.spare,r.cashTail=cash,left,tail*bound
    end
end
local function analyze(m,b,lookup,closing,quick)
    local steps,first={},nil
    for _,seg in ipairs(b.segments) do
        local row=m.rows[seg.recipe]
        for level=seg.from,seg.to-1 do
            local color=app.skillData.color(row,level)
            local data=lookup(m,row,level,color)
            if not first then first=data end
            if not data or not data.dist then
                return {status=data and "insufficient" or "unknown",at=level,first=first,sample=data}
            end
            steps[#steps+1]={dist=data.dist,source=data.source,recipe=row.id,color=color}
            work(#steps)
        end
    end
    local r=C.solve(steps,closing,quick)
    r.first=first
    if r.status~="model" then return r end
    if #b.extras>0 or r.jumps and (#b.events>0 or b.tuition>0) then
        return {status="dependencies",first=first}
    end
    for _,l in pairs(b.lines) do if (l.self or 0)>0 then return {status="dependencies",first=first} end end
    r.items=demand(m,r.expected)
    r.value=C.cost(m,b,r.expected)
    if r.mean==#steps and not r.jumps and not b.estimated then
        if not b.unknown and b.ticks then r.value=b.ticks/5 end
        r.expectedCash=b.capital
    elseif not quick then expectedBasket(r,m,b,closing) end
    r.purchases={}
    for key,counts in pairs(r.plans) do
        work(48)
        r.purchases[key]=C.purchase(m,b,counts)
    end
    return r
end
function C.evaluate(m,lookup,closing)
    local b=m.best
    local cache={}
    local function cached(model,row,level,color)
        local k=row.id.."/"..level.."/"..tostring(color)
        if cache[k]==nil then cache[k]=lookup(model,row,level,color) or false end
        return cache[k] or nil
    end
    local r=analyze(m,b,cached,closing)
    if r.value then
        r.bestValue,r.bestKey=r.value,b.routeKey
        local seen={[b]=true}
        for _,key in ipairs({"alt","baseline","newRoute","affordable"}) do
            local q=m[key]
            if q and not seen[q] and q.target==b.target and not closing() then
                seen[q]=true
                local other=analyze(m,q,cached,closing,true)
                if other.value and other.value<r.bestValue then r.bestValue,r.bestKey=other.value,q.routeKey end
            end
        end
    end
    return r
end
