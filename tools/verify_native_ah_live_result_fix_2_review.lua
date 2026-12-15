-- SPDX-License-Identifier: MIT
-- Offline independent checks on the active client path; arg[1] is the 71309 Shared UI.
-- Optional second argument selects module bodies from the verified release file.
if arg[2] then
    local f=assert(io.open("tools/verify_native_ah_live_result_fix_2.lua","rb"))
    local s=f:read("*a");f:close()
    local i=assert(s:find("local original=read(",1,true))
    assert(loadstring(s:sub(1,i-1)))()
end
local input=assert(io.open("tools/verify_native_ah_live_result_fix_review.lua","rb"))
local source=input:read("*a")
input:close()
local boundary=assert(source:find("local function liveCases()",1,true))
local setup,start,second,settle,outcome,updated,added,ready=assert(loadstring(
    source:sub(1,boundary-1).."\nreturn setup,start,secondCallback,settle,outcome,UPDATED,ADDED,READY"))()
local function show(c)
    c.chat={}
    c.app.nativeAHCommand("show active")
    return table.concat(c.chat," ")
end
local decisions=0
local function mutate(name,edit,initial,expected)
    local c=setup()
    local get=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(id,i)
        if c.reads==46 then edit(c) end
        return get(id,i)
    end
    start(c,46)
    if initial then initial(c) end
    second(c);settle(c)
    local code=c.attempt().ended.code
    assert(code==expected or (expected=="reject" and (code=="invalid" or code=="changed")),name.." "..code)
    outcome(c,code)
    decisions=decisions+1
end
local max=9007199254740991
for _,field in ipairs({"auctionID","unitPrice","quantity","numOwnerItems","totalNumberOfOwners"}) do
    for _,value in ipairs({0/0,math.huge,-math.huge,"1",false,{},0.5,max+1}) do
        mutate(field,function(c)c.rows[1][field]=value end,nil,"reject")
    end
end
mutate("large distinct price",function(c)c.rows[1].unitPrice=max-1 end,function(c)c.rows[1].unitPrice=max end,"changed")
mutate("stable max ID",function()end,function(c)c.rows[1].auctionID=max end,"done")
mutate("row swap",function(c)c.rows[1],c.rows[2]=c.rows[2],c.rows[1] end,nil,"changed")
mutate("missing",function(c)table.remove(c.rows,46)end,nil,"reject")
mutate("extra",function(c)c.rows[47]=c.rows[1]end,nil,"reject")
for _,bad in ipairs({{false},{[2]="B"},{[0]="A"},{[1]="A",extra="B"},{true,true}}) do
    mutate("sparse/type owner",function(c)c.rows[1].owners=bad end,nil,"invalid")
end
mutate("name change",function(c)c.rows[1].owners[1]="B"end,function(c)c.rows[1].owners={"A"}end,"changed")
mutate("owner count=0 vs visible names",function(c)c.rows[1].totalNumberOfOwners=0 end,function(c)c.rows[1].owners={"A"}end,"invalid")
mutate("player amount without flag",function(c)c.rows[1].numOwnerItems=1 end,nil,"invalid")
mutate("account flag only",function(c)c.rows[1].containsAccountItem=true end,nil,"changed")
print("Additional source comparisons passed: "..decisions)
do
    local c=setup()
    start(c,46)
    for i=1,28 do
        c.now=c.now+.001
        c.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")
    end
    for i=2,12 do
        c.now=c.now+.002
        c.emit(added,2840)
    end
    outcome(c,"unstable")
    local a=c.attempt()
    assert(#a.events==16 and a.omitted>0 and #a.compatibleUpdates==8 and a.coalescedUpdates==7)
    assert(a.cacheUpdates==9 and a.ended.signal==added and a.lastResult.at==a.ended.at)
    for i,e in ipairs(a.compatibleUpdates) do
        assert(e.generation==i and (i==1 or e.at>a.compatibleUpdates[i-1].at))
    end
    print(("A84 overflow: %d ring omissions; %d timelines; %d coalesced; %d accepted/delivered up to termination"):format(a.omitted,#a.compatibleUpdates,a.coalescedUpdates,a.cacheUpdates))
end
do
    local c=setup()
    local calls=0
    c.api.QueryOwnedAuctions=function() calls=calls+1 end
    start(c,46)
    c.rows[1].owners={"SENSITIVE-SYNTHETIC"}
    second(c);settle(c);outcome(c,"done")
    local before=c.report()
    c.api.QueryOwnedAuctions()
    assert(calls==1 and c.report()==before and c.attempt().ended.code=="done")
    local visited={}
    local function scan(node)
        if type(node)~="table" or visited[node] then return end
        visited[node]=true
        for k,v in pairs(node) do assert(k~="SENSITIVE-SYNTHETIC" and v~="SENSITIVE-SYNTHETIC");scan(v) end
    end
    scan(c.app.character)
    assert(not show(c):find("SENSITIVE-SYNTHETIC",1,true))
    print("A82 after commit: foreign original runs once, finished report retained; no synthetic seller name in character store or display")
    c.attempt().ended=nil
    assert(show(c):find("requestKey",1,true))
    print("A93 damaged persisted terminal: show active still prints the price report when attempt.ended is missing")
end
do
    local c=setup()
    local store=setmetatable({schema=1},{})
    c.app.character.nativeAHActiveTrace=store
    start(c,46);second(c);settle(c)
    assert(c.sends==1 and c.more==0 and rawget(store,"report")==nil)
    local check=c.app.character.nativeAHActiveStart
    assert(check.outcome=="api_error" and check.failure.check=="SavedVariables.report")
    assert(not show(c):find("requestKey",1,true))
    print("A92 pre-existing unwritable report target: preflight permits one send; terminal api_error, zero reports")
end
do
    local c=setup()
    local outgoing
    local send=c.api.SendSearchQuery
    c.api.SendSearchQuery=function(key,...)
        outgoing=key
        return send(key,...)
    end
    -- Route the simulated C row API by its actual numeric argument.
    local get=c.api.GetCommoditySearchResultInfo
    c.api.GetCommoditySearchResultInfo=function(id,i)
        local base=get(id,i)
        if id==2840 then return base end
        assert(id==2770)
        local copy={}
        for k,v in pairs(base)do copy[k]=v end
        copy.itemID=2770;copy.unitPrice=700+i
        return copy
    end
    start(c,46);second(c)
    assert(outgoing.itemID==2840)
    outgoing.itemID=2770
    settle(c);outcome(c,"done")
    local r=c.report()
    assert(r.requestKey=="2840/10/0/0" and r.itemID==2770 and r.sample[1].price==701)
    print("A91 retained send argument mutated after both copper callbacks: requestKey="..r.requestKey.." itemID="..r.itemID.." firstPrice="..r.sample[1].price.."; one original 2840 send, zero more")
end

-- A getter post-hook writes into its public argument after the original metadata call.
do
    local c=setup()
    local sentID,initial,metadataCalls
    metadataCalls=0
    local metadata=c.api.GetItemKeyInfo
    c.api.GetItemKeyInfo=function(key)
        local result=metadata(key)
        metadataCalls=metadataCalls+1
        if metadataCalls==2 then initial=key.itemID;key.itemID=2770 end
        return result
    end
    c.api.SendSearchQuery=function(key) c.sends=c.sends+1;sentID=key.itemID end
    c.now=96951.398;c.query();c.runAt(96953.398)
    local trace=c.app.character.nativeAHActiveStart
    assert(initial==2840 and sentID==2770 and c.sends==1 and c.more==0)
    assert(trace.itemKey.itemID==2840 and c.app.nativeAHExperimentalCommodity(2770) and not c.app.nativeAHExperimentalCommodity(2840))
    c.app.nativeAHCommand("stop")
    assert(c.attempt().sent.identity=="2840/10/0/0")
    print("A91 pre-send: actual SendSearchQuery(2770), start and sent record say 2840/10/0/0, one native send, zero more; metadata original returned normally")
end
