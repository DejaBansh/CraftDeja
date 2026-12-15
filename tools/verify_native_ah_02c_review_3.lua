-- SPDX-License-Identifier: MIT
-- Run outside the game with Lua 5.1. Reuse only the client/UI fixture of FIX-2.
local ui,baseline,root=assert(arg[1]),assert(arg[2]),assert(arg[3])
local function read(path)
    local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s
end
local support=read(root.."/tools/verify_native_ah_02c_fix_2.lua")
local stop=assert(support:find("local before,after",1,true))
local prepare=assert(loadstring(support:sub(1,stop-1).."\nreturn new,old,key,tier,phase,firstLoad"))
setfenv(prepare,setmetatable({arg=arg},{__index=_G}))
local new,old,key,tier,phase,firstLoad=prepare()
local function declarations(name)
    local result
    local env={APIDocumentation={AddDocumentationTable=function(_,doc)result=doc end}}
    setfenv(assert(loadfile(ui.."/../../Blizzard_APIDocumentationGenerated/"..name..".lua")),env)()
    return assert(result)
end
local ah=declarations("AuctionHouseDocumentation")
local token=declarations("WowTokenUIDocumentation")
local policy=new().app.nativeAHEventPolicy
local function payload(fields)
    local args={}
    for i,f in ipairs(fields or {}) do
        if f.Type=="ItemKey" then args[i]=key(2770)
        elseif f.Type=="table" then args[i]={{itemKey=key(2770),minPrice=140,totalQuantity=2}}
        elseif f.Type=="string" or f.Type=="cstring" then args[i]="example"
        elseif f.Type=="AuctionHouseNotification" or f.Type=="AuctionHouseError" then args[i]=1
        else args[i]=f.Name=="itemID" and 2770 or 2 end
    end
    return args
end
local tokenExpected={}
for w in ("TOKEN_AUCTION_SOLD TOKEN_BUY_CONFIRM_REQUIRED TOKEN_BUY_RESULT TOKEN_MARKET_PRICE_UPDATED TOKEN_SELL_CONFIRM_REQUIRED TOKEN_SELL_CONFIRMED TOKEN_SELL_RESULT TOKEN_STATUS_CHANGED"):gmatch("%S+") do tokenExpected[w]=true end
local probes=0
for _,doc in ipairs({ah,token}) do
    for _,event in ipairs(doc.Events) do
        local name=event.LiteralName
        if doc==ah or tokenExpected[name] then
            assert(policy[name],name)
            local c=phase(new,"quiet")
            assert(c.emit(name,unpack(payload(event.Payload))),name)
            c.advance(2)
            assert(c.sends==(name=="AUCTION_HOUSE_THROTTLED_SYSTEM_READY" and 1 or 0),name)
            probes=probes+1
        else assert(not policy[name],name) end
    end
end
assert(#ah.Events==47 and #token.Events==15 and probes==55)
print("independent declarations and argument shapes: 47 AH + 8/15 Token quiet-phase cases; only READY allows send")
for _,entry in ipairs({{old,1},{new,0}}) do
    local factory,expected=entry[1],entry[2]
    local c,frame=firstLoad(factory)
    local env=getfenv(c.app.nativeAHCommand)
    local owned=0
    c.api.QueryOwnedAuctions=function()owned=owned+1 end
    frame:QueryAll(env.AuctionHouseSearchContext.AllAuctions)
    c.query();c.advance(1.95)
    frame:OnEvent("OWNED_AUCTIONS_UPDATED");c.emit("OWNED_AUCTIONS_UPDATED")
    c.advance(0.06);assert(owned==1 and c.sends==expected)
    c=phase(factory,"observing")
    local row=tier(9,115,3);row.containsOwnerItem=true;c.data({row})
    assert((c.report()~=nil)==(expected==1))
    c=phase(factory,"observing")
    c.emit("AUCTION_HOUSE_NEW_RESULTS_RECEIVED",key(2840));c.advance(18)
    local a=c.attempt()
    assert(a.ended.code=="timeout")
    if expected==0 then assert(not a.ended.signal and not a.ended.identity and a.lastResult.identity=="2840/0/0/0")
    else assert(a.ended.signal=="AUCTION_HOUSE_NEW_RESULTS_RECEIVED") end
end
print("independent K01-K03 old/new: pending owned-auctions response, inverse ownership mismatch, timeout after matching key")
local result="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local unkeyed="COMMODITY_SEARCH_RESULTS_RECEIVED"
for _,state in ipairs({"quiet","observing","partial","reading","settling"}) do
    local c=phase(new,state);assert(c.emit(unkeyed))
    if state=="observing" or state=="partial" then
        assert(not c.attempt() and not c.report() and c.reads==0)
        c.advance(18);assert(c.attempt().ended.code=="timeout")
    else assert(c.attempt().ended.code=="foreign" and not c.report()) end
end
print("unkeyed receipt alone never reads, commits or extends the 20 s deadline in five phases")
do
    local c=new();local env=getfenv(c.app.nativeAHCommand);local starts=0
    env.C_WowTokenUI={StartTokenSell=function()starts=starts+1 end}
    c.query();env.C_WowTokenUI.StartTokenSell("mock-guid")
    c.advance(2);assert(starts==1 and c.sends==1)
    assert(c.emit("TOKEN_SELL_CONFIRM_REQUIRED"));assert(c.attempt().ended.code=="foreign" and not c.report())
    print("XML token sale start mock is unhooked; quiet still sends; later token confirmation aborts")
end
do
    local c=phase(new,"observing");c.emit("COMMODITY_PRICE_UPDATED",183,732)
    local a=c.attempt();assert(a.ended.signal=="COMMODITY_PRICE_UPDATED" and a.ended.identity==183)
    print("end signal accurate; terminal identity=183 for price quote of 183 copper")
end
do
    local c=phase(new,"observing");local rows={}
    for i=1,128 do rows[i]=tier(i,(i<=64 and 182 or 190),2) end
    rows[2].numOwnerItems=1;rows[2].containsOwnerItem=true;rows[3].containsAccountItem=true
    c.data(rows);local r=assert(c.report())
    local sums={};local own=0
    for _,row in ipairs(r.sample) do sums[row.price]=(sums[row.price] or 0)+row.quantity;own=own+row.ownerQuantity end
    assert(c.reads==256 and sums[182]==128 and sums[190]==128 and r.quantity==256 and own==1 and r.sample[3].containsAccount)
    assert(r.clientFull and r.freshness=="unverified" and r.attribution=="unverified")
    local d=new();d.app.character.nativeAHActiveTrace={schema=1,report=r,attempt=c.attempt()}
    d.bidsFull=false;d.query();d.advance(2);d.chat={};d.app.nativeAHCommand("show active")
    assert(d.sends==0 and table.concat(d.chat," "):find("2840/0/0/0",1,true))
    print("128 rows: two price tiers 128+128 units, 1 owned, 256 getters; preflight refusal can display previous success")
end
do
    local c=phase(new,"observing")
    local row=tier(12,182,2);row.numOwnerItems=1;row.containsOwnerItem=true;row.totalNumberOfOwners=0
    c.data({row});assert(c.report().sample[1].sellerCount==0)
    print("ownerCount=1, sellerCount=0 accepted as diagnostic; cannot confirm seller coverage")
end
