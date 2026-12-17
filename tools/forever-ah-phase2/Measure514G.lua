-- SPDX-License-Identifier: MIT
-- Two identical runs (one per extracted package). UI, projection, log and
-- timers use the actual packaged code. All prices and player states are mocks.
local f=assert(io.open(arg[0]:gsub("Measure514G.lua","Verify514B1.lua"),"rb"))
local fixture=f:read("*a");f:close()
local start=assert(fixture:find('    if arg[4]=="timing" then',1,true))
arg[4]="timing"
assert(loadstring(fixture:sub(1,start-1)..[=[
    drain();panel:Hide();app.skillView.invalidate("expired")
    local current=171
    local timer=os.clock
    GetTimePreciseSec=timer
    local active,items,callbacks,bytes,writeMs,paintMs,apiMs,slow
    local old=P.job
    local function phase(job)
        if not job.thread then return "finish" end
        local stack={}
        for i=0,30 do
            local x=debug.getinfo(job.thread,i,"Sl")
            if not x then break end
            stack[#stack+1]=x.short_src:match("([^/\\]+)$")..":"..x.currentline
        end
        return table.concat(stack,",")
    end
    P.job=function(...)
        local t=old(...)
        active=t
        local step=t.step
        t.step=function(...)
            local a=timer()
            local r=step(...)
            local dt=timer()-a
            if dt>=.005 then
                slow[#slow+1]=math.floor(dt*1000+.5).."@"..phase(t)
            end
            if r then paintMs=timer() end
            return r
        end
        return t
    end
    local oldWrite=J.write
    J.write=function(k,x)
        if k=="plans" or k=="compact" then bytes=bytes+#x end
        local at=timer()
        oldWrite(k,x)
        writeMs=writeMs+(timer()-at)*1000
    end
    C_Timer.NewTimer=function(...)
        callbacks=callbacks+1
        return later(...)
    end
    api.GetBaseProfessionInfo=function()return {professionID=current,professionName="fixture",skillLevel=50,
        maxSkillLevel=150,sourceCounter=current,skillModifier=0} end
    api.GetAllRecipeIDs=function()return P.ids(app.testCatalog[current])end
    api.GetRecipeInfo=function(id)return {recipeID=id,learned=true,name=app.recipeNames[id]}end
    P.inputs=function()
        return {synthetic=true,skill=current,build="71427",at=5000,money=1000000,scope="test/Horde",level=10,
            valid=function()return true end,bagsChanged=function()return false end,read=function(id)
                items=items+1
                local at=timer()
                local npc=id%2==0 and {id=id,build="71427",at=5000,unit=id%17,source="fixture",available=true,plain=true}
                local p={bags=0,npc=npc,at=5000,key=id.."/1/0/0",curve=app.profit.skillCurve({rows={{unitCopper=1+id%50,quantity=5000}}})}
                apiMs=apiMs+(timer()-at)*1000
                return p
            end}
    end
    local function sample(prof,n,mode,rep)
        current=prof
        items,callbacks,bytes,writeMs,paintMs,apiMs,slow=0,0,0,0,nil,0,{}
        active=nil
        assert(app.captureLearning("skill"))
        assert(C.goal(prof,50+n))
        app.skillView.setDefault(mode)
        collectgarbage()
        local h=gcinfo()
        local start=timer()
        app.skillView.show()
        drain()
        local finish=timer()
        assert(active and J.counts.nativeSends==0 and #queue==0)
        local m=active.result
        local exp=m and (m.totalExpansions or m.expansions) or 0
        assert(exp<=1600)
        local ds={}
        for i,dt in ipairs(active.durations) do ds[i]=math.floor(dt*1000+.5) end
        local peak=gcinfo()
        local status=active.error or (m.complete and "complete" or m.reason or "gap")
        local elapsed=math.floor(active.elapsed*1000+.5)
        local limited=m and m.limited and 1 or 0
        local pms=m and m.plan and m.plan.ms or 0
        local policy=m and m.policy and m.policy.ms or 0
        panel:Hide();app.skillView.invalidate("expired")
        active=nil;m=nil
        collectgarbage()
        if rep>0 then
            print("F",prof,n,mode,rep,status,limited,exp,elapsed,math.floor((finish-start)*1000+.5),
                math.floor((finish-paintMs)*1000+.5),math.floor(writeMs+.5),math.floor(apiMs+.5),math.floor(pms+.5),
                math.floor(policy+.5),items,callbacks,bytes,h,peak,gcinfo(),table.concat(ds,","),table.concat(slow,";"))
        end
    end
    local focus=arg[5]=="Focus"
    for _,prof in ipairs(focus and {333} or {171,164,165,197,202,185,333}) do
        for _,n in ipairs(focus and {25} or {10,25,50,100}) do
            for _,mode in ipairs(focus and {"value"} or {"value","cash","reliable","few","profit"}) do
                for rep=0,(focus and 120 or 3) do sample(prof,n,mode,rep) end
            end
        end
    end
    print("END",J.counts.completed,J.counts.failed,J.counts.nativeSends,#queue)
end
]=],"@performance"))()
