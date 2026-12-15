-- SPDX-License-Identifier: MIT
-- Windows Lua 5.1 measurement of the offline simulator, including event delivery.
local app={}
assert(loadfile("src/NativeAHProbe.lua"))("CraftDeja",app)
local queue=assert(loadfile("tools/NativeAHQueue.lua"))()
local adapter=assert(loadfile("tools/ForeverAHAdapter.lua"))()
local suite=assert(loadfile("tools/fixtures/NativeAHQueueScenarios.lua"))()
local _,base=suite(app,queue,assert(loadfile("tools/fixtures/NativeAHQueueLive.lua"))())
local scenarios=assert(loadfile("tools/fixtures/ForeverAHAdapterScenarios.lua"))()
local _,setup=scenarios(app,function(a,p)return adapter(a,queue,p)end,base,
    assert(loadfile("tools/fixtures/ForeverAHTraces.lua"))())

local ids={2840,2770,2589}
local callbacks={}
local total,maxGetters=0,0
for _=1,100 do
    local c=setup({count=128})
    local timer=c.env.timer
    c.env.timer=function(delay,job)
        return timer(delay,function()
            local at=os.clock()
            job()
            callbacks[#callbacks+1]=(os.clock()-at)*1000
        end)
    end
    local at=os.clock()
    assert(c.newQueue().start(ids));c.advance(30)
    total=total+(os.clock()-at)*1000
    assert(c.queue.result().completed==3 and #c.sends==3 and c.more==0)
    for _,id in ipairs(ids) do assert(c.reads[id]==256) end
    maxGetters=math.max(maxGetters,c.maxRead())
    assert(maxGetters<=40 and not c.event and not c.env.observer.handler)
    for _,h in ipairs(c.timers) do assert(h.fired or h.cancelled) end
end
table.sort(callbacks)
print(("100 serial runs, 3 x 128 rows, 768 row getters/run: %.3f ms mean; %d callbacks P99 %.1f ms, max %.1f ms; at most %d row getters per callback")
    :format(total/100,#callbacks,callbacks[math.ceil(#callbacks*.99)],callbacks[#callbacks],maxGetters))

local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local bursts={}
local maxHeap=0
for i=1,8 do
    local c=setup()
    local send=c.port.send
    c.port.send=function(...)
        local answer=send(...)
        collectgarbage("collect");collectgarbage("stop")
        local heap,at=collectgarbage("count"),os.clock()
        for _=1,10000 do c.emit(ready) end
        local ms=(os.clock()-at)*1000
        maxHeap=math.max(maxHeap,collectgarbage("count")-heap)
        collectgarbage("restart")
        if i>1 then bursts[#bursts+1]=ms end
        return answer
    end
    assert(c.newQueue().start({2840}));c.advance(20)
    assert(c.queue.result().completed==1 and #c.sends==1 and not c.event)
end
table.sort(bursts)
print(("10000 Ready events: median %.1f ms, range %.1f..%.1f ms, max GC-off growth %.1f KiB")
    :format(bursts[4],bursts[1],bursts[#bursts],maxHeap))

for _,stop in ipairs({false,true}) do
    local c=setup()
    assert(c.newQueue().start(ids))
    if stop then c.queue.stop() end
    c.advance(90)
    local reads,sends=c.reads[2840],#c.sends
    collectgarbage("collect")
    local heap=collectgarbage("count")
    c.advance(3600)
    assert(c.queue.status()==(stop and "stopped" or "done") and c.reads[2840]==reads and #c.sends==sends)
    for _,h in ipairs(c.timers) do assert(h.fired or h.cancelled) end
    print(("1 h simulated after %s: no sends, getters, active timers or listeners; heap delta %.1f KiB")
        :format(c.queue.status(),collectgarbage("count")-heap))
end