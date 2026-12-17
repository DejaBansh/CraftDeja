-- SPDX-License-Identifier: MIT
-- Optional, read-only replay of five chronological exports. No copies, no player fields in output.
local states={
    {{75,26,16,4},{75,26,16,4},{75,26,16,4},{75,26,16,4},{75,26,16,4}},
    {{75,26,16,4},{76,25,15,3}},
    {{76,25,15,3},{77,24,14,2},{77,23,13,1},{77,23,13,0},{77,22,12,0}},
    {{77,22,12,10},{78,19,9,7}},
    {{78,19,9,7},{78,18,8,6}}
}
local conflicts={
    [2332]="yellow | green | 1 | true | 1 | 40 | 55 | 70 | 110 | false",
    [2334]="orange | yellow | 0 | true | 1 | 50 | 65 | 80 | 120 | false",
    [2335]="orange | yellow | 0 | true | 1 | 60 | 75 | 90 | 130 | false"
}
for i,plan in ipairs(states) do
    local f=assert(io.open(arg[i],"rb"))
    local s=f:read("*a");f:close()
    local function hits(pattern,n)
        local _,count=s:gsub(pattern,"")
        assert(n==count,i.." "..pattern.." expected "..n..", found "..count)
    end
    hits("nativeSends=0",1)
    hits("recipe=7183 | product=5997",({0,1,3,3,1})[i])
    hits("Skill | 171 | ",#plan)
    local j=0
    for level,target in s:gmatch("Skill | 171 | (%d+) | 150 | (%d+) | value") do
        j=j+1
        assert(tonumber(level)==plan[j][1] and tonumber(target)==(i==3 and 86 or 85),i.."/"..j)
    end
    assert(j==#plan)
    for k,id in ipairs({765,2447,3371}) do
        local n=0
        for bag in s:gmatch("Skill | item | "..id.." | [^|]+ | [^|]+ | [^|]+ | %d+ | (%d+) | ") do
            n=n+1
            assert(tonumber(bag)==plan[n][k+1],i.."/"..n.."/"..id)
        end
        assert(n==#plan,i.."/"..id.." n "..n)
    end
    for id,p in pairs(conflicts) do
        hits("Skill | color_conflict | "..id.." | [^|]+ | 171 | %d+ | 150 | 0 | "..p,#plan)
    end
    if i==2 then hits("gain=1 | status=gain | reason=cast_bags_stable",1)
    elseif i==3 then hits("reason=overlap",1);hits("reason=series_boundary",2)
    elseif i==4 then
        hits("stat=false",3);hits("aggregate | stable | n=3 success=3 covered=3 resolved=0 gain=1 positive=nil units=3",1)
        hits("activeUs=7709 ",1);hits("heldPlans=12 ",1)
    elseif i==5 then
        hits("gain=0 | status=unchanged | reason=cast_bags_stable",1);hits("stat=true",1)
        hits("forecast | insufficient | 78 | descriptive | 1 | 0 | 0",1);hits("replans=1 ",1)
        hits("Skill | item | 3371 | nil | nil | nil | 7 | 6 | 0 | 6 | 0 | 1",1)
    end
    print("PASS read-only input",i,#plan)
end
print("PASS C and C.1 16 plans, 3 conflicts x 16, 8 actions, aggregates and unchanged")
