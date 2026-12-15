-- SPDX-License-Identifier: MIT
-- Offline on Forever 71309. Optional arg[2] selects the verified build's module bodies.
local file=assert(io.open("tools/verify_native_ah_live_result_fix_3_review.lua","rb"))
local source=file:read("*a");file:close()
local first=assert(source:find("local edits={",1,true))
local finish=assert(source:find("-- Damage only the destination.",first,true))
local edits=source:sub(first,finish-1):gsub(" end,true},"," end,false},")
assert(loadstring(source:sub(1,first-1)..edits.."\nreturn setup,complete,command"))()
local setup,complete,command=assert(loadstring(source:sub(1,first-1).."\nreturn setup,complete,command"))()
for _,edit in ipairs({
    function(c)c.report().sample[46].sellerCount=3 end,
    function(c)c.report().sample[46].ownerQuantity=1 end,
    function(c)c.report().sample[46].containsAccount=0 end,
    function(c)c.report().sample[46].price=math.huge end,
    function(c)c.report().sample[46].quantity=1.5 end,
    function(c)c.report().sample[46].id=9007199254740992 end,
    function(c)c.report().sample[46].id=0/0 end,
    function(c)c.report().sample[0]=c.report().sample[1] end,
    function(c)c.report().sample[44]=nil end,
    function(c)c.report().count=47 end,
    function(c)c.report().sample[46].price=0 end,
    function(c)c.report().sample[46].sellerCount=nil end,
    function(c)c.report().itemID=2770 end,
    function(c)c.report().attemptID="historical" end,
    function(c)c.attempt().events[2].signal="QueryOwnedAuctions" end,
    function(c)c.attempt().sent.at=c.attempt().started.at-1 end,
    function(c)c.attempt().sent.code="foreign" end,
    function(c)c.attempt().sent.signal="QueryOwnedAuctions" end,
}) do
    local c=setup();complete(c)
    local report=c.report()
    assert(command(c,"show active"):find("requestKey",1,true))
    edit(c)
    local result=command(c,"show active")
    assert(result:find("inconsistent diagnostic report",1,true) and not result:find("requestKey",1,true))
    assert(c.report()==report and c.sends==1 and c.more==0)
end
do
    local c=setup()
    -- Proof remains valid when ordinary ring eviction removed the redundant send row.
    local more="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"
    local native=c.api.SendSearchQuery
    c.api.SendSearchQuery=function(...)
        native(...)
        for _=1,20 do c.emit(more) end
    end
    complete(c)
    assert(c.attempt().omitted>0 and command(c,"show active"):find("requestKey",1,true))
end
print("A101/A102: five original false acceptances now rejected; 18 extra corruptions rejected; ordinary and ring-evicted controls stay visible.")
