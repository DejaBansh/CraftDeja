-- SPDX-License-Identifier: MIT
-- lua51 tools/forever-ah-phase2/CompareReplica.lua EXACT_ADDON_DIRECTORY
-- Reuse Verify.lua's client doubles. The package's scanner and its timers run unchanged.
local pkg=assert(arg[1],"expected unpacked phase5 addon directory")
local function measure(app,model,boot)
    local n=96000
    local function run(fps)
        CraftDejaForeverAHPhaseFivePrices=nil
        CraftDejaForeverAHPhaseFiveTests=nil
        CraftDejaForeverAHObservations=nil
        local m=model({series=true,profit=true,benchmark=true,single=4239,detailLevels={[765]=5,[2840]=10,[4239]=13}})
        m.wallTime,m.faction,m.side,m.build=1797376346,"Horde","Horde","71427"
        local timer=m.host.timer
        m.host.timer=function(delay,fn)return timer(delay==0 and 1/fps or delay,fn) end
        local cmd=boot(m)
        assert(app.watch.star(765) and app.watch.star(2840))
        local a=m.host.api
        local total,reads,links,calls=0,0,0,0
        local raw,verify,last,finish
        -- Approximate 5.11 workload shares. The prices and ordering are synthetic.
        local ids,linksByID={}, {[2840]="item:2840:",[765]="item:765:",[4239]="item:4239:"}
        for j=0,39 do ids[j]=j==0 and 2840 or j<12 and 765 or j<19 and 4239 or 999999 end
        function a.ReplicateItems()calls=calls+1;m.hooks.ReplicateItems() end
        function a.GetNumReplicateItems()return total end
        function a.GetReplicateItemInfo(i)
            reads=reads+1
            if reads==1 then raw=os.clock() elseif reads==n+1 then verify=os.clock()
            elseif reads==2*n then last=os.clock();finish=m.t end
            local id=ids[i%40]
            local qty=id==4239 and 1 or 10
            local full=i%160==0 or i%160>5 or reads>2*n
            return nil,nil,qty,nil,nil,nil,nil,nil,nil,qty*(i%71+1),nil,nil,nil,nil,nil,0,id,full
        end
        function a.GetReplicateItemLink(i)
            links=links+1
            return linksByID[ids[i%40]]
        end
        cmd("replicate 15")
        collectgarbage("collect")
        local baseline=collectgarbage("count")
        local t0=m.t
        cmd(function()total=n;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(180)end)
        local heap=collectgarbage("count")-baseline
        local log=table.concat(CraftDejaForeverAHPhaseFiveTests[1],"\n")
        assert(calls==1 and m.liveAlarms()==0 and log:find("replica_read") and log:find("cleanup=complete")
            and reads==2*n+n/32 and links==n*19/40+n/32 and m.requested[765]==1,reads.."/"..links.." "..log:sub(1,800))
        log=nil -- the concatenated assertion message belongs to the test harness
        collectgarbage("collect")
        return 1000*(verify-raw),1000*(last-verify),finish-t0,heap,collectgarbage("count")-baseline,baseline
    end
    run(60)
    for _,fps in ipairs({30,120}) do
        local rows={{},{},{},{},{},{}}
        for rep=1,5 do
            local v={run(fps)}
            for i,a in ipairs(rows) do a[rep]=v[i] end
        end
        for _,a in ipairs(rows) do table.sort(a) end
        print(("MODEL median5 %d lots FPS=%d raw=%.1f ms verify=%.1f ms virtual_to_last_verify=%.3f s heap_delta=%.1f KiB retained_delta=%.1f KiB baseline=%.1f KiB"):format(
            n,fps,rows[1][3],rows[2][3],rows[3][3],rows[4][3],rows[5][3],rows[6][3]))
    end
end

-- Substitute only the test entry point, plus absent optional 5.11 view modules on 5.10.
local loader=loadfile
local old=not loader(pkg.."/Trends.lua")
function loadfile(path)
    if path=="tools/forever-ah-phase2/VerifyWatch.lua" then loadfile=loader;return measure end
    if old and (path==pkg.."/Trends.lua" or path==pkg.."/Guide.lua") then return function()end end
    return loader(path)
end
arg[2],arg[5]="phase5","watch"
dofile("tools/forever-ah-phase2/Verify.lua")
