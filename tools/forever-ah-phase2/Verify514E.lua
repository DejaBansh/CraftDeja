-- SPDX-License-Identifier: MIT
-- Phase 5.14E. All monetary observations here are artificial.
local root=assert(arg[1])
local app={}
assert(loadfile(root.."/Market.lua"))("Model",app)
GetBuildInfo=function()return "1.60.1","71427","",16001 end
local has=loadfile(root.."/SkillResale.lua")
for _,name in ipairs({"Economy","ProfitTest","SkillAccess","SkillSearch","SkillData","SkillPaths","SkillPolicy","SkillPlan"}) do
    assert(loadfile(root.."/"..name..".lua"))("Simulation",app)
end
if has then has("Simulation",app) end
local R=app.skillResale
local function near(a,b) assert(a and math.abs(a-b)<1e-7,tostring(a).." expected "..tostring(b)) end
local function sale(id,v)
    return {bags=0,key=id.."/1/0/0",npc=v and {unit=v,id=id,source="fixture",at=5000,build="71427",available=true,plain=true}}
end
local function price(v,n,bags,reserved)
    return {bags=bags or 0,reserved=reserved,vendor={packQuantity=n or 1,packCopper=v,unlimited=true,updatedAt=5000}}
end
local function recipe(i,input,output,n,fee)
    return {id=i,skill=171,required=1,yellow=450,green=450,gray=450,learned=not fee,ingredients=input,output=output,
        units=n or 1,listed=true,blocked=fee and "unlearned",cost=fee}
end
local function trial(p,v,dep,bps,rule)
    return {price=v,hours=24,deposit=dep or 0,refund=dep or 0,bps=bps or 0,round=rule or "floor",post=0,p=p}
end
local function outlet(id,n,attempts)
    return {units=n,committed=0,grade="D",source="fixture",tradable=true,basis="unit",explicit=true,item=id,build="71427",
        scope="test/Horde",key=id.."/1/0/0",at=5000,hours=48,attempts=attempts}
end
local function run(n,rows,prices,mode,dist,wallet,cap,rank,yields)
    local offers={}
    for _,r in ipairs(rows) do
        if r.cost then
            offers[r.id]={{kind="trainer",spell=r.id,skill=171,build="71427",at=4900,location="TEST",proof="M",
                requirementsMet=true,reputationMet=true,specializationMet=true,required=r.required,level=10,rank=cap or 75,
                faction="Horde",available=true,quantity=1,cost=0,fee=r.cost}}
        end
    end
    local q
    if dist then q=app.skillPolicy.scenario(1);q.distribution=dist;q.yields=yields end
    local src={synthetic=true,level=12,build="71427",at=5000,stamp=4700,scope="test/Horde",skill=171,faction="Horde",money=wallet or 99680,
        policy=q,evidence=offers,read=function(id)return prices[id] or {bags=0} end}
    if rank then
        src.ranks={[cap]={kind="trainer",skill=171,spell=41,from=cap,to=150,required=cap,build="71427",at=5000,location="test",
            level=10,faction="Both",available=true,cost=rank,confirmed=true}}
    end
    local job=app.skillPlan.job({name="Model",skill=171,level=1,maximum=cap or 75,at=5000,rows=rows},n+1,mode or "profit",src)
    while not job.step(os.clock) do end
    local m=assert(job.result,job.error)
    assert(not m.policy.error,m.policy.error)
    assert(m.totalExpansions<=1600)
    return m.best,m.policy,m,job
end
local function cases()
    local a,b=recipe(1,{[11]=1},21),recipe(2,{[12]=1},22)
    local prices={[11]=price(100),[12]=price(150),[21]=sale(21,35),[22]=sale(22,100)}
    local function plan(n) return run(n,{a},prices) end
    near(plan(1).resale.cost,65)
    near(plan(10).resale.cost,650)
    prices[11].bags=1;prices[21]=sale(21,60)
    near(plan(1).cash,0);near(plan(1).resale.cost,40)
    local success=trial(1,200,10,500)
    near(R.auction({success},0,24).net-100,90)
    local either=trial(.5,200,10,500)
    local alt=R.auction({either},40,24)
    near(alt.net,110);near(alt.low,30);near(alt.high,190);near(alt.capital,10)
    assert(not R.auction({trial(nil,500)},20,24))
    prices[21]=sale(21,20)
    prices[21].curve=app.profit.skillCurve({rows={{unitCopper=500,quantity=30}}})
    near(plan(1).resale.cost,80)
    near(100-R.auction({trial(0,200,15)},50,24).net,65)
    near(R.auction({trial(0,180,10),success},50,48).net-100,80)
    assert(not R.auction({trial(0,180,10),success},50,24))
    prices[22]=sale(22,250)
    local h=run(1,{b},prices,"profit",nil,100)
    near(h.resale.cost,-100);near(h.funds,50);near(h.capital,150)
    assert(run(1,{a,b},prices,"profit",nil,100).segments[1].recipe==1)
    local function two(total,used,v,extra)
        local x,y=recipe(1,{[11]=1},21,total),recipe(2,{[21]=used},22)
        x.gray=2;x.yellow=2;x.green=2;y.required=2
        local p=sale(21,v);p.sellTiers=extra
        return run(2,{x,y},{[11]=price(100),[21]=p,[22]=sale(22,0)})
    end
    local i=two(10,6,25)
    near(i.resale.net,100);near(i.resale.rows[21].used,6)
    prices[11]=price(100);prices[21]=sale(21,10);prices[22]=sale(22,100)
    local j=run(10,{a,b},prices)
    near(j.resale.cost,500);assert(j.segments[1].recipe==2)
    assert(run(10,{a,b},prices,"value").segments[1].recipe==1)
    prices[12]=price(100);prices[21]=sale(21,20);prices[22]=sale(22,70)
    local function laws(id) return id==1 and {[1]=1} or {[0]=.5,[1]=.5} end
    local _,o=run(1,{a,b},prices,"profit",laws)
    assert(o.first==2);near(o.cost,60);near(o.actions,2)
    prices[21].sellTiers={outlet(21,3,{trial(1,100)})}
    near(plan(10).resale.net,440)
    prices[21].sellTiers[1].committed=2
    near(plan(10).resale.net,280)
    prices[21].sellTiers[1].scope="other";near(plan(10).resale.net,200)
    prices[21]=sale(21,20);prices[22]=sale(22,60)
    local train=recipe(2,{[12]=1},22,1,300)
    near(run(10,{a,train},prices).resale.cost,700)
    near(run(5,{a,train},prices).resale.cost,400)
    prices[11]=sale(11,150);prices[11].bags=1;prices[21]=sale(21,120)
    near(plan(1).resale.cost,30);near(plan(1).cash,0)
    prices[11]=price(100)
    local _,blocked=run(1,{a,b},prices,"profit",function(id)return id==2 and {[0]=1} or {[1]=1} end)
    near(blocked.cost,-20);near(blocked.actions,1);assert(blocked.reject.blocked)
    local _,slow=run(1,{a},prices,"profit",function()return {[0]=.99,[1]=.01}end)
    near(slow.cost,-.2);assert(slow.penalty>0 and slow.forecastOpen and not slow.netValue)
    local _,fast=run(1,{a,b},{[11]=price(100),[12]=price(100),[21]=sale(21,120),[22]=sale(22,119)},
        "profit",function(id)return id==1 and {[0]=.99,[1]=.01} or {[1]=1}end)
    assert(fast.first==2)
    near(two(20,5,30,{outlet(21,5,{trial(1,100)})}).resale.net,800)
    prices[21]=sale(21,50);prices[22]=sale(22,0)
    prices[22].sellTiers={outlet(22,1,{trial(1,100)})}
    local _,switch=run(1,{a,b},prices,"profit",laws)
    assert(switch.first==2 and switch.routes[1].retry==1);near(switch.cost,25)
    prices[21]=sale(21,nil);prices[21].past=500
    assert(not plan(1).resale.cost and plan(1).resale.unknown==1)
    print("A-R PASS opportunity, fees, capital, limited demand, retained stock, learning, switch after miss")
    local x=recipe(1,{[11]=1},21);x.maxUnits=3
    for limit=1,2 do
        prices[21]=sale(21,20)
        prices[21].sellTiers={outlet(21,limit,{trial(1,100)})}
        local _,u=run(1,{x},prices,"profit",function() return {[1]=1} end,nil,nil,nil,function()return {[1]=.5,[3]=.5}end)
        near(u.proceeds,limit==1 and 120 or 160)
        if limit==2 then near(R.quote((select(3,run(1,{x},prices))).prices[21],2).net,200) end
    end
    near(R.tie(80,150,60),2/9);near(R.breakEven(100,500,"floor"),105);near(R.breakEven(100,500,"ceil"),106)
    -- Avoid claiming an entire lot is known if the metadata is incomplete.
    assert(not R.breakEven(nil,500,"floor"))
    local function vendor(id) return "Test","|Hitem:"..id.."|h",1,1,1,"","",20,"",1,35,0,0,0 end
    C_Item={GetItemInfo=vendor}
    local src={access={owner="test"},at=5000,build="71427"}
    assert(not R.vendor(21,src).available)
    src.access.visit={kind="vendor",npc=1,build="71427",owner="test",at=5000}
    assert(R.vendor(21,src).available and R.vendor(21,src).unit==35)
    C_Item.GetItemInfo=function()return vendor(999) end
    assert(not R.vendor(21,src))
    local mix=outlet(21,3,{trial(1,100)})
    prices[21]=sale(21,20)
    prices[21].holdOutput=1;prices[21].sellTiers={mix}
    near(plan(5).resale.net,320)
    mix.grade="C";mix.reviewed=true;mix.proof="fixture";mix.comparable=true;mix.feesVerified=true
    near(plan(5).resale.net,80)
    mix.cohort={complete=true,independent=true,censored=0,item=21,build="71427",key=mix.key,scope=mix.scope,
        units=3,hours=24,price=100,n=100,sold=50,through=4999}
    local prob,upper=R.cohort(mix,mix.attempts[1])
    near(prob,.40382982859014716);near(upper,1-prob)
    near(plan(5).resale.net,80+240*prob)
    mix.cohort.hours=12;near(plan(5).resale.net,80)
    prices[21]=sale(21,20)
    prices[21].sellTiers={outlet(21,1,{trial(1,180,30)})}
    local cash=run(1,{a},prices,"profit",nil,110)
    assert(cash.resale.lockedOut==30 and cash.capital==100 and cash.resale.cost==80)
    prices[21]=sale(21,90)
    prices[22]=sale(22,5)
    prices[22].curve=app.profit.skillCurve({rows={{unitCopper=300,quantity=100}}})
    near(run(1,{a,b},prices).resale.cost,10)
    local tier={bags=0,curve=app.profit.skillCurve({rows={{unitCopper=40,quantity=1},{unitCopper=60,quantity=7}}})}
    local saleRow=run(2,{a},{[11]=tier,[21]=sale(21,60)})
    near(saleRow.resale.cost,-20);near(saleRow.lines[11].maxUnit,60);near(saleRow.resale.rows[21].minSold,2)
    local s1,s2=recipe(1,{[11]=1},21),recipe(2,{[21]=1},22)
    s1.gray=2;s1.green=2;s1.yellow=2;s2.required=2
    tier.npc=sale(21,80).npc
    local arb=run(2,{s1,s2},{[11]=price(100),[21]=tier,[22]=sale(22,0)})
    near(arb.resale.cost,60);near(arb.cash,140);near(arb.resale.rows[21].used,0)
    print("Risk PASS reservations, competing ask, cohort, price thresholds, internal use vs buy")
    print("U,V PASS nonlinear output 120/160 vs 200, threshold 2/9, rounding, 71427 sellPrice field")
end

local function batch(file,out)
    local f=assert(io.open(out,"w"))
    local started=os.clock()
    local blocks,states,exp,discard,hits,limited={},0,0,0,0,0
    collectgarbage();local mem=gcinfo()
    for line in io.lines(file) do
        local v={}
        for value in line:gmatch("%S+") do v[#v+1]=tonumber(value) end
        local index,family,n,cap,wallet,count,rank=v[1],v[2],v[3],v[4],v[5],v[6],v[7]
        local rows,data,law={}, {}, {}
        for i=1,count do
            local j=7+(i-1)*15
            local item,product=10+i,20+i
            local cost,pack,bag,protected,units,floor,fee,prob,jump,ask,demand,cut,chance,loss,round=unpack(v,j+1,j+15)
            local a=recipe(i,{[item]=1},product,units,fee>=0 and fee or nil)
            rows[i]=a
            data[item]=price(cost,pack,bag,protected)
            local t=sale(product,floor)
            data[product]=t
            if demand>0 then
                t.sellTiers={outlet(product,demand,{trial(chance/4,ask,loss,cut,round==0 and "floor" or "ceil")})}
            end
            law[i]={[0]=1-prob/4,[jump]=prob/4}
            if family==3 then
                if i==1 then a.gray=2;a.green=2;a.yellow=2
                else a.required=2;a.ingredients[21]=1 end
            elseif family==4 then a.maxUnits=3
            elseif family==5 then data[product].npc=nil end
        end
        local sto=family==1 or family==4
        local dist=sto and function(id)return law[id] end
        local yields=family==4 and function()return {[1]=.5,[3]=.5} end
        local b,o,m,t=run(n,rows,data,has and "profit" or "value",dist,wallet,cap,rank>=0 and rank or nil,yields)
        local seq={}
        if b then for _,segment in ipairs(b.segments) do
            for i=1,segment.crafts do seq[#seq+1]=segment.recipe end
        end end
        local z=b and b.resale
        local function num(x) return x and ("%.14g"):format(x) or "?" end
        assert(m.complete and (not has or not m.optimal))
        f:write(index," ",table.concat(seq)," ",num(z and z.cost)," ",num(b.capital)," ",num(z and z.net)," ",
            num(b.ticks/5)," ",num(o.cost)," ",num(o.first)," ",num(o.proceeds)," ",num(o.cash)," ",
            m.limited and 1 or 0," ",num(b.funds)," ",o.status," ",num(o.actions)," ",num(o.penalty),"\n")
        for _,n in ipairs(t.durations) do blocks[#blocks+1]=n*1000 end
        exp=exp+m.totalExpansions;states=states+o.states;discard=discard+m.discarded+o.discarded;hits=hits+m.merged+o.hits
        limited=limited+(m.limited and 1 or 0)
    end
    f:close()
    local temp=gcinfo()
    table.sort(blocks)
    collectgarbage()
    print("BATCH 3200 CPU_s blocks p50 p95 max expansions states discarded hits limited KiB_before end postGC",
        os.clock()-started,#blocks,blocks[math.ceil(#blocks*.5)],blocks[math.ceil(#blocks*.95)],blocks[#blocks],
        exp,states,discard,hits,limited,mem,temp,gcinfo())
end
local function stress()
    local rows,data={},{}
    for i=1,7 do
        local id=i+20
        rows[i]=recipe(i,{[10+i]=1},id)
        local asks={}
        for tier=1,128 do asks[tier]={quantity=1,unitCopper=i+tier} end
        data[10+i]={bags=0,curve=app.profit.skillCurve({rows=asks})}
        local p=sale(id,i<7 and i or nil)
        p.sellTiers={}
        for j=1,8 do p.sellTiers[j]=outlet(id,2,{trial(.5,70+i*5-j,5,500)}) end
        data[id]=p
    end
    for _,n in ipairs({10,25,50,100}) do
        collectgarbage()
        local before=gcinfo()
        local dt,blocks,exp,cut,states,hits,discard=0,{},0,0,0,0,0
        for i=1,5 do
            local b,o,m,t=run(n,rows,data,"profit",function()return {[0]=.5,[1]=.5}end,5000,150)
            assert(b and m.complete and not m.optimal and not m.adaptive)
            dt=dt+t.elapsed*1000
            for _,x in ipairs(t.durations) do blocks[#blocks+1]=x*1000 end
            exp=exp+m.totalExpansions;cut=cut+(o.cut and 1 or 0)
            states=states+o.states;hits=hits+m.merged+o.hits;discard=discard+m.discarded+o.discarded
        end
        local temp=gcinfo()
        table.sort(blocks);collectgarbage()
        print("DENSE",n,dt,#blocks,blocks[math.ceil(#blocks*.5)],blocks[math.ceil(#blocks*.95)],blocks[#blocks],exp,cut,states,hits,discard,before,temp,gcinfo())
    end
end
if arg[2]=="stress" then stress() elseif arg[2] then batch(arg[2],arg[3]) else cases() end
