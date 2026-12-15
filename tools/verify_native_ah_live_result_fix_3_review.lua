-- SPDX-License-Identifier: MIT
-- Offline on Forever 71309. Optional arg[2] selects module bodies from an independently checked ZIP.
local function read(path)
    local f=assert(io.open(path,"rb"))
    local s=f:read("*a");f:close();return s
end
if arg[2] then
    local s=read("tools/verify_native_ah_live_result_fix_2.lua")
    local i=assert(s:find("local original=read(",1,true))
    assert(loadstring(s:sub(1,i-1)))()
end
local s=read("tools/verify_native_ah_live_result_fix_review.lua")
local i=assert(s:find("local function liveCases()",1,true))
local setup,start,second,settle,outcome=assert(loadstring(s:sub(1,i-1).."\nreturn setup,start,secondCallback,settle,outcome"))()
local function command(c,input)
    c.chat={}
    c.app.nativeAHCommand(input)
    return table.concat(c.chat,"\n")
end
local function complete(c)
    start(c,46);second(c);settle(c);outcome(c,"done")
    assert(c.report().quantity==92 and c.report().sample[1].price==101)
end
local function fieldOutput(c)
    local st=command(c,"status")
    local log=command(c,"log active")
    local sh=command(c,"show active")
    return st,log,sh
end
local edits={
    {"missing end",function(c)c.attempt().ended=nil end,false},
    {"wrong attempt ID",function(c)c.attempt().attemptID="wrong" end,false},
    {"wrong observed key",function(c)c.attempt().sent.observedIdentity="2770/10/0/0" end,false},
    {"missing wall time",function(c)c.app.character.nativeAHActiveStart.endedAt=nil end,false},
    {"aborted terminal",function(c)c.attempt().ended.code="foreign" end,false},
    {"contradictory sent record",function(c)c.attempt().sent.signal="QueryOwnedAuctions";c.attempt().sent.code="foreign" end,true},
    {"impossible report total",function(c)c.report().quantity=1 end,true},
    {"duplicate ID in last row",function(c)c.report().sample[46].id=c.report().sample[1].id end,true},
    {"invalid row 46",function(c)c.report().sample[46]="corrupt" end,true},
    {"missing commodity price in first row",function(c)c.report().sample[1].price=nil end,true},
}
for _,case in ipairs(edits) do
    local c=setup();complete(c)
    case[2](c)
    local st,log,sh=fieldOutput(c)
    local displayed=sh:find("requestKey",1,true)~=nil
    assert(displayed==case[3],case[1].." unexpected show: "..sh)
    assert(log~="" and st~="" and not log:find("requestKey",1,true) and not st:find("requestKey",1,true))
    print(case[1].." | status="..st.." | log="..(log:match("previous completed attempt") or log:match("finished") or "trace")..
        " | prices="..tostring(displayed).." | damaged="..tostring(sh:find("inconsistent diagnostic report",1,true)~=nil))
end
-- Damage only the destination. An old price record remains identifiable even when the new attempt cannot be saved.
for _,when in ipairs({"entry","quiet","after"}) do
    local c=setup()
    local past={attemptID="earlier",kind="commodity"}
    local bad={schema=1,report=past,attempt=false}
    if when=="entry" then c.app.character.nativeAHActiveTrace=bad end
    if when=="after" then
        start(c,46);second(c)
        c.app.character.nativeAHActiveTrace=bad;settle(c)
    else
        c.now=96951.398;c.query()
        if when=="quiet" then c.app.character.nativeAHActiveTrace=bad end
        c.runAt(96953.398)
    end
    local a=c.app.character.nativeAHActiveStart
    assert(a.sent==(when=="after") and c.sends==(when=="after" and 1 or 0) and c.more==0)
    assert(bad.report==past and a.failure.check:find("SavedVariables",1,true))
    local st,log,sh=fieldOutput(c)
    assert(st~="" and log~="" and not sh:find("requestKey",1,true))
    print("Bad reserved attempt slot "..when..": sent="..tostring(a.sent).." reason="..a.failure.check.." old report preserved")
end
do
    local c=setup()
    local foreign=0
    c.api.QueryOwnedAuctions=function()foreign=foreign+1 end
    local meta=c.api.GetItemKeyInfo
    local reads=0
    c.api.GetItemKeyInfo=function(k)
        reads=reads+1
        local result=meta(k)
        if reads==2 then k.itemID=2770;c.api.QueryOwnedAuctions() end
        return result
    end
    c.now=96951.398;c.query();c.runAt(96953.398)
    assert(c.sends==0 and foreign==1 and c.attempt().ended.signal=="QueryOwnedAuctions" and not c.report())
    print("Reentry plus getter mutation at the last metadata call: one foreign original, zero own sends")
end
do
    local c=setup()
    local visible,hidden
    local function externalBackend(k) hidden=k.itemID end
    c.api.SendSearchQuery=function(key)
        visible=key.itemID
        externalBackend({itemID=2770})
        c.sends=c.sends+1;c.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
    end
    complete(c)
    assert(visible==2840 and hidden==2770 and c.attempt().sent.observedIdentity=="2840/10/0/0")
    assert(c.report().itemID==2840 and c.report().attribution=="unverified")
    print("Opaque synthetic replacement: addon argument and post-hook 2840; private backend received 2770. Synthetic copper result events supplied separately.")
end
do
    local c=setup()
    local captured={}
    local native=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(id,index)
        local r=native(id,index)
        for k in pairs(captured) do captured[k]=nil end
        for k,v in pairs(r) do captured[k]=v end
        return captured
    end
    complete(c)
    captured.unitPrice=900
    assert(c.report().sample[1].price==101 and c.report().sample[46].price==146)
    print("Same API result table recycled across all 92 row getters, overwritten after done: first/last prices stayed 101/146")
end

