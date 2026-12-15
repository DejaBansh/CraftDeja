-- SPDX-License-Identifier: MIT
local app={}
assert(loadfile("src/NativeAHProbe.lua"))("CraftDeja",app)
local queue=assert(loadfile("tools/NativeAHQueue.lua"))()
local adapter=assert(loadfile("tools/ForeverAHAdapter.lua"))()
local rows=assert(loadfile("tools/fixtures/NativeAHQueueLive.lua"))()
local suite=assert(loadfile("tools/fixtures/NativeAHQueueScenarios.lua"))()
local _,base=suite(app,queue,rows)
local traces=assert(loadfile("tools/fixtures/ForeverAHTraces.lua"))()
local tests=assert(loadfile("tools/fixtures/ForeverAHAdapterScenarios.lua"))()
local cases=tests(app,function(a,p)return adapter(a,queue,p)end,base,traces)
for _,case in ipairs(cases) do
    local ok,err=pcall(case[2])
    if not ok then error(case[1]..": "..tostring(err)) end
    print(case[1]..": PASS")
end
print(("%d offline Forever adapter cases passed"):format(#cases))