-- SPDX-License-Identifier: MIT
-- Session evidence. Static hints and the last saved visit cannot authorize a purchase.
local _,app=...
local A={revision=0}
app.skillAccess=A
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g=pcall(fn,...)
    if ok then return a,b,c,d,e,f,g end
end
local function num(x) return type(x)=="number" and x>=0 and x%1==0 and x<1e12 end
local function idOf(s,tag)
    if type(s)=="string" then
        return tonumber(s:match("|H"..tag..":(%d+)[:|]") or s:match("^"..tag..":(%d+):") or s:match("^"..tag..":(%d+)$"))
    end
end
local spells,items,ambiguous={},{},{}
local products,materials={},{}
local function index(map,key,value)
    if not map[key] then map[key]={} end
    map[key][value]=true
end
for skill,book in pairs(app.testCatalog) do
    for id,r in pairs(book) do
        if spells[id] then ambiguous[id]=true end
        spells[id]=skill
        local output=(app.referenceOutputs or {})[id]
        if output then index(products,output[1],id) end
        for item in pairs(r.ingredients or {}) do index(materials,item,skill) end
        if r.scroll then
            if items[r.scroll] then ambiguous[id]=true;ambiguous[items[r.scroll]]=true end
            items[r.scroll]=id
        end
    end
end
for item,set in pairs(materials) do
    local ids={}
    for skill in pairs(set) do ids[#ids+1]=skill end
    table.sort(ids)
    materials[item]=table.concat(ids,",")
end
local ranks={}
for skill,list in pairs(app.routeRankSpells or {}) do
    for cap,id in pairs(list) do ranks[id]={skill=skill,from=cap} end
end
local function binding(item)
    if not (C_Item and C_Item.GetItemInfo) then return end
    local ok,code=pcall(function()
        local _,link,_,_,_,_,_,_,_,_,_,_,_,bind=C_Item.GetItemInfo(item)
        if idOf(link,"item")==item and num(bind) then return bind end
    end)
    if ok then return code end
end
local statuses={available=true,unavailable=true,used=true,header=true}
local function productSpell(item,profession,name)
    local candidates=products[item]
    if not candidates then return nil,"unknown_output" end
    local selected
    for id in pairs(candidates) do
        local skill=spells[id]
        if profession and app.skillData.professions[skill]==profession then
            if selected or ambiguous[id] or ranks[id] then return nil,"ambiguous_output" end
            selected=id
        end
    end
    if not selected then return nil,"profession_mismatch" end
    -- A localized label can veto a mapping, never select one from several.
    local expected=app.recipeNames[selected]
    if not expected or not name or expected~=name then return nil,"recipe_name" end
    return selected
end
local function trainer(i)
    local name,b,c,d,e=read(GetTrainerServiceInfo,i)
    local state
    if statuses[b] and (c==nil or num(c)) then state=b
    elseif statuses[c] and (b==nil or type(b)=="string" and not statuses[b]) then state=c end
    if state=="header" then return end
    local link=read(GetTrainerServiceItemLink,i)
    local id=idOf(link,"spell") or idOf(link,"enchant")
    local fee=read(GetTrainerServiceCost,i)
    local profession,required,met=read(GetTrainerServiceSkillReq,i)
    local product=idOf(link,"item")
    local reason
    if type(link)=="string" and link:find("|H.-|H") then id=nil;reason="link_conflict"
    elseif product then
        if id then id=nil;reason="link_conflict"
        else id,reason=productSpell(product,profession,name) end
    elseif not id then reason=link and "unsupported_link" or "missing_link"
    elseif not spells[id] and not ranks[id] then reason="unknown_spell" end
    local rank=ranks[id]
    return {spell=id,skill=rank and rank.skill or spells[id],from=rank and rank.from,
        linkType=product and "item" or idOf(link,"spell") and "spell" or idOf(link,"enchant") and "enchant" or "?",
        product=product,mapping=reason,met=met,shape=table.concat({type(b),type(c),type(d),type(e),type(met)},","),
        name=name,state=state or "unknown",fee=num(fee) and fee or nil,
        profession=type(profession)=="string" and profession or nil,required=num(required) and required or nil}
end
local function merchant(i)
    local link=read(GetMerchantItemLink,i)
    local item=idOf(link,"item")
    local id=items[item]
    if not item then return {state="missing_link",mapping="missing_link"} end
    if not id and not materials[item] then return end
    local t=read(C_MerchantFrame and C_MerchantFrame.GetItemInfo,i)
    local price,n,left,extra,ok
    if type(t)=="table" then
        price,n,left,extra,ok=t.price,t.stackCount,t.numAvailable,t.hasExtendedCost,t.isPurchasable
        if t.currencyID~=nil or t.itemID and t.itemID~=item then extra=true end
    else
        local name,icon,usable
        name,icon,price,n,left,usable,extra=read(GetMerchantItemInfo,i)
    end
    local stock=left==-1 and "unlimited" or left==0 and "sold" or num(left) and "limited" or "unknown"
    local state=extra~=false and "currency" or stock=="sold" and "sold" or stock=="unknown" and "stock"
        or ok~=true and "access" or not num(price) and "price" or not num(n) or n<1 or id and n~=1 and "bundle" or "listed"
    return {item=item,linkType="item",material=materials[item],shape=type(t)=="table" and "table" or "tuple",
        purchasable=ok,skill=spells[id],spell=id,cost=num(price) and price or nil,pack=num(n) and n or nil,
        stock=stock,bind=binding(item),left=num(left) and left or nil,state=state,extended=extra~=false}
end
local function identity()
    local guid=read(UnitGUID,"npc")
    return type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end
local function begin(kind)
    local npc=identity()
    local count=read(kind=="trainer" and GetNumTrainerServices or kind=="vendor" and GetMerchantNumItems)
    local _,build=read(GetBuildInfo)
    local v={kind=kind,npc=npc,owner=read(UnitGUID,"player"),count=count,at=read(GetServerTime),build=build,rows={},location=read(UnitName,"npc") or "?",
        zone=read(GetRealZoneText) or "?",level=read(UnitLevel,"player"),faction=read(UnitFactionGroup,"player")}
    if CraftDejaForeverAHPhaseFivePrices and app.resolveMarket then
        v.scope,v.marketReason=read(app.resolveMarket,CraftDejaForeverAHPhaseFivePrices)
    end
    if not num(count) or count>512 then v.error="list";return v end
    if not npc then v.error="identity" end
    return v
end
local function row(v,i)
    local getter=v.kind=="trainer" and trainer or merchant
    local o=getter(i)
    if o then
        o.slot=i;v.rows[#v.rows+1]=o
        if o.material then
            v.byMaterial=v.byMaterial or {}
            if v.byMaterial[o.item]~=nil then v.byMaterial[o.item]=false else v.byMaterial[o.item]=o end
        end
        if o.spell then
            v.bySpell=v.bySpell or {}
            if v.bySpell[o.spell]~=nil then v.bySpell[o.spell]=false else v.bySpell[o.spell]=o end
        end
    end
end
function A.scan(kind)
    local v=begin(kind)
    if not v.error then for i=1,v.count do row(v,i) end end
    if identity()~=v.npc then v.error="identity" end
    return v
end
-- Context is private SV only. Never promote a visit to a live offer.
local function scoped(store,owner)
    local h=type(store)=="table" and store.skillHints
    if type(h)~="table" or h.schema~=1 or type(h.visits)~="table" or not owner then return end
    local scope=read(app.resolveMarket,CraftDejaForeverAHPhaseFivePrices)
    local _,build=read(GetBuildInfo)
    local faction=read(UnitFactionGroup,"player")
    if not scope or not faction or not app.clientBuild("market",build) then return end
    local rows={}
    for i=1,math.min(#h.visits,6) do
        local v=h.visits[i]
        if type(v)=="table" and v.owner==owner and v.scope==scope and v.faction==faction and v.build==build
            and num(v.at) and v.at<=GetServerTime() and num(v.npc) and type(v.rows)=="table" and #v.rows<=512
            and type(v.location)=="string" and type(v.zone)=="string" then
            rows[#rows+1]=v
            if v.kind=="trainer" and not rows.trainer then
                rows.trainer=v
                rows.bySpell={}
                for _,r in ipairs(v.rows) do
                    if type(r)=="table" and num(r.spell) and not r.mapping then
                        if rows.bySpell[r.spell]~=nil then rows.bySpell[r.spell]=false else rows.bySpell[r.spell]=r end
                    end
                end
            end
        end
    end
    return rows
end
function A.snapshot()
    local store=CraftDejaForeverAHPhaseFiveTests
    local v=A.visit
    local owner,now,why=read(UnitGUID,"player"),GetServerTime()
    if v then
        if not num(v.at) or v.at>now or now-v.at>600 then why="vendor_stale"
        elseif not owner or v.owner~=owner then why="vendor_owner_mismatch"
        elseif v.npc~=identity() then why="vendor_changed" end
        if why then v=nil end
    end
    return {revision=A.revision,visit=v,visitReason=why,owner=owner,
        hints=scoped(store,owner),prior=type(store)=="table" and store.skillVisits or nil}
end
function A.current(s)
    return A.revision==s.revision and s.owner==read(UnitGUID,"player") and
        (not s.visit or s.visit.error or s.visit.npc==identity() and GetServerTime()<=s.visit.at+600)
end
local function valid(v,src)
    return v and not v.error and v.npc and src.access.owner and v.owner==src.access.owner and v.build and v.build==src.build and app.clientBuild(v.kind,v.build) and
        (v.build~="71542" or v==A.visit and v.npc==identity() and src.access.revision==A.revision and
            v.scope==src.scope and v.marketReason==src.marketReason and v.marketReason~="market_conflict" and
            v.marketReason~="ruleset_conflict" and v.marketReason~="unsupported_client") and
        num(v.at) and v.at<=src.at and src.at-v.at<=600 and num(src.level) and v.level==src.level
        and v.faction==src.faction and (v.faction=="Horde" or v.faction=="Alliance")
end
local function find(v,id)
    if v.bySpell then
        if v.bySpell[id]==false then return nil,"conflict" end
        return v.bySpell[id]
    end
    local result
    for _,o in ipairs(v.rows) do
        if type(o)=="table" and o.spell==id then
            if result then return nil,"conflict" end
            result=o
        end
    end
    return result
end
local function place(v)return v.location.." #"..v.npc.." · "..v.zone end
-- A prior visit may suppress a stale reference but never provide current stock.
function A.material(src,id)
    local s=src.access
    local v=s.visit
    local function match(visit)
        if visit.byMaterial then
            if visit.byMaterial[id]==false then return nil,"conflict" end
            return visit.byMaterial[id]
        end
        local found
        for _,o in ipairs(visit.rows or {}) do
            if type(o)=="table" and o.item==id and o.material then
                if found then return nil,"conflict" end
                found=o
            end
        end
        return found
    end
    if v and v.kind=="vendor" then
        local o,err=match(v)
        if err or v.error then return nil,err or v.error end
        if v.scope~=src.scope or v.marketReason~=src.marketReason then return nil,"context" end
        if o then
            if not valid(v,src) then return nil,"context" end
            if o.state~="listed" then return nil,o.state end
            -- Be conservative when the stock count could refer to individual units.
            local packs
            if o.left then packs=math.floor(o.left/o.pack) end
            return {packCopper=o.cost,packQuantity=o.pack,stockPacks=packs,unlimited=o.stock=="unlimited",
                updatedAt=v.at,npc=v.npc,source="visit"},"visit"
        end
    end
    for _,old in ipairs(s.hints or {}) do
        if old.kind=="vendor" then
            local item,err=match(old)
            if err then return nil,"conflict" end
            if item then
                if item.state~="listed" or not num(item.pack) or item.pack==0 or not num(item.cost) then return nil,"historical" end
                return nil,"historical",{visit=old,item=item}
            end
        end
    end
    -- Legacy snapshots have no owner. Only suppress a static estimate.
    local prior=s.prior and s.prior.vendor
    if type(prior)=="table" and type(prior.rows)=="table" and match(prior) then return nil,"historical" end
end
function A.options(m,r,src,options)
    local s=src.access
    local v=s.visit
    local out={}
    local function gap(code)m.gaps[r.id]=code end
    if ambiguous[r.id] or spells[r.id]~=m.skill then gap("mapping");return out end
    local faction=(app.recipeFaction or {})[r.id]
    if faction and faction~=src.faction then gap("faction");return out end
    local paper=r.scroll and m.read(r.scroll)
    if paper then
        if paper.bind==nil then paper.bind=binding(r.scroll) or false end
        m.paper[r.id]={bags=paper.bags,held=paper.reserved,bind=paper.bind,
            price=paper.curve and paper.curve.lowest,key=paper.key,reason=paper.reason}
        if (paper.bags or 0)>0 then gap(paper.bags<=paper.reserved and "reserved" or "owned") elseif paper.bind==0 and not paper.curve then gap("market") else gap("template") end
    end
    local o,err
    if valid(v,src) then o,err=find(v,r.id) end
    if err then gap(err);return out end
    if o then
        m.sources[r.id]={location=place(v),kind=v.kind,row=o,at=v.at}
        if v.kind=="trainer" then
            if o.state~="available" then gap(o.state)
            elseif o.mapping or (o.met~=nil and o.met~=true) or o.product and
                (o.product~=r.referenceOutput or o.name~=r.name or not o.required or o.profession~=m.page.name) then gap("conflict")
            elseif not num(o.fee) then gap("fee")
            elseif o.from or r.specialization or o.required and (o.required>m.start or o.profession~=m.page.name)
                or r.required>m.start then gap("requirements")
            else
                -- Available is evidence for this character now, never for a future level.
                out[#out+1]={kind="trainer",skill=m.skill,spell=r.id,npc=v.npc,at=v.at,build=v.build,
                    rank=m.cap,location=place(v),proof="Trainer / available",fee=o.fee,cost=0,
                    required=math.max(r.required,o.required or 0),level=v.level,faction=v.faction,quantity=1,available=true,
                    requirementsMet=true,reputationMet=true,specializationMet=true}
            end
        else gap(o.state=="listed" and "binding" or o.state) end
    end
    -- A link, count or generic "usable" alone proves neither learning nor a free fee.
    -- Only a separate, complete character proof can promote a template.
    for _,a in ipairs(options) do
        if a.kind=="owned" and paper and paper.bind~=false and a.bind==paper.bind then out[#out+1]=a
        elseif a.kind=="vendor" and o and v.kind=="vendor" and o.state=="listed" and o.item==a.template
            and o.bind~=nil and o.bind==a.bind and a.npc==v.npc and o.cost==a.cost and a.at==v.at and a.stock==1 then out[#out+1]=a
        elseif a.kind=="auction" and paper and paper.bind==0 and a.bind==0 and paper.key==a.key and paper.at==a.at and paper.curve
            and paper.source=="forever_native_diagnostic" and paper.curve.lowest==a.cost
            and a.stock==1 then out[#out+1]=a end
    end
    return out
end
local function liveRank(m,page,src,cap)
    local v=src.access and src.access.visit
    local spell=((app.routeRankSpells or {})[page.skill] or {})[cap]
    if cap~=page.maximum or not spell or not valid(v,src) or v.kind~="trainer" then return end
    local o,problem=find(v,spell)
    if not o then return nil,problem end
    if o.state~="available" then return nil,o.state end
    if o.met~=nil and o.met~=true then return nil,"requirements" end
    for _,r in ipairs(app.trainerLocations) do
        if r.profession==page.skill and r.fromCap==cap and r.npc==v.npc and not r.book
            and (r.side=="Both" or r.side==v.faction) and o.from==cap then
            if o.required and (o.profession~=page.name or o.required~=r.skill) then return nil,"conflict" end
            return {kind="trainer",spell=spell,skill=page.skill,from=cap,to=r.toCap,required=r.skill,level=r.level,
                faction=v.faction,available=true,confirmed=true,build=v.build,at=v.at,location=place(v),cost=o.fee}
        end
    end
    return nil,"mapping"
end
function A.ranks(m,page,src)
    local cap,at=m.cap,m.start
    m.paper={}
    local seen={}
    while m.goal>cap do
        local r,reason=liveRank(m,page,src,cap)
        if not src.access and src.ranks then r=src.ranks[cap] end
        if not r then reason=reason or "unknown"
        elseif r.confirmed~=true or not num(r.spell) or seen[r.spell] or r.skill~=page.skill or r.from~=cap
            or not num(r.to) or r.to<=cap or r.to>450 or not num(r.required) or r.required>cap
            or r.build~=src.build or not num(r.at) or r.at>src.at or src.at-r.at>600
            or not r.location or (r.kind~="trainer" and r.kind~="book" and r.kind~="quest") then reason="mapping"
        elseif not num(src.level) or not num(r.level) or src.level<r.level or not src.faction or
            (r.faction~="Both" and r.faction~=src.faction) then reason="requirements"
        elseif r.kind=="book" and (not num(r.item) or r.item<1 or r.bindingVerified~=true or r.usable~=true or r.stockVerified~=true)
            or r.kind=="quest" and (not num(r.quest) or r.quest<1 or r.requirementsMet~=true) then reason="requirements"
        elseif r.available~=true then reason="unavailable"
        elseif not num(r.cost) then reason="fee" end
        if reason then
            m.rankEvents[#m.rankEvents+1]={at=cap,reason=reason,hint=cap==page.maximum and page.nextRank or nil}
            break
        end
        seen[r.spell]=true
        at=math.max(at,r.required)
        m.rankAt[r.to]=at
        m.rankEvents[#m.rankEvents+1]={at=at,from=cap,to=r.to,cost=r.cost,kind=r.kind,location=r.location,
            spell=r.spell,confirmed=true}
        cap=r.to
    end
    m.target=math.min(m.goal,cap)
end
-- Per-UI-session counters survive detail rotation. String records can be read
-- without executing a SavedVariables file. Do not copy player GUIDs into TXT.
local J={counts={started=0,completed=0,cancelled=0,failed=0,coalesced=0,irrelevant=0,nativeSends=0,events=0},serial=0}
app.skillSession=J
local limits={compact=48,sales=48,craft=64,header=1,trainer=5,vendor=5,plans=16,actions=64,errors=32,history=2,scan=16}
function J.count(key,n)
    J.counts[key]=(J.counts[key] or 0)+(n or 1)
end
function J.event(key)
    J.count("event."..key);J.count("events")
    J.serial=J.serial+1
end
local function encode(line)
    return (line:gsub("%%","%%25"):gsub('"',"%%22"):gsub("\\","%%5C"):gsub("\t","%%09"))
end
function J.write(area,text)
    local s=J.active
    if not s or s.closed then return end
    if area=="errors" then J.count("alerts");J.previous=nil end
    J.serial=J.serial+1
    local prefix="CDJS|"..s.id.."|"..area.."|"..J.serial.."|"
    local bucket=s[area] or {}
    s[area]=bucket
    if #bucket>=limits[area] then
        local drop=1
        if area=="compact" then
            -- Pin the first run. Prefer losing ordinary repetitions over
            -- recent changes of merchant or of economic evidence.
            drop=2
            for i=2,#bucket-8 do
                if bucket[i][1]:find("|regular|",1,true) then drop=i;break end
            end
            J.count("compactLostPlans",tonumber(bucket[drop][1]:match("|runs=(%d+)")) or 1)
        elseif area=="plans" then
            J.count("plansRotated")
        end
        local old=table.remove(bucket,drop)
        J.count("omitted."..area,#old)
    end
    local block={}
    bucket[#bucket+1]=block
    for line in text:gmatch("[^\r\n]+") do
        if #block<520 and #line<=1024 then block[#block+1]=prefix..encode(line)
        else J.count("omitted."..area) end
    end
end
-- Separate from the rolling full plan records. No player or market names.
function J.compact(m,t,key,important)
    local s=J.active
    if not s or s.closed then return end
    local prev=J.previous
    local n=J.counts.completed
    local block=s.compact and s.compact[#s.compact]
    if prev and block and prev.key==key and prev.last+1==n and not important then
        prev.last=n
        prev.total=prev.total+math.floor(t.elapsed*1e6+.5)
        table.remove(s.compact)
        J.count("compactMerged")
    else
        local changed=not prev or important or prev.vendor~=m.vendorSignature
        prev={key=key,version=m.generation,first=n,last=n,at=m.at,total=math.floor(t.elapsed*1e6+.5),
            vendor=m.vendorSignature,kind=changed and "change" or "regular"}
        J.previous=prev
    end
    J.write("compact",prev.kind.."|runs="..(n-prev.first+1).."|plans="..prev.first.."-"..n..
        "|time="..prev.at.."-"..m.at.."|version="..tostring(prev.version).."-"..tostring(m.generation).."|lastDetail="..J.serial.."|us="..prev.total.."|"..key)
end
local function field(x) if x==nil then return "?" end return tostring(x) end
local function visitText(v,label)
    local lines={table.concat({"Skill","visit",v.kind,field(v.npc),v.location or "?",v.zone or "?",field(v.build),
        field(v.level),field(v.faction),v.error or "visible",#v.rows,field(v.at),label,field(v.blocks),field(v.peak)}," | ")}
    -- Bound login and export work for unusually large lists. Raw latest
    -- skillVisits still holds the full snapshot, independently of these rows.
    local limit=64
    if #v.rows>limit then
        J.count("omitted."..label,#v.rows-limit)
        lines[#lines+1]="Skill | omitted | "..(#v.rows-limit)
    end
    for i=1,math.min(limit,#v.rows) do
        local r=v.rows[i]
        lines[#lines+1]=table.concat({"Skill","offer",field(r.slot),field(r.spell),field(r.item),r.state or "?",
            field(r.cost or r.fee),field(r.pack),field(r.stock),field(r.left),field(r.skill),field(r.from),
            field(r.required),field(r.profession),field(r.name),field(r.bind),field(r.extended),
            field(r.linkType),field(r.product),field(r.met),field(r.shape),r.mapping or "-",field(r.material),field(r.purchasable)}," | ")
    end
    return table.concat(lines,"\n")
end
function J.start(version)
    if J.active then return end
    local db=CraftDejaForeverAHPhaseFiveTests or {}
    CraftDejaForeverAHPhaseFiveTests=db
    db.skillSessions=db.skillSessions or {}
    if #db.skillSessions>=4 then table.remove(db.skillSessions,1) end
    db.sessionSerial=(db.sessionSerial or 0)+1
    local now=GetServerTime()
    local s={id=now.."-"..db.sessionSerial,start=now,version=version,build=select(2,GetBuildInfo()),counts=J.counts}
    J.active=s
    db.skillSessions[#db.skillSessions+1]=s
    J.write("header",table.concat({"START",version,s.build,now}," | "))
    for _,kind in ipairs({"trainer","vendor"}) do
        local old=db.skillVisits and db.skillVisits[kind]
        if old and old.kind==kind and type(old.rows)=="table" then J.write("history",visitText(old,"historical")) end
    end
end
-- Streaming measurements precede rotation, including unfinished jobs.
function J.block(dt,version,profession,distance,trigger,mode,operation)
    local c=J.counts
    local ns=math.floor(dt*1e9+.5)
    J.count("measuredBlocks")
    J.count("measuredNs",ns)
    if ns>8000000 then J.count("above8ms") end
    if ns>=16000000 then J.count("atLeast16ms") end
    if not c.maxBlockNs or ns>c.maxBlockNs then
        c.maxBlockNs=ns
        J.peak=table.concat({version,profession,distance,trigger,mode,operation},"/")
    end
end
function J.finish()
    if app.skillAttempts then app.skillAttempts.close() end
    local s=J.active
    if not s or s.closed then return end
    local attempts=J.counts["craft.started"]
    if attempts then
        J.counts["craft.unclearPer10000"]=math.floor(10000*(J.counts["craft.unclear"] or 0)/attempts+.5)
    end
    local outstanding=J.counts.started-J.counts.completed-J.counts.cancelled-J.counts.failed
    if outstanding>0 then
        J.count("cancelled",outstanding)
        J.write("errors","Skill | cancelled | logout | "..outstanding)
    end
    local n=0
    local stats={}
    for k,v in pairs(J.counts) do
        stats[#stats+1]=k.."="..v
        if k:match("^omitted%.") then n=n+v end
    end
    table.sort(stats)
    s.closed=GetServerTime()
    s.summary="CDJS|"..s.id.."|summary|"..(J.serial+1).."|END "..s.closed.." | omitted="..n.." | "..table.concat(stats," ")..
        " | detailCount="..#(s.plans or {}).." compactCount="..#(s.compact or {})..
        " | peakContext="..(J.peak or "?").." | above8="..(J.counts.above8ms or 0).." atLeast16="..(J.counts.atLeast16ms or 0)
end

-- Compare facts, not timestamps. A changed page, NPC or owner invalidates the
-- previous snapshot even if every displayed price happens to be the same.
local function equal(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
A.equal=equal
local function sameVisit(old,v)
    return old and v.at and old.at and v.at-old.at>=0 and v.at-old.at<600 and old.kind==v.kind and old.owner==v.owner and
        old.scope==v.scope and old.marketReason==v.marketReason and old.npc==v.npc and old.build==v.build and old.level==v.level and old.faction==v.faction and old.error==v.error
end
local function publish(v,log,unchanged)
    if unchanged and sameVisit(A.visit,v) and #A.visit.rows==#v.rows then
        J.count("irrelevant");return
    end
    A.revision=A.revision+1
    A.change=A.visit and "update" or "opened"
    A.visit=v
    local store=CraftDejaForeverAHPhaseFiveTests or {}
    CraftDejaForeverAHPhaseFiveTests=store
    if type(store.skillVisits)~="table" then store.skillVisits={} end
    -- Do not serialize duplicate indexes or the owner token.
    local saved={}
    for k,value in pairs(v) do if k~="scope" and k~="marketReason" and k~="bySpell" and k~="byMaterial" and k~="owner" then saved[k]=value end end
    store.skillVisits[v.kind]=saved
    if store.skillHints==nil then store.skillHints={schema=1,visits={}} end
    local h=store.skillHints
    if type(h)=="table" and h.schema==1 and type(h.visits)=="table" and #h.visits<=6 and v.npc and v.owner and v.scope then
        local list=h.visits
        for i=#list,1,-1 do
            local old=list[i]
            if type(old)=="table" and old.kind==v.kind and old.npc==v.npc and old.build==v.build and old.scope==v.scope and old.owner==v.owner then
                table.remove(list,i)
            end
        end
        if not v.error then
            local hint={owner=v.owner,scope=v.scope}
            for k,value in pairs(saved) do hint[k]=value end
            table.insert(list,1,hint)
        end
        if #list>6 then table.remove(list) end
    end
    J.count(v.kind..".snapshots")
    for _,r in ipairs(v.rows) do if r.mapping then J.count("mapping."..r.mapping) end end
    log(visitText(v,"observed"),v.kind)
    app.skillView.invalidate("access")
end
function A.install(log,version)
    if app.skillAttempts and CreateFrame then app.skillAttempts.install() end
    if A.frame or not CreateFrame then return end
    local f=CreateFrame("Frame")
    A.frame=f
    local pending,kind,epoch=false,nil,0
    for _,ev in ipairs({"TRAINER_SHOW","TRAINER_UPDATE","TRAINER_SERVICE_INFO_NAME_UPDATE","TRAINER_CLOSED",
        "MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","PLAYER_LEAVING_WORLD","PLAYER_LOGIN","PLAYER_LOGOUT"}) do pcall(f.RegisterEvent,f,ev) end
    local function clear()
        if A.visit then A.change="closed";A.visit=nil;A.revision=A.revision+1;app.skillView.invalidate("access") end
    end
    local function scan()
        pending=false
        if not kind then return end
        local stamp=epoch
        local v=begin(kind)
        local pos=1
        local unchanged=sameVisit(A.visit,v)
        v.blocks,v.peak=0,0
        local function step()
            if stamp~=epoch then J.count("staleNPC");return end
            if identity()~=v.npc or read(UnitGUID,"player")~=v.owner then
                clear();log("Skill | access_error | changed");return
            end
            local clock=GetTimePreciseSec
            local start=clock and clock()
            if not v.error then
                for i=pos,math.min(pos+23,v.count) do
                    local ok=pcall(row,v,i)
                    if not ok then v.error="row";break end
                    if unchanged then
                        local n=#v.rows
                        if n>0 and not equal(v.rows[n],A.visit.rows[n]) then unchanged=false end
                    end
                    pos=i+1
                    if start and clock()-start>=.001 then break end
                end
            end
            if stamp~=epoch then J.count("staleNPC");return end
            v.blocks=v.blocks+1
            if start then v.peak=math.max(v.peak,(clock()-start)*1000) end
            if not v.error and pos<=v.count then C_Timer.After(0,step);return end
            local npc,owner=identity(),read(UnitGUID,"player")
            if stamp~=epoch or npc~=v.npc or owner~=v.owner then return end
            publish(v,log,unchanged)
        end
        step()
    end
    f:SetScript("OnEvent",function(_,ev)
        if ev=="PLAYER_LOGIN" then J.start(version or "model");return end
        if ev=="PLAYER_LOGOUT" or ev=="PLAYER_LEAVING_WORLD" then app.skillProject.stop("logout") end
        if ev=="PLAYER_LOGOUT" then epoch=epoch+1;kind=nil;J.start(version or "model");J.finish();return end
        J.event(ev)
        local incoming=ev:find("TRAINER") and "trainer" or "vendor"
        if ev=="PLAYER_LEAVING_WORLD" or ev:find("CLOSED") then
            if ev=="PLAYER_LEAVING_WORLD" or kind==incoming then epoch=epoch+1;kind=nil;clear() end
            return
        end
        if ev:find("_SHOW") then
            if kind~=incoming or A.visit and A.visit.npc~=identity() then clear() end
            kind=incoming;J.count(kind..".visits")
            J.write("actions","open "..kind.." | npc="..field(identity()))
        end
        if kind~=incoming then J.count("irrelevant");return end
        epoch=epoch+1
        if pending then J.count("coalesced");return end
        pending=true
        C_Timer.After(.08,scan)
    end)
end

-- A wallet delta is not a receipt. A correlation never credits sales, reduces
-- a quote or changes inventory. Store small, private project summaries only.
local Q={}
app.skillProject=Q
local focus,pending,sample
local function clock() return (GetTimePreciseSec or GetServerTime)() end
local function liveContext(x)
    local db=CraftDejaForeverAHPhaseFivePrices
    return x and app.clientBuild("vendor",x.build) and read(UnitGUID,"player")==x.owner and select(2,GetBuildInfo())==x.build
        and UnitFactionGroup("player")==x.faction and ((db and read(app.resolveMarket,db) or nil)==x.scope)
end
local function logMove(x,r)
    J.write("actions",table.concat({"purchase",x.skill,x.goal,r.at,r.status,r.reason,r.delta or "?",r.item or "?",
        r.units or "?",r.pack or "?",r.price or "?",r.npc or "?",x.plausible,"no_receipt"}," | "))
end
local function save(x,r)
    r.at=GetServerTime()
    if r.status=="plausible" then x.plausible=x.plausible-r.delta else x.open=x.open+1 end
    if #x.moves>=16 then table.remove(x.moves,1);x.rotated=x.rotated+1 end
    x.moves[#x.moves+1]=r
    x.pending=nil
    logMove(x,r)
end
function Q.stop(reason)
    if pending and focus then
        local r=pending.sample or sample(focus)
        if r.bad or r.delta~=0 or r.item then
            r.reason=reason;r.status="open"
            save(focus.x,r)
        else focus.x.pending=nil end
    end
    focus,pending=nil,nil
end
local function valid(x)
    if type(x)~="table" or type(x.moves)~="table" or #x.moves>16 or type(x.used)~="table" then return false end
    for _,k in ipairs({"skill","goal","wallet","start","planned","through","actions","gain","resolved","aggregate","open","plausible","rotated","units","created"}) do
        if not num(x[k]) then return false end
    end
    for id,n in pairs(x.used) do if not num(id) or not num(n) then return false end end
    for _,r in ipairs(x.moves) do
        if type(r)~="table" or (r.status~="plausible" and r.status~="open") or type(r.reason)~="string" or
            not num(r.at) or r.delta~=nil and (type(r.delta)~="number" or not num(math.abs(r.delta))) or
            r.item and (not num(r.item) or type(r.units)~="number" or not num(math.abs(r.units))) or
            r.pack and (not num(r.pack) or not num(r.price)) or r.npc and not num(r.npc) then return false end
    end
    return (not x.cash or num(x.cash)) and (not x.prev or num(x.prev)) and
        (not x.product or num(x.product)) and (not x.initial or num(x.initial))
end
local function get(m,d)
    local db=CraftDejaForeverAHPhaseFiveTests
    local f=UnitFactionGroup("player")
    if not app.clientBuild("vendor",d.build) or not (type(db)=="table" and d.owner and f and d.scope and d.build and num(m.money)) then return end
    if db.projects==nil then db.projects={schema=1,items={}} end
    local t=db.projects
    if type(t)~="table" or t.schema~=1 or type(t.items)~="table" or #t.items>24 then return end
    local list=t.items
    for i,x in ipairs(list) do
        if not valid(x) then return end
        if d.owner==x.owner and d.scope==x.scope and d.build==x.build and f==x.faction and d.goal==x.goal and d.skill==x.skill then
            if i>1 then table.remove(list,i);table.insert(list,1,x) end
            if x.pending then save(x,{status="open",reason="interrupted"}) end
            return x
        end
    end
    local x={owner=d.owner,faction=f,build=d.build,scope=d.scope,skill=d.skill,goal=d.goal,created=m.at,
        wallet=m.money,start=m.start,planned=m.best.crafts,through=m.best.target,units=0,actions=0,gain=0,resolved=0,aggregate=0,
        used={},moves={},plausible=0,open=0,rotated=0}
    if #list==24 then table.remove(list);t.evictions=(tonumber(t.evictions) or 0)+1 end
    table.insert(list,1,x)
    return x
end
function Q.attach(m)
    Q.stop("replan")
    local d=m.plan
    local x=get(m,d)
    if not x then return end
    -- Watch the current route, its products and other goods on this vendor
    -- page. No full bag traversal. No backfill when reopening the panel.
    local v=d.visit
    local a={x=x,money=m.money,bags={},quotes={},visit=v}
    for id in pairs(m.best.lines) do
        local p=m.prices[id]
        a.bags[id]=p.bags
        if p.vendorState=="visit" then a.quotes[id]=p.vendor end
    end
    for id in pairs(m.best.remaining) do a.bags[id]=app.bagCount(id) end
    if v and v.kind=="vendor" then
        for i,r in ipairs(v.rows) do
            if i>64 then a.wide=true;break end
            if r.item and a.bags[r.item]==nil then a.bags[r.item]=app.bagCount(r.item) end
        end
    end
    if d.product and not x.product then x.product=d.product;x.initial=a.bags[d.product] end
    if x.product~=d.product then x.mixed=true end
    focus=a
    return x
end
function Q.interrupt(reason)
    if focus then focus.other=reason end
    if pending then pending.other=reason end
end
function Q.note(ev)
    if not focus or ev~="BAG_UPDATE_DELAYED" and ev~="PLAYER_MONEY" then return end
    if not pending then pending={since=clock(),checks=0};focus.x.pending=true end
    pending[ev]=true
end
sample=function(a)
    local wallet=GetMoney()
    local r={delta=num(wallet) and wallet-a.money or nil,npc=a.visit and a.visit.npc}
    if not r.delta then r.bad="wallet" end
    for id,n in pairs(a.bags) do
        local after=app.bagCount(id)
        if not after then r.bad="bags"
        elseif after~=n then
            if r.item then r.bad="multiple" else r.item,r.units=id,after-n end
        end
    end
    local p=r.item and a.quotes[r.item]
    if p then r.price,r.pack=p.packCopper,p.packQuantity end
    return r
end
local function classify(a,t,r)
    if not liveContext(a.x) then return "context" end
    if t.other or a.other then return t.other or a.other end
    if clock()-t.since>1.2 then return "late" end
    if r.bad then return r.bad end
    local v=a.visit
    if not v or v.kind~="vendor" then return "no_vendor" end
    if v~=A.visit or identity()~=v.npc or GetServerTime()<v.at or GetServerTime()-v.at>600 then return "changed" end
    if not (t.PLAYER_MONEY and t.BAG_UPDATE_DELAYED and r.item and r.delta<0 and r.units>0) then return "incomplete" end
    local p=a.quotes[r.item]
    if not p or p.npc~=v.npc or a.wide then return "no_quote" end
    if not v.byMaterial or not v.byMaterial[r.item] or v.byMaterial[r.item].cost~=r.price or
        v.byMaterial[r.item].pack~=r.pack then return "changed" end
    if r.units%r.pack~=0 then return "pack" end
    local packs=r.units/r.pack
    if not p.unlimited and (not p.stockPacks or packs>p.stockPacks) then return "stock" end
    if -r.delta~=packs*r.price then return "price" end
    return "matched"
end
-- First read after the regular .24 s coalescing interval. Bounded follow-up
-- only on a change; require two identical readings before correlating.
function Q.settle()
    local a,t=focus,pending
    if not t then return end
    local r=sample(a)
    if r.delta==0 and not r.item and not r.bad and not t.sample then
        pending=nil;a.x.pending=nil;a.other=nil;return
    end
    t.checks=t.checks+1
    local stable=t.sample and equal(t.sample,r)
    t.sample=r
    local why=classify(a,t,r)
    if t.checks<4 and why~="late" and (not stable or why=="incomplete") then return true end
    r.reason=(stable or why=="late") and why or "unstable"
    r.status=r.reason=="matched" and "plausible" or "open"
    save(a.x,r)
    focus,pending=nil,nil
end
Q.matches=liveContext
