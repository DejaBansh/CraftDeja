-- SPDX-License-Identifier: MIT
-- Shared synthetic document constructors only. Solver remains the packaged one.
local f=assert(io.open((arg[0]:gsub("VerifyQuality514B2","Verify514B"))))
local fixture=f:read("*a"):match("^(.-)local function two");f:close()
local tests=[=[
local normal=app.skillPaths
local function variant(budget,width)
    local f=assert(io.open(dir.."/SkillPaths.lua"))
    local code=f:read("*a");f:close()
    code=code:gsub("1600",tostring(budget)):gsub("#front>6","#front>"..width):gsub("i=7,#front","i="..(width+1)..",#front")
        :gsub("retain%(learned,6%)","retain(learned,"..width..")"):gsub("retain%(extra,5%)","retain(extra,"..(width-1)..")")
        :gsub("#front%-6","#front-"..width)
    assert(loadstring(code))("Offline",app)
    return app.skillPaths
end
local high=variant(6400,24)
local mid=variant(3200,12)
local tiny=variant(15,6)
local function solve(which,list,docs,distance,mode)
    app.skillPaths=which
    local s=input(list,docs)
    local t=app.skillPlan.job({name="Alchemy",skill=171,level=1,maximum=75,at=5000,rows=list},distance+1,mode or "value",s)
    while not t.step(os.clock) do end
    return assert(t.result,t.error)
end
local function enumerate(rows,docs,n)
    local best,few=math.huge,math.huge
    local used={}
    local function step(i,cost,learn)
        if i>n then
            if cost<best then best,few=cost,learn elseif cost==best then few=math.min(few,learn) end
            return
        end
        for _,r in ipairs(rows) do
            if i>=r.required and i<r.gray then
                if used[r.id] or r.learned then step(i+1,cost+r.price,learn)
                else
                    for _,doc in ipairs(docs[r.id]) do
                        if doc.required<=i then
                            used[r.id]=true
                            step(i+1,cost+r.price+doc.cost+doc.fee,learn+1)
                            used[r.id]=nil
                        end
                    end
                end
            end
        end
    end
    step(1,0,0)
    return best,few
end
local function group(from,to,exact)
    local reached,same,sum,rel,worst,extra,lost,spent,falseClaim,bounded=0,0,0,0,0,0,0,0,0,0
    for seed=from,to do
        local state=seed
        local function rnd(n) state=state*16807%2147483647;return state%n end
        local size=exact and 2+rnd(5) or 3+rnd(8)
        local n=exact and (size>=5 and 3 or 4) or 7+rnd(6)
        local rows,docs={},{}
        for i=1,size do
            local r=row(i,100+i,i==1,1+rnd(100))
            rows[i]=r
            if i>1 then
                r.required=1+rnd(n)
                r.gray=r.required+1+rnd(n)
                r.yellow,r.green=r.gray,r.gray
                local list={}
                for j=1,1+rnd(exact and 2 or 4) do
                    local a=offer(i,"provider"..j,rnd(180),rnd(25))
                    a.required=r.required
                    list[j]=a
                end
                docs[i]=list
            end
        end
        local m=solve(normal,rows,docs,n)
        local ref,learn
        if exact then ref,learn=enumerate(rows,docs,n)
        else
            local a,b=solve(mid,rows,docs,n),solve(high,rows,docs,n)
            ref,learn=math.huge,math.huge
            for _,x in ipairs({a,b}) do
                if x.complete and x.best.cash<=ref then
                    if x.best.cash<ref then learn=math.huge end
                    ref,learn=x.best.cash,math.min(learn,#x.best.events)
                end
            end
        end
        if m.expansions>=1600 then spent=spent+1 end
        if m.limited then bounded=bounded+1 end
        if m.complete then
            reached=reached+1
            if ref<math.huge then
                local diff=math.abs(m.best.cash-ref)
                if diff==0 then same=same+1 end
                if diff==0 and #m.best.events>learn then extra=extra+1 end
                if m.optimal and (exact and diff>0 or m.best.cash>ref) then falseClaim=falseClaim+1 end
                sum=sum+diff;rel=rel+diff/ref;worst=math.max(worst,diff)
            end
        else lost=lost+1 end
        local rev={}
        for i=#rows,1,-1 do rev[#rev+1]=rows[i] end
        for _,l in pairs(docs) do l[1],l[#l]=l[#l],l[1] end
        local flipped=solve(normal,rev,docs,n)
        assert(flipped.best.routeKey==m.best.routeKey and m.expansions<=1600)
        if arg[2]~="legacy" then
            assert(m.reference.target==n+1 and m.reference.cash==rows[1].price*n and m.complete,seed)
        end
    end
    print("QUALITY",from,to,reached,same,sum/reached,rel*100/reached,worst,extra,lost,spent,falseClaim,bounded)
    if arg[2]~="legacy" then assert(extra==0 and falseClaim==0 and lost==0 and (not exact or worst==0)) end
end
group(1,400,true)
group(401,500,false)
if arg[2]=="legacy" then return end
local rows={row(1,101,true,100),row(2,102,true,100),row(3,103,false,1)}
rows[1].yellow=10;rows[1].green=10;rows[1].gray=10;rows[2].required=10
local docs={[3]={}}
for i=1,35 do docs[3][i]=offer(3,"source"..i,200+i) end
for _,mode in ipairs({"value","cash","few","reliable"}) do
    local m=solve(tiny,rows,docs,10,mode)
    assert(m.complete and m.limited and not m.optimal and m.best.cash==1000 and m.expansions<=15)
end
local poor=solve(normal,{row(1,101,true,100)},nil,10)
assert(poor.best.funds==150 and poor.funded.target==9 and not poor.affordable)
local win=solve(normal,rows,docs,10)
assert(win.complete and win.best.cash==211)
rows[2].required=11
local gap=solve(normal,{rows[1],rows[2]},nil,10)
assert(not gap.complete and gap.best.target==10 and gap.reason=="gap")
local a,b,c=row(1,101,true,100),row(2,102,false,1),row(3,103,false,1)
b.yellow=6;b.green=6;b.gray=6;c.required=6
local dc=offer(3,"second",200);dc.required=6
local pair=solve(normal,{a,b,c},{[2]={offer(2,"first",200)},[3]={dc}},10)
assert(pair.best.cash==410 and #pair.best.events==2)
print("PASS forced budget, late switch, 35 sources, paid unlocks, actual gap, all modes")
]=]
assert(loadstring(assert(fixture)..tests))()
