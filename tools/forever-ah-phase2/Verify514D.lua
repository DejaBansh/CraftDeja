-- SPDX-License-Identifier: MIT
-- Synthetic test problems. No real probability data or player IDs.
local root=assert(arg[1])
local app={}
for _,k in ipairs({"Economy","ProfitTest","SkillAccess","SkillSearch","SkillData","SkillPaths","SkillPolicy","SkillPlan"}) do
    assert(loadfile(root.."/"..k..".lua"))("Simulation",app)
end
if loadfile(root.."/SkillResale.lua") then
    for _,k in ipairs({"SkillResale","SkillSales"}) do assert(loadfile(root.."/"..k..".lua"))("Simulation",app) end
end
local S=app.skillPolicy
local function near(a,b,epsilon) assert(a and math.abs(a-b)<(epsilon or 1e-7),tostring(a).." vs "..tostring(b)) end
local function shop(c,n,bags)
    return {bags=bags or 0,vendor={packQuantity=n or 1,packCopper=c,unlimited=true,updatedAt=4900}}
end
local function depth(a,n,b,bags)
    local rows={{quantity=n,unitCopper=a}}
    if b then rows[2]={quantity=100,unitCopper=b} end
    return {bags=bags or 0,curve=app.profit.skillCurve({rows=rows,updatedAt=4900})}
end
local function recipe(id,item,qty,fee)
    return {id=id,required=1,yellow=450,green=450,gray=450,learned=not fee,ingredients={[item]=qty or 1},
        listed=true,blocked=fee and "unlearned",cost=fee}
end
local function compute(n,rows,prices,dist,mode,limit,extra)
    local e={}
    for _,r in ipairs(rows) do
        if r.cost then
            e[r.id]={{kind="trainer",spell=r.id,skill=171,build="71427",at=4900,location="TEST",proof="M",
                requirementsMet=true,reputationMet=true,specializationMet=true,required=r.required,level=10,rank=75,faction="Horde",
                available=true,quantity=1,cost=0,fee=r.cost}}
        end
    end
    local q=S.scenario(1)
    if type(dist)=="function" then q.distribution=dist elseif dist then q=dist end
    q.supply=limit
    local src={level=12,build="71427",at=5000,stamp=4700,scope="test/Horde",skill=171,faction="Horde",money=99680,
        policy=q,evidence=e,read=function(id)return prices[id] or {bags=0} end}
    if extra then extra(src) end
    if src.cap then for _,t in pairs(e) do t[1].rank=src.cap end end
    local job=app.skillPlan.job({name="Model",skill=171,level=1,maximum=src.cap or 75,at=5000,rows=rows},n+1,mode or "value",src)
    while not job.step(os.clock) do end
    local m=assert(job.result,job.error)
    local o=m.policy
    if not app.skillPolicy then return nil,m,job end
    assert(o and (not o.error or src.expectFault),o and o.error)
    assert(m.totalExpansions<=1600)
    return o,m,job
end
local r1,r2=recipe(1,11),recipe(2,12)
local function halfB(id) return id==1 and {[1]=1} or {[0]=.5,[1]=.5} end
local function main()
    local o,m=compute(1,{r1,r2},{[11]=shop(100),[12]=shop(60)},halfB)
    near(o.cost,100);near(o.other,120);assert(o.first==1 and not m.adaptive)
    assert(S.threshold(100,60,0,1)==.60 and S.threshold(100,40,0,1)==.40)
    o=compute(1,{r1,r2},{[11]=shop(100),[12]=shop(40)},halfB)
    near(o.cost,80);assert(o.first==2)
    for _,n in ipairs({5,7,8,10}) do
        o=compute(n,{r1,recipe(2,12,1,300)},{[11]=shop(100),[12]=shop(60)})
        near(o.cost,math.min(100*n,300+60*n));assert(o.first==(n<8 and 1 or 2))
        near(o.training,n<8 and 0 or 300)
    end
    o=compute(10,{r1,r2},{[11]=shop(50),[12]=shop(90)},function(id,l)
        return id==1 and l>5 and {[0]=.75,[1]=.25} or {[1]=1}
    end)
    near(o.cost,700);assert(o.routes[5].id==1 and o.routes[6].id==2)
    o=compute(10,{r1},{[11]=shop(1)},S.scenario(.5))
    near(o.actions,20)
    for pct,t in pairs({[80]=24,[90]=26,[95]=28}) do
        assert(o.q[pct]==t and o.cdf[t-1]<pct/100 and o.cdf[t]>=pct/100)
    end
    near(compute(3,{r1},{[11]=shop(1)},function()return {[2]=1}end).actions,2)
    o=compute(3,{r1},{[11]=shop(1)},function(_,l)
        local p=({1,.5,.25})[l];return {[0]=1-p,[1]=p}
    end)
    near(o.actions,7)
    local function jump(_,l)return l==1 and {[1]=.5,[2]=.5} or {[1]=1} end
    o=compute(6,{r1},{[11]=shop(20,5)},jump)
    near(o.actions,5.5);near(o.expected[11],5.5);near(o.cash,30);near(o.value,22)
    near(o.plans[90].cash,40);near(o.minimumCash,20)
    local x,y=recipe(1,11,3),recipe(2,11,3)
    x.gray,x.green,x.yellow=2,2,2;y.required=2
    o=compute(2,{x,y},{[11]=shop(20,5)})
    near(o.cash,40);near(o.expectedUnits[11]-o.expected[11],4)
    y.ingredients[11]=2
    near(compute(2,{x,y},{[11]=shop(20,5)}).cash,20)
    o=compute(3,{r1},{[11]=shop(1)},S.scenario(0))
    assert(o.status=="blocked")
    assert(compute(2,{r1,r2},{[11]=shop(1),[12]=shop(2)},function(id)return id==1 and {[0]=1} or {[1]=1} end).first==2)
    for _,bad in ipairs({{}, {[1]=0/0},{[1]=math.huge},{[0]=-.5,[1]=1.5},{[1]=.1},{[1.1]=1}}) do
        o,m=compute(2,{r1},{[11]=shop(40)},function()return bad end)
        assert(o.status=="unknown" and not o.cost and m.complete)
    end
    near(compute(10,{r1},{[11]=depth(10,5,30)}).cash,200)
    near(compute(6,{r1},{[11]=depth(10,5,30)},jump).cash,65)
    o=compute(6,{r1},{[11]=depth(10,5)})
    assert(o.status=="open")
    local prices={[11]=shop(100,1,1),[12]=shop(25,1,1)}
    -- One cheap replacement, then expensive. B has one owned alternative.
    o=compute(1,{r1,r2},{[11]=depth(10,1,100,1),[12]=prices[12]},function(id)return halfB(3-id)end)
    assert(o.first==1 and o.routes[1].retry==2 and o.cash==0)
    near(o.cost,22.5)
    local a=recipe(1,11);a.ingredients[12]=2
    o=compute(2,{a},prices,S.scenario(.5),"value",{[11]=6,[12]=12})
    near(o.coverage,1-7/64,1e-9)
    for pct,expected in pairs({[80]=5,[90]=7,[95]=8}) do
        local plan=o.plans[pct]
        near(plan.covered,1-(1+expected)/2^expected,1e-9)
        assert(plan.need[11]==expected and plan.need[12]==2*expected)
    end
    local a,b=recipe(1,11),recipe(2,12,1,300)
    a.gray,a.green,a.yellow=2,2,2;b.required=2
    o=compute(2,{a,b},{[11]=shop(10),[12]=shop(15)},jump)
    near(o.training,150);near(o.cash,167.5);near(o.immediate,10)
    local hybrid=shop(20,5)
    hybrid.curve=depth(7,1).curve
    o=compute(5,{r1},{[11]=hybrid},nil,"cash")
    near(o.cash,20);near(o.immediate,20)
    local rule={grade="A",source="fixture",proof="synthetic",scope="test",build="71427",reviewed=true,
        matches=function()return true end,distribution=halfB}
    o,m=compute(1,{r1,r2},{[11]=shop(100),[12]=shop(60)},rule)
    assert(m.adaptive.first==1 and m.best.segments[1].recipe==2)
    o,m=compute(1,{r1,r2},{[11]=shop(100),[12]=shop(60)},rule,"value",nil,function(s)s.money=1 end)
    assert(o.short==99 and not m.adaptive and o.withinWallet==0)
    rule.grade="B";rule.n=80;rule.independent=true;rule.lo=.39;rule.hi=.61;rule.method="synthetic"
    assert(compute(1,{r2},{[12]=shop(60)},rule).first==2)
    rule.n=2;assert(compute(1,{r2},{[12]=shop(60)},rule).grade=="D")
    rule.n=80;rule.build="other";assert(compute(1,{r2},{[12]=shop(60)},rule).grade=="D")
    local rows={}
    for i=1,10 do rows[i]=recipe(i,10+i) end
    o,m=compute(20,rows,{[11]=shop(10)},S.scenario(.5))
    assert(m.best and m.complete and m.totalExpansions<=1600)
    -- Disjoint exceptional branches: 95% marginal material coverage each,
    -- but only 90% coverage of the two simultaneously.
    local u,v,w,z=recipe(1,11),recipe(2,11,2),recipe(3,12,2),recipe(4,11)
    u.gray,u.green,u.yellow=2,2,2
    v.required,v.gray,v.green,v.yellow=2,3,3,3
    w.required,w.gray,w.green,w.yellow=3,4,4,4
    z.required=4;z.ingredients[12]=1
    o=compute(4,{u,v,w,z},prices,function(id)
        if id==1 then return {[1]=.05,[2]=.05,[3]=.90} end
        return {[5-id]=1}
    end,"value",{[11]=2,[12]=1})
    near(o.coverage,.9,1e-9);near(o.plans[95].covered,1,1e-9)
    assert(o.plans[95].need[11]==3 and o.plans[95].need[12]==2)
    -- Nontrivial same-level cycle on pack remainders. E[packs] = 1/(1-0.5^5).
    o=compute(1,{r1},{[11]=shop(20,5)},S.scenario(.5),"cash")
    near(o.cash,20*32/31);near(o.actions,2)
    local stock=shop(20,5,6)
    stock.reserved=2
    o=compute(7,{r1},{[11]=stock},nil,"cash")
    near(o.cash,20);near(o.expectedUnits[11],5)
    o=compute(7,{r1},{[11]={bags=8}},nil,"cash")
    assert(o.cash==0 and o.value==nil)
    local out=recipe(1,11);out.output=12;out.units=1
    out.gray,out.green,out.yellow=2,2,2
    local nextStep=recipe(2,12);nextStep.required=2
    o=compute(2,{out,nextStep},{[11]=shop(10),[12]=shop(100)})
    near(o.value,10);near(o.cash,10)
    -- Learning once even when the first attempts fail. Stable alternate offer.
    local function market(src)
        local a=src.evidence[2][1]
        a.kind="vendor";a.template=902;a.stock=1;a.offerID="A";a.usable=true
        a.cost=250;a.fixedSupply=true;a.bindingVerified=true
        local b={};for k,v in pairs(a)do b[k]=v end
        b.offerID="B";b.cost=300;b.location="B";src.evidence[2][2]=b
    end
    local doc=recipe(2,12,1,0);doc.scroll=902
    o=compute(10,{r1,doc},{[11]=shop(100),[12]=shop(30)},halfB,"value",nil,market)
    near(o.template,250);near(o.cost,850);near(o.priceTie,300);near(o.strict,299)
    -- A surprising jump can replace the rest of a path. No instruction
    -- to perform the skipped action, even with no deterministic second step.
    o=compute(2,{out},{[11]=shop(15)},function() return {[2]=1} end)
    near(o.actions,1);near(o.cash,15)
    local limited,fallback=compute(40,{r1,r2},{[11]=depth(1,1,2),[12]=depth(3,2,4)},S.scenario(.5))
    assert(limited.status=="limited" and fallback.complete and fallback.totalExpansions<=1600)
    local invalid=compute(2,{r1},{[11]=shop(1)},function() error("bad provider") end,nil,nil,function(src) src.expectFault=true end)
    assert(invalid.status=="limited" and invalid.error)
    local task=app.skillPlan.job({name="Cancel",skill=171,level=1,maximum=75,at=5000,rows={r1,r2}},16,"value",
        {money=10000,policy=S.scenario(.5),read=function()return depth(1,1,3) end})
    local now=0
    local function clock() now=now+.0007;return now end
    assert(not task.step(clock));task.cancel("superseded")
    assert(task.step(clock) and not task.result and not task.thread)
    print("PASS A-O stochastic route, exact jumps, conditional fees, shared shopping, joint reserves, invalid laws, A/B gate, protected route")
end
main()

-- Independent finite-state reference. Generate short acyclic problems with
-- analytically summed geometric repeats. No SkillPaths, Economy, SkillPolicy
-- or production helpers in the reference calculation.
local seed=5141701
local function random(n)
    seed=seed*16807%2147483647
    return seed%n
end
local function problem(i)
    local x={n=1+random(5),count=1+random(3),own=random(3),depth=2+random(3),
        cheap=3+random(10),high=17+random(20),pack=2+random(4),cost=10+random(8),
        mode=({"cash","value","few","reliable"})[1+random(4)],fee=random(19),ranks=i%6==0,
        price=9+random(48),law={},jump={},switch=1+random(4),missing=i%13==0}
    x.cap=x.ranks and 2 or 75
    x.rankFee=x.ranks and x.n>=2 and 11 or 0
    for j=1,3 do
        x.law[j]={}
        for level=1,x.n do x.law[j][level]=(1+random(4))*.25 end
        x.jump[j]=1+random(2)
    end
    if i%11==0 then x.law[1][x.switch]=0 end
    if i%17==0 then
        x.count=3;x.fee=0;x.jump[2]=1;x.jump[3]=1
        for level=1,x.n do x.law[2][level]=1;x.law[3][level]=1 end
    end
    return x
end
local function reference(x,policy)
    -- Action 1 spends one of a finite resource each time, plus pack units.
    -- Action 2/3 are repeatable, only 3 needs training. Ranking at 2 must
    -- be paid at this cap for every path past it, even after a double gain.
    local memo={}
    local function rec(l,used,paid)
        if l>x.n then return {loss=0,cash=0,value=0,steps=0} end
        local key=l*100+used*2+(paid and 1 or 0)
        if memo[key] then return memo[key] end
        local best
        for id=1,x.count do
            local p=x.law[id][l]
            if p>0 and (not policy or policy[l]==id) and not (id==1 and (x.missing or used>=x.own+x.depth)) then
                local first=id==3 and not paid
                local nextPaid=paid or first
                local n=used+(id==1 and 1 or 0)
                local newLevel=l+x.jump[id]
                if x.ranks and l<2 then newLevel=2 end
                local success=rec(newLevel,n,nextPaid)
                local failure
                local stationary=id~=1 and not first
                if not stationary and p<1 then failure=rec(l,n,nextPaid) end
                if success and (stationary or p==1 or failure) then
                    local cash,value
                    if id==1 then
                        cash=1+(used<x.own and 0 or used<x.own+1 and x.cheap or x.high)+(used%x.pack==0 and x.cost or 0)
                        value=1+(used==0 and x.cheap or x.high)+x.cost/x.pack
                    else
                        cash=x.price+(first and x.fee or 0)
                        value=cash
                    end
                    local cost=x.mode=="value" and value or x.mode=="cash" and cash or x.mode=="few" and 1 or 1-p
                    local function future(k,step)
                        return (step+success[k]*p+(failure and failure[k]*(1-p) or 0))/(stationary and p or 1)
                    end
                    local a={id=id,loss=future("loss",cost),cash=future("cash",cash),value=future("value",value),
                        steps=future("steps",1),now=cash,p=p,success=success,failure=failure}
                    if stationary then a.failure=a end
                    if not best or a.loss<best.loss-1e-10 or math.abs(a.loss-best.loss)<=1e-10 and a.now<best.now then best=a end
                end
            end
        end
        memo[key]=best
        return best
    end
    local a=rec(1,0,false)
    if a then
        local rank=x.rankFee
        a.cash=a.cash+rank;a.value=a.value+rank
        if x.mode=="cash" or x.mode=="value" then a.loss=a.loss+rank end
    end
    return a
end
local function quantiles(root)
    local todo={[root]=1}
    local result={}
    for t=1,256 do
        local next={}
        for node,p in pairs(todo) do
            if node.success.id then next[node.success]=(next[node.success] or 0)+p*node.p end
            if node.failure and node.p<1 then next[node.failure]=(next[node.failure] or 0)+p*(1-node.p) end
        end
        local remain=0
        for _,p in pairs(next) do remain=remain+p end
        for _,k in ipairs({80,90,95}) do
            if not result[k] and remain<=(100-k)/100 then result[k]=t end
        end
        if result[95] then return result end
        todo=next
    end
end

collectgarbage()
local before=collectgarbage("count")
local totals={solved=0,unreachable=0,inputMissing=0,lost=0,worst=0,sum=0,match=0,incorrect=0,
    prior=0,priorOpen=0,better=0,same=0,different=0,regressed=0,tail=0,
    worstResidual=0,exp=0,states=0,hits=0,discard=0,cuts=0}
local times={}
local prior
if arg[2] then
    prior={}
    for _,k in ipairs({"Economy","ProfitTest","SkillAccess","SkillSearch","SkillData","SkillPaths","SkillPlan","SkillChance","SkillAttempts"}) do
        assert(loadfile(arg[2].."/"..k..".lua"))("Simulation",prior)
    end
end
local file=arg[3] and assert(io.open(arg[3],"w"))
if file then file:write("index seed_before mode target count rankCap expectedID expectedObjective expectedCash expectedActions q80 q90 q95 C1first C1score\n") end
for i=1,2000 do
    local start=seed
    local x=problem(i)
    local answer=reference(x)
    local rows={recipe(1,11)}
    rows[1].ingredients[12]=1;rows[1].ingredients[13]=1
    if x.count>=2 then rows[2]=recipe(2,14) end
    if x.count==3 then rows[3]=recipe(3,14,1,x.fee) end
    local prices={[11]=depth(x.cheap,1,x.high,x.own),[12]=shop(x.cost,x.pack),
        [13]=depth(1,x.own+x.depth),[14]=shop(x.price)}
    local function distribution(id,l)
        if id==1 and x.missing then return end
        local p=x.law[id][l]
        return {[0]=1-p,[x.jump[id]]=p}
    end
    local function setup(src)
        if x.ranks then
            src.cap=2
            src.ranks={[2]={kind="trainer",spell=33,skill=171,from=2,to=75,required=2,level=10,faction="Horde",
                available=true,confirmed=true,build="71427",at=4900,location="TEST",cost=11}}
        end
    end
    local o,m,t=compute(x.n,rows,prices,distribution,x.mode,nil,setup)
    if prior then
        local current=app
        app=prior
        local _,baseline=compute(x.n,rows,prices,distribution,x.mode,nil,setup)
        app=current
        m=baseline
    end
    local fixed={}
    if m.best then
        for _,s in ipairs(m.best.segments) do for l=s.from,s.to-1 do fixed[l]=s.recipe end end
    end
    local replay=reference(x,fixed)
    for _,v in ipairs(t.durations) do times[#times+1]=v*1000 end
    totals.exp=totals.exp+o.expansions;totals.states=totals.states+o.states
    totals.hits=totals.hits+o.hits;totals.discard=totals.discard+o.discarded
    if o.cut then totals.cuts=totals.cuts+1 end
    if o.tail then totals.tail=totals.tail+1 end
    totals.worstResidual=math.max(totals.worstResidual,o.residual or 0)
    if x.missing then totals.inputMissing=totals.inputMissing+1 end
    local q={}
    if answer then
        q=quantiles(answer)
        totals.solved=totals.solved+1
        if not o.first then totals.lost=totals.lost+1 end
        assert(o.first==answer.id,"ID at "..i.." expected "..answer.id.." got "..tostring(o.first).." status "..o.status)
        if math.abs(o.cost-answer.loss)<1e-7 then totals.match=totals.match+1 end
        totals.sum=totals.sum+math.abs(o.cost-answer.loss)
        totals.worst=math.max(totals.worst,math.abs(o.cost-answer.loss))
        near(o.cost,answer.loss);near(o.actions,answer.steps);near(o.cash,answer.cash);near(o.value,answer.value)
        for k,t in pairs(q) do assert(o.q[k]==t,"quantile "..i.." "..k) end
        if replay then
            local delta=replay.loss-answer.loss
            totals.prior=totals.prior+1
            if math.abs(delta)<1e-7 then totals.same=totals.same+1 elseif delta>0 then totals.better=totals.better+1 else totals.regressed=totals.regressed+1 end
            if replay.id~=answer.id then totals.different=totals.different+1 end
            local key="delta_"..x.mode
            totals[key]=(totals[key] or 0)+delta
            totals["n_"..x.mode]=(totals["n_"..x.mode] or 0)+1
        else totals.priorOpen=totals.priorOpen+1 end
    else
        totals.unreachable=totals.unreachable+1;totals[o.status]=(totals[o.status] or 0)+1
        assert(not o.first and (o.status=="open" or o.status=="unknown" or o.status=="blocked"),i)
    end
    if o.optimal then totals.incorrect=totals.incorrect+1 end
    assert(not o.optimal)
    if file then file:write(table.concat({i,start,x.mode,x.n,x.count,x.cap,answer and answer.id or "-",answer and answer.loss or "-",
        answer and answer.cash or "-",answer and answer.steps or "-",q[80] or "-",q[90] or "-",q[95] or "-",fixed[1] or "-",replay and replay.loss or "-"}," "),"\n") end
end
if file then file:close() end
totals.avg=totals.sum/totals.solved
local high=gcinfo();collectgarbage()
table.sort(times)
print("SEED 5141701 Park-Miller | independent recursion and CDF | known subspace only")
for _,k in ipairs(app.skillPlan.ids(totals)) do print(k,totals[k]) end
print("BLOCKS n p50 p95 max heapBefore end postGC",#times,times[math.ceil(#times/2)],times[math.ceil(#times*.95)],times[#times],before,high,gcinfo())
print("PASS 2000 reachable/open, value, cash, policy, horizon, minimal quantiles, rank, training, finite stock, pack, 4 objectives")
