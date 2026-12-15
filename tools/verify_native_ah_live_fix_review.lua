-- SPDX-License-Identifier: MIT
-- Review only. Run from CraftDeja-4x with the build-71139 Shared UI path as arg[1].
local ui = assert(arg[1])
local path = "tools/verify_native_ah_02c_fix_2.lua"
local file = assert(io.open(path, "rb"))
local source = file:read("*a")
file:close()
local stop = assert(source:find("local before,after", 1, true))
local setup = assert(loadstring(source:sub(1,stop-1) .. "\nreturn new, key, tier"))
setfenv(setup, setmetatable({arg={ui,".","."}}, {__index=_G}))
local build,key,tier = setup()
local result = "AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local update = "COMMODITY_SEARCH_RESULTS_UPDATED"
local ready = "AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local function fixture()
    local c = build()
    local e = getfenv(c.app.nativeAHCommand)
    local native = key(2840)
    native.itemLevel = 10
    c.api.MakeItemKey = function(id,level,suffix,pet)
        assert(id==2840 and level==0 and suffix==0 and pet==0)
        return native
    end
    c.api.SendSearchQuery = function(k,sorts,separate,lo,hi)
        assert(k~=native and k.itemID==2840 and k.itemLevel==10 and k.itemSuffix==0 and k.battlePetSpeciesID==0)
        assert(#sorts==1 and sorts[1].sortOrder==0 and sorts[1].reverseSort==false and separate and lo==0 and hi==0)
        c.sends=c.sends+1
    end
    return c,e,native
end
local function output(c,cmd)
    c.chat={}
    c.app.nativeAHCommand(cmd)
    return table.concat(c.chat,"\n")
end
local function rows(c)
    c.full=true
    c.rows={tier(91,182,4),tier(92,185,7)}
end
do
    local c,e,k=fixture()
    c.query()
    k.itemLevel=99
    c.advance(2)
    assert(c.sends==1)
    local good=key(2840)
    good.itemLevel=10
    rows(c)
    c.emit(update,2840)
    c.emit(result,good)
    c.advance(0)
    assert(c.report().quantity==11 and c.report().sample[2].price==185 and c.report().requestKey=="2840/10/0/0")
    for _,field in ipairs({"itemID","itemLevel","itemSuffix","battlePetSpeciesID"}) do
        c,e,k=fixture()
        c.query();c.advance(2);rows(c)
        local bad=c.app.nativeAHKeySnapshot(k)
        bad[field]=bad[field]+1
        c.emit(update,2840);c.emit(result,bad);c.advance(0)
        assert(not c.report() and c.attempt().ended.code=="changed")
        for _,value in ipairs({false,"10",0.5,math.huge,0/0}) do
            c,e,k=fixture();k[field]=value;c.query();c.advance(2)
            local a=c.app.character.nativeAHActiveStart
            assert(c.sends==0 and a.phase=="refused" and a.failure.check=="ItemKey."..field)
        end
    end
    for _,pair in ipairs({{result,2840},{update,good},{update,"2840"}}) do
        c=fixture();c.query();c.advance(2);rows(c);c.emit(pair[1],pair[2]);c.advance(0)
        assert(not c.report() and c.attempt().ended.code~="done")
    end
    print("Independent key checks passed: copied values, real level, reversed signals, wrong field/type, tiers and quantity.")
end
do
    local c,e=fixture()
    local foreign=0
    c.api.QueryOwnedAuctions=function()foreign=foreign+1 end
    c.query()
    local realm=e.GetRealmName
    e.GetRealmName=function()error("transient realm read")end
    local ok=pcall(c.api.QueryOwnedAuctions,{})
    e.GetRealmName=realm
    c.advance(2)
    assert(not ok and foreign==1 and c.sends==1 and not c.attempt())
    c.app.nativeAHCommand("stop")
    assert(c.attempt().ended.code=="stopped" and not c.attempt().signalCounts.outbound)
    print("LF01: foreign QueryOwnedAuctions executed; hook threw; own send=1; foreign action absent from attempt.")
end
do
    local c,e,k=fixture()
    c.query();c.advance(2);rows(c);c.emit(result,k);c.emit(update,2840);c.advance(0)
    local previous=c.app.character
    c.app.character=nil;c.app.saved={}
    c.query()
    assert(c.app.saved.nativeAHActiveStart.failure.check=="CraftDeja.character")
    assert(output(c,"show active"):find("sent=false",1,true))
    c.app.character=previous
    assert(output(c,"log active"):find("sent=true",1,true))
    assert(output(c,"show active"):find("182",1,true))
    assert(not output(c,"show active"):find("CraftDeja.character",1,true))
    print("LF02: account-level refusal persisted; character lookup shows old successful trace and prices.")
end
do
    local c=fixture()
    c.app.character.ahPurchase={transaction=true}
    local ok=pcall(c.query)
    local a=c.app.character.nativeAHActiveStart
    assert(not ok and a.phase=="checking" and not a.failure and not a.endedAt and a.sent==false and c.sends==0)
    print("LF03: malformed saved transaction raises Lua error and leaves checking without a reason or end time.")
end
do
    local c=fixture()
    c.app.shopping.open=false;c.query()
    assert(output(c,"status"):find("Trace ready",1,true))
    assert(output(c,"log active"):find("shopping.open",1,true))
    c=fixture();c.query();c.query();c.advance(2);c.app.nativeAHCommand("stop")
    assert(c.sends==1 and c.attempt().sent and output(c,"log active"):find("sent=false",1,true))
    print("LF04: status idle after refusal; second query hides first send from log active; actual attempt retained.")
end
do
    for _,settle in ipairs({false,true}) do
        local c=fixture();c.passive=true;c.api.SendSearchQuery=function()end
        c.app.nativeAHCommand("start");local k=key(16252);c.api.SendSearchQuery(k)
        c.full=true;c.rows={{itemKey=k,auctionID=11,buyoutAmount=3300,quantity=2,containsAccountItem=false,containsOwnerItem=false}}
        c.ready=not settle;c.emit("ITEM_SEARCH_RESULTS_UPDATED",k)
        if settle then c.advance(0) end
        c.emit("ITEM_SEARCH_RESULTS_UPDATED",k,11);c.advance(0);c.ready=true;c.emit(ready)
        assert(c.app.character.nativeAHTrace.report.observedKey=="16252/0/0/0" and not c.report())
    end
    local c,e,k=fixture()
    c.query();c.advance(2);rows(c);c.ready=false;c.emit(result,k);c.emit(update,2840);c.advance(0)
    c.rows[1].unitPrice=999;c.now=c.now+7;c.ready=true;c.emit(ready)
    local r=c.report();assert(r.sample[1].price==182 and r.publishedAt-r.observedAt==7 and r.at==r.observedAt)
    c=fixture();c.api.SendSearchQuery=function()end;c.app.nativeAHCommand("start")
    k=key(2840);k.itemSuffix=77;c.api.SendSearchQuery(k)
    rows(c);c.emit("ITEM_SEARCH_RESULTS_UPDATED",k);assert(c.reads==0);c.emit(update,2840);c.advance(0)
    r=c.app.character.nativeAHTrace.report;assert(r.requestKey=="2840/0/77/0" and r.itemID==2840 and not r.observedKey)
    c,e,k=fixture();c.query();c.advance(2);rows(c);c.ready=false;c.emit(result,k);c.emit(update,2840);c.advance(0)
    c.throwReady=true
    assert(pcall(c.emit,ready) and c.attempt().ended.code=="api_error" and not c.report())
    print("D01-D04 passed: passive selection, delayed publication timestamp, variant identity and settling exception.")
end
do
    local c,e,k=fixture()
    c.query();c.advance(2)
    local chat=#c.chat
    collectgarbage("collect");local initial=collectgarbage("count")
    collectgarbage("stop")
    for _=1,10000 do c.emit(ready) end
    local peak=collectgarbage("count");collectgarbage("restart");collectgarbage("collect")
    local retained=collectgarbage("count")-initial
    assert(#c.chat==chat)
    for _=1,50 do c.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT") end
    c.app.nativeAHCommand("stop")
    local a=c.attempt()
    assert(#a.events==16 and a.omitted>0 and a.signalCounts.AUCTION_HOUSE_THROTTLED_MESSAGE_SENT==50 and a.readyCount==10000 and a.started and a.sent)
    local ended=a.ended.at
    assert(not c.emit(ready) and a.ended.at==ended)
    print(("Ready heap experiment: GC paused %.1f KiB growth, after GC %+.1f KiB vs initial; fixed milestones and signal counts passed."):format(peak-initial,retained))
end

do
    local c,e=fixture()
    local tested=0
    local function registration(name,method)
        local f,env=fixture()
        local create=env.CreateFrame
        env.CreateFrame=function(...)
            local frame=create(...)
            local original=frame[method]
            frame[method]=function(self,event,...)
                if event==name then error("failure at "..name) end
                return original(self,event,...)
            end
            return frame
        end
        f.query()
        local a=f.app.character.nativeAHActiveStart
        assert(a.failure.check==method and a.failure.target==name and a.failure.expected==true and a.failure.actualType=="nil")
        assert(a.failure.error:find(name,1,true) and a.at==100100 and a.clock==100 and a.endedAt==100100 and not a.sent)
        assert(not f.emit(ready) and f.sends==0 and f.more==0)
        tested=tested+1
    end
    for name in pairs(c.app.nativeAHEventPolicy) do registration(name,"RegisterEvent") end
    registration("UNIT_SPELLCAST_START","RegisterUnitEvent")
    registration("UNIT_SPELLCAST_CHANNEL_START","RegisterUnitEvent")
    assert(tested==59)
    print("All 59 individual registration exceptions: exact event/method/expected/error/times; listeners removed, zero sends.")
end
do
    local c,e=fixture()
    e.GetTime=function()error("clock unavailable")end
    local ok=pcall(c.query)
    local a=c.app.character.nativeAHActiveStart
    assert(not ok and a.phase=="checking" and a.at==100100 and a.clock==nil and not a.failure and not a.sent)
    assert(c.emit(ready) and c.sends==0)
    print("LF05: GetTime throws after registrations; checking with no failure, listener remains registered.")
end

-- Replay the published 81 injections with this review's fixture and assertion code.
-- Keep the injected faults identical so a missing case or different registration target is visible.
do
    local f=assert(io.open("tools/verify_native_ah_live_fix.lua","rb"))
    local s=f:read("*a")
    f:close()
    local first=assert(s:find('reject("command.itemID"',1,true))
    local last=assert(s:find('print(cases..',first,true))
    local n=0
    local function verify(check,inject,target,expectedError,raw)
        local c,e=fixture()
        local previous={requestKey="OLD_REVIEW_REPORT"}
        local character=c.app.character
        character.nativeAHActiveTrace={schema=1,report=previous}
        inject(c,e)
        c.app.nativeAHCommand(raw or "query 2840")
        local a=(c.app.character or c.app.saved).nativeAHActiveStart
        local p=assert(a.failure,check)
        assert(a.phase=="refused" and a.endedAt==100100 and a.at==100100 and a.clock==100 and a.sent==false,check)
        assert(p.check==check and p.expected~=nil and type(p.actualType)=="string" and p.target==target,check)
        if p.actualType=="boolean" or p.actualType=="string" or p.actualType=="number" then
            assert(type(p.actual)==p.actualType,check)
        end
        if expectedError then assert(p.error:find(expectedError,1,true),check) end
        if p.actualType=="nil" then assert(p.actual==nil,check) end
        for _,cmd in ipairs({"log active","show active"}) do
            local out=output(c,cmd)
            assert(out:find(p.check,1,true) and out:find("sent=false",1,true) and out:find("time=100100",1,true),check)
            assert(not out:find("OLD_REVIEW_REPORT",1,true),check)
        end
        if character.nativeAHActiveTrace.schema==1 then assert(character.nativeAHActiveTrace.report==previous,check) end
        assert(c.sends==0 and c.more==0 and not c.emit(ready),check)
        n=n+1
    end
    local caseList=assert(loadstring(s:sub(first,last-1),"81 supplied fault injections"))
    setfenv(caseList,setmetatable({reject=verify,key=key,liveKey=function()local k=key(2840);k.itemLevel=10;return k end},{__index=_G}))
    caseList()
    assert(n==81)
    print("Independent assertions on all 81 published faults: exact timestamps, target, type/value representation, chat isolation, zero sends, and cleanup.")
end
