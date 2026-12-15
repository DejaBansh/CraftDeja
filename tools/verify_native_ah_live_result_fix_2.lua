-- SPDX-License-Identifier: MIT
-- Lua 5.1, offline. Arg 1: build 71309 Shared AH UI. Arg 2: optional verified release Lua.
local ui,bundle=assert(arg[1]),arg[2]
local function read(path)
    local f=assert(io.open(path,"rb"));local text=f:read("*a");f:close();return text
end

if bundle then
    -- Use the unmodified module bodies directly from the release payload in the same API fixture.
    -- The Windows package test separately loads the complete, untouched bundled file.
    local release=read(bundle):gsub("\r\n","\n")
    local wanted={Start=true,AuctionBridge=true,NativeAHProbe=true,NativeAHClient=true}
    local modules={}
    for name in pairs(wanted) do
        local marker='__wl_load("src/'..name..'", function(...)\n'
        local _,body=assert(release:find(marker,1,true))
        local boundary=release:find('\nend)\n__wl_load(',body,true) or assert(release:find('\nend%)%s*$',body))
        modules[name]=release:sub(body+1,boundary-1)
    end
    local sourceLoader=loadfile
    loadfile=function(path)
        local name=path:match("/src/(%w+)%.lua$")
        if modules[name] then return loadstring(modules[name],"@"..bundle.."#"..name) end
        return sourceLoader(path)
    end
end
local original=read("tools/verify_native_ah_live_result_fix_review.lua")
local marker=assert(original:find("local function liveCases()",1,true))
local fixture=assert(loadstring(original:sub(1,marker-1).."\nreturn setup,start,secondCallback,settle,outcome,UPDATED,ADDED,READY"))
local setup,start,secondCallback,settle,outcome,UPDATED,ADDED,READY=fixture()

do
    local c=setup()
    local validate=c.app.nativeAHValidateKey
    local k={itemID=2840,itemLevel=9007199254740991,itemSuffix=-9007199254740991,battlePetSpeciesID=0}
    assert(validate(k,2840)=="2840/9007199254740991/-9007199254740991/0")
    k.itemLevel=9007199254740990
    assert(validate(k,2840)=="2840/9007199254740990/-9007199254740991/0")
    k.itemLevel=9007199254740992
    assert(not validate(k,2840))
    print("ItemKey audit: validated signed safe-integer fields retain exact, distinct decimal representations.")
end

for _,scenario in ipairs({
    {"different",100000000000001,100000000000002},
    {"duplicate",100000000000001,100000000000002},
    {"unchanged",100000000000001,100000000000002},
    {"below formatting threshold",99999999999998,99999999999999},
    {"at safe-integer upper bound",9007199254740990,9007199254740991},
}) do
    local mode,a,b=unpack(scenario)
    local c=setup()
    assert(c.app.release=="4.0.0-alpha.9")
    local get=c.api.GetCommoditySearchResultInfo
    assert(a~=b)
    if a==100000000000001 then assert(tostring(a)==tostring(b)) end
    c.api.GetCommoditySearchResultInfo=function(...)
        if c.reads==46 and mode~="unchanged" then c.rows[1].auctionID=b end
        return get(...)
    end
    start(c,46);c.rows[1].auctionID=a
    if mode~="different" then c.rows[2].auctionID=b end
    secondCallback(c);settle(c)
    local trace=assert(c.attempt())
    local decision=trace.ended.code
    if mode=="unchanged" then
        outcome(c,"done")
        assert(c.reads==92 and c.report().sample[1].id==a and c.report().sample[2].id==b)
    else
        assert(decision=="changed" or decision=="invalid")
        outcome(c,decision)
        local cache=c.app.character.nativeAHActiveTrace
        assert(rawget(cache,"report")==nil)
        c.chat={};c.app.nativeAHCommand("show active")
        assert(not table.concat(c.chat," "):find("requestKey",1,true))
    end
    print(("A81 %s: %s, reports=%d, sends=%d, more=%d, reads=%d"):format(
        mode,decision,c.report() and 1 or 0,c.sends,c.more,c.reads))
end

for _,storage in ipairs({"write hook","read hook","external conflict","plain"}) do
    for _,history in ipairs({false,true}) do
        local c=setup();local foreign,entered=0,0
        c.api.QueryOwnedAuctions=function()foreign=foreign+1 end
        if storage=="external conflict" then
            local ready=c.api.IsThrottledMessageSystemReady
            c.api.IsThrottledMessageSystemReady=function()
                if c.reads==92 and foreign==0 then c.api.QueryOwnedAuctions() end
                return ready()
            end
        end
        start(c,46);secondCallback(c)
        local old=history and {attemptID="past",quantity=573} or nil
        local cache={schema=1,report=old}
        c.app.character.nativeAHActiveTrace=cache
        if storage=="write hook" then
            setmetatable(cache,{__newindex=function(self,k,v)
                if k=="report" then entered=entered+1;c.api.QueryOwnedAuctions() end
                rawset(self,k,v)
            end})
        elseif storage=="read hook" then
            setmetatable(c.app.character,{__index=function(_,k)
                if k=="nativeAHActiveTrace" then entered=entered+1;c.api.QueryOwnedAuctions();return cache end
            end})
            c.app.character.nativeAHActiveTrace=nil
        end
        settle(c)
        local startCheck=c.app.character.nativeAHActiveStart
        local expected=storage=="external conflict" and "foreign" or storage=="plain" and "done" or "api_error"
        assert(startCheck.outcome==expected and entered==0 and c.sends==1 and c.more==0, storage..":"..tostring(startCheck.outcome))
        assert(foreign==(storage=="external conflict" and 1 or 0))
        c.chat={};c.app.nativeAHCommand("show active")
        local rendered=table.concat(c.chat," ")
        if expected=="done" then
            assert(rawget(cache,"report").attemptID==startCheck.attemptID and rendered:find("requestKey",1,true))
        else
            assert(rawget(cache,"report")==old and not rendered:find("requestKey",1,true))
            if storage=="read hook" then
                assert(rawget(c.app.character,"nativeAHActiveTrace")==nil)
            end
        end
        setmetatable(cache,nil);setmetatable(c.app.character,nil)
        if storage=="read hook" then c.app.character.nativeAHActiveTrace=cache end
        c.app.nativeAHCommand("log active")
        assert(c.attempt().ended.code==expected)
        if expected~="done" then assert(rawget(cache,"report")==old) end
        c.query();assert(c.sends==1 and c.app.character.nativeAHActiveStart.failure.check=="session.sent")
    end
end
print("A82: unsafe read/write storage callbacks never run; foreign Ready-window original runs once; history retained, aborted prices neither persisted nor displayed; clean storage succeeds.")

do
    local c=setup()
    start(c,46);c.rows[1].owners={false};secondCallback(c);settle(c)
    outcome(c,"invalid")
    c=setup()
    start(c,46);c.rows[1].owners={"Player"};c.rows[1].containsAccountItem=true;secondCallback(c);settle(c)
    outcome(c,"done")
    local row=c.report().sample[1]
    assert(row.containsAccount and not row.containsOwner and row.ownerQuantity==0 and row.owners==nil)
    for _,limit in ipairs({128,129}) do
        c=setup();start(c,46)
        local row=c.rows[1];row.quantity=limit;row.totalNumberOfOwners=limit
        for i=1,limit do row.owners[i]="Seller"..i end
        secondCallback(c);settle(c)
        outcome(c,limit==128 and "done" or "invalid")
    end
    print("A83: exact review fixture owners={false} rejected; valid string list and account-only ownership accepted without exporting names.")
end

do
    local c=setup()
    start(c,46);secondCallback(c)
    c.now=96954.103;c.emit(ADDED,2840)
    c.now=96954.203;c.emit(UPDATED,2840)
    c.ready=true;c.emit(READY);c.runAt(96954.605);outcome(c,"done")
    local a=c.attempt()
    assert(a.omitted==0 and a.coalescedUpdates==3 and a.cacheUpdates==4 and #a.compatibleUpdates==4)
    for i,expected in ipairs({{UPDATED,96953.532},{UPDATED,96953.903},{ADDED,96954.103},{UPDATED,96954.203}}) do
        local entry=a.compatibleUpdates[i]
        assert(entry.signal==expected[1] and entry.at==expected[2] and entry.generation==i)
    end
    c.chat={};c.app.nativeAHCommand("log active")
    local text=table.concat(c.chat," ")
    assert(text:find("ring omitted=0",1,true) and text:find("coalesced=3",1,true)
        and text:find("96953.532",1,true) and text:find("96954.203",1,true))
    c=setup();start(c,46)
    for _=1,8 do c.emit(ADDED,2840) end
    outcome(c,"unstable")
    a=c.attempt()
    assert(a.cacheUpdates==9 and #a.compatibleUpdates==8 and a.coalescedUpdates==7 and a.ended.signal==ADDED)
    print("A84: all 4 timestamps persisted and the log describes 3 coalesced callbacks separately from ring omissions. Ninth callback terminates with eight entries retained.")
end
