-- SPDX-License-Identifier: MIT
-- Read only. Cast and unit identifiers never leave this closure.
local _,app=...
local A={}
app.skillAttempts=A
local active,frame,serial=nil,nil,0
local pending
local recent,ring,pos={},{},0
local function int(n) return type(n)=="number" and n>=0 and n%1==0 end
local function db()
    local root=CraftDejaForeverAHPhaseFiveTests
    if type(root)~="table" then return end
    if root.skillTrials==nil then
        root.skillTrials={schema=1,keys={},bins={},totals={},last={}}
    end
    local d=root.skillTrials
    if type(d)=="table" and d.schema==1 and type(d.keys)=="table" and #d.keys<=512
        and type(d.bins)=="table" and type(d.totals)=="table" and type(d.last)=="table" and #d.last<=64 then return d end
end
local function key(s,prof,id,level,cap,color,bonus)
    -- No proof that hidden profession talents are identical between sessions.
    return table.concat({s.build,prof,id,level,cap,color,tostring(bonus),s.id},"/")
end
function A.lookup(m,row,level,color)
    local s=app.skillSession and app.skillSession.active
    if not s or not color then return end
    local d=db()
    local bin=d and d.bins[key(s,m.skill,row.id,level,m.cap,color,m.page.modifier)]
    if type(bin)~="table" then return end
    local sample=app.skillChance.sample(bin)
    -- No qualified modifier fingerprint on 71427. Never feed unvetted estimates into a plan.
    if sample then sample.dist=nil end
    return sample
end
local function save(t,status,why,gain)
    local j=app.skillSession
    local d=db()
    if d then
        table.insert(d.last,t)
        if #d.last>64 then table.remove(d.last,1) end
        local totals=d.totals
        totals[status]=(int(totals[status]) and totals[status] or 0)+1
        if gain then
            local k=key(j.active,t.prof,t.recipe,t.before,t.cap,t.color,t.bonus)
            if d.bins[k]==nil then
                if #d.keys>=512 then local old=table.remove(d.keys,1);if type(old)=="string" then d.bins[old]=nil end end
                table.insert(d.keys,k);d.bins[k]={}
            end
            local h=d.bins[k]
            if type(h)=="table" and (h[gain]==nil or int(h[gain])) then h[gain]=(h[gain] or 0)+1
            else j.write("errors","Craft | invalid histogram") end
        end
    else j.write("errors","Craft | schema unavailable") end
    j.count("craft."..status)
    local fields={"Craft"}
    for _,k in ipairs({"id","at","build","prof","recipe","product","before","after","cap","bonus","color","can","points","quantity","materials","gain","status","reason","result","bagEvent","skillEvent","begin"}) do
        fields[#fields+1]=k.."="..tostring(t[k])
    end
    j.write("craft",table.concat(fields," | "))
end
local function finish(status,why,gain)
    local a=active
    if not a then return end
    active=nil
    if a.timer then a.timer:Cancel() end
    local t=a.row
    t.status,t.reason,t.gain=status,why,gain
    save(t,status,why,gain)
    if gain==0 and app.skillView and app.skillView.trialRecorded then app.skillView.trialRecorded(t) end
end
local function stop(why) finish("unclear",why) end
local function cancelPending()
    if pending then pending.timer:Cancel();pending=nil end
end
function A.close() cancelPending();stop("logout") end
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
    if t.build~="71427" then a.bad="unverified_build";return a end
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
local function observe(a)
    if a.bad then return nil,a.bad end
    local t=a.row
    local prof,epoch,b=app.skillProfession(C_TradeSkillUI)
    if prof~=t.prof or epoch~=a.epoch or UnitGUID("player")~=a.owner or select(2,GetBuildInfo())~=t.build
        or b.maxSkillLevel~=t.cap or b.skillModifier~=t.bonus or not int(b.skillLevel) then return nil,"context" end
    t.after=b.skillLevel
    local out=app.bagCount(t.product)
    if not int(out) then return nil,"bags" end
    t.quantity=out-a.output
    local used={}
    for id,n in pairs(a.inputs) do
        local v=app.bagCount(id)
        if not int(v) or a.stock[id]-v~=n then return nil,"inputs" end
        used[#used+1]=id.."x"..n
    end
    table.sort(used);t.materials=table.concat(used,",")
    if t.quantity<a.low or t.quantity>a.high or t.result and t.result~=t.quantity then return nil,"quantity" end
    local g=t.after-t.before
    if g<0 or t.before>=t.cap or t.after>t.cap or g>450 or g>0 and (t.can==false or t.color=="gray") then return nil,"skill" end
    return g
end
local function arm(a,delay,fn)
    if a.timer then a.timer:Cancel() end
    a.ticket=(a.ticket or 0)+1
    local ticket=a.ticket
    a.timer=C_Timer.NewTimer(delay,function()
        if active~=a or a.ticket~=ticket then return end
        a.timer=nil
        if not pcall(fn,a) then stop("api_error") end
    end)
    if not a.timer then stop("timer") end
end
local function settle(a)
    a.checks=a.checks+1
    local gain,why=observe(a)
    if why=="context" or why=="skill" then stop(why);return end
    if a.checks==3 then
        if gain and a.previous==gain and a.units==a.row.quantity and (gain>0 or a.row.result or a.row.bagEvent) then
            finish(gain>0 and "gain" or "unchanged","cast_bags_stable",gain)
        else stop(why or "unstable") end
    else
        a.previous,a.units=gain,a.row.quantity
        arm(a,a.checks==1 and .45 or 1,settle)
    end
end
local function dispatch(ev,unit,guid,spell)
    local j=app.skillSession
    if not j.active or j.active.closed then return end
    local a=active
    if ev=="TRADE_SKILL_CLOSE" or ev=="TRADE_SKILL_DATA_SOURCE_CHANGING" or ev=="PLAYER_LEAVING_WORLD" then cancelPending();stop(ev);return end
    if ev=="BAG_UPDATE_DELAYED" or ev=="SKILL_LINES_CHANGED" then
        if a then a.row[ev=="BAG_UPDATE_DELAYED" and "bagEvent" or "skillEvent"]=true end
        return
    end
    if ev=="TRADE_SKILL_CRAFT_BEGIN" then
        if not int(unit) then return end
        if a and not a.success and a.row.recipe==unit then a.row.begin=true;return end
        if pending and pending.spell==unit then return end
        cancelPending()
        local x={spell=unit}
        pending=x
        x.timer=C_Timer.NewTimer(3,function()
            if pending==x then
                pending=nil
                j.write("craft","Craft | begin_only | "..unit)
                j.count("craft.begin_only")
            end
        end)
        return
    end
    if ev=="TRADE_SKILL_ITEM_CRAFTED_RESULT" then
        if a and type(unit)=="table" then
            if unit.itemID~=a.row.product or unit.bonusCraft or not int(unit.quantity)
                or a.row.result and a.row.result~=unit.quantity then a.bad="result"
            else a.row.result=unit.quantity end
        end
        return
    end
    if unit~="player" then return end
    if issecretvalue and (issecretvalue(guid) or issecretvalue(spell)) then return end
    if type(guid)~="string" or guid=="" or not int(spell) then return end
    if ev=="UNIT_SPELLCAST_START" or ev=="UNIT_SPELLCAST_SUCCEEDED" and not (a and a.guid==guid) then
        if recent[guid] or not C_TradeSkillUI or not app.skillProfession then return end
        local new=snapshot(spell)
        if not new then return end
        if pending and pending.spell==spell then new.row.begin=true;cancelPending() end
        pos=pos%128+1
        if ring[pos] then recent[ring[pos]]=nil end
        ring[pos],recent[guid]=guid,true
        if a then
            -- A new START fences a series. Never split a combined bag delta.
            local g=a.success and observe(a)
            if g and g>0 and a.previous==g and a.units==a.row.quantity then
                finish("gain","stable_before_next",g)
            else
                if not g or g==0 then new.bad="overlap" end
                stop("series_boundary")
            end
        end
        serial=serial+1;new.row.id=j.active.id.."/"..serial
        active=new;new.guid=guid
        if ev~="UNIT_SPELLCAST_START" then stop("missing_start");return end
        arm(new,60,function()stop("missing_end")end)
        return
    end
    if not a or a.guid~=guid or a.row.recipe~=spell then return end
    if ev=="UNIT_SPELLCAST_SUCCEEDED" then
        if a.success then return end
        a.success=true;a.checks=0
        arm(a,.05,settle)
    elseif ev=="UNIT_SPELLCAST_INTERRUPTED" or ev=="UNIT_SPELLCAST_FAILED" or ev=="UNIT_SPELLCAST_FAILED_QUIET" then
        if a.success then stop("contradiction")
        else finish(ev=="UNIT_SPELLCAST_INTERRUPTED" and "cancelled" or "failed",ev) end
    elseif ev=="UNIT_SPELLCAST_STOP" and not a.success then arm(a,1,function()stop("no_success")end) end
end
function A.event(...)
    if not pcall(dispatch,...) then stop("api_error");app.skillSession.count("craft.api_error") end
end
function A.install()
    if frame or not C_Timer or not C_Timer.NewTimer then return end
    frame=CreateFrame("Frame")
    frame:SetScript("OnEvent",function(_,...) A.event(...) end)
    for _,ev in ipairs({"TRADE_SKILL_CLOSE","TRADE_SKILL_DATA_SOURCE_CHANGING","PLAYER_LEAVING_WORLD",
        "BAG_UPDATE_DELAYED","SKILL_LINES_CHANGED","TRADE_SKILL_ITEM_CRAFTED_RESULT","TRADE_SKILL_CRAFT_BEGIN"}) do
        pcall(frame.RegisterEvent,frame,ev)
    end
    for _,suffix in ipairs({"START","SUCCEEDED","FAILED","FAILED_QUIET","STOP","INTERRUPTED"}) do
        local ev="UNIT_SPELLCAST_"..suffix
        if not pcall(frame.RegisterUnitEvent,frame,ev,"player") then pcall(frame.RegisterEvent,frame,ev) end
    end
end
