-- SPDX-License-Identifier: MIT
-- Only read player state. Cast GUIDs are transient. A batch contains at most
-- 128 actions. A sealed prefix can never be attributed a second time.
local _,app=...
local A={}
app.skillAttempts=A
local frame,batch,pending,serial=nil,nil,nil,0
local recent,ring,pos={},{},0
local function int(n) return type(n)=="number" and n>=0 and n%1==0 end
local function now() return (GetTimePreciseSec or GetTime or GetServerTime)() end
local function count(k,n) app.skillSession.count("craft."..k,n) end
local function log(s) app.skillSession.write("craft",s) end
local function push(t,v,n)
    if #t>=n then table.remove(t,1) end
    t[#t+1]=v
end
-- V1 is left byte-for-field intact. It lacked an owner and modifier context.
-- Use a separate namespace so a rollback can still read and append V1.
local function db()
    local root=CraftDejaForeverAHPhaseFiveTests
    if type(root)~="table" then return end
    local old=root.skillTrials
    if old~=nil and (type(old)~="table" or old.schema~=1 or type(old.bins)~="table" or type(old.last)~="table"
        or type(old.keys)~="table" or type(old.totals)~="table") then return end
    if root.skillSeries==nil then
        root.skillSeries={schema=2,legacy=old~=nil,keys={},bins={},last={},totals={},series={},rotations=0,goals={}}
    end
    local d=root.skillSeries
    if type(d)~="table" or d.schema~=2 or not int(d.rotations) then return end
    for _,k in ipairs({"keys","bins","last","totals","series","goals"}) do if type(d[k])~="table" then return end end
    if #d.keys<=512 and #d.last<=64 and #d.series<=32 then return d end
end
local function ownerKey(guid)
    if type(guid)~="string" or guid=="" then return end
    -- Exact player identity stays exclusively inside the private SV index.
    return (WOW_PROJECT_ID or "forever").."/"..guid
end
function A.goal(prof,value)
    local k=ownerKey(UnitGUID("player"))
    if not k or not int(prof) or not app.testCatalog[prof] then return end
    local d=db()
    if not d then return end
    local key=k.."/"..prof
    local v=d.goals[key]
    if v~=nil and (not int(v) or v<1 or v>450) then return end
    if value~=nil then
        if not int(value) or value<1 or value>450 then return end
        if v==nil then
            local size=0
            for _ in pairs(d.goals) do size=size+1;if size>=512 then return end end
        end
        d.goals[key]=value
        return value
    end
    return v
end
local function context(owner,build,prof,id,item,level,cap,color,bonus,can,points)
    local k=ownerKey(owner)
    if k and item and color and int(bonus) and type(can)=="boolean" and int(points) then
        return table.concat({k,build,prof,id,item,level,cap,color,bonus,tostring(can),points,"modifiers_unknown"},"/")
    end
end
function A.lookup(m,row,level,color)
    if not app.skillSession or not app.clientBuild("attempt") or not app.skillSession.active or level~=m.start then return end
    local k=context(UnitGUID("player"),select(2,GetBuildInfo()),m.skill,row.id,row.output or row.referenceOutput,
        level,m.cap,color,m.page.modifier,row.canSkillUp,row.points)
    local d=k and db()
    local bin=d and d.bins[k]
    if type(bin)~="table" then return end
    local sample=app.skillChance.sample(bin)
    if sample then sample.dist=nil;sample.source="descriptive" end
    return sample
end
local function book(d,k,gain)
    if not k then return false end
    if d.bins[k]==nil then
        if #d.keys>=512 then
            local old=d.keys[1]
            if type(old)~="string" or type(d.bins[old])~="table" then return false end
            table.remove(d.keys,1);d.bins[old]=nil
            d.rotations=d.rotations+1;count("rotation")
        end
        d.keys[#d.keys+1]=k;d.bins[k]={}
    end
    local h=d.bins[k]
    if type(h)~="table" or next(h) and not app.skillChance.sample(h) then return false end
    h[gain]=(h[gain] or 0)+1
    return true
end
local function save(a,status,why,gain)
    if a.final then return end
    a.final=true
    if a.guid then recent[a.guid]=true end
    local t=a.row
    t.status,t.reason,t.gain=status,why,gain
    local d=db()
    t.stat=false
    if d then
        if gain then
            t.stat=book(d,context(a.owner,t.build,t.prof,t.recipe,t.product,t.before,t.cap,t.color,t.bonus,t.can,t.points),gain)
            if gain>1 then count("multi") end
        end
        local n=d.totals[status]
        if n==nil or int(n) then d.totals[status]=(n or 0)+1 end
        push(d.last,t,64)
    else app.skillSession.write("errors","Craft | incompatible storage") end
    count(status)
    local fields={"Craft"}
    for _,k in ipairs({"id","series","pos","at","build","prof","recipe","product","before","after","cap","bonus","color","can","points","quantity","materials","gain","status","reason","result","resultScope","bagEvent","skillEvent","begin","checks","stat"}) do
        fields[#fields+1]=k.."="..tostring(t[k])
    end
    log(table.concat(fields," | "))
end
function A.busy() return batch~=nil end
local function trace(s,ev)
    if #s.trace<256 then
        s.trace[#s.trace+1]=("%.3f %d %s"):format(now()-s.start,#s.rows,ev)
    else count("traceLost") end
end
local function snapshot(spell)
    local api=C_TradeSkillUI
    local prof,epoch,b=app.skillProfession(api)
    if not prof or not app.testCatalog[prof][spell] then return end
    local r=api.GetRecipeInfo(spell)
    if not r or r.recipeID~=spell or r.learned~=true then return end
    local owner=UnitGUID("player")
    if not owner or not int(b.skillLevel) or not int(b.maxSkillLevel) then return end
    local o={enchant=r.isEnchantingRecipe,quality=r.supportsQualities}
    app.skillData.schematic(o,spell,api.GetRecipeSchematic(spell,false))
    local a={owner=owner,epoch=epoch,inputs=o.ingredients or {},stock={},low=o.units,high=o.high}
    local t={at=GetServerTime(),build=select(2,GetBuildInfo()),prof=prof,recipe=spell,product=o.output,
        before=b.skillLevel,cap=b.maxSkillLevel,bonus=b.skillModifier,color=app.skillData.bands[r.relativeDifficulty],
        can=r.canSkillUp,points=r.numSkillUps}
    a.row=t
    if not t.build or not app.clientBuild("attempt",t.build) then a.bad="unverified_build";return a end
    if not t.product or not t.color or not int(t.bonus) or not int(epoch) or o.invalid or r.isRecraft or r.isSalvageRecipe then a.bad="schema";return a end
    a.output=app.bagCount(t.product)
    for id,n in pairs(a.inputs) do
        local v=app.bagCount(id)
        if not int(v) or v<n then a.bad="material" end
        a.stock[id]=v
    end
    if not int(a.output) then a.bad="output" end
    local p2,e2,b2=app.skillProfession(api)
    if p2~=prof or epoch~=e2 or not b2 or b2.skillLevel~=t.before or b2.skillModifier~=t.bonus
        or b2.maxSkillLevel~=t.cap or UnitGUID("player")~=owner then a.bad="snapshot_changed" end
    return a
end
local function cancelPending()
    if pending then pending.timer:Cancel();pending=nil end
end
local function arm(s,delay,fn)
    if s.timer then s.timer:Cancel() end
    s.ticket=s.ticket+1
    local stamp=s.ticket
    s.timer=C_Timer.NewTimer(delay,function()
        if batch~=s or stamp~=s.ticket then return end
        s.timer=nil
        if not pcall(fn,s) then A.close("api_error") end
    end)
    if not s.timer then A.close("timer") end
end
local function matches(a,b)
    local x,y=a.row,b.row
    if a.owner~=b.owner or a.epoch~=b.epoch or x.build~=y.build or x.prof~=y.prof or x.recipe~=y.recipe or
        x.product~=y.product or x.cap~=y.cap or x.bonus~=y.bonus or a.low~=b.low or a.high~=b.high then return false end
    for id,n in pairs(a.inputs) do if b.inputs[id]~=n then return false end end
    for id in pairs(b.inputs) do if not a.inputs[id] then return false end end
    return true
end
-- Compare only relevant counters with the first unsettled snapshot. Never
-- subtract a partial material change from the next attempt's bill.
local function measure(s)
    local a=s.rows[s.first]
    local t=a.row
    local prof,epoch,b=app.skillProfession(C_TradeSkillUI)
    if not app.clientBuild("attempt",t.build) or prof~=t.prof or epoch~=a.epoch or UnitGUID("player")~=a.owner or select(2,GetBuildInfo())~=t.build
        or b.maxSkillLevel~=t.cap or b.skillModifier~=t.bonus or not int(b.skillLevel) then return nil,"context" end
    local n,qty=0,0
    for i=s.first,#s.rows do
        local x=s.rows[i]
        if x.bad or not x.success then return nil,x.bad or "missing_end" end
        n=n+1
        if x.row.result then qty=qty+x.row.result
        elseif a.high==a.low then qty=qty+a.low
        else return nil,"missing_result" end
    end
    local output=app.bagCount(t.product)
    if not int(output) then return nil,"output" end
    local units=output-a.output
    local materials,exact={},true
    for id,q in pairs(a.inputs) do
        local left=app.bagCount(id)
        if not int(left) then return nil,"bags" end
        local used=a.stock[id]-left
        if used<0 or used>q*n then s.invalid="foreign_delta" end
        if used~=q*n then exact=false end
        materials[#materials+1]=id.."x"..used
    end
    table.sort(materials)
    s.delta=table.concat(materials,",")
    s.quantity=units
    local gain=b.skillLevel-t.before
    if units<0 or units>qty then s.invalid="foreign_output" end
    if s.invalid then return nil,s.invalid end
    if not exact or units~=qty then return nil,"incomplete_delta" end
    if gain<0 or t.before>=t.cap or b.skillLevel>t.cap or gain>450 or gain>0 and (t.can==false or t.color=="gray") then return nil,"skill" end
    if b.skillLevel<s.rows[#s.rows].row.before then return nil,"skill" end
    if not s.bag and not s.result then return nil,"no_witness" end
    return gain
end
local function seal(s,g)
    local a=s.rows[s.first]
    local t=a.row
    s.consumed=s.consumed or {}
    for id,n in pairs(a.inputs) do s.consumed[id]=(s.consumed[id] or 0)+n*(#s.rows-s.first+1) end
    if #s.rows==s.first then
        t.quantity,t.materials,t.after=s.quantity,s.delta,t.before+g
        save(a,g==0 and "unchanged" or "gain","cast_bags_stable",g)
        s.resolved=s.resolved+1
        if g>0 then s.positive=s.positive+1 end
    else
        log("Series segment | "..s.id.." | "..s.first.."-"..#s.rows.." | gain="..g.." | units="..s.quantity.." | "..s.delta)
        for i=s.first,#s.rows do
            local x=s.rows[i]
            x.row.resultScope="window_only"
            save(x,"unclear","aggregate_only")
        end
    end
    s.units=s.units+s.quantity;s.gain=s.gain+g
    s.lastDelta,s.lastQuantity=s.delta,s.quantity
    s.covered=#s.rows
    s.first=#s.rows+1
    s.bag,s.result,s.previous,s.stable,s.delta,s.quantity=nil,nil,nil,nil,nil,nil
end
local function finish(reason)
    local s=batch
    if not s then return end
    batch=nil
    if s.timer then s.timer:Cancel() end
    local n=#s.rows
    for i=s.first,n do
        local a=s.rows[i]
        save(a,a.failure or "unclear",a.bad or reason)
    end
    local first=s.rows[1].row
    local status=s.resolved==n and "resolved" or s.covered==n and "aggregate" or s.covered>0 and "partial" or "unknown"
    local total=s.covered==n
    if total then count("skillPoints",s.gain) end
    local rec={id=s.id,status=status,attempts=n,actions=s.success,covered=s.covered,resolved=s.resolved,
        gain=total and s.gain or nil,positive=s.resolved==n and s.positive or nil,units=total and s.units or nil,
        recipe=first.recipe,product=first.product,prof=first.prof,before=first.before,after=total and first.before+s.gain or nil,
        reason=reason,checks=s.checks,build=first.build,at=first.at}
    local d=db()
    if n>1 then
        if d then push(d.series,rec,32) end
        count("series");count("series_"..status)
    end
    if total then rec.consumed=s.consumed end
    A.last=rec
    trace(s,"end."..status)
    local lines={}
    for i=1,#s.trace,8 do lines[#lines+1]="Trace | "..s.id.." | "..table.concat(s.trace,", ",i,math.min(i+7,#s.trace)) end
    lines[#lines+1]=("Series | %s | %s | %s | n=%d success=%d covered=%d resolved=%d gain=%s positive=%s units=%s checks=%d lastDelta=%s lastQuantity=%s"):format(
        s.id,status,reason,n,s.success,s.covered,s.resolved,tostring(rec.gain),tostring(rec.positive),tostring(rec.units),s.checks,tostring(s.delta or s.lastDelta),tostring(s.quantity or s.lastQuantity))
    log(table.concat(lines,"\n"))
    local scheduled=app.skillView and app.skillView.craftState and app.skillView.craftState(false,rec)
    if not scheduled and rec.gain and app.refreshCraftProfile then app.refreshCraftProfile() end
end
function A.close(why) cancelPending();finish(why or "logout") end
local function check(s)
    local a=s.rows[#s.rows]
    local t=a.row
    t.checks=t.checks+1;s.checks=s.checks+1
    local g,why=measure(s)
    trace(s,"read."..tostring(g or why))
    if why=="context" or why=="skill" or s.invalid then finish(why);return end
    s.stable=g~=nil and g==s.previous
    if t.checks>=3 then
        if s.stable then seal(s,g);finish("stable");return end
        if t.checks>=4 or g and s.previous~=nil and not t.skillEvent then count("timeouts");finish(why or "unstable");return end
    end
    s.previous=g
    arm(s,t.checks==1 and .45 or 1,check)
end
local function begin(a,guid)
    local s=batch
    if s then
        local tail=s.rows[#s.rows]
        if matches(tail,a) and a.row.before<tail.row.before then s.invalid="skill_regression" end
        if not matches(tail,a) or #s.rows>=128 then
            finish(#s.rows>=128 and "capacity" or "context_change")
            s=nil
        elseif tail.success and s.stable then
            local g=measure(s)
            if g and g==s.previous and a.row.before==s.rows[s.first].row.before+g then seal(s,g) end
        end
    end
    serial=serial+1
    local j=app.skillSession
    local t=a.row
    t.id=j.active.id.."/"..serial
    if not s then
        s={id=t.id,rows={},start=now(),trace={},first=1,success=0,units=0,covered=0,resolved=0,positive=0,gain=0,ticket=0,checks=0}
        batch=s
    end
    t.series,t.pos,t.checks=s.id,#s.rows+1,0
    a.guid=guid;s.rows[t.pos]=a
    s.previous,s.stable=nil,nil
    count("started")
    j.counts["craft.maxQueue"]=math.max(j.counts["craft.maxQueue"] or 0,t.pos-s.first+1)
    trace(s,"start")
    if t.pos==1 and app.skillView and app.skillView.craftState then app.skillView.craftState(true) end
    arm(s,60,function()count("timeouts");finish("missing_end")end)
end
local function dispatch(ev,unit,guid,spell)
    local j=app.skillSession
    if not j.active or j.active.closed then return end
    local s=batch
    local tail=s and s.rows[#s.rows]
    if ev=="TRADE_SKILL_CLOSE" or ev=="TRADE_SKILL_DATA_SOURCE_CHANGING" or ev=="PLAYER_LEAVING_WORLD" then A.close(ev);return end
    if ev=="TRADE_SKILL_LIST_UPDATE" then
        if s then trace(s,ev) end
        return
    end
    if ev=="BAG_UPDATE_DELAYED" or ev=="SKILL_LINES_CHANGED" then
        if s then
            trace(s,ev)
            if ev=="BAG_UPDATE_DELAYED" then tail.row.bagEvent=true;s.bag=true else tail.row.skillEvent=true end
        end
        return
    end
    if ev=="TRADE_SKILL_CRAFT_BEGIN" then
        if not int(unit) then return end
        if s then trace(s,"begin") end
        if tail and not tail.success and tail.row.recipe==unit then tail.row.begin=true;return end
        if pending and pending.spell==unit then return end
        cancelPending()
        local x={spell=unit,at=now()};pending=x
        x.timer=C_Timer.NewTimer(3,function()
            if pending==x then pending=nil;log("Craft | begin_only | "..unit);count("begin_only") end
        end)
        return
    end
    if ev=="TRADE_SKILL_ITEM_CRAFTED_RESULT" then
        if not s then return end
        trace(s,"product."..tostring(type(unit)=="table" and unit.quantity or "?"))
        if type(unit)~="table" or unit.itemID~=tail.row.product or unit.bonusCraft or not int(unit.quantity)
            or unit.quantity<tail.low or unit.quantity>tail.high then s.invalid="result";return end
        -- No cast GUID in this event. A late payload is a group witness only.
        if tail.row.result then
            if tail.row.result~=unit.quantity then s.invalid="result" else count("duplicates") end
        else tail.row.result=unit.quantity;s.result=true end
        return
    end
    if unit~="player" then return end
    if issecretvalue and (issecretvalue(guid) or issecretvalue(spell)) then return end
    if not int(spell) then return end
    if type(guid)~="string" or guid=="" then
        local x=ev=="UNIT_SPELLCAST_START" and snapshot(spell)
        if x then
            count("missingGuid")
            cancelPending()
            x.bad="missing_guid"
            begin(x,nil)
            finish("missing_guid")
        end
        return
    end
    local a=recent[guid]
    if a==true then count("duplicates");return end
    if ev=="UNIT_SPELLCAST_START" or ev=="UNIT_SPELLCAST_SUCCEEDED" and not a then
        if a then count("duplicates");return end
        local x=snapshot(spell)
        if not x then return end
        if pending and pending.spell==spell then x.row.begin=true;x.row.beginAt=pending.at;cancelPending() end
        pos=pos%256+1
        if ring[pos] then recent[ring[pos]]=nil end
        ring[pos],recent[guid]=guid,x
        begin(x,guid)
        if x.row.beginAt then trace(batch,("beginOffset=%.3f"):format(x.row.beginAt-batch.start));x.row.beginAt=nil end
        if ev~="UNIT_SPELLCAST_START" then finish("missing_start") end
        return
    end
    if not a or a.row.recipe~=spell then return end
    if a.final or not s or a.row.series~=s.id then count("duplicates");return end
    trace(s,ev:sub(16).."#"..a.row.pos)
    if ev=="UNIT_SPELLCAST_SUCCEEDED" then
        if a.success then count("duplicates");return end
        a.success=true;s.success=s.success+1;count("success")
        if tail.success then arm(s,.05,check) end
    elseif ev=="UNIT_SPELLCAST_INTERRUPTED" or ev=="UNIT_SPELLCAST_FAILED" or ev=="UNIT_SPELLCAST_FAILED_QUIET" then
        if a.success then s.invalid="contradiction"
        else a.failure=ev=="UNIT_SPELLCAST_INTERRUPTED" and "cancelled" or "failed" end
        finish(ev)
    elseif ev=="UNIT_SPELLCAST_STOP" and a==tail and not a.success and not a.stopped then
        a.stopped=true
        arm(s,1,function()count("timeouts");finish("no_success") end)
    end
end
function A.event(...)
    if not pcall(dispatch,...) then A.close("api_error");count("api_error") end
end
function A.install()
    if frame or not C_Timer or not C_Timer.NewTimer then return end
    frame=CreateFrame("Frame")
    frame:SetScript("OnEvent",function(_,...) A.event(...) end)
    for _,ev in ipairs({"TRADE_SKILL_CLOSE","TRADE_SKILL_DATA_SOURCE_CHANGING","PLAYER_LEAVING_WORLD",
        "BAG_UPDATE_DELAYED","SKILL_LINES_CHANGED","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_ITEM_CRAFTED_RESULT","TRADE_SKILL_CRAFT_BEGIN"}) do
        pcall(frame.RegisterEvent,frame,ev)
    end
    for _,suffix in ipairs({"START","SUCCEEDED","FAILED","FAILED_QUIET","STOP","INTERRUPTED"}) do
        local ev="UNIT_SPELLCAST_"..suffix
        if not pcall(frame.RegisterUnitEvent,frame,ev,"player") then pcall(frame.RegisterEvent,frame,ev) end
    end
end
