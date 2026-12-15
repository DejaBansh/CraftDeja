-- SPDX-License-Identifier: MIT
-- Sparse local observations. No query methods or connection to the price book.
local _,app=...
local H={capacity=2048,days=35,weeks=13}
app.timeline=H
local floor=math.floor
local function number(n,min)
    return type(n)=="number" and n>=min and n<=9007199254740991 and n%1==0
end
local function day(at)return floor(at/86400) end
local function week(at)return floor((day(at)+3)/7) end -- Monday UTC
local function identity(id)
    if type(id)~="string" or #id>768 then return end
    local scope,key,basis,variant=id:match("^([^|]+)|([^|]+)|([^|]+)|([^|]+)$")
    if not key then return end
    local item,level=key:match("^([1-9]%d*)/(%d+)/0/0$")
    if not item or not number(tonumber(level),1) then return end
    if basis=="C:unit" and variant=="-" or basis=="I:one" and variant:match("^item:"..item..":[%d:%-]*$") then
        return tonumber(item),scope,key,variant
    end
end
H.identity=identity
local function valid(a)
    return type(a)=="table" and number(a[1],1) and number(a[2],1) and number(a[3],a[2])
        and number(a[4],1) and number(a[5],1) and a[5]<=128 and a[5]<=a[4]
        and number(a[6],1) and number(a[7],1) and a[7]<=a[2] and number(a[8],a[2])
        and type(a[9])=="string" and #a[9]<=80 and a[9]:match("^[%w/.-]+$")
        and (a[10]==nil or a[10]=="?" or number(a[10],a[7]) and a[10]<=a[8])
        and (a[6]>1 or a[2]==a[7] and a[2]==a[8] and (a[10]==nil or a[10]==a[2]))
end
-- close timestamp, close, weighted median, units, rows, samples, low, high,
-- last scan identity, open (unknown for legacy multi-sample observations).
local function decode(s)
    if type(s)~="string" or #s>270 then return end
    local a={}
    for token in (s..","):gmatch("([^,]*),") do
        local n=#a+1
        if n>10 then return end
        a[n]=(n==9 or token=="?") and token or tonumber(token)
        if not a[n] then return end
    end
    if #a==10 and valid(a) then return a end
end
local function unpackPoint(a)
    return {at=a[1],low=a[2],median=a[3],qty=a[4],n=a[5],samples=a[6],min=a[7],max=a[8],
        scan=a[9],open=tonumber(a[10]),source="detail_local",quality="complete_local_unverified"}
end
local function fold(old,a)
    local p={unpack(a)}
    if old then
        p[6]=old[6]+a[6]
        p[7]=math.min(old[7],a[7]);p[8]=math.max(old[8],a[8])
        p[10]=old[10]
    end
    return table.concat(p,",")
end
local function addWeek(v,a)
    local w=week(a[1])
    local k=w%H.weeks+1
    local other=decode(v.weeks[k])
    v.weeks[k]=fold(other and week(other[1])==w and other or nil,a)
end
local function header(v)
    return type(v)=="table" and identity(v.id) and v.source=="detail_local" and v.quality=="complete_local_unverified"
        and number(v.at,1) and type(v.days)=="table"
end
local function validRoot(t)
    if type(t)~="table" or (t.schema~=1 and t.schema~=2) or not number(t.nextGroup,1) then return end
    for _,k in ipairs({"stars","groups","history","profiles","filter"}) do
        if type(t[k])~="table" then return end
    end
    if t.active and not t.groups[t.active] then return end
    for id,g in pairs(t.groups) do
        if not number(id,1) or id>=t.nextGroup or type(g)~="table" or type(g.name)~="string" then return end
    end
    for k,f in pairs(t.stars) do
        if type(k)~="string" or type(f)~="table" or type(f.groups)~="table"
            or not (number(f.id,1) or f.category==k and type(f.signature)=="string")
            or f.max and not number(f.max,0) then return end
        for g in pairs(f.groups) do if not t.groups[g] then return end end
    end
    for _,k in ipairs({"min","max","quality","ceiling"}) do if t.filter[k] and not number(t.filter[k],0) then return end end
    return true
end
local function convert(t)
    local dst={}
    for k,v in pairs(t) do dst[k]=v end
    dst.history={}
    local seen,n,rows={},0,0
    for slot,v in pairs(t.history) do
        if not number(slot,1) or slot>512 or not header(v) or seen[v.id] then return nil,"legacy_identity" end
        local target={id=v.id,at=v.at,quality=v.quality,source=v.source,days={},weeks={},ticks={}}
        local ordered={}
        for k,r in pairs(v.days) do
            if not valid(r) or day(r[1])%35+1~=k or r[1]>v.at then return nil,"legacy_day" end
            local a={unpack(r,1,9)}
            a[10]=r[6]==1 and r[2] or "?"
            target.days[k]=table.concat(a,",")
            ordered[#ordered+1]=a
            rows=rows+1
        end
        table.sort(ordered,function(a,b)return a[1]<b[1] end)
        if #ordered==0 or ordered[#ordered][1]~=v.at then return nil,"legacy_last" end
        for _,a in ipairs(ordered) do addWeek(target,a) end
        dst.history[slot]=target
        n=n+1;seen[v.id]=true
    end
    dst.schema=2
    dst.migration={from=1,series=n,days=rows}
    return dst
end
local current,failed
function H.store()
    local t=CraftDejaForeverAHObservations
    if t and current==t and t.schema==2 then return current end
    if t and failed==t then return end
    H.error=nil
    if t==nil then t={schema=2,stars={},groups={},nextGroup=1,history={},profiles={},filter={}} end
    if not validRoot(t) or t.evicted and not number(t.evicted,0) then failed=t;H.error="invalid_schema";return end
    if t.schema==1 then
        local copy,why=convert(t)
        if not copy then failed=t;H.error=why;return end
        t=copy
    end
    -- Publish only a fully constructed migration. V1 is never modified in place.
    current=t
    CraftDejaForeverAHObservations=t
    return t
end
local index,owner,victims,nextFree,revision
function H.index(t)
    if owner==t.history then return index end
    local ix={}
    for i,v in pairs(t.history) do
        if number(i,1) and i<=H.capacity and header(v) and type(v.weeks)=="table" and type(v.ticks)=="table" then
            ix[v.id]=ix[v.id]==nil and i or false
        end
    end
    owner,index=t.history,ix
    victims,nextFree=nil,1
    return ix
end
function H.series(t,id,now,kind)
    local v=t.history[H.index(t)[id]]
    local list={}
    if not v or v.at>now then return list end
    local indexOf,cap=day,H.days
    if kind=="weeks" then indexOf,cap=week,H.weeks end
    for k,raw in pairs(v[kind or "days"]) do
        local a=decode(raw)
        if a and a[1]<=now and a[1]<=v.at then
            local stamp=indexOf(a[1])
            if kind=="ticks" and now-a[1]<172800 or kind~="ticks" and stamp%cap+1==k and indexOf(now)-stamp<cap then
                list[#list+1]=unpackPoint(a)
            end
        end
    end
    table.sort(list,function(a,b)return a.at<b.at end)
    return list
end
local function reserve(t,ix,id)
    local slot=ix[id]
    if slot~=nil then return slot end
    while nextFree<=H.capacity and t.history[nextFree] do nextFree=nextFree+1 end
    if nextFree<=H.capacity then return nextFree end
    -- Rank a small set of eviction candidates once, not once per incoming row.
    local function pinned(key)
        local item,_,full,variant=identity(key)
        return t.stars["I"..item] or t.stars[full] or t.stars[variant]
    end
    if not victims or #victims==0 or revision~=t.revision then
        victims,revision={},t.revision
        local weak,strong={},{}
        for j,v in pairs(t.history) do
            if header(v) and ix[v.id]==j then
                local pool=pinned(v.id) and strong or weak
                pool[#pool+1]=j
            end
        end
        local pool=#weak>0 and weak or strong
        table.sort(pool,function(a,b)
            local x,y=t.history[a].at,t.history[b].at
            if x==y then return a<b end
            return x<y
        end)
        for j=math.min(32,#pool),1,-1 do victims[#victims+1]=pool[j] end
    end
    local i=table.remove(victims)
    if not i or pinned(t.history[i].id) and not pinned(id) then return end
    ix[t.history[i].id]=nil;t.evicted=(t.evicted or 0)+1
    return i
end
function H.write(t,id,snap)
    if not identity(id) then return "identity" end
    local a={snap.at,snap.low,snap.median,snap.qty,snap.n,1,snap.low,snap.low,snap.scan,snap.low}
    if not valid(a) then return "invalid" end
    local ix=H.index(t)
    local slot=reserve(t,ix,id)
    if not slot then return "capacity_or_corrupt" end
    local v=t.history[slot]
    if not v or v.id~=id then
        v={id=id,days={},weeks={},ticks={},source=snap.source,quality=snap.quality}
        t.history[slot],ix[id]=v,slot
    elseif v.at>=snap.at then return "duplicate"
    elseif victims then
        for i,k in ipairs(victims) do if k==slot then table.remove(victims,i);break end end
    end
    local k=day(a[1])%H.days+1
    local old=decode(v.days[k])
    if v.days[k] and not old then return "bad_day" end
    if v.tick and not number(v.tick,1) then return "bad_tick" end
    local wk=v.weeks[week(a[1])%H.weeks+1]
    if wk and not decode(wk) then return "bad_week" end
    v.days[k]=fold(old and day(old[1])==day(a[1]) and old or nil,a)
    addWeek(v,a)
    v.tick=((v.tick or 0)%6)+1
    v.ticks[v.tick]=table.concat(a,",")
    v.at=snap.at
    return "saved"
end
function H.sweep(t,now)
    local ix=H.index(t)
    local removed=0
    for _=1,32 do
        local i=(number(t.cursor,0) and t.cursor or 0)%H.capacity+1
        t.cursor=i
        local v=t.history[i]
        if header(v) and ix[v.id]==i and v.at<=now then
            if week(now)-week(v.at)>=H.weeks then
                ix[v.id]=nil;t.history[i]=nil;removed=removed+1
                nextFree=math.min(nextFree,i);victims=nil
            else
                for _,name in ipairs({"days","ticks","weeks"}) do
                    for k,raw in pairs(v[name]) do
                        local a=decode(raw)
                        if a and (name=="ticks" and now-a[1]>=172800 or name=="days" and day(now)-day(a[1])>=H.days
                            or name=="weeks" and week(now)-week(a[1])>=H.weeks) then
                            v[name][k]=nil;removed=removed+1
                        end
                    end
                end
            end
        end
    end
    return removed
end
local function median(t)
    table.sort(t)
    local i=floor((#t+1)/2)
    return t[i]+(t[#t+1-i]-t[i])/2
end
function H.trend(days,now,span)
    local firstDay=day(now)-span+1
    local r={span=span,n=0,outliers=0}
    local prices,points={},{}
    local previous
    for _,a in ipairs(days) do
        local d=day(a.at)
        if a.at<=now and d>=firstDay and d~=previous then
            previous=d
            points[#points+1]=a;prices[#prices+1]=a.low
            r.min=math.min(r.min or a.min,a.min)
            r.max=math.max(r.max or a.max,a.max)
            if a.n<3 or a.qty<5 then r.thin=true end
        end
    end
    r.n,r.gaps=#prices,span-#prices
    if r.n==0 then return r end
    r.first,r.last=points[1],points[#points]
    r.age=now-r.last.at
    r.center=median(prices)
    local mad,tail={},0
    for _,a in ipairs(points) do
        mad[#mad+1]=math.abs(a.low-r.center)
        if day(a.at)>=day(now)-2 then tail=tail+a.low end
    end
    r.mad=median(mad)
    if r.n>=3 then
        for _,x in ipairs(mad) do if x>math.max(3*r.mad,r.center*0.5) then r.outliers=r.outliers+1 end end
    end
    if r.n>=3 and day(points[r.n-2].at)==day(now)-2 then r.mean3=tail/3 end
    r.ready=r.n>=math.ceil(span/2) and day(r.last.at)-day(r.first.at)>=floor(span*0.6)
        and day(now)-day(r.last.at)<=1
    if r.ready then
        r.delta=(r.last.low-r.first.low)/r.first.low*100
        r.volume=(r.last.qty-r.first.qty)/r.first.qty*100
        r.shift=math.abs(r.volume)>=50
    end
    return r
end
