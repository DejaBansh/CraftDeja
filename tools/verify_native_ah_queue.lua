-- SPDX-License-Identifier: MIT
-- Local Lua 5.1 replay. Optional arg[1] selects the byte-verified package Lua.
local app={}
if arg[1] then
    local file=assert(io.open(arg[1],"rb"))
    local release=file:read("*a"):gsub("\r\n","\n");file:close()
    local _,start=assert(release:find('__wl_load("src/NativeAHProbe", function(...)\n',1,true))
    local finish=assert(release:find("\nend)\n__wl_load(",start,true))
    assert(loadstring(release:sub(start+1,finish-1),"@verified release NativeAHProbe"))("CraftDeja",app)
else assert(loadfile("src/NativeAHProbe.lua"))("CraftDeja",app) end
local cases=assert(loadfile("tools/fixtures/NativeAHQueueScenarios.lua"))()(app,
    assert(loadfile("tools/NativeAHQueue.lua"))(),assert(loadfile("tools/fixtures/NativeAHQueueLive.lua"))())
for _,entry in ipairs(cases) do
    local ok,err=pcall(entry[2])
    if not ok then error(entry[1]..": "..tostring(err)) end
    print(entry[1]..": PASS")
end
print(("%d offline queue cases passed"):format(#cases))
