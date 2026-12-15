-- SPDX-License-Identifier: MIT
-- Alpha.11 offline review. Assertions reproduce the observed behavior at f0bcc35.
local app={}
assert(loadfile("src/NativeAHProbe.lua"))("CraftDeja",app)
local queue=assert(loadfile("tools/NativeAHQueue.lua"))()
local rows=assert(loadfile("tools/fixtures/NativeAHQueueLive.lua"))()
local file=assert(io.open("tools/fixtures/NativeAHQueueScenarios.lua","rb"))
local source=file:read("*a");file:close()
local pos=assert(source:find("return function(app,queueFactory,liveRows)",1,true))
local fixture=assert(loadstring(source:sub(1,pos-1).."\nreturn fixture"))()
local ids={2840,2770,2589}
local function setup(opts)return fixture(app,queue,rows,opts) end
local function terminal(c,state,sends)
  assert(c.queue.status()==state and #c.sends==sends and c.more==0,c.queue.status().." sends="..#c.sends)
  assert(not c.event and not c.outbound and not c.metadata)
  for _,t in ipairs(c.timers) do t.callback() end
  if c.oldOutbound then c.oldOutbound("QueryOwnedAuctions") end
  assert(c.queue.status()==state and #c.sends==sends)
end
for _,action in ipairs({"stop","foreign"}) do
  local c=setup({live=true});local now=c.env.now
  c.env.now=function()
    c.env.now=now
    assert(c.queue.status()=="idle" and not c.outbound)
    if action=="stop" then c.queue.stop() else c.foreign("QueryOwnedAuctions") end
    return now()
  end
  assert(c.queue.start(ids));c.advance(30);terminal(c,"done",3)
  print("Q111 first clock "..action.." lost: done, 3 sends, 0 MORE")
end
do
  local c=setup({live=true});local original=c.env.isCommodity
  c.env.isCommodity=function(key)c.env.isCommodity=original;c.now=c.now+2.25;return original(key)end
  assert(c.queue.start(ids));c.advance(30);terminal(c,"done",3)
  print("Q112 positive metadata returns 2.25 s after item preparation: done, 3 sends")
end
for _,damage in ipairs({"storage","visit"}) do
  local c=setup({live=true});local now=c.env.now;local injected=false;local atSend=false
  c.env.now=function()
    local frame=debug.getinfo(3,"Sl")
    if not injected and frame and frame.short_src:find("NativeAHQueue.lua",1,true) and frame.currentline==170 then
      injected=true
      if damage=="storage" then c.store=false else c.visit=2 end
    end
    return now()
  end
  local send=c.env.send
  c.env.send=function(k)atSend=injected and (not c.store or c.visit==2);return send(k)end
  assert(c.queue.start(ids));c.advance(30)
  print("Final dispatch clock, "..damage..": injected="..tostring(injected).." damageAtSend="..tostring(atSend).." state="..c.queue.status().." sends="..#c.sends)
  assert(injected and atSend and #c.sends==1 and not c.queue.result().items[1].report)
end
for i,id in ipairs(ids) do
 for _,mode in ipairs({"timeout","stop"}) do
  local c=setup({live=true,timeout=id})
  assert(c.queue.start(ids))
  while #c.sends<i do c.advance(0.05) end
  if mode=="stop" then c.queue.stop() else c.advance(74) end
  terminal(c,mode=="stop" and "stopped" or "timeout",i)
  local r=c.queue.result();assert(#r.items==i and not r.items[i].report)
  for j=1,i-1 do assert(r.items[j].report.itemID==ids[j]) end
 end
end
print("stop and timeout for each of 3 items: exact dispatch counts, completed history retained, stale timers inert")
for _,act in ipairs({"oldUpdate","unkeyed","more","ready","storage"}) do
 local c=setup({live=true});assert(c.queue.start(ids));c.advance(3.2);assert(c.queue.status()=="transition")
 if act=="oldUpdate" then c.emit("COMMODITY_SEARCH_RESULTS_UPDATED",2840)
 elseif act=="unkeyed" then c.emit("COMMODITY_SEARCH_RESULTS_RECEIVED")
 elseif act=="more" then c.foreign("RequestMoreCommoditySearchResults",2840)
 elseif act=="ready" then for i=1,1000 do c.emit("AUCTION_HOUSE_THROTTLED_SYSTEM_READY") end;assert(#c.sends==1);c.queue.stop()
 else c.store=false end
 c.advance(75);terminal(c,act=="storage" and "unavailable" or act=="ready" and "stopped" or "foreign",1)
end
print("handoff: previous ID, unkeyed, MORE, obsolete READY burst, changed storage passed")
do
 local c=setup({live=true});local now=c.env.now;local injected=false
 c.env.now=function()
   local f=debug.getinfo(3,"Sl")
   if not injected and f and f.short_src:find("NativeAHQueue.lua",1,true) and f.currentline==170 then
     injected=true;c.now=c.now+21
   end
   return now()
 end
 assert(c.queue.start(ids));c.advance(30);terminal(c,"timeout",0)
 local item=c.queue.result().items[1]
 print("Q113 final gate deadline: parent sends=0, physical sends=0, child sent="..tostring(item.attempt and item.attempt.sent and item.attempt.sent.code))
 assert(item.attempt.sent.code=="sent" and not item.report)
end
do
 local c=setup({live=true});local now=c.env.now
 local injected=false
 c.env.now=function()
   local f=debug.getinfo(3,"Sl")
   if not injected and f and f.short_src:find("NativeAHQueue.lua",1,true) and f.currentline==170 and #c.sends==1 then
     injected=true;c.foreign("RequestMoreCommoditySearchResults",2840)
   end
   return now()
 end
 assert(c.queue.start(ids));c.advance(30);terminal(c,"foreign",1)
 assert(injected and not c.queue.result().items[2].report)
 print("Observed foreign MORE at final dispatch gate of item 2: one physical send for item 1, no second send")
end

do
 local c=setup({live=true});local wall=c.env.wall;local first=c.now
 c.env.wall=function()c.env.wall=wall;c.now=c.now+21.25;return wall()end
 assert(c.queue.start(ids));c.advance(30);terminal(c,"done",3)
 assert(c.sends[1].at-first>20)
 print(("Q112 first selected item wall getter stalls 21.25 s: dispatch after %.2f s, done"):format(c.sends[1].at-first))
end
local function total(c)local n=0;for _,v in pairs(c.reads) do n=n+v end;return n end
local samples={};local maxGet,maxMs=0,0
for rep=1,100 do
 local c=setup({count=128});local timer=c.env.timer
 c.env.timer=function(delay,cb)
   return timer(delay,function()
     local g=total(c);local t=os.clock();cb()
     local dt=(os.clock()-t)*1000;samples[#samples+1]=dt
     maxGet=math.max(maxGet,total(c)-g);maxMs=math.max(maxMs,dt)
   end)
 end
 assert(c.queue.start(ids));c.advance(30);assert(total(c)==768)
end
table.sort(samples)
print(("3x128: %d scheduled callbacks across 100 runs; max %.3f ms, p99 %.3f ms, max %d getters/callback (os.clock, ms quantization)"):format(#samples,maxMs,samples[math.ceil(#samples*.99)],maxGet))
local c=setup({count=128});local get=c.env.api.GetCommoditySearchResultInfo
c.env.api.GetCommoditySearchResultInfo=function(...)local v={};for k,x in pairs(get(...)) do v[k]=x end;v.owners={};return v end
collectgarbage("collect");local base=collectgarbage("count");collectgarbage("stop")
assert(c.queue.start(ids))
local prior=base
for i=1,3 do
 while not ((i==3 and c.queue.status()=="done") or (i<3 and c.queue.status()=="transition" and #c.sends==i)) do c.advance(.025) end
 local cur=collectgarbage("count");print(("item %d GC-off incremental %.1f KiB, cumulative %.1f KiB"):format(i,cur-prior,cur-base));prior=cur
end
collectgarbage("restart");collectgarbage("collect");print(("3x128 fixture reachable delta %.1f KiB"):format(collectgarbage("count")-base))
local pre=total(c);c.advance(3600);assert(pre==total(c) and #c.sends==3 and c.queue.status()=="done" and not c.event)
for _,t in ipairs(c.timers) do assert(t.fired or t.cancelled) end
local b=setup({count=128});assert(b.queue.start(ids));b.advance(7.5);b.queue.stop()
collectgarbage("collect");local bytes=collectgarbage("count");b.advance(3600);assert(not b.event and b.queue.status()=="stopped")
print(("1h simulated idle after done/stopped: zero new sends/work; stop idle heap delta %.1f KiB"):format(collectgarbage("count")-bytes))

