-- SPDX-License-Identifier: MIT
-- Read only aggregate facts from the explicitly authorized session, never echo it.
local f=assert(io.open(arg[1],"rb"))
local raw=f:read("*a");f:close()
local function hits(needle,count)
    local pos,n=1,0
    while true do
        local first,last=raw:find(needle,pos,true)
        if not first then break end
        n=n+1;pos=last+1
    end
    assert(n==count,needle.." hits="..n)
end
hits("Skill | 171 | 78 | 150 | 85 | value | scenario",6)
hits(" | 99680 | 14 | 63 |",6)
hits("Skill | step | 78 | 85 | 7183 | 7",6)
hits("Skill | item | 765 | nil | nil | nil | 7 | 18 | 0 | 7",6)
hits("Skill | item | 2447 | nil | nil | nil | 7 | 8 | 0 | 7",6)
hits("Skill | item | 3371 | nil | nil | nil | 7 | 6 | 0 | 6 | 0 | 1 |",6)
hits(" | 0 | 1 | 0 | 1 | 20 | 4 | nil",1)
hits("Skill | payment | 20 | false | 0",1)
hits("Skill | payment | 0 | true | 1",5)
hits("Skill | forecast | insufficient | 78 | descriptive | 1 | 0",6)
hits("Skill | illustration | unlimited_materials | 7183 | 14 | 17 | 19 | 21",1)
hits("Skill | illustration | unlimited_materials | 7183 | 9.3333333333333 | 11 | 12 | 13",1)
hits("activeUs=21157 blocks=18 cancelled=0",1)
hits("nativeSends=0 replanUs=21157 replans=6",1)
local triggers,peak={},0
for k in raw:gmatch("Skill | trigger | (%w+)") do triggers[#triggers+1]=k end
assert(table.concat(triggers,",")=="initial,model,model,model,access,access")
for ms in raw:gmatch("Skill | blocks | 3 | [%d.]+ | ([%d.]+)") do peak=math.max(peak,tonumber(ms)) end
assert(math.abs(peak-1.341)<.00001)
print("D private facts PASS six plans, same 18/8/6, one 20c offer, model toggles, no live actions inferred")
