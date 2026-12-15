-- SPDX-License-Identifier: MIT
-- Account preferences. Numeric observations never enter the price book.
local _,app=...
local W={}
app.watch=W
local function int(n,min)return type(n)=="number" and n>=min and n<=9007199254740991 and n%1==0 end
local function count(t)local n=0;for _ in pairs(t) do n=n+1 end;return n end
local function validText(t)return type(t)=="string" and #t>0 and #t<=48 and not t:find("[|%c]") end
local function version()return (select(2,GetBuildInfo())) end
local H=app.timeline
W.store=H.store

-- Prior pages can explain a missing profile but cannot grant learned status.
function W.remember(p,page)
    local t=W.store()
    if not t then return end
    if not t.profiles[p.owner] and count(t.profiles)>=32 then return end
    local pages=t.profiles[p.owner] or {}
    t.profiles[p.owner]=pages
    local learned={}
    for id,yes in pairs(page.values) do if yes then learned[#learned+1]=id end end
    pages[page.skill]={build=p.build,version=1,stamp=page.at,ids=learned,source=page.source,status=page.status}
end
function W.prior()
    local t=W.store()
    local pages=t and t.profiles[UnitGUID("player")]
    local newest
    if type(pages)=="table" then
        for skill,p in pairs(pages) do
            if type(p)=="table" and p.version==1 and p.build==version() and int(p.stamp,1)
                and type(p.ids)=="table" and p.stamp<=GetServerTime() and GetServerTime()-p.stamp<=86400
                and (not newest or newest.stamp<p.stamp) then newest=p end
        end
    end
    if newest then return app.L("Archiv · zuletzt erlernt ","Saved · last learned ")..#newest.ids.." · "..(GetServerTime()-newest.stamp).." s · "..app.reason(newest.status) end
end

-- Filter paths, never translated names or sorted positions. Parent filters
-- include all descendants in Camelot, including explicitly forwarded filters.
local tree,lookup,source
function W.invalidate()source=nil end
function W.categories()
    if source and source==AuctionCategories and #tree>0 then return tree,lookup end
    tree,lookup,source={},{},AuctionCategories
    local function walk(nodes,parent,depth)
        for _,node in ipairs(nodes or {}) do
            local filters,parts={},{}
            for _,f in ipairs(node.filters or {}) do
                if int(f.classID,0) then
                    local tup={f.classID,f.subClassID or -1,f.inventoryType or -1}
                    local sig=table.concat(tup,".")
                    if not filters[sig] then filters[sig]=tup;parts[#parts+1]=sig end
                end
            end
            table.sort(parts)
            local sig=table.concat(parts,",")
            local hash=0
            for i=1,#sig do hash=(hash*131+sig:byte(i))%2147483647 end
            local id=(parent and parent.id or "C").."/"..hash
            local row={id=id,name=node.name,signature=sig,filters=filters,depth=depth,parent=parent}
            if lookup[id] then lookup[id].collision=true;row.collision=true end
            tree[#tree+1]=row;lookup[id]=row
            walk(node.subCategories,row,depth+1)
        end
    end
    walk(source,nil,0)
    return tree,lookup
end

local function changed(t)t.revision=(t.revision or 0)+1 end
function W.group(op,id,name)
    local t=W.store()
    if not t then return end
    if op=="new" then
        if not validText(name) or count(t.groups)>=64 then return end
        id=t.nextGroup;t.nextGroup=id+1;t.groups[id]={name=name}
    elseif not t.groups[id] then return
    elseif op=="rename" and validText(name) then t.groups[id].name=name
    elseif op=="delete" then
        for _,f in pairs(t.stars) do f.groups[id]=nil end
        t.groups[id]=nil
        if t.active==id then t.active=nil end
    else return end
    changed(t)
    return id
end
function W.select(id)
    local t=W.store()
    if not t or id and not t.groups[id] then return end
    t.active=id
    changed(t)
    return true
end
function W.filter(q,lo,hi,trade,ceiling)
    local t=W.store()
    if not t or not int(q,0) or q>8 or not int(lo,0) or not int(hi,0) or hi>999 or hi~=0 and hi<lo
        or not int(ceiling,0) or type(trade)~="boolean" then return end
    t.filter={quality=q,min=lo,max=hi,trade=trade,ceiling=ceiling}
    changed(t)
    return true
end
function W.member(key,id)
    local t=W.store()
    local f=t and t.stars[key]
    if not f or not t.groups[id] then return end
    f.groups[id]=not f.groups[id] or nil
    changed(t)
    return true
end
local function linkKey(link)
    if type(link)~="string" then return end
    local v=link:match("|H(item:[^|]+)|h") or link:match("^(item:[^|]+)$")
    if v and #v<=512 and v:match("^item:%d+:[%d:%-]*$") then return v end
end
function W.star(value,maxPrice)
    local t=W.store()
    if not t or maxPrice and not int(maxPrice,0) then return end
    local f,key
    if type(value)=="table" and (value.collision or not value.signature or value.signature=="") then return end
    if type(value)=="table" and value.signature and not value.collision and value.signature~="" then
        key=value.id
        f={category=key,signature=value.signature,label=value.name,locale=GetLocale and GetLocale()}
    else
        local link=linkKey(value)
        local full=type(value)=="string" and #value<=64 and value:match("^%d+/%d+/%d+/%d+$")
        local id=tonumber(link and link:match("^item:(%d+)") or full and full:match("^(%d+)") or value)
        if not int(id,1) or id>2147483647 then return end
        key=link or full or "I"..id
        f={id=id,exact=link or full}
    end
    local old=t.stars[key]
    if not old and count(t.stars)>=2048 then return end
    f.max=maxPrice or old and old.max or 0
    f.groups=old and old.groups or {}
    if t.active then f.groups[t.active]=true end
    t.stars[key]=f
    changed(t)
    return key
end
function W.edit(key,op,limit)
    local t=W.store()
    local f=t and t.stars[key]
    if not f then return end
    if op=="drop" then t.stars[key]=nil
    elseif op=="toggle" and t.active then f.groups[t.active]=not f.groups[t.active] or nil
    elseif op=="max" and int(limit,0) then f.max=limit
    else return end
    changed(t)
    return true
end

-- Compile once per full scan. With no saved categories the normal plan
-- only adds explicit IDs. No per-lot category traversal or metadata polling.
function W.attach(r)
    local t=W.store()
    if not t or not next(t.stars) then return end
    local _,cats=W.categories()
    local explicit,byClass,memo={},{},{}
    for key,f in pairs(t.stars) do
        if f.id then explicit[f.id]=true
        else
            local cat=cats[key]
            if cat and not cat.collision and f.signature==cat.signature then
                f.label,f.locale=cat.name,GetLocale and GetLocale()
                for _,v in pairs(cat.filters) do
                    local index=byClass[v[1]] or {}
                    byClass[v[1]]=index
                    index[#index+1]={v[2],v[3],key}
                end
            end
        end
    end
    local broad=next(byClass)~=nil and type(C_Item.GetItemInfoInstant)=="function"
    r.watch={items={},unknown=0,overflow=0,revision=t.revision,active=0}
    local data=r.watch
    function r.include(id)
        if memo[id]~=nil then return memo[id] end
        memo[id]=false
        local tags
        if broad then
            local found,_,_,_,_,class,sub=C_Item.GetItemInfoInstant(id)
            if found~=id or class==nil or sub==nil then data.unknown=data.unknown+1
            elseif byClass[class] then
                local inv
                for _,f in ipairs(byClass[class]) do
                    if f[1]==-1 or sub==f[1] then
                        if f[2]~=-1 and inv==nil then inv=C_Item.GetItemInventoryTypeByID and C_Item.GetItemInventoryTypeByID(id) or false end
                        if f[2]==-1 or inv==f[2] then
                            tags=tags or {};tags[f[3]]=true
                        elseif inv==false then data.unknown=data.unknown+1 end
                    end
                end
            end
        end
        if not tags and not explicit[id] then return false end
        if data.active>=8192 and not explicit[id] then data.overflow=data.overflow+1;return false end
        data.items[id]={tags=tags}
        data.active=data.active+1
        memo[id]=true
        return true
    end
    function r.variant(id,link)
        local v=data.items[id]
        if not v then return end
        local ref=linkKey(link)
        if not ref or not ref:match("^item:"..id..":") then return end
        v.variants=v.variants or {}
        if not v.variants[ref] then
            if (v.n or 0)<32 then v.variants[ref]=true;v.n=(v.n or 0)+1
            else v.truncated=true end
        end
    end
    function r.watchInfo(id)
        local rec=data.items[id]
        if rec and C_Item.GetItemInfo then
            local name,_,quality,_,level,_,_,_,_,icon,_,_,_,bind=C_Item.GetItemInfo(id)
            rec.name,rec.icon,rec.quality,rec.level,rec.bind=name,icon,quality,level,bind
        end
    end
end
local function series(scope,key,ref)
    return table.concat({scope,key,ref and "I:one" or "C:unit",ref or "-"},"|")
end
local journal,write=H.index,H.write
W.series,W.sweep=H.series,H.sweep

function W.record(t,scope,key,ref,q,now,run)
    if not scope or not key or not q or type(q.rows)~="table" or not int(q.quantity,1) or not app.recentInput(q,0) or not int(q.updatedAt,1)
        or q.updatedAt>now or now-q.updatedAt>600 or #q.rows>128 then return "ineligible" end
    if q.market and q.market~=scope or q.itemKey and q.itemKey~=key or q.clientFull==false then return "identity" end
    local rows,n,total={},0,0
    for _,a in ipairs(q.rows) do
        if not int(a.unitCopper,1) or not int(a.quantity,1) or not int(a.ownerQuantity,0) or a.ownerQuantity>a.quantity
            or type(a.containsAccount)~="boolean" then return "invalid" end
        total=total+a.quantity
        if a.ownerQuantity==0 and not a.containsAccount and not a.containsOwner then
            rows[#rows+1]=a;n=n+a.quantity
        end
    end
    if total~=q.quantity then return "incomplete" end
    if n==0 then return "no_external" end
    table.sort(rows,function(a,b)return a.unitCopper<b.unitCopper end)
    local sum,median=0
    for _,a in ipairs(rows) do sum=sum+a.quantity;if sum*2>=n then median=a.unitCopper;break end end
    return write(t,series(scope,key,ref),{at=q.updatedAt,scan=run,low=rows[1].unitCopper,median=median,
        qty=n,n=#rows,source="detail_local",quality="complete_local_unverified"})
end

-- Cache the local projection, never promote a full-scan hint to a detail.
local cache
function W.project(t,o,scope,now)
    if cache and cache.t==t and cache.o==o and cache.scope==scope and cache.rev==t.revision
        and now>=cache.at and now-cache.at<5 then return cache.rows,cache.map end
    local rows,map,tags={}, {}, {}
    local function add(id,f,explicit)
        local a=map[id]
        if not a then a={id=id};map[id]=a;rows[#rows+1]=a end
        if explicit then a.explicit=true end
        if not f.exact then a.any=true else a.exact=a.exact or {};a.exact[f.exact]=true end
        if f.max and f.max>0 then a.limit=math.min(a.limit or f.max,f.max) end
    end
    for k,f in pairs(t.stars) do
        if not t.active or f.groups[t.active] then
            if f.id then add(f.id,f,true) else tags[k]=f end
        end
    end
    if not o or not scope or o.scope~=scope or o.build~=select(2,GetBuildInfo()) then o=nil end
    local items=o and o.watch and o.watch.items or {}
    if next(tags) then
        for id,rec in pairs(items) do
            if rec.tags then for k in pairs(rec.tags) do if tags[k] then add(id,tags[k]) end end end
        end
    end
    if #rows==0 then
        cache={t=t,rev=t.revision,at=now,scope=scope,o=o,rows=rows,map=map}
        return rows,map
    end
    for key,v in pairs(o and o.items or {}) do
        local a=map[v.id]
        if a then
            if a.key then a.reason="ambiguous" end
            a.key=key
            for p in pairs(v.tiers or {}) do a.low=math.min(p,a.low or p) end
        end
    end
    local f=t.filter
    local ix=journal(t)
    for _,a in ipairs(rows) do
        local rec=items[a.id] or {}
        a.meta=rec
        local s=o and o.singles and o.singles[a.id]
        if s then
            if a.key then a.reason="ambiguous" end
            a.key,a.ref,a.low,a.item=s.key,s.ref,s.low,true
            if s.why or not s.ref or s.bind~="tradeable" or not s.probe then a.reason=s.why or "unconfirmed" end
        end
        local equivalent=a.any or (a.exact and (a.item and a.ref and a.exact[a.ref] or not a.item and a.key and a.exact[a.key]))
        if not equivalent then a.reason="variant" end
        if not o or now<o.at or now-o.at>900 then a.reason="overview_missing_or_stale"
        elseif not a.key or not a.key:match("^"..a.id.."/%d+/0/0$") then a.reason=o.status and o.status[a.id] or "missing_key"
        elseif not a.reason then
            if (f.quality or 0)>0 and (not rec.quality or rec.quality<f.quality)
                or (f.min or 0)>0 and (not rec.level or rec.level<f.min)
                or (f.max or 0)>0 and (not rec.level or rec.level>f.max)
                or f.trade and (not a.low or rec.bind==1 or rec.bind==4) then a.reason="filter" end
            local ceiling=f.ceiling or 0
            if ceiling>0 then a.limit=math.min(ceiling,a.limit or ceiling) end
            if a.limit and a.low and a.low>a.limit then a.reason="above_limit" end
        end
        if o and a.key and a.reason~="ambiguous" and (not a.item or a.ref) and equivalent then
            a.series=series(scope,a.key,a.ref)
            local v=t.history[ix[a.series]]
            if v and v.at<=now then a.last=v.at end
        end
    end
    local attempts=t.attempts
    if attempts and attempts.scope==scope and o and attempts.at==o.at then
        for _,a in ipairs(rows) do a.visit=attempts.ids[a.id] end
    end
    table.sort(rows,function(a,b)
        if (a.visit or 0)~=(b.visit or 0) then return (a.visit or 0)<(b.visit or 0) end
        if (a.last or 0)~=(b.last or 0) then return (a.last or 0)<(b.last or 0) end
        if a.explicit~=b.explicit then return a.explicit==true end
        return a.id<b.id
    end)
    cache={t=t,rev=t.revision,at=now,scope=scope,o=o,rows=rows,map=map}
    return rows,map
end
function W.extend(plan,ids,scope,now,used,log)
    local t=W.store()
    if not t then return end
    local rows=W.project(t,plan.overview,scope,now)
    local added,shared,held,excluded=0,0,0,{}
    local pins,categories=0,0
    for _,f in pairs(t.stars) do if f.id then pins=pins+1 else categories=categories+1 end end
    if not t.attempts or t.attempts.scope~=scope or t.attempts.at~=plan.overview.at then
        t.attempts={scope=scope,at=plan.overview.at,ids={}}
    end
    t.outcome={scope=scope,at=now,ids={},revision=t.revision}
    plan.observation=t.outcome
    for _,a in ipairs(rows) do
        if a.reason then excluded[a.reason]=(excluded[a.reason] or 0)+1
        elseif plan.expected[a.id] then shared=shared+1
        elseif used+added>=29 then held=held+1
        else
            plan.expected[a.id]=a.key
            if a.item then plan.itemKeys[a.id]=a.key end
            ids[#ids+1]=a.id
            added=added+1
        end
        if not a.reason and plan.expected[a.id] then t.outcome.ids[a.id]="planned" end
    end
    local w=plan.overview.watch or {}
    log(("Favoriten %d | Kategorien %d | Gruppen %d | Treffer %d | geteilt %d | zusätzlich %d | Budget vertagt %d | Metadaten offen %d | Überlauf %d"):format(
        pins,categories,count(t.groups),#rows,shared,added,held,w.unknown or 0,w.overflow or 0))
    for k,n in pairs(excluded) do log("Watch exclusion "..k.." "..n) end
    local o=t.outcome
    o.total,o.shared,o.added,o.held,o.free=#rows,shared,added,held,29-used-added
    for _,f in pairs(t.stars) do
        if f.category then log("Watch category "..f.category.." | "..(f.label or "?")) end
    end
    log(("Watch plan | geteilt %d | zusätzlich %d | frei %d"):format(shared,added,o.free))
    t.outcome.summary=("%d / %d · +%d · budget %d"):format(added+shared,#rows,added,held)
end

function W.finish(plan,report,materials,book,scope,now,log)
    local t=W.store()
    if not t then log("history_schema_unknown | "..tostring(H.error));return end
    local n,skip=0,0
    local p=report.progress
    local valid=(report.state=="done" or report.state=="partial") and report.cleanup=="complete"
        and p and p.remaining==0 and p.completed==(report.stored or 0)+(plan.singleCount or 0)
    local outcome=plan.observation
    local run=tostring(now).."/"..tostring(report.nativeSends)
    for _,a in ipairs(materials) do
        local id=a.itemID
        local single=plan.itemKeys and plan.itemKeys[id]
        local ref=single and plan.overview.singles[id].ref
        local status="rejected"
        if a.cached then status="archive"
        elseif valid and (not plan.expected or plan.expected[id]==a.itemKey) and (not single or ref) then
            local q
            if single then q=plan.singleQuotes and plan.singleQuotes[id]
            else q=book.inspect(scope,a.itemKey,now,600) end
            if q and q.updatedAt>=(plan.startStamp or now) then
                status=W.record(t,scope,a.itemKey,ref,q,now,run)
            else status=plan.singleReasons and plan.singleReasons[id] or "incomplete" end
        end
        if status=="saved" then n=n+1 else skip=skip+1 end
        if outcome and outcome.scope==scope and outcome.ids[id] then
            outcome.ids[id]=status
            t.attempts.ids[id]=now
        end
        if status=="saved" then
            local days=W.series(t,series(scope,a.itemKey,ref),now)
            local z=days[#days]
            log(table.concat({"OHLC",a.itemKey,z.at,z.open or "?",z.max,z.min,z.low,z.samples,z.qty,z.median,z.n}," | "))
            for _,span in ipairs({7,14,30}) do
                local r=H.trend(days,now,span)
                log(table.concat({"Trend",span,r.n,r.gaps,r.center,r.mad,r.delta or "-",r.volume or "-",r.mean3 or "-",r.outliers,r.thin and "thin" or "detail_unverified"}," | "))
            end
        end
        log(("Watch %s | %s"):format(a.itemKey,status))
    end
    if outcome then
        for id,code in pairs(outcome.ids) do
            if code=="planned" then outcome.ids[id]="incomplete";t.attempts.ids[id]=now end
        end
        outcome.saved,outcome.state=n,report.state
        outcome.summary=outcome.summary.." · "..n.." ".."saved"
    end
    cache=nil
    local m=t.migration
    log(m and ("Migration v1>2 | Reihen %d | Tage %d | verworfen 0"):format(m.series,m.days) or "Schema 2")
    local byGroup={}
    for _,f in pairs(t.stars) do for k in pairs(f.groups) do byGroup[k]=(byGroup[k] or 0)+1 end end
    for id in pairs(t.groups) do log(("Watch group %d | %d | active=%s"):format(id,byGroup[id] or 0,tostring(id==t.active))) end
    log("Historie Kapazität | 2048 Reihen | 6 letzte Punkte / 48h | 35 UTC-Tage | 13 Wochen | offen bei fehlenden Einzelwerten")
    log(("Historie v2 | lokal, Attribution/Frische offen | gespeichert %d | ausgelassen %d | Serien %d/2048 | bereinigt %d | verdrängt %d"):format(
        n,skip,count(t.history),W.sweep(t,now),t.evicted or 0))
end
