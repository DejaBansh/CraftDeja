-- SPDX-License-Identifier: MIT
-- Lua 5.1 CPU/GC measurements with the deterministic offline queue adapter.
local app={}
assert(loadfile("src/NativeAHProbe.lua"))("CraftDeja",app)
local _,fixture=assert(loadfile("tools/fixtures/NativeAHQueueScenarios.lua"))()(app,
    assert(loadfile("tools/NativeAHQueue.lua"))(),assert(loadfile("tools/fixtures/NativeAHQueueLive.lua"))())
local selection={2840,2770,2589}
local reps=100
local callbacks,completionCallbacks={},{}
local maximumGetters=0
local function readCount(c)
    local count=0
    for _,reads in pairs(c.reads) do count=count+reads end
    return count
end
local function instrumentCallbacks(c)
    local timer=c.env.timer
    c.env.timer=function(delay,callback)
        return timer(delay,function()
            local count,prior=readCount(c),c.queue.status()
            local start=os.clock()
            callback()
            local elapsed=(os.clock()-start)*1000
            callbacks[#callbacks+1]=elapsed
            local after=c.queue.status()
            if after~=prior and (after=="transition" or after=="done") then
                completionCallbacks[#completionCallbacks+1]=elapsed
            end
            maximumGetters=math.max(maximumGetters,readCount(c)-count)
        end)
    end
end
local function run(size,pause)
    local c=fixture(size)
    local get=c.env.api.GetCommoditySearchResultInfo
    c.env.api.GetCommoditySearchResultInfo=function(...)
        local copy={}
        for k,v in pairs(get(...)) do copy[k]=v end
        copy.owners={}
        return copy
    end
    collectgarbage("collect")
    local before=collectgarbage("count")
    if pause then collectgarbage("stop") end
    local start=os.clock()
    assert(c.queue.start(selection));c.advance(30)
    local elapsed=(os.clock()-start)*1000
    local peak=collectgarbage("count")-before
    collectgarbage("restart")
    local gc=os.clock();collectgarbage("collect");gc=(os.clock()-gc)*1000
    local retained=collectgarbage("count")-before
    assert(c.queue.status()=="done" and #c.sends==3 and not c.event)
    local getters=0
    for _,id in ipairs(selection) do getters=getters+c.reads[id] end
    assert(getters==3*2*size)
    for _,timer in ipairs(c.timers) do assert(timer.cancelled or timer.fired) end
    return elapsed,gc,peak,retained,getters
end
for _,size in ipairs({46,128}) do
    run(size,false)
    local total,gc=0,0
    for _=1,reps do
        local took,collect=run(size,false)
        total,gc=total+took,gc+collect
    end
    local _,_,peak,retained,getters=run(size,true)
    print(("3 items x %d rows: %d getters, %.3f ms mean CPU, %.1f KiB GC-off peak, %.1f KiB retained, %.3f ms mean GC, %d runs")
        :format(size,getters,total/reps,peak,retained,gc/reps,reps))
end
for _=1,reps do
    local c=fixture(128)
    instrumentCallbacks(c)
    assert(c.queue.start(selection));c.advance(30)
    assert(c.queue.status()=="done" and readCount(c)==768)
end
table.sort(callbacks)
assert(maximumGetters==40)
print(("%d callbacks at 3 x 128 rows: p99 %.3f ms, max %.3f ms, max %d getters/callback")
    :format(#callbacks,callbacks[math.ceil(#callbacks*0.99)],callbacks[#callbacks],maximumGetters))

local sum=0
for _,ms in ipairs(completionCallbacks) do sum=sum+ms end
assert(#completionCallbacks==reps*3)
print(("%d callbacks including archive/handoff: %.3f ms mean"):format(#completionCallbacks,sum/#completionCallbacks))

local READY="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local c=fixture(46)
local sent=c.env.send
c.env.send=function(k)
    sent(k)
    collectgarbage("collect");collectgarbage("stop")
    local before,t=collectgarbage("count"),os.clock()
    for _=1,10000 do c.emit(READY) end
    local elapsed=(os.clock()-t)*1000
    local peak=collectgarbage("count")-before
    collectgarbage("restart");collectgarbage("collect")
    print(("Queue 10000 Ready callbacks: %.3f ms CPU, %.1f KiB GC-off growth, %.1f KiB after GC")
        :format(elapsed,peak,collectgarbage("count")-before))
end
assert(c.queue.start({2840}));c.advance(30)
assert(c.queue.status()=="done" and #c.sends==1 and not c.event)
for _,timer in ipairs(c.timers) do assert(timer.cancelled or timer.fired) end
local stopped=fixture(128)
assert(stopped.queue.start(selection));stopped.advance(7.5);stopped.queue.stop()
local before=readCount(stopped)
local sends=#stopped.sends
collectgarbage("collect");local heap=collectgarbage("count")
stopped.advance(3600);c.advance(3600)
assert(not stopped.event and not c.event and stopped.queue.status()=="stopped" and c.queue.status()=="done")
assert(readCount(stopped)==before and #stopped.sends==sends and #c.sends==1)
for _,timer in ipairs(stopped.timers) do assert(timer.cancelled or timer.fired) end
print(("1 h simulated idle: zero work or live timers after done/stopped, heap delta %.1f KiB"):format(collectgarbage("count")-heap))
