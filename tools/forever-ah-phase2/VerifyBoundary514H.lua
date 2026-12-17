-- SPDX-License-Identifier: MIT
-- Retain the C.1 clock and feed only synthetic events.
local file=assert(io.open((arg[0]:gsub("VerifyBoundary514H","VerifyAttempts514C"))))
local code=file:read("*a"):match("^(.-)local function last")
file:close()
assert(loadstring(code..[=[
GetTimePreciseSec=function()return now end
local function clear()
    advance(61)
    assert(not A.busy() and #tasks==0)
end
local seen={}
app.skillView={craftState=function(active,r)if not active then seen[#seen+1]=r end end}
local function batch(n,steps)
    for i=1,n do
        start();done();make(steps and i%2 or 0,1)
    end
    clear()
end
batch(128)
assert(A.last.status=="aggregate" and A.last.units==128 and A.last.gain==0 and A.last.resolved==0)
batch(129)
assert(#seen==3 and seen[2].attempts==128 and seen[2].reason=="capacity" and not seen[2].gain)
assert(seen[3].units==1 and seen[3].gain==0)
batch(5,true)
assert(A.last.units==5 and A.last.gain==3 and A.last.resolved==0 and A.last.positive==nil)
start();done();make(0,3);clear()
assert(A.last.actions==1 and A.last.units==3 and A.last.gain==0)
start();done();event("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=5997,bonusCraft=true,quantity=2});make(0,2);clear()
assert(not A.last.gain)
for _,what in ipairs({"UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_STOP","TRADE_SKILL_CLOSE","PLAYER_LEAVING_WORLD"}) do
    start();event(what,"player",cast,id);clear()
    assert(not A.last.gain and not A.last.units)
    local count=#seen
    done();clear();assert(#seen==count)
end
start();done();clear()
assert(not A.last.gain)
local count=#seen
event("UNIT_SPELLCAST_START","player","foreign",999999);clear();assert(count==#seen)
batch(1);assert(A.last.status=="resolved")
bags[3371]=0;start();done();clear();assert(not A.last.gain)
print("PASS aggregate 128, overflow 129, partial, recovery, foreign, interruption, timeout, empty, variable output, bonus")
]=],"@boundary"))()
