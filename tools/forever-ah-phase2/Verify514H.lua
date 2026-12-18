-- SPDX-License-Identifier: MIT
-- Use the same profile capture, UI, inventory and NPC mocks against both ZIPs.
local file=assert(io.open(arg[0]:gsub("Verify514H.lua","VerifyAdvisor514F.lua"),"rb"))
local fixture=file:read("*a");file:close()
arg[0]=arg[0]:gsub("Verify514H.lua","VerifyAdvisor514F.lua")
fixture=fixture:gsub('local key,n=file:', 'local key,goal=file:'):gsub("sv.goals%[key%]=tonumber%(n%)","sv.goals[key]=tonumber(goal)")
if arg[4]=="migration" then
    -- Replace only the seed in the offline driver: no craft or purchase in this session.
    local a=assert(fixture:find("bags[765],bags[2447],bags[3371],bags[5997]=19,9,7,15",1,true))
    local b=assert(fixture:find("colorsCheck()",a,true))
    fixture=fixture:sub(1,a-1)..[=[
bags[765],bags[2447],bags[3371],bags[5997],money=17,7,10,17,99660
local old="18/model/71427/171/7183/5997/78/150/green/0/true/1/modifiers_unknown"
sv.keys={old};sv.bins={[old]={[0]=2}}
]=]..fixture:sub(b)
end
local marker=assert(fixture:find('V.show();verify(1,"value")',1,true))
local probe=[=[
local getTime=os.clock
local profile=role=="profile"
local marks={}
local function sampleSolver()
    local key="search"
    for i=2,22 do
        local v=debug.getinfo(i,"nS")
        if not v then break end
        local name=v.name
        if name=="project" then key="candidates";break end
        if name=="evaluate" or name=="account" or name=="close" or name=="quote" then key="valuation";break end
        if name=="projectPlan" then key="projection";break end
        if name=="offer" or name=="options" or name=="acquire" or name=="thresholds" then key="access";break end
        if name=="materials" or name=="fork" or name=="stateKey" then key="branches";break end
    end
    marks[key]=(marks[key] or 0)+1
end
local seenJob,finishedJob
local active,last
local startJob=P.job
P.job=function(...)
    seenJob=getTime()
    active=startJob(...)
    if profile then debug.sethook(active.thread,sampleSolver,"",200) end
    local step=active.step
    active.step=function(...)
        local ok=step(...)
        if ok then finishedJob=getTime();last=active.result end
        return ok
    end
    return active
end
local function plan(s)
    if not s then return "-" end
    local x={}
    for _,v in ipairs(s.segments) do x[#x+1]=v.recipe.."x"..v.crafts end
    return table.concat(x,",")
end
local function joined()
    local t={}
    for _,v in ipairs(last.display) do for _,row in ipairs(v) do t[#t+1]=row end end
    return table.concat(t,"\n")
end
if role=="migration" then
    V.show()
    local z=done()
    assert(z.route.crafts==7 and z.recipe==7183 and z.start==78 and z.immediate==7 and z.missing==0)
    assert(z.goal==85 and z.mode=="value" and z.project.initial==17 and z.project.plausible==0)
    assert(z.project.actions==0 and z.project.gain==0 and #z.project.moves==0)
    for id,n in pairs({[765]=10,[2447]=0,[3371]=3}) do assert(z.route.lines[id].reserve==n) end
    assert(z.route.lines[2447].retry==1)
    visit("MERCHANT_SHOW");done()
    for i=1,4 do click(555,485) end
    for _,q in ipairs({{.5,21,4,14,11,3,60,4},{.75,13,0,6,3,1,20,2}}) do
        click(555,518)
        local m=done().hypothesis
        assert(m.chance==q[1] and m.attempts==q[2] and not m.cash)
        assert(m.lines[765].buy==q[3] and m.lines[2447].buy==q[4])
        local x=m.lines[3371]
        assert(x.buy==q[5] and x.packs==q[6] and x.vendor==q[7] and x.left==q[8])
    end
    click(555,518);done();visit("MERCHANT_CLOSED");z=done()
    assert(not z.hypothesis and z.cash==0 and z.project.plausible==0 and #z.project.moves==0)
    assert(z.project.actions==0 and counts.nativeSends==0 and not C.last and not next(queue))
    assert(#sv.keys==1 and sv.bins[sv.keys[1]][0]==2 and sv.keys[1]:find("/71427/",1,true))
    assert(bags[765]==17 and bags[2447]==7 and bags[3371]==10 and bags[5997]==17 and money==99660)
    print("PASS D migration 0/2 historical only, 7 actions, reserve 10/0/3, both P95, zero moves")
    return
end
if role=="teacher" or role=="pages" or profile then
    -- Four known recipes. Only the two relevant spells contribute above 78.
    for _,id in ipairs({2330,2337}) do list[#list+1]=id;learned[id]=true end
    GetTrainerServiceSkillReq=function(i)return prof,skills[pos(i)],i<=7 end
    bags[2449]=tonumber(arg[6]) or 0
    app.captureLearning("skill")
    V.show();done()
    for i=1,4 do click(353,37);done();click(555,485) end
    npc=3347
    local file=assert(io.open(output..".tsv","w"))
    local sum,prints,writing=0,0,0
    local text=panel.SetText
    for _,widget in ipairs(frames) do
        if widget.SetText then
            local prev=widget.SetText
            widget.SetText=function(...)
                local t=getTime()
                prev(...)
                prints=prints+getTime()-t
            end
        end
    end
    local write=J.write
    J.write=function(...)
        local t=getTime()
        write(...)
        writing=writing+getTime()-t
    end
    local prior=C_Timer.After
    C_Timer.After=function(delay,fn)
        sum=sum+delay
        prior(delay,fn)
    end
    if not profile then GetTimePreciseSec=getTime end
    file:write("iteration\tevent\truns\tblocks\texpansion\tmerged\troute\talternate\tunlocked\tfee\tend_ms\tsolver_ms\tcapture_ms\tprojection_ms\ttext_ms\tlog_ms\tdelay_ms\theap_before\tbusy\tafter_gc\tlimit\tdurations\tcache_hits\treads\ttimers\tAH\tpost_ms\n")
    local function stage(name,i)
        local before=counts.completed
        sum,prints,writing,bagReads=0,0,0,0
        local heap=gcinfo()
        local begin=getTime()
        seenJob,finishedJob=nil,nil
        visit(name)
        local d=done()
        local capture=(seenJob or getTime())-begin
        local elapsed=getTime()-begin
        local a=last
        local runs=counts.completed-before
        assert(runs==(name=="TRAINER_UPDATE" and 0 or 1))
        assert(plan(a.best)=="7183x7")
        local durations={}
        local merged=0
        local post=finishedJob and (getTime()-finishedJob)*1000 or 0
        if runs==1 then
            for _,x in ipairs(active.durations) do durations[#durations+1]=math.floor(x*1000+.5) end
            for _,x in ipairs(a.stages or {}) do merged=merged+x.merged end
        end
        local used=gcinfo()
        collectgarbage()
        file:write(table.concat({i,name,runs,active.blocks*runs,a.expansions*runs,merged,plan(a.best),plan(a.alt),plan(a.newRoute),a.newRoute and a.newRoute.learning or "-",
            elapsed*1000,active.elapsed*1000*runs,capture*1000,a.plan.ms*runs,prints*1000,writing*1000,sum*1000,heap,used,gcinfo(),tostring(a.limited),table.concat(durations,","),(a.hits or 0)*runs,bagReads,#queue,counts.nativeSends,post},"\t"),"\n")
        if role=="pages" and name~="TRAINER_UPDATE" then
            local out=assert(io.open(output.."."..name..".ui","w"))
            local max=0
            for i,rows in ipairs(a.display) do
                local grid=V.pages and V.pages(rows,function(t)
                    local s=t:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                    return 15*math.max(1,math.ceil(#s/85))
                end)
                local total=grid and #grid or math.ceil(#rows/6)
                if i==3 or i==6 then
                    print("GROUP",name,i,#rows,total,grid and #grid[total] or (#rows-1)%6+1)
                    max=max+total
                end
                out:write("SECTION "..i.."\n"..table.concat(rows,"\n").."\n")
                if grid then
                    local count=0
                    for _,part in ipairs(grid) do
                        for _,spec in ipairs(part) do
                            count=count+1
                            assert(count==spec.index and spec.y+spec.h<=224)
                        end
                    end
                    assert(count==#rows)
                end
            end
            out:close()
            if V.pages then
                local text=joined()
                assert(not text:find("Trainer / available",1,true) and not text:find("Rang ab ?",1,true))
                if name=="TRAINER_CLOSED" then assert(text:find(de and "letzter Besuch" or "last visit",1,true)) end
                local before=counts.completed
                click(tabX(3),161)
                if panel.sources then click(335,485) end
                click(335,485);assert(panel.sources)
                click(335,485);assert(not panel.sources)
                assert(done()==d and counts.completed==before)
            end
        end
        if name=="TRAINER_SHOW" then
            assert(a.expansions==1527 and a.newRoute.learning==50)
            if bags[2449]==2 then assert(plan(a.alt)=="2329x2,7183x5") end
            if app.skillProject and i==0 then
                local s=joined()
                assert(not s:find(" · nil",1,true) and not s:find("Trainer / available",1,true) and not s:find("Rang ab ?",1,true))
                assert(s:find(app.recipeNames[7836],1,true) and s:find(de and "Bis Ziel prüfen" or "Recheck before target",1,true),s:sub(-1100))
                local t=assert(io.open(output..".ui","w"))
                for i,rows in ipairs(a.display) do t:write("PAGE "..i.."\n"..table.concat(rows,"\n").."\n") end
                t:close()
            end
        elseif name=="TRAINER_CLOSED" then assert(plan(a.alt)=="2331x1,7183x6" and not a.newRoute) end
        if i==0 then print(name,runs,active.blocks,a.expansions,plan(a.best),plan(a.alt),plan(a.newRoute),a.newRoute and a.newRoute.learning) end
    end
    for i=0,tonumber(arg[5]) or 0 do
        stage("TRAINER_SHOW",i);stage("TRAINER_UPDATE",i);stage("TRAINER_CLOSED",i)
    end
    file:close()
    for key,n in pairs(marks) do print("SAMPLE",key,n) end
    return
end

local function dump(path)
    local file=assert(io.open(path,"wb"))
    local s=J.active
    file:write("CraftDejaForeverAHPhaseFiveTests = {\n")
    for _,k in ipairs({"header","plans","trainer","vendor","errors","actions","history","craft","sales","compact"}) do
        for _,block in ipairs(s[k] or {}) do
            for _,line in ipairs(block) do file:write(string.format("%q,\n",line)) end
        end
    end
    file:write('"CDJS|'..s.id..'|actions|9001|futureField=synthetic",\n')
    file:write('["summary"] = "'..s.summary..'",\n}\n');file:close()
end
local function checkMove(d,status,amount)
    local x=assert(d.project)
    local r=assert(d.move,"no evidence row")
    assert(x.plausible==amount and r.status==status,r.status.."/"..r.reason.."/"..x.plausible)
    assert(x==CraftDejaForeverAHPhaseFiveTests.projects.items[1] and x.moves[#x.moves]==r)
    assert(joined():find(status=="plausible" and "Plaus" or de and "Zuordnung offen" or "Unattributed",1,true))
    expect("last_move | "..r.at.." | "..status.." | "..r.reason)
    expect("plausible | "..amount.." | open | "..x.open)
    assert(d.cash==x.cash and d.missing==(d.route.lines[3371].buy or 0))
    assert(app.skillSales.snapshot().net==0)
    print("MOVE",role,status,r.reason,r.item,r.delta,r.units,x.plausible,d.cash,d.missing,#x.moves)
    return x
end
local function buy()
    money,bags[3371]=money-20,bags[3371]+5
    emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED")
end
local root=CraftDejaForeverAHPhaseFiveTests
if role=="rotate" then
    local n=tonumber(arg[5])
    local block=J.block
    local i=0
    J.block=function(_,ver,skill,dist,why,mode,op)
        i=i+1
        block(({.030,.008,.016,.008001,.030})[i] or .001,ver,skill,dist,why,mode,op)
    end
    V.show();done()
    for j=2,n do click(j<=21 and 575 or 353,37);done() end
    assert(counts.completed==n and i==n*12 and counts.above8ms==4 and counts.atLeast16ms==3)
    assert(counts.maxBlockNs==30000000 and J.peak:find("171/7/initial/value"))
    panel:Hide();visit("PLAYER_LOGOUT");dump(output.."."..n..".lua")
    print("PASS peak export",n,i,J.peak,#J.active.plans,#J.active.compact)
    return
end
if role=="full" then
    V.show();done();visit("MERCHANT_SHOW");local z=done()
    local x=z.project
    for i=1,18 do buy();z=done() end
    assert(x.plausible==360 and #x.moves==16 and x.rotated==2)
    for i=1,30 do
        C.goal(171,85+i)
        local dummy={start=78,skill=171,goal=85+i,at=now,money=money,prices=z.prices,best=z.route,plan={skill=171,goal=85+i,owner=x.owner,scope=x.scope,build=x.build}}
        assert(app.skillProject.attach(dummy))
    end
    assert(#root.projects.items==24 and root.projects.evictions==7)
    print("PASS bounded project storage",x.rotated,root.projects.evictions)
    return
end
if role=="reserved" then
    V.show();done()
    edits[394]:SetText("2447");edits[559]:SetText("2");click(639,435)
    local d=done()
    assert(d.immediate==6 and d.route.lines[2447].free==6 and d.route.lines[2447].buy==1 and not d.cash)
    click(555,518);done()
    for i=1,4 do click(555,485) end
    local h=done().hypothesis.lines[2447]
    assert(h.free==6 and h.buy==15)
    click(555,518);done();click(555,518);d=done()
    assert(d.route.lines[2447].free==6 and not d.hypothesis)
    print("PASS reservations and free bag count")
    return
end
if role=="schema" then
    root.projects={schema=8,items={{keep=true}}}
    V.show();assert(not done().project)
    root.projects.schema=1;click(575,37);assert(not done().project)
    assert(root.projects.items[1].keep)
    print("PASS unknown / malformed projects preserved")
    return
end
if role=="restore" then
    -- Read only our synthetic, line-based fixture. Do not execute SV text.
    local t={schema=1,items={{moves={{}},used={}}}}
    local x=t.items[1]
    for line in io.lines(output..".synthetic") do
        local group,k,z,v=line:match("^(%a+) (%S+) (%a+) (.*)$")
        local obj=group=="field" and x or group=="move" and x.moves[1] or x.used
        obj[tonumber(k) or k]=z=="number" and tonumber(v) or z=="boolean" and v=="true" or v
    end
    root.projects=t
    bags[3371],money=11,99660
    V.show();local d=done()
    local saved=checkMove(d,"plausible",20)
    assert(#saved.moves==1 and d.walletDelta==-20 and d.cash==0)
    emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED");done()
    assert(#saved.moves==1)
    print("PASS new process no duplicate")
    return
end
if role=="batch" then
    local branch=arg[5]
    V.show();local d=done()
    local x=assert(d.project)
    local prior=counts.completed
    if branch=="mixed" or branch=="same" then
        local gain=branch=="mixed" and 1 or 0
        action(17,17,7,5,78)
        action(18,16,6,4,78+gain)
        action(19,15,5,3,78+gain)
        d=done()
        assert(C.last.status=="aggregate" and not C.last.positive and x.actions==3 and x.units==3 and x.gain==gain)
        assert(x.used[765]==3 and x.used[2447]==3 and x.used[3371]==3 and x.aggregate==3 and x.resolved==0)
        assert(d.route.crafts==7-gain and d.missing>=4-gain and counts.completed==prior+1)
        expect("actual | 78 | "..(78+gain).." | 85 | 7 | 3 | "..gain.." | 0 | 3")
        V.craftState(false,C.last);drain()
        assert(x.units==3 and x.actions==3 and counts.completed==prior+1)
    else
        local function cast(ev) C.event("UNIT_SPELLCAST_"..ev,"player","interrupted",7183) end
        cast("START");cast("SUCCEEDED")
        if branch=="missing" then drain()
        else
            C.event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=5997,quantity=1})
            if branch=="close" then C.event("TRADE_SKILL_CLOSE")
            elseif branch=="logout" then C.event("PLAYER_LEAVING_WORLD")
            else error("unknown batch test") end
        end
        drain()
        assert(not C.busy() and not C.last.gain and not C.last.units and x.actions==0 and x.gap)
        cast("SUCCEEDED");drain()
        assert(x.units==0 and x.gain==0 and x.plausible==0)
        panel:Hide();app.captureLearning("skill");V.show()
        assert(done().project==x and x.gap)
    end
    assert(counts.nativeSends==0 and #queue==0 and app.skillSales.snapshot().net==0)
    print("BATCH",branch,x.actions,x.units,x.aggregate,x.gain,x.gap,counts.completed,C.last.status)
    panel:Hide();visit("PLAYER_LOGOUT");dump(output..".batch-"..branch..".lua")
    return
end
if role=="negative" then
    -- Each trial starts from the same pristine synthetic market and scope.
    V.show();done()
    local function trial(kind)
        npc,stock,extra=3348,-1,false
        money,bags[3371],bags[765],bags[3372]=99680,6,18,0
        if kind=="currency" then extra=true elseif kind=="stock" then stock=1 end
        root.projects=nil
        visit("MERCHANT_SHOW");local a=done()
        local x=assert(a.project)
        if kind=="cancel" then
            emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED")
            assert(#done().project.moves==0)
        else
            if kind=="npc" then npc=3349 end
            if kind:find("_") then emit(kind) end
            if kind~="onlyMoney" then bags[3371]=kind=="pack" and 10 or 11 end
            if kind=="two" then bags[3372]=5 end
            if kind=="sale" then bags[765]=17 end
            money=kind=="loot" and 99680 or kind=="price" and 99659 or kind=="discount" and 99662 or 99660
            if kind~="missing" then emit("BAG_UPDATE_DELAYED") end
            if kind~="loot" then emit("PLAYER_MONEY") end
            if kind=="late" then clock=clock+2 end
            if kind=="switch" then visit("MERCHANT_CLOSED") end
            if kind=="npc" then visit("MERCHANT_SHOW") end
            local d=done()
            print(kind)
            assert(#x.moves==1)
            checkMove(d,"open",0)
        end
        if arg[5] then
            local r=x.moves[1]
            print("PROOF",kind,r and r.reason or "cancel",r and r.delta,x.cash,x.plausible,x.open)
            panel:Hide();visit("PLAYER_LOGOUT");dump(output.."."..kind..".lua")
        else visit("MERCHANT_CLOSED");drain() end
    end
    if arg[5] then trial(arg[5]);return end
    for _,k in ipairs({"LOOT_OPENED","MAIL_SHOW","TRADE_SHOW","BANKFRAME_OPENED","onlyMoney","sale","two",
        "npc","price","pack","discount","stock","currency","cancel","missing","late","switch","loot"}) do trial(k) end
    visit("MERCHANT_SHOW");local x=done().project
    local before=x.open
    buy();visit("PLAYER_LOGOUT");drain()
    assert(x.plausible==0 and x.open==before+1 and x.moves[#x.moves].reason=="logout")
    print("PASS ambiguous cases and interrupted logout")
    return
end
if role=="event" then
    local branch=arg[5]
    V.enterHome();done()
    V.show();V.leaveHome();local d=done()
    assert(counts.completed==1 and d.immediate==6)
    if branch~="E" then
        visit("MERCHANT_SHOW");d=done()
        local count=counts.completed
        buy()
        emit("BAG_UPDATE_DELAYED");emit("PLAYER_MONEY")
        d=done()
        assert(counts.completed==count+1)
        checkMove(d,"plausible",20)
        visit("MERCHANT_CLOSED");d=done()
    end
    local count=counts.completed
    local old=GetTimePreciseSec
    local sec=0
    GetTimePreciseSec=function()return sec end
    local guid="case-"..branch
    local function spell(t,id)
        sec=t
        C.event("UNIT_SPELLCAST_"..id,"player",guid,7183)
    end
    local function tick(t)
        sec=t
        repeat local a=assert(table.remove(queue,1),"missing timer")
            if not a.stopped then a.fn();break end
        until false
    end
    local function update()
        bags[765],bags[2447],bags[3371],bags[5997]=17,7,branch=="E" and 5 or 10,17
        if branch=="C" then level=79;C.event("SKILL_LINES_CHANGED");emit("SKILL_LINES_CHANGED") end
        C.event("BAG_UPDATE_DELAYED");emit("BAG_UPDATE_DELAYED")
    end
    spell(0,"START")
    spell(2.928,"SUCCEEDED");emit("UNIT_SPELLCAST_SUCCEEDED","player",guid,7183)
    spell(2.928,"STOP")
    tick(2.980)
    if branch=="reverse" then sec=3.080;update() end
    sec=3.093;C.event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=5997,quantity=1})
    sec=3.103;C.event("TRADE_SKILL_LIST_UPDATE")
    tick(3.433)
    if branch~="reverse" then sec=branch=="late" and 4.3 or 3.472;update() end
    sec=sec+.009;C.event("TRADE_SKILL_LIST_UPDATE")
    tick(4.434)
    if C.busy() then tick(5.434) end
    spell(5.500,"SUCCEEDED")
    GetTimePreciseSec=old
    local z=done()
    local x=z.project
    assert(counts.completed==count+1 and not C.busy() and C.last.status=="resolved")
    assert(x.initial==16 and x.actions==1 and x.units==1 and x.resolved==1 and x.gain==level-78)
    assert(x.used[765]==1 and x.used[2447]==1 and x.used[3371]==1 and not x.gap)
    assert(x.plausible==(branch=="E" and 0 or 20))
    assert(z.route.crafts==85-level and x.actions+z.route.crafts-x.planned==(branch=="C" and 0 or 1))
    assert(z.missing==(branch=="E" and 2 or 0))
    assert(C.last.before==78 and sv.last[#sv.last].stat and sv.last[#sv.last].before==78)
    assert(z.route.lines[2447].reserve==(branch=="C" and 1 or 0))
    assert(app.skillSales.snapshot().net==0)
    if branch=="D" then
        expect("forecast | insufficient | 78 | descriptive | 2 | 0")
        assert(z.route.lines[2447].retry==1)
        assert(joined():find(de and "ohne Punkt" or "after a miss",1,true))
    end
    assert(counts.nativeSends==0 and #queue==0)
    print("TRACE",branch,level,counts.completed,C.last.checks,x.actions,x.units,z.missing,z.route.crafts)
    panel:Hide();visit("PLAYER_LOGOUT");dump(output.."."..branch..".lua")
    return
end
if role=="reserve" then
    local branch=arg[5]
    V.show();done();visit("MERCHANT_SHOW");done()
    if branch~="A" then
        buy()
        local z=done()
        assert(z.capacity==8 and z.immediate==7 and z.cash==0 and z.npcDifference==112)
        for id,n in pairs({[765]=11,[2447]=1,[3371]=4}) do assert(z.route.lines[id].reserve==n) end
        action(17,17,7,10,78);z=done()
        for id,n in pairs({[765]=10,[2447]=0,[3371]=3}) do assert(z.route.lines[id].reserve==n) end
        if branch~="D" then
            local gain=branch=="plus" and 1 or 0
            action(18,16,6,9,78+gain);z=done()
            assert(z.immediate==6 and z.missing==1-gain and z.route.crafts==7-gain)
            assert(z.route.lines[2447].buy==1-gain and z.route.lines[2447].reserve==0)
            print("PASS next point",gain,z.missing)
            return
        end
    end
    local base=done()
    local function model(p,attempts,leaf,flower,vial,price,left)
        click(555,518);local z=done()
        local h=z.hypothesis
        assert(h and h.attempts==attempts and h.chance==p and not h.cash)
        assert(h.lines[765].buy==leaf and h.lines[2447].buy==flower)
        local v=h.lines[3371]
        assert(v.buy==vial and v.vendor==price and v.left==left and v.packs==price/20)
        assert(z.cash==base.cash and z.missing==base.missing and z.route.crafts==7 and base.project==z.project)
        assert(joined():find(de and "Simulation · kein Einkauf" or "What if · no order",1,true))
        print("P95",branch,p,attempts,leaf,flower,vial,v.packs,price,left)
    end
    for i=1,4 do click(555,485) end
    if branch=="A" then model(.5,21,3,13,15,60,0);click(555,518);done()
    else model(.5,21,4,14,11,60,4);model(.75,13,0,6,3,20,2) end
    click(555,518)
    local z=done()
    assert(not z.hypothesis and not last.illustration and z.cash==base.cash and z.mode=="value")
    assert(z.project.plausible==(branch=="A" and 0 or 20))
    assert(counts.nativeSends==0 and app.skillSales.snapshot().net==0)
    print("PASS off",branch)
    visit("PLAYER_LOGOUT");dump(output..".reserve"..branch..".lua")
    return
end

V.show();verify(1,"value")
visit("MERCHANT_SHOW");verify(2,"value",true)
money,bags[3371]=99660,11
emit("PLAYER_MONEY");emit("BAG_UPDATE_DELAYED")
local b=done()
print("B",b.immediate,b.cash,b.npcDifference)
if app.skillProject then
    local x=checkMove(b,"plausible",20)
    assert(b.capacity==8 and b.npcDifference==112 and b.walletDelta==-20)
    for i=1,100 do click(tabX((i-1)%5+1),161);click(151,435) end
    for i=1,1000 do emit("BAG_UPDATE_DELAYED");emit("PLAYER_MONEY") end
    assert(done().project==x and #x.moves==1 and counts.completed==3)
    local file=assert(io.open(output..".synthetic","w"))
    local function write(label,o)
        for k,v in pairs(o) do
            if type(v)~="table" then file:write(label," ",k," ",type(v)," ",tostring(v),"\n") end
        end
    end
    write("field",x);write("move",x.moves[1]);write("used",x.used);file:close()
    money=99640;emit("PLAYER_MONEY")
    table.remove(queue,1).fn()
    bags[3371]=16;emit("BAG_UPDATE_DELAYED")
    checkMove(done(),"plausible",40)
    assert(#x.moves==2)
    C.goal(171,86);panel:Hide();V.show();assert(done().project.plausible==0)
    C.goal(171,85);panel:Hide();V.show();assert(done().project==x)
    local project=app.skillProject
    for _,field in ipairs({"faction","owner","build","scope","skill","goal"}) do
        local v=x[field]
        x[field]=type(v)=="number" and v+1 or v.."2"
        local fresh=project.attach(last)
        assert(fresh~=x and fresh.plausible==0)
        table.remove(root.projects.items,1)
        x[field]=v
        assert(project.attach(last)==x)
    end
    print("PASS 2 purchases, context, target and return, 100 views, 2000 events")
    return
end
visit("MERCHANT_CLOSED");done()
action(17,17,7,10,78)
local d=done()
print("D",d.immediate,d.cash,d.missing,counts.completed)
if not app.skillProject then
    expect("paid_unknown");expect("unattributed");expect("actual_net_unknown")
    assert(joined():find(de and "bisherige Ausgaben offen" or "past spend unknown"))
    print("G reproduced unresolved wallet and capped immediate")
end
]=]
assert(loadstring(fixture:sub(1,marker-1)..probe..fixture:sub((fixture:find("]=]",marker,true))),"@H"))()
