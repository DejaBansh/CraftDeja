-- SPDX-License-Identifier: MIT
-- Only prospective values. No posting, buying, learning or credit to the wallet.
local _,app=...
local R={}
app.skillResale=R
local min,max,floor=math.min,math.max,math.floor
local function int(x) return type(x)=="number" and x>=0 and x<=1e12 and x%1==0 end

-- Price basis: one unit, one independent listing. A lot uses its whole price
-- once. Never infer the rounding basis from observed commodity tiers.
function R.fee(price,bps,rule)
    if not int(price) or not int(bps) or bps>10000 or price*bps>9007199254740991 then return end
    local x=price*bps/10000
    if rule=="floor" then return floor(x) end
    if rule=="ceil" then return math.ceil(x) end
    if rule=="nearest" then return floor(x+.5) end
end
function R.breakEven(cost,bps,rule)
    if not int(cost) or not R.fee(0,bps,rule) or bps==10000 then return end
    local lo,hi=0,math.min(900000000000,math.ceil(cost*10000/(10000-bps))+10000)
    if hi-R.fee(hi,bps,rule)<cost then return end
    while lo<hi do
        local x=floor((lo+hi)/2)
        if x-R.fee(x,bps,rule)>=cost then hi=x else lo=x+1 end
    end
    return lo
end
function R.tie(base,win,lose)
    if base and win and lose and win>lose then return (base-lose)/(win-lose) end
end

-- Conditional sell-through per attempt, no independence across relistings
-- required. Charges and deposits in whole copper. Refund goes back only once.
function R.auction(attempts,rest,hours)
    if type(attempts)~="table" or #attempts<1 or #attempts>8 or not int(rest) or not int(hours) or hours<1 then return end
    local remain,elapsed,lost,capital=1,0,0,0
    local net,gross,fees,loss,low,high=0,0,0,0,math.huge,-math.huge
    for _,a in ipairs(attempts) do
        if type(a)~="table" then return end
        local p=a.p
        local fee=R.fee(a.price,a.bps,a.round)
        if not fee or a.price==0 or type(p)~="number" or not (p>=0 and p<=1) or not int(a.hours) or a.hours==0 or
            not int(a.deposit) or not int(a.refund) or a.refund>a.deposit or not int(a.post) then return end
        elapsed=elapsed+a.hours
        if elapsed>hours then return end
        capital=capital+a.post+a.deposit
        local win=a.price-fee-capital+a.refund
        if p>0 and remain>0 then low=min(low,win);high=max(high,win) end
        gross=gross+remain*p*a.price
        fees=fees+remain*(a.post+p*fee)
        loss=loss+remain*(a.deposit-p*a.refund)
        net=net+remain*p*win
        remain=remain*(1-p)
        lost=capital
    end
    if remain>0 then low=min(low,rest-lost);high=max(high,rest-lost) end
    return {net=net+remain*(rest-lost),gross=gross+remain*rest,fees=fees,loss=loss,
        sold=1-remain,low=low,high=high,capital=capital,hours=elapsed,grade="D"}
end

-- Only a prospective plain stackable item, never a concrete bag instance
-- with unknown restrictions. 71427 ItemDocumentation, fields 2/8/9/11/14.
-- Only plain template links. Ignore display level and specialization (9,10),
-- never enchantments, gems, suffixes, unique instances or bonus fields.
local function template(link,id)
    if type(link)~="string" or #link>1024 then return "item_link_mismatch" end
    local raw=link:gsub("^|c%x%x%x%x%x%x%x%x",""):gsub("^|cn[%w_]+:","")
    local text=raw:match("^|H(item:[^|]+)|h") or raw:match("^(item:[^|]+)$")
    if raw:find("|H",3,true) then return "item_link_mismatch" end
    if not text or not text:match("^item:%d+[%d:]*$") or tonumber(text:match("^item:(%d+)"))~=id then
        return "item_link_mismatch"
    end
    local i=0
    for field in text:gmatch(":([^:]*)") do
        i=i+1
        if i>1 and i~=9 and i~=10 and field~="" and field~="0" then return "variant_conflict" end
    end
end
local function accessStatus(src)
    local a=src.access
    local v=a and a.visit
    if not v or v.kind~="vendor" then return a and a.visitReason or "vendor_closed" end
    if v.error or not int(v.npc) or v.npc<1 then return "vendor_invalid" end
    if src.build=="71542" and (not app.skillAccess or v~=app.skillAccess.visit or not app.skillAccess.current(a)) then return "vendor_changed" end
    if v.build~=src.build then return "unsupported_build" end
    if type(a.owner)~="string" or a.owner=="" or v.owner~=a.owner then return "vendor_owner_mismatch" end
    if src.marketReason=="unsupported_client" or v.scope~=src.scope or v.faction~=src.faction or v.marketReason~=src.marketReason or
        src.marketReason=="market_conflict" or src.marketReason=="ruleset_conflict" then return "vendor_market_mismatch" end
    if not int(src.at) or not int(v.at) or v.at>src.at or src.at-v.at>600 then return "vendor_stale" end
    return "accepted"
end
function R.vendor(id,src)
    if not int(id) or id<1 then return nil,"invalid_item" end
    if not src.build or not app.clientBuild("value",src.build) then return nil,"unsupported_build" end
    local f=C_Item and C_Item.GetItemInfo
    if type(f)~="function" then return nil,"item_info_unavailable" end
    local cache="absent"
    if C_Item.IsItemDataCachedByID~=nil then
        local ok,cached=pcall(C_Item.IsItemDataCachedByID,id)
        if not ok or type(cached)~="boolean" then return nil,"item_cache_invalid" end
        if not cached then return nil,"item_cache_missing",{cached=false} end
        cache=true
    end
    local ok,name,link,_,_,_,_,_,stack,slot,_,unit,_,_,binding=pcall(f,id)
    if not ok or type(name)~="string" or name=="" then return nil,"item_info_unavailable",{cached=cache} end
    -- Do not journal exception text, arbitrary API strings, names or links.
    local meta={cached=cache,stack=int(stack) and stack or type(stack),bind=int(binding) and binding or type(binding),
        slot=slot=="" and "empty" or type(slot)=="string" and #slot<=64 and slot:match("^INVTYPE_[A-Z_]+$") or type(slot),
        unit=int(unit) and unit or type(unit)}
    local why=template(link,id)
    if why then return nil,why,meta end
    if not int(stack) or stack<=1 then return nil,"invalid_stack",meta end
    if slot~="" and slot~="INVTYPE_NON_EQUIP_IGNORE" then return nil,"unsupported_equip_location",meta end
    if binding~=0 then return nil,"unsupported_binding",meta end
    if unit==nil then return nil,"missing_vendor_price",meta end
    if not int(unit) then return nil,"invalid_vendor_price",meta end
    local status=accessStatus(src)
    return {unit=unit,id=id,source="itemInfo11",at=src.at,build=src.build,plain=true,available=status=="accepted"},status,meta
end

-- Sealed per-projection basis. No live AH provider is registered. A past sale
-- or an ask alone cannot create a sell-through model. C requires a reviewed
-- comparable cohort, matching item/market/build and an explicit time window.
-- Optional aggregate evidence, one Bernoulli trial per independent lot
-- with the exact same terms. A count of disappearing asks cannot qualify.
function R.cohort(t,a)
    local c=t.cohort
    if type(c)~="table" or c.complete~=true or c.independent~=true or c.censored~=0 or
        c.item~=t.item or c.build~=t.build or c.key~=t.key or c.scope~=t.scope or c.units~=t.units or
        c.hours~=a.hours or c.price~=a.price or not int(c.n) or c.n<40 or c.n>100000 or
        not int(c.sold) or c.sold>c.n or not int(c.through) or c.through>t.at or t.at-c.through>86400 then return end
    local z,n,x=1.96,c.n,c.sold/c.n
    local bound=z*math.sqrt(x*(1-x)/n+z*z/(4*n*n))
    local center,scale=x+z*z/(2*n),1+z*z/n
    return max(0,(center-bound)/scale),min(1,(center+bound)/scale)
end

function R.prepare(p,id,m,src)
    p.floor=nil
    if p.reason=="variant" or p.reason=="multi_price_unknown" then
        p.npc,p.npcStatus=nil,"variant_conflict"
    end
    local v=p.npc
    if p.reason~="variant" and p.reason~="multi_price_unknown" and v and v.id==id and v.build==m.context.build and v.plain==true and int(v.unit) and
        int(v.at) and int(m.at) and v.at<=m.at and m.at-v.at<=600 and v.available==true and
        (v.source=="itemInfo11" or src.synthetic and v.source=="fixture") then p.floor=v.unit end
    local tiers=p.sellTiers
    local r={tiers={},cap=0,npc=p.floor,held=p.holdOutput or 0}
    p.resale=r
    if not int(r.held) then r.held=1e12 end
    if not tiers or not m.scope or type(p.key)~="string" or p.reason=="multi_price_unknown" or
        type(tiers)~="table" or #tiers>8 then return end
    local prepared,cap={},0
    for _,t in ipairs(tiers) do
        if type(t)~="table" or type(t.attempts)~="table" then return end
        local ok=t.grade=="D" and src.synthetic==true and t.explicit==true or
            t.grade=="C" and t.reviewed==true and type(t.proof)=="string" and t.proof~="" and t.comparable==true and t.feesVerified==true
        if not ok or not int(t.units) or t.units<1 or t.units>100000 or not int(t.committed) or
            not int(t.at) or not int(m.at) or t.at>m.at or m.at-t.at>600 or t.item~=id or t.build~=m.context.build or
            t.scope~=m.scope or t.key~=p.key or not p.key:match("^"..id.."/[1-9]%d*/0/0$") or
            t.tradable~=true or t.basis~="unit" or type(t.source)~="string" or t.source=="" then return end
        local trials=t.attempts
        local lo,hi
        if t.grade=="C" then
            if #trials~=1 or type(trials[1])~="table" then return end
            lo,hi=R.cohort(t,trials[1])
            if not lo then return end
            local one={}
            for k,v in pairs(trials[1]) do one[k]=v end
            one.p=lo;trials={one}
        end
        local a=R.auction(trials,r.npc or 0,t.hours)
        if not a then return end
        a.n=max(0,t.units-t.committed)
        a.grade=t.grade
        a.lower,a.upper=lo,hi
        a.trials=trials
        a.source=t.source
        if a.n>0 and a.net>(r.npc or 0) then
            cap=cap+a.n;prepared[#prepared+1]=a
        end
    end
    r.tiers,r.cap=prepared,cap
    table.sort(r.tiers,function(a,b)return a.net>b.net end)
end

-- Value of remaining production only. Unpriced units are held, not sold at 0.
function R.quote(p,n,detail,direct)
    local r=p.resale
    -- Prepared per search. Only immutable, non-detail quotes are reusable.
    local memo
    if not detail and not direct and n<=32 then
        memo=r.small
        if not memo then memo={};r.small=memo end
        if memo[n] then r.saved=(r.saved or 0)+1;return memo[n] end
    end
    local held=min(n,r.held)
    local free=n-held
    local q={held=held,free=free,npc=0,auction=0,left=0,net=0,low=0,high=0,capital=0,
        sold=0,fees=0,loss=0,gross=0,grade=r.npc~=nil and "B" or "E"}
    for _,a in ipairs(r.tiers) do
        if direct or free==0 then break end
        local x=min(a.n,free)
        free=free-x
        q.auction=q.auction+x
        if q.grade~="D" then q.grade=a.grade end
        for _,k in ipairs({"sold","net","low","high","capital","loss","fees","gross"}) do q[k]=q[k]+a[k]*x end
    end
    if r.npc~=nil then
        q.npc=free
        for _,k in ipairs({"net","low","high","gross"}) do q[k]=q[k]+free*r.npc end
    else q.left=free end
    if memo then memo[n]=q end
    return q
end

-- Opportunity basis for owned inputs. A known NPC floor is the alternative
-- when replacement is unavailable. Use the higher evidenced alternative,
-- never sum the two. A reserved unit never enters either ledger.
function R.basis(p,own,buy,replace,purchase)
    if own==0 or not p.floor or not purchase then return replace end
    -- A live NPC quote gives a lower bound when replacement depth is
    -- missing. An explicitly valued synthetic opportunity (E case N)
    -- remains an exact cost within that model.
    return max(replace or 0,purchase+own*p.floor),replace==nil and p.npc.source=="itemInfo11"
end
function R.close(m,q,s,detail,direct)
    local total={net=0,low=0,high=0,gross=0,fees=0,loss=0,capital=0,unknown=0,rows={},count=0,kinds=0}
    for id,n in pairs(s.stock) do
        local p=m.prices[id]
        if n>0 or detail and (s.used[id] or 0)>0 then
            local row=R.quote(p,n,detail,direct)
            if detail then
                row.used=s.used[id] or 0
                row.produced=n+row.used
                total.rows[id]=row
            end
            total.count=total.count+row.free
            if row.free>0 then total.kinds=total.kinds+1 end
            total.unknown=total.unknown+row.left
            if row.grade=="D" then total.model=true end
            total.net,total.low,total.high=total.net+row.net,total.low+row.low,total.high+row.high
            total.gross,total.fees=total.gross+row.gross,total.fees+row.fees
            total.loss,total.capital=total.loss+row.loss,total.capital+row.capital
        end
    end
    -- Two admissible outlet plans: the preferred tiers and the direct
    -- fallback. Do not lose an otherwise solvent route to a deposit.
    if not direct and m.mode=="profit" and total.capital>0 and not q.unpriced and m.money
        and q.cash<=m.money and q.cash+total.capital>m.money then
        R.close(m,q,s,detail,true)
        q.resale.lockedOut=total.capital
        return
    end
    total.open=total.unknown>0 or s.noProduct or q.estimated or q.unknown or nil
    if not total.open then
        total.cost=q.ticks/5-total.net
        total.worst=q.ticks/5-total.low
        total.best=q.ticks/5-total.high
    end
    q.resale=total
    if m.mode=="profit" then
        -- Credit only the priced portion. Protect wallet against the entire
        -- non-refundable and refundable exposure, even for later listings.
        if q.capital then
            q.capital=q.cash+total.capital
            q.funds=m.money and max(0,q.capital-m.money)
        end
        q.net=q.ticks-5*total.net
        q.finance=q.funds and q.funds==0 and 0 or q.funds and 1 or 2
        q.provisional=q.provisional or q.estimated
    end
end

-- Potential difference telescopes on every stochastic path. The market stock
-- state saturates only after all finite outlets and reservations are exhausted.
function R.transition(m,prev,s,a,r,z)
    if not r.outputItem then return nil,"output" end
    local net,capital,uncertain=0,0,false
    for id,n in pairs(s.stock) do
        local p=m.prices[id]
        local prior=prev.stock[id] or 0
        if n~=prior then
            local x,y=R.quote(p,n),R.quote(p,prior)
            net=net+x.net-y.net
            capital=capital+x.capital-y.capital
            if x.left>y.left or x.grade=="D" then uncertain=true end
            if not m.requiredItems[id] then s.stock[id]=min(n,p.resale.cap+p.resale.held) end
        end
    end
    -- No reward for deliberately stretching a profitable action across
    -- failures. Cap upside on the failure arc at break-even (one possible
    -- surplus per advancing skill step). Keep the unadjusted proceeds apart.
    a.proceeds=net
    a.exposure=capital
    a.uncertain=uncertain
    a.penalty=z*max(0,net-a.value)
    return a.value-net+a.penalty
end

function R.details(m,q,src)
    local used={}
    for id,row in pairs(q.lines) do used[id]=row.self end
    R.close(m,q,{stock=q.remaining,used=used,noProduct=q.noProduct},true)
    local t=q.resale
    if app.skillSales then t.book=app.skillSales.snapshot() end
    local npc,all=0,true
    for id,row in pairs(t.rows) do
        if row.free>0 then
            if not m.prices[id].floor or row.npc~=row.free then all=false
            else npc=npc+row.npc*m.prices[id].floor end
        end
    end
    if all and t.count>0 and not q.noProduct then
        t.npcProceeds=npc
        if not q.unpriced and not q.estimated then t.cashDelta=npc-q.cash end
    end
    if t.cost then
        t.headroom=-t.cost
        if t.count>0 and t.kinds==1 then
            -- Fixed illustrative terms only, a single listing per item.
            t.unitTie=R.breakEven(math.ceil(q.ticks/(5*t.count)),500,"floor")
        end
        local other=m.alt and m.alt.resale
        if other and other.cost then t.advantage=other.cost-t.cost end
    end
    -- Local one-variable sensitivities, fixed path and remaining terms.
    -- Only a flat all-in material replacement (no mixed packs or owned units).
    if t.cost then
        for id,line in pairs(q.lines) do
            local purchase=line.quote
            if purchase and line.buy>0 and (line.owned or 0)==0 and purchase.vendorPacks==0 then
                local limit=(purchase.cost-t.cost)/line.buy
                if limit>=0 then line.maxUnit=floor(limit) end
            end
        end
    end
    for id,r in pairs(t.rows) do
        local p=m.prices[id]
        if src.trend and p.key then
            local ok,history=pcall(src.trend,p.key)
            if ok then r.marketHistory=history end
        end
        if p.floor and p.floor>0 and t.cost and r.npc>0 then
            local need=math.ceil((t.cost+p.floor*r.npc)/p.floor)
            r.minSold=max(0,need)
            r.enough=r.minSold<=r.npc
        end
        if p.floor and p.curve then
            local ask=p.curve.lowest
            local fee=R.fee(ask,500,"floor")
            if fee then r.example=R.tie(p.floor,ask-fee,p.floor-1) end
        end
    end
end
