-- SPDX-License-Identifier: MIT
-- Load only the existing client fixture, then exercise the actual packaged
-- controls. No production module is rewritten. Uses the same inputs for C.1.
local function prefix(file,marker)
    local f=assert(io.open(arg[0]:gsub("VerifySwitch514D.lua",file),"rb"))
    local code=f:read("*a");f:close()
    return code:sub(1,assert(code:find(marker,1,true))-1)
end
arg[4]="timing"
local harness=prefix("Verify514B1.lua",'    if arg[4]=="timing" then')
assert(loadstring(harness..[=[
    panel:Hide()
    local current=171
    local old=C_TradeSkillUI
    C_TradeSkillUI={
        GetBaseProfessionInfo=function()return {professionID=current,professionName="fixture",skillLevel=50,
            maxSkillLevel=150,sourceCounter=current,skillModifier=0} end,
        GetAllRecipeIDs=function()return app.skillPlan.ids(app.testCatalog[current])end,
        GetRecipeInfo=function(id)return {recipeID=id,learned=true,name=app.recipeNames[id]}end}
    for _,id in ipairs({171,164,165,197,202,185,333}) do
        current=id
        assert(app.captureLearning("skill"))
        assert(C.goal(id,60))
    end
    current=171
    local d=app.skillPolicy
    app.skillView.show()
    if not d then click(575,37) end
    drain()
    local base=J.counts.completed
    bench("profession-rotation",35,function()
        click(18,37)
        if not d then click(575,37) end
        drain()
        assert(panel.target.text=="60")
    end)
    assert(J.counts.completed==base+35 and #queue==0)
    if d then
        bench("scenario-rotation",30,function()click(555,518);drain() end)
        assert(J.counts.completed==base+65 and #queue==0)
    end
    panel:Hide();drain()
    assert(#queue==0 and J.counts.failed==0 and J.counts.nativeSends==0)
    print("SWITCH",J.counts.started,J.counts.completed,J.counts.failed,#queue,J.counts.nativeSends)
end
]=]))()
if not loadfile(arg[1].."/SkillPolicy.lua") then print("PASS C1 switch");return end
local source=prefix("Verify514D.lua","local function main()")
assert(loadstring(source..[=[
    for _,n in ipairs({10,25,50,100}) do
        local dt,times,blocks=0,{},{}
        local states,exp,hits,discard,complete,limits=0,0,0,0,0,0
        collectgarbage()
        local before=gcinfo()
        for i=1,10 do
            local o,m,t=compute(n,{r1,r2},{[11]=shop(20,5),[12]=shop(10)},function(id,l)
                return id==2 and {[1]=1} or l%2==0 and {[0]=.5,[1]=.5} or {[0]=.75,[2]=.25}
            end,"cash",nil,function(src)src.cap=150 end)
            dt=dt+t.elapsed*1000
            times[i]=t.elapsed*1000
            for _,v in ipairs(t.durations) do blocks[#blocks+1]=v*1000 end
            states=states+o.states;exp=exp+m.totalExpansions;hits=hits+o.hits;discard=discard+o.discarded
            limits=limits+(o.cut and 1 or 0);complete=complete+(o.status=="model" and 1 or 0)
            assert(m.complete and (not o.cut or o.cut=="expansions" or o.cut=="budget"))
        end
        local temp=gcinfo()
        table.sort(times);table.sort(blocks)
        collectgarbage()
        print("OPT",n,dt,times[5],#blocks,blocks[math.ceil(#blocks/2)],blocks[math.ceil(#blocks*.95)],blocks[#blocks],
            states,exp,hits,discard,complete,limits,before,temp,gcinfo())
    end
    print("PASS D switch and long stochastic load")
]=]))()
