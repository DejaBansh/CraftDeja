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
    if type(s)=="string" then return tonumber(s:match("|H"..tag..":(%d+)[:|]") or s:match("^"..tag..":(%d+)$")) end
end
local spells,items,ambiguous={},{},{}
for skill,book in pairs(app.testCatalog) do
    for id,r in pairs(book) do
        if spells[id] then ambiguous[id]=true end
        spells[id]=skill
        if r.scroll then
            if items[r.scroll] then ambiguous[id]=true;ambiguous[items[r.scroll]]=true end
            items[r.scroll]=id
        end
    end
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
local function trainer(i)
    local name,b,c=read(GetTrainerServiceInfo,i)
    local state
    if statuses[b] and (c==nil or num(c)) then state=b
    elseif statuses[c] and (b==nil or type(b)=="string" and not statuses[b]) then state=c end
    if state=="header" then return end
    local link=read(GetTrainerServiceItemLink,i)
    local id=idOf(link,"spell") or idOf(link,"enchant")
    local fee=read(GetTrainerServiceCost,i)
    local profession,required=read(GetTrainerServiceSkillReq,i)
    local rank=ranks[id]
    return {spell=id,skill=rank and rank.skill or spells[id],from=rank and rank.from,
        name=name,state=state or "unknown",fee=num(fee) and fee or nil,
        profession=type(profession)=="string" and profession or nil,required=num(required) and required or nil}
end
local function merchant(i)
    local link=read(GetMerchantItemLink,i)
    local item=idOf(link,"item")
    local id=items[item]
    if not id then return end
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
        or ok~=true and "access" or not num(price) and "price" or n~=1 and "bundle" or "listed"
    return {item=item,skill=spells[id],spell=id,cost=num(price) and price or nil,pack=num(n) and n or nil,
        stock=stock,bind=binding(item),left=num(left) and left or nil,state=state,extended=extra~=false}
end
local function identity()
    local guid=read(UnitGUID,"npc")
    return type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end
function A.scan(kind)
    local npc=identity()
    local count=read(kind=="trainer" and GetNumTrainerServices or kind=="vendor" and GetMerchantNumItems)
    local _,build=read(GetBuildInfo)
    local v={kind=kind,npc=npc,at=read(GetServerTime),build=build,rows={},location=read(UnitName,"npc") or "?",
        zone=read(GetRealZoneText) or "?",level=read(UnitLevel,"player"),faction=read(UnitFactionGroup,"player")}
    if not num(count) or count>512 then v.error="list";return v end
    local getter=kind=="trainer" and trainer or merchant
    for i=1,count do
        local o=getter(i)
        if o then o.slot=i;v.rows[#v.rows+1]=o end
    end
    if not npc or identity()~=npc then v.error="identity" end
    return v
end
function A.snapshot()
    local store=CraftDejaForeverAHPhaseFiveTests
    local v=A.visit
    if v and (not num(v.at) or GetServerTime()-v.at>600 or v.npc~=identity()) then v=nil end
    return {revision=A.revision,visit=v,owner=read(UnitGUID,"player"),
        prior=type(store)=="table" and store.skillVisits or nil}
end
function A.current(s)
    return A.revision==s.revision and s.owner==read(UnitGUID,"player") and
        (not s.visit or s.visit.error or s.visit.npc==identity() and GetServerTime()<=s.visit.at+600)
end
local function valid(v,src)
    return v and not v.error and v.npc and src.access.owner and v.build=="71427" and v.build==src.build and
        num(v.at) and v.at<=src.at and src.at-v.at<=600 and num(src.level) and v.level==src.level
        and v.faction==src.faction and (v.faction=="Horde" or v.faction=="Alliance")
end
local function find(v,id)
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
    if not o and type(s.prior)=="table" then
        for _,k in ipairs({"trainer","vendor"}) do
            local old=s.prior[k]
            if type(old)=="table" and type(old.rows)=="table" and type(old.location)=="string" and old.npc and old.zone then
                local hint=find(old,r.id)
                if hint then m.sources[r.id]={location=place(old),kind=k,row=hint,at=old.at,historical=true};break end
            end
        end
    end
    if o then
        m.sources[r.id]={location=place(v),kind=v.kind,row=o,at=v.at}
        if v.kind=="trainer" then
            if o.state~="available" then gap(o.state)
            elseif not num(o.fee) then gap("fee")
            elseif o.from or r.specialization or o.required and (o.required>m.start or o.profession~=m.page.name)
                or r.required>m.start then gap("requirements")
            else
                -- Available is evidence for this character now, never for a future level.
                out[#out+1]={kind="trainer",skill=m.skill,spell=r.id,npc=v.npc,at=v.at,build=v.build,
                    rank=m.cap,location=place(v),proof="Trainer / available",fee=o.fee,cost=0,
                    required=m.start,level=v.level,faction=v.faction,quantity=1,available=true,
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
function A.install(log)
    if A.frame or not CreateFrame or not (GetNumTrainerServices or GetMerchantNumItems) then return end
    local f=CreateFrame("Frame")
    A.frame=f
    local pending,kind
    for _,ev in ipairs({"TRAINER_SHOW","TRAINER_UPDATE","TRAINER_SERVICE_INFO_NAME_UPDATE","TRAINER_CLOSED",
        "MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","PLAYER_LEAVING_WORLD"}) do pcall(f.RegisterEvent,f,ev) end
    f:SetScript("OnEvent",function(_,ev)
        A.revision=A.revision+1;A.visit=nil
        if ev:find("CLOSED") or ev=="PLAYER_LEAVING_WORLD" then kind=nil;app.skillView.invalidate("access");return end
        local incoming=ev:find("TRAINER") and "trainer" or "vendor"
        if ev:find("_SHOW") then kind=incoming end
        if pending or kind~=incoming then return end
        pending=true
        C_Timer.After(.08,function()
            pending=false
            if not kind then return end
            local revision=A.revision
            local ok,v=pcall(A.scan,kind)
            if revision~=A.revision then return end
            if not ok then log("Skill | access_error | "..kind);app.skillView.invalidate("access");return end
            A.visit=v
            local store=CraftDejaForeverAHPhaseFiveTests or {}
            CraftDejaForeverAHPhaseFiveTests=store
            if type(store.skillVisits)~="table" then store.skillVisits={} end
            store.skillVisits[kind]=v
            local lines={table.concat({"Skill","visit",kind,v.npc or "?",v.location,v.zone,v.build or "?",v.level or "?",v.faction or "?",v.error or "visible",#v.rows}," | ")}
            for _,r in ipairs(v.rows) do
                lines[#lines+1]=table.concat({"Skill","offer",r.slot,r.spell or "?",r.item or "-",r.state,r.cost or r.fee or "?",
                    r.pack or "-",r.stock or "-",r.left or "-",r.skill or "-",r.from or "-",r.required or "-",r.profession or "-",r.name or "-",r.bind or "-",tostring(r.extended)}," | ")
            end
            log(table.concat(lines,"\n"))
            app.skillView.invalidate("access")
        end)
    end)
end