-- SPDX-License-Identifier: MIT
-- Synthetic distributions only. No observation here is game evidence.
local root=assert(arg[1])
local app={}
local function load(k) assert(loadfile(root.."/"..k..".lua"))("Simulation",app) end
load("SkillChance");load("Economy");load("SkillData")
local C=app.skillChance
local function near(a,b) assert(math.abs(a-b)<1e-8,tostring(a).." vs "..tostring(b)) end
local function steps(n,p)
    local s={}
    for i=1,n do s[i]=C.scenario(p);s[i].recipe=1 end
    return s
end
local function check(n,p,e,x,y,z)
    local a=C.solve(steps(n,p))
    near(a.mean,e)
    assert(a.q[80]==x and a.q[90]==y and a.q[95]==z)
    print("constant",n,p,e,x,y,z)
end
check(10,1,10,10,10,10)
check(1,.5,2,3,4,5)
-- Independent exact binomial tail: integer coefficients, denominator 2^t.
local function quant(k)
    for t=10,48 do
        local c,total=1,0
        for i=0,9 do total=total+c;c=c*(t-i)/(i+1) end
        if total*100<=2^t*(100-k) then return t end
    end
end
check(10,.5,20,quant(80),quant(90),quant(95))
assert(C.solve(steps(1,0)).status=="blocked" and C.solve(steps(1,nil)).mean==nil)
assert(C.solve(steps(1,.00001)).cut=="horizon")
local s=steps(3,1)
s[2]={recipe=2,source="model",dist={[0]=.5,[1]=.5}}
s[3]={recipe=2,source="model",dist={[0]=.75,[1]=.25}}
local a=C.solve(s)
near(a.mean,7);assert(a.conservative and a.expected[1]==1 and a.expected[2]==6)
s[1].dist={[2]=1};s[2].dist=nil
near(C.solve(s).mean,5)
s[1].dist={[1]=.25,[2]=.75};s[2].dist={[1]=1}
near(C.solve(s).mean,5.25)
assert(C.solve(s).minimum==2)
for _,n in ipairs({1,8,200}) do
    local low,hi=C.sample({[0]=n}),C.sample({[1]=n})
    assert(low.hi>0 and hi.lo<1 and not low.dist and not hi.dist)
end
local small=C.sample({[0]=5,[1]=3})
near(small.p,.375);near(small.lo,.13684428582359737);assert(not small.dist)
assert(C.sample({[0]=50,[1]=49,[2]=1}).dist[2]==.01)
local rule={build="model",matches=function(t)return t.level==4 end,proof="test",compute=function()return {[2]=1}end}
assert(not C.rule(rule,{build="71427",level=4}) and C.rule(rule,{build="model",level=4}).dist[2]==1)

-- Independent backward time recursion, starting separately from each skill.
local function reference(s)
    local e,last,Q={},{},{}
    for i=#s,1,-1 do
        local v=1
        for g,p in pairs(s[i].dist) do if g>0 then v=v+p*(e[i+g] or 0) end end
        e[i]=v/(1-(s[i].dist[0] or 0))
        last[i]=0
    end
    for t=1,512 do
        local now={}
        for i,r in ipairs(s) do
            local v=0
            for g,p in pairs(r.dist) do v=v+p*(last[i+g] or 1) end
            now[i]=v
        end
        for _,k in ipairs({80,90,95}) do if not Q[k] and now[1]>=k/100 then Q[k]=t end end
        if Q[95] then return e[1],Q end
        last=now
    end
end
local seed=51403
local function rnd(n) seed=seed*16807%2147483647;return seed%n end
for i=1,500 do
    local model={}
    for j=1,1+rnd(16) do
        local p=(1+rnd(8))/8
        local two=p*rnd(3)/2
        model[j]={recipe=1+rnd(3),source="model",dist={[0]=1-p,[1]=p-two,[2]=two}}
    end
    local mean,q=reference(model)
    local r=C.solve(model)
    near(r.mean,mean)
    for _,k in ipairs(C.levels) do assert(r.q[k]==q[k],i.." "..k) end
end
print("PASS 500 Park-Miller 51403 backward DP vs forward passage")
local function vendor(n,pack,bags)
    return {bags=bags or 0,vendor={packCopper=n,packQuantity=pack or 1,updatedAt=1,unlimited=true}}
end
local function route(id)
    return {routeKey=id,segments={{recipe=id,from=1,to=2}},learning=0,acquisition=0,once5=0,events={},extras={},lines={},tuition=0,target=2}
end
local m={best=route(2),alt=route(1),money=10,prices={[1]=vendor(100),[2]=vendor(60)},
    recipes={{inputs={[1]=1}},{inputs={[2]=1}}},rows={}}
for id=1,2 do m.rows[id]={id=id,required=1,yellow=2,green=3,gray=4} end
local function calc()
    return C.evaluate(m,function(_,r)return C.scenario(r.id==2 and .5 or 1) end,function()return false end)
end
local r=calc()
assert(r.bestKey==1 and r.bestValue==100 and r.value==120)
m.best.learning=7;m.best.once5=35
assert(calc().value==127)
m.prices[2]=vendor(20,5,0)
m.recipes[2].inputs[2]=2
r=calc()
-- Geometric mean trial count = 2. Need 2 per attempt. Pay one
-- pack plus another after attempts 2,5,7,10,..., not just one pack.
near(r.expectedCash,7+20*(1+.25)/(1-1/32))
near(r.spare[2],5*(1+.25)/(1-1/32)-4)
assert(r.purchases.min.cash==27 and r.purchases.min.lines[2].left==3 and r.value==23)
assert(r.purchases[80].cash==47 and r.purchases[80].lines[2].left==4 and r.purchases[80].short==37)
m.prices[2].bags=5;m.prices[2].reserved=3
assert(calc().purchases.min.cash==7)
m.prices[2].vendor=nil
m.prices[2].curve=app.profit.skillCurve({rows={{unitCopper=1,quantity=1},{unitCopper=10,quantity=3}},updatedAt=1})
r=calc()
assert(not r.value and r.purchases[80].cash==38 and not r.purchases[95].cash)
m.best.extras={{id=1}};assert(calc().status=="dependencies")
local split=route(1)
split.segments={{recipe=1,from=1,to=3},{recipe=2,from=3,to=4}}
m.best=split;m.alt=nil
r=calc()
assert(r.conservative and r.steps[1].color=="orange" and r.steps[2].color=="yellow" and r.steps[3].color=="green")
assert(r.items[1]==2 and r.items[2]==4 and r.mean==4)
print("PASS samples, multiple gains, unknown, alternative, one-off, bundles, reserves, depth")
local function bench(n,k)
    local rows=steps(n,.5)
    collectgarbage();local h=gcinfo()
    local t=os.clock()
    for i=1,k do C.solve(rows,nil,true) end
    local mean=(os.clock()-t)*1000/k
    t=os.clock()
    local cut
    for i=1,k do cut=C.solve(rows).cut end
    local elapsed=(os.clock()-t)*1000/k
    local peak=gcinfo();collectgarbage()
    print("MODEL levels,mean_ms,full_ms,KiB pre/end/postGC",n,mean,elapsed,h,peak,gcinfo(),cut)
end
bench(10,500);bench(100,10);bench(375,3)
if arg[2] then
    local fh=assert(io.open(arg[2],"rb"))
    local report=fh:read("*a");fh:close()
    local function hits(q,n) local _,found=report:gsub(q,"");assert(found==n,q) end
    hits("Skill | step | 75 | 85 | 7183 | 10",5)
    hits("Skill | excluded | color_conflict | 3",5)
    hits("Skill | vendor | 3371 | visit | 20 | 5 | 10 | 4",1)
    hits("Skill | vendor | 3371 | historical",4)
    hits("Skill | 171 | 75 | 150 | 85 | value | scenario | Forever/3/Normal/Horde | %d+ | 99720",5)
    hits("Skill | strategy | adaptive | 4 | 4 | 0 | 10 | 600 | 10",1)
    hits("events=30 expansions=1090 failed=0 irrelevant=21 nativeSends=0 started=5",1)
    print("PASS private B.2 report facts, no casts inferred")
end
