-- SPDX-License-Identifier: MIT
-- Lua 5.1. Run from CraftDeja-4x with the Forever 71139 Shared UI path.
local ui=assert(arg[1])
local function read(path)
    local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s
end
local original=read("tools/verify_native_ah_live_fix_review.lua"):gsub("\r\n","\n")
local function expect(before,after)
    local i,j=assert(original:find(before,1,true))
    original=original:sub(1,i-1)..after..original:sub(j+1)
end
expect([[
    assert(not ok and foreign==1 and c.sends==1 and not c.attempt())
    c.app.nativeAHCommand("stop")
    assert(c.attempt().ended.code=="stopped" and not c.attempt().signalCounts.outbound)
    print("LF01: foreign QueryOwnedAuctions executed; hook threw; own send=1; foreign action absent from attempt.")
]],[[
    assert(ok and foreign==1 and c.sends==0 and not c.emit(ready))
    local a=c.attempt()
    assert(a.ended.code=="foreign" and a.ended.signal=="QueryOwnedAuctions" and a.signalCounts.outbound==1)
    assert(not a.sent and a.attemptID==c.app.character.nativeAHActiveStart.attemptID)
    print("LF01 PASS: foreign QueryOwnedAuctions executes normally; own send=0; named terminal outcome and no revival.")
]])
expect([[
    assert(output(c,"log active"):find("sent=true",1,true))
    assert(output(c,"show active"):find("182",1,true))
    assert(not output(c,"show active"):find("CraftDeja.character",1,true))
    print("LF02: account-level refusal persisted; character lookup shows old successful trace and prices.")
]],[[
    assert(output(c,"log active"):find("sent=false",1,true))
    assert(output(c,"show active"):find("CraftDeja.character",1,true))
    assert(not output(c,"show active"):find("\n91 ",1,true))
    assert(previous.nativeAHActiveTrace.report.sample[1].price==182)
    assert(c.app.saved.nativeAHActiveStart.attemptID~=previous.nativeAHActiveTrace.report.attemptID)
    print("LF02 PASS: current account refusal dominates after character initialization; historical prices retained separately.")
]])
expect([[
    assert(not ok and a.phase=="checking" and not a.failure and not a.endedAt and a.sent==false and c.sends==0)
    print("LF03: malformed saved transaction raises Lua error and leaves checking without a reason or end time.")
]],[[
    assert(ok and a.phase=="refused" and a.failure.check=="ahPurchase.transaction" and a.endedAt and a.sent==false and c.sends==0)
    assert(c.app.character.ahPurchase.transaction==true)
    print("LF03 PASS: malformed purchase state safely refused and remains unchanged.")
]])
expect([[
    assert(output(c,"status"):find("Trace ready",1,true))
    assert(output(c,"log active"):find("shopping.open",1,true))
    c=fixture();c.query();c.query();c.advance(2);c.app.nativeAHCommand("stop")
    assert(c.sends==1 and c.attempt().sent and output(c,"log active"):find("sent=false",1,true))
    print("LF04: status idle after refusal; second query hides first send from log active; actual attempt retained.")
]],[[
    assert(output(c,"status"):find("shopping.open",1,true))
    c=fixture();c.query()
    local first=c.app.character.nativeAHActiveStart
    c.query()
    local extra=c.app.character.nativeAHActiveExtraStart
    assert(extra.attemptID~=first.attemptID and extra.sent==false and first.phase=="armed")
    c.advance(2);c.app.nativeAHCommand("stop")
    local log=output(c,"log active")
    assert(c.sends==1 and c.attempt().sent and log:find("sent=false",1,true) and log:find("sent=true",1,true))
    assert(c.app.character.nativeAHActiveStart==first and c.attempt().attemptID==first.attemptID)
    print("LF04 PASS: status shows early refusal; overlapping refusal and original completed send have distinct IDs.")
]])
expect([[
    assert(not ok and a.phase=="checking" and a.at==100100 and a.clock==nil and not a.failure and not a.sent)
    assert(c.emit(ready) and c.sends==0)
    print("LF05: GetTime throws after registrations; checking with no failure, listener remains registered.")
]],[[
    assert(ok and a.phase=="refused" and a.at==100100 and a.clock==nil and a.failure.check=="GetTime" and not a.sent)
    assert(not c.emit(ready) and c.sends==0)
    print("LF05 PASS: missing monotonic clock is terminal, before listeners; wall time and reason are available.")
]])
expect([[
        c.app.nativeAHCommand(raw or "query 2840")
        local a=(c.app.character or c.app.saved).nativeAHActiveStart
        local p=assert(a.failure,check)
]],[[
        c.app.nativeAHCommand(raw or "query 2840")
        local a=(c.app.character or c.app.saved).nativeAHActiveStart
        if check=="AH.context" then
            -- The original fault is GetRealmName, now optional report metadata.
            assert(a.phase=="armed" and a.sent==false and c.sends==0)
            c.app.nativeAHCommand("stop")
            assert(c.attempt().ended.code=="stopped" and c.sends==0 and not c.emit(ready))
            n=n+1;return
        end
        local p=assert(a.failure,check)
]])
expect("Independent assertions on all 81 published faults: exact timestamps, target, type/value representation, chat isolation, zero sends, and cleanup.",
       "All 81 Alpha.6 injections replayed: 80 terminal refusals, one harmless unsent realm-metadata fault, precise persistence and cleanup.")
local run=assert(loadstring(original.."\nreturn fixture, output, rows, key","Astra review with Alpha.7 expectations"))
local fixture,output,rows,key=run()
local ready="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local close="AUCTION_HOUSE_CLOSED"
local result="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local update="COMMODITY_SEARCH_RESULTS_UPDATED"
local function noSend(c)
    c.advance(30)
    assert(c.sends==0 and not c.emit(ready) and c.more==0)
end
local function failedStart(c,check)
    local a=c.app.character.nativeAHActiveStart
    assert((a.phase=="refused" or a.phase=="finished") and a.failure.check==check and not a.sent)
    noSend(c)
end
do
    local c,e=fixture()
    local previous=c.app.character
    local saved=c.app.saved
    c.app.character=nil;c.app.saved=nil;e.CraftDejaDB=nil;c.query()
    c.app.character=previous;c.app.saved=saved or {}
    assert(output(c,"show active"):find("CraftDeja.character",1,true))
    assert(c.app.saved.nativeAHActiveStart.failure.check=="CraftDeja.character")
    c,e=fixture()
    setmetatable(c.app.character,{__newindex=function(_,field)error("no write "..field)end})
    c.query()
    assert(c.sends==0)
    setmetatable(c.app.character,nil)
    local log=output(c,"log active")
    local a=c.app.character.nativeAHActiveStart
    assert(a.outcome=="api_error" and a.failure.check=="SavedVariables.nativeAHActiveStart" and not a.sent)
    assert(log:find("saved",1,false) or log:find("SavedVariables",1,true))
    assert(c.attempt().attemptID==a.attemptID and c.attempt().storageFailure)
    noSend(c)
    print("Storage: initial no-character/no-account refusal recovered; blocked writes terminal before send and trace flushes later.")
end
do
    local inputs={
        {true,"ahPurchase"},
        {{transaction=1},"ahPurchase.transaction"},
        {{transaction={}},"ahPurchase.transaction.status"},
        {{transaction={status="other"}},"ahPurchase.transaction.status"},
        {{transaction={status="succeeded"}},"ahPurchase.transaction.id"},
        {{transaction={status="failed",id=2840,quantity="2"}},"ahPurchase.transaction.quantity"},
        {{transaction={status="succeeded",id=2840,quantity=2,applied=1}},"ahPurchase.transaction.applied"}
    }
    for _,v in ipairs(inputs) do
        local c=fixture();c.app.character.ahPurchase=v[1];c.query()
        failedStart(c,v[2]);assert(c.app.character.ahPurchase==v[1])
    end
    local c=fixture();c.app.character.ahPurchase={transaction={status="succeeded",id=2840,quantity=2,applied=2}}
    c.query();c.advance(2);assert(c.sends==1)
    print("Purchase structures: 7 malformed/unknown cases terminal, original data retained; valid terminal purchase allowed.")
end
do
    local c,e=fixture()
    local original=e.CreateFrame
    local cancelCount,frames=0,0
    e.CreateFrame=function(...)
        local frame=original(...)
        frames=frames+1
        if frames==1 then
            local set=frame.SetScript
            frame.SetScript=function(self,event,fn)
                if fn==nil then error("detach fault") end
                return set(self,event,fn)
            end
            frame.UnregisterAllEvents=function()error("unregister fault")end
        end
        return frame
    end
    local timer=e.C_Timer.NewTimer
    e.C_Timer.NewTimer=function(delay,fn)
        if delay==2 then error("quiet creation fault") end
        local t=timer(delay,fn)
        t.Cancel=function()cancelCount=cancelCount+1;error("deadline cancel fault")end
        return t
    end
    c.query()
    local a=c.app.character.nativeAHActiveStart
    assert(a.phase=="refused" and a.failure.check=="C_Timer.NewTimer" and #a.cleanupErrors==2)
    assert(cancelCount==1 and c.sends==0)
    local staleListener=c.listener
    c.advance(20)
    e.C_Timer.NewTimer=timer
    c.query();assert(frames==2)
    staleListener(nil,close)
    c.advance(2);assert(c.sends==1)
    c.app.nativeAHCommand("stop")
    c.query();assert(c.app.character.nativeAHActiveStart.failure.check=="session.sent")
    print("Cleanup: quiet creation fails after deadline and listeners; cancel/deregister/detach throw; old callbacks stay inert.")
end
do
    local c,e=fixture();c.query()
    e.GetTime=function()error("late monotonic")end
    c.advance(2)
    failedStart(c,"GetTime")
    c,e=fixture();c.query();e.time=function()error("wall unavailable")end
    c.advance(2);failedStart(c,"time")
    c,e=fixture();e.GetTime=function()return -1 end;c.query();failedStart(c,"GetTime")
    c,e=fixture();e.time=function()error("cold wall unavailable")end;c.query();failedStart(c,"time")
    c,e=fixture();c.query();c.now=99;c.emit(ready);failedStart(c,"GetTime")
    c,e=fixture();c.query();c.api.GetItemKeyInfo=function()error("late metadata")end
    c.advance(2);failedStart(c,"C_AuctionHouse.GetItemKeyInfo")
    print("Timing/preflight: cold/late monotonic, backwards clock, cold/late wall time and late metadata block before send.")
end
do
    local c,e=fixture();e.print=function()error("chat initial fault")end
    assert(pcall(c.query));failedStart(c,"diagnostic.notify")
    c,e=fixture();c.query()
    local printImpl=e.print
    e.print=function()error("chat after send")end
    c.advance(2);assert(c.sends==1 and c.attempt().ended.failure.check=="diagnostic.notify")
    e.print=printImpl;c.query();assert(c.app.character.nativeAHActiveStart.failure.check=="session.sent")
    c,e=fixture()
    c.api.SendSearchQuery=function()c.sends=c.sends+1;error("native send fault")end
    c.query();c.advance(2);assert(c.sends==1 and c.attempt().ended.failure.check=="C_AuctionHouse.SendSearchQuery")
    c.query();assert(c.app.character.nativeAHActiveStart.failure.check=="session.sent")
    c,e=fixture();c.query();c.advance(2);rows(c)
    setmetatable(c.app.character,{__newindex=function(_,field)error("report storage "..field)end})
    local k=key(2840);k.itemLevel=10;c.emit(result,k);c.emit(update,2840);c.advance(0)
    assert(c.sends==1 and not c.report())
    setmetatable(c.app.character,nil)
    local log=output(c,"log active")
    assert(log:find("api_error",1,true) and c.attempt().ended.failure.check=="SavedVariables.report")
    c.query();assert(c.app.character.nativeAHActiveStart.failure.check=="session.sent")
    print("Before/during/after send: chat exceptions, native send exception, report-write failure; no retry or false success.")
end
do
    local c,e=fixture()
    local n=0
    c.api.QueryOwnedAuctions=function()n=n+1 end
    c.query();local clock=e.GetTime
    e.GetTime=function()error("clock in foreign hook")end
    e.GetRealmName=function()error("realm in foreign hook")end
    e.print=function()error("output in foreign hook")end
    assert(pcall(c.api.QueryOwnedAuctions))
    e.GetTime=clock;c.advance(2)
    assert(n==1 and c.sends==0 and c.attempt().ended.signal=="QueryOwnedAuctions")
    assert(c.attempt().clockFailure.check=="GetTime" and not c.emit(ready))
    print("Foreign hook remains fault-contained with simultaneous clock, realm and output exceptions.")
end
