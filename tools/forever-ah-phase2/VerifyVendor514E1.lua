-- SPDX-License-Identifier: MIT
-- 71427 non-equipped stack and unit price reproduced from a passive observation.
-- The surrounding item metadata and all other prices are test inputs.
local app={}
GetBuildInfo=function()return "1.60.1","71427","",16001 end
assert(loadfile(arg[1].."/Market.lua"))("Model",app)
assert(loadfile(arg[1].."/SkillResale.lua"))("Model",app)
local R=app.skillResale
local visit={kind="vendor",owner="model",npc=3348,at=900,build="71427",scope="local"}
local src={at=1000,build="71427",scope="local",access={owner="model",visit=visit}}
local slot="INVTYPE_NON_EQUIP_IGNORE"
local cached,id,stack,price,bind=true,5997,20,5,0
local link,throws
C_Item={IsItemDataCachedByID=function()return cached end,GetItemInfo=function()
    if throws then error("model") end
    return "Model",link or "|cffffffff|Hitem:"..id.."::::::::12:::::::|h[Model]|h|r",
        1,5,1,"Consumable","Elixir",stack,slot,1,price,0,0,bind,0,nil,false,""
end}
local v=R.vendor(5997,src)
print("A 5997 20",slot,5,0,"observed",v and v.unit)
assert(v and v.available and v.unit==5,"A: valid Forever vendor price rejected")

local function check(reason)
    local q,why=R.vendor(5997,src)
    assert(why==reason and (q and q.available or false)==(reason=="accepted"),tostring(why).." vs "..reason)
    return q
end
slot="";check("accepted")
slot="INVTYPE_HEAD";check("unsupported_equip_location")
slot="INVTYPE_OTHER";check("unsupported_equip_location")
slot=nil;check("unsupported_equip_location")
slot="INVTYPE_NON_EQUIP_IGNORE"
cached=false;check("item_cache_missing")
cached=1;check("item_cache_invalid")
cached=true;check("accepted")
throws=true;check("item_info_unavailable");throws=false
price=0;assert(check("accepted").unit==0)
price=nil;check("missing_vendor_price")
for _,bad in ipairs({-1,1.5,"5",false,math.huge}) do price=bad;check("invalid_vendor_price") end
price=5;stack=1;check("invalid_stack");stack=20
id=123;check("item_link_mismatch");id=5997
assert(select(2,R.vendor(0,src))=="invalid_item")
link="|cnIQ1:|Hitem:5997::::::::12|h[Test]|h|r";check("accepted")
link="item:59970";check("item_link_mismatch")
link="item:5997:12";check("variant_conflict")
link="item:5997:::::::::::2";check("variant_conflict");link=nil
bind=1;check("unsupported_binding")
bind=nil;check("unsupported_binding");bind=0
src.build="71346";check("unsupported_build");src.build="71427"
visit.at=399;check("vendor_stale");visit.at=1001;check("vendor_stale");visit.at=900
src.scope="other";check("vendor_market_mismatch");src.scope="local"
src.marketReason="market_conflict";visit.marketReason=src.marketReason;check("vendor_market_mismatch")
src.marketReason=nil;visit.marketReason=nil
src.access.owner=nil;check("vendor_owner_mismatch");src.access.owner="model"
src.access.visit=nil;assert(check("vendor_closed").unit==5);src.access.visit=visit
local m={context={build="71427"},at=1000,prices={},mode="profit",money=50}
for _,why in ipairs({"variant","multi_price_unknown"}) do
    local x={npc=v,reason=why}
    R.prepare(x,id,m,src)
    assert(x.npcStatus=="variant_conflict" and not x.floor)
end
for _,material in ipairs({765,2447,3371}) do
    id=material;price=2 -- synthetic
    local p={npc=R.vendor(id,src)}
    R.prepare(p,id,m,src)
    local low,bound=R.basis(p,6,1,nil,4)
    assert(low==16 and bound)
    assert(R.basis(p,6,1,18,4)==18)
    assert(R.basis(p,6,1,10,4)==16)
end
local p={npc=v,bags=16,holdOutput=2,reason="overview_missing_or_stale"}
R.prepare(p,5997,m,src)
m.prices[5997]=p
local q={cash=20,capital=20,ticks=200,unknown=true}
R.close(m,q,{stock={[5997]=5},used={[5997]=2}},true)
local row=q.resale.rows[5997]
assert(row.produced==7 and row.used==2 and row.held==2 and row.free==3 and row.npc==3)
assert(q.capital==20 and q.resale.net==15 and q.resale.open and not q.resale.cost)
print("PASS API guards, zero vs missing, visit and market, variants, floor vs depth, consumed, held and pre-existing inventory")
