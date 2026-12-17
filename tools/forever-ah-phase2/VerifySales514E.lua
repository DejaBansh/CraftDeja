-- SPDX-License-Identifier: MIT
-- Only generated fixtures. Never pass a game SavedVariables file here.
local root,mode,dir=unpack(arg)
local app={}
assert(loadfile(root.."/SkillSales.lua"))("Model",app)
local S=app.skillSales
local function open(db,who,market,build)
    return assert(S.open(db,who or "model",market or "M",build or "71427"))
end
local function post(b,id,status,data)
    local e=data or {}
    e.id=id;e.at=b.seq+1;e.seq=e.at
    e.verified=true;e.origin=true;e.item=111;e.qty=10;e.status=status
    local ok,why=S.receipt(b,e)
    assert(ok,why);assert(not S.receipt(b,e))
end
local function encode(t)
    if type(t)=="string" then return ("%q"):format(t) end
    if type(t)~="table" then return tostring(t) end
    local a={}
    for k,v in pairs(t) do a[#a+1]="["..encode(k).."]="..encode(v) end
    return "{"..table.concat(a,",").."}"
end
if mode then
    local path=dir.."/sales-model-514e.lua"
    local db
    if mode=="create" then
        db={attempts={7},goal=85,levelPreference="profit"}
        local b=open(db)
        post(b,"s","listed",{deposit=0})
        post(b,"s","pending",{sold=10,gross=1000,cut=50,refund=0})
        assert(S.summary(b).due==950 and b.cash==0)
        S.observe(b,55,"active",4,111,3,200)
    else
        local f=assert(loadfile(path));setfenv(f,{});db=f()
        local b=open(db)
        if mode=="reload" then post(b,"s","collected",{cash=950})
        else
            assert(mode=="again" and not S.receipt(b,{seq=3,verified=true,origin=true,at=3,id="s",item=111,qty=10,status="collected",cash=950}))
        end
        assert(b.cash==950 and b.net==950 and S.summary(b).due==0 and b.pending.ah55)
        assert(open(db,"other").cash==0 and open(db,nil,"other").cash==0 and open(db,nil,nil,"later").cash==0)
    end
    assert(db.attempts[1]==7 and db.goal==85 and db.levelPreference=="profit")
    local f=assert(io.open(path,"wb"));f:write("return ",encode(db));f:close()
    print("S | PASS separate process",mode,open(db).cash)
    return
end
local start=os.clock()
local report={}
local testDB={}
local b=open(testDB)
app.resolveMarket=function() return "M" end
app.skillSession={write=function(k,row)
    assert(k=="sales" and not row:find("PRIVATE"))
    report[#report+1]=row
end}
CraftDejaForeverAHPhaseFivePrices={}
CraftDejaForeverAHPhaseFiveTests=testDB
UnitGUID=function() return "model" end
GetBuildInfo=function()return "test","71427" end
local stamp=1
GetServerTime=function() return stamp end
local registered,dispatch={},nil
function CreateFrame()
    assert(not dispatch)
    return {RegisterEvent=function(_,ev) assert(not registered[ev]);registered[ev]=true end,
        SetScript=function(_,ev,f)assert(ev=="OnEvent");dispatch=f end}
end
S.install();S.install()
local function fire(ev,id)
    if registered[ev] then dispatch(nil,ev,id) end
end
local qty,gold=25,0
GetMoney=function()return gold end
C_Item={GetItemCount=function()return qty end}
local owned
C_AuctionHouse={GetNumOwnedAuctions=function()return 1 end,GetOwnedAuctionInfo=function()return owned end}
GetNumBuybackItems=function()return 1 end
GetBuybackItemInfo=function()return "PRIVATE",2,50,5 end
GetBuybackItemLink=function()return "item:111" end
InboxFrame={openMailID=1}
GetInboxInvoiceInfo=function()return "seller","PRIVATE","PRIVATE",0,1000,0,50,1,0,0,10 end
local function cycle(i)
    stamp=stamp+1
    local x=i%10
    local db={}
    local l=open(db)
    if x==0 then
        post(l,"one","npc",{gross=10+i})
        post(l,"two","npc",{gross=10+i})
        assert(l.net==(10+i)*2)
    elseif x==1 then
        post(l,"a","listed",{deposit=i})
        post(l,"a","pending",{sold=10,gross=i*100,cut=i*5,refund=i})
        assert(l.cash==0 and S.summary(l).due==i*96)
        post(open(db),"a","collected",{cash=i*96})
        assert(l.net==i*95 and S.summary(l).history[111].net==l.net)
    elseif x==2 or x==3 then
        post(l,"a","listed",{deposit=i})
        post(l,"a",x==2 and "expired" or "cancelled",{sold=0,gross=0,cut=0,refund=0})
        assert(l.pending.a and l.net==0)
        post(l,"a","returned",{returned=10});assert(l.net==-i)
    elseif x==4 then
        post(l,"a","listed",{deposit=i})
        post(l,"a","partial",{sold=3,gross=30,cut=1,refund=1})
        post(l,"a","expired",{sold=4,gross=40,cut=2,refund=2})
        post(l,"a","returned",{returned=6})
        post(l,"a","collected",{cash=40})
        assert(l.net==40-i and l.closed[1].returned==6)
    elseif x==5 then
        assert(not S.receipt(l,{origin=false,verified=true,item=111,qty=3,seq=1,status="npc",id="a",at=i,gross=i}))
        qty=20;gold=500+i;fire("BAG_UPDATE_DELAYED");fire("PLAYER_MONEY")
        fire("MERCHANT_SHOW");local n=#report;fire("MERCHANT_UPDATE");assert(n==#report);fire("MERCHANT_CLOSED")
    elseif x==6 then
        fire("AUCTION_HOUSE_AUCTION_CREATED",i)
        owned={itemKey={itemID=111,itemLevel=1,itemSuffix=0,battlePetSpeciesID=0},status=0,auctionID=i,quantity=10,buyoutAmount=i+100}
        fire("OWNED_AUCTIONS_UPDATED");fire("OWNED_AUCTIONS_UPDATED")
        assert(b.pending["ah"..i].status=="active")
        owned.status=1;fire("OWNED_AUCTIONS_UPDATED")
        assert(b.pending["ah"..i].status=="sold")
        fire("AUCTION_CANCELED",i)
        assert(b.pending["ah"..i].status=="sold")
        fire("MAIL_SHOW");fire("MAIL_INBOX_UPDATE");fire("MAIL_CLOSED")
    elseif x==7 then
        fire("AUCTION_HOUSE_AUCTION_CREATED",i);fire("AUCTION_HOUSE_AUCTIONS_EXPIRED",i)
        fire("AUCTION_HOUSE_AUCTION_CREATED",i)
        assert(not b.pending["ah"..i])
    elseif x==8 then
        assert(S.observe(l,i,"active",i,111,5,50,"A"))
        assert(not S.observe(l,i,"active",i,111,5,50,"B"))
        post(l,"a","listed",{deposit=i})
        l.pending.a.deposit="broken"
        assert(not S.open(db,"model","M","71427"))
        assert(not S.open({saleHistory={schema=2}},"model","M","71427"))
    else
        post(l,"a","listed",{deposit=i})
        assert(not S.receipt(l,{id="a",status="pending",item=111,qty=10,at=i,seq=2,verified=true,origin=true,sold=10,gross=100}))
        assert(open(db).pending.a.status=="listed" and l.cash==0)
    end
    assert(b.seq==0 and b.net==0 and b.cash==0)
end
collectgarbage()
local before=gcinfo()
for i=1,600 do cycle(i) end
assert(#report>300 and S.snapshot().sold==60 and S.snapshot().pending==60)
for i=1,4 do assert(S.observe(b,i+2000,"active",stamp)) end
assert(not S.observe(b,3000,"active",stamp) and S.summary(b).pending==64)
for i=1,200 do post(b,"r"..i,"npc",{gross=1}) end
assert(#open(testDB).closed==128 and b.rotated==132 and b.cash==200)
local size=#encode(testDB)
local temp=gcinfo();collectgarbage()
print("T | PASS 600 synthetic sales lifecycles i=1..600, 10 families, no cash from gold, bags, status or mail")
print("seconds incl assertions",os.clock()-start,"max book bytes",size,"KiB before temp postGC incl harness",before,temp,gcinfo())
