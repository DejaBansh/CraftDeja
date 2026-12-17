-- SPDX-License-Identifier: MIT
-- Compare a fixed choice and a tie in each mode using the original E runner.
local fp=assert(io.open(arg[0]:gsub("VerifyRules514F.lua","Verify514E.lua"),"rb"))
local code=fp:read("*a");fp:close()
local stop=assert(code:find("local function cases()",1,true))
assert(loadstring(code:sub(1,stop-1)..[=[
local modes={"value","cash","reliable","few","profit"}
local function pick(rows,data,mode,expected)
    local b,_,m=run(1,rows,data,mode)
    assert(b.segments[1].recipe==expected,mode..": "..b.segments[1].recipe.." expected "..expected)
    return b,m.plan
end
for _,mode in ipairs(modes) do
    local x,y=recipe(1,{[11]=1},21),recipe(2,{[12]=1},22)
    local data={[11]=price(10),[12]=price(10),[21]=sale(21,1),[22]=sale(22,1)}
    pick({x,y},data,mode,1);pick({y,x},data,mode,1)
    if mode=="value" then
        data[11]=price(80,1,1)
    elseif mode=="cash" then
        data[12]=price(80,1,1)
    elseif mode=="reliable" then
        x.yellow=1;data[12]=price(80)
    elseif mode=="profit" then
        data[12]=price(80);data[22]=sale(22,100)
    else
        local z=recipe(3,{[13]=1},11,2);z.gray=1;z.green=1;z.yellow=1
        data[13]=price(1);data[11]=price(100)
        assert(run(1,{x,y,z},data,"value").crafts==2)
        pick({z,y,x},data,"few",2)
    end
    if mode~="few" then pick({y,x},data,mode,2) end
    print("choice + tie",mode)
end
local buyer=recipe(1,{[11]=1},21)
for _,t in ipairs({{1,5,5,0},{9,5,20,1},{1,1,20,1}}) do
    local p=price(20,5);p.curve=app.profit.skillCurve({rows={{unitCopper=t[1],quantity=t[2]}}})
    local b,_,m=run(5,{buyer},{[11]=p,[21]=sale(21,1)},"cash")
    assert(b.cash==t[3] and b.lines[11].quote.vendorPacks==t[4])
    assert(m.plan.action=="supply" and m.plan.amount==1 and m.plan.purchase==5)
end
local mixed=price(20,5)
mixed.curve=app.profit.skillCurve({rows={{unitCopper=1,quantity=2}}})
local b,_,m=run(7,{buyer},{[11]=mixed,[21]=sale(21,0)},"cash")
assert(m.plan.reason=="mixed" and b.cash==22 and b.lines[11].quote.auctionQuantity==2)
local maker=recipe(3,{[12]=1},11,3);maker.gray=1;maker.yellow=1;maker.green=1
buyer.ingredients[11]=3
local p=sale(11,2);p.bags=1;p.vendor=price(90).vendor
b,_,m=run(1,{buyer,maker},{[11]=p,[12]=price(3,1,1),[21]=sale(21,5)},"value")
assert(m.plan.intermediate and m.plan.recipe==3 and m.plan.immediate==1)
assert(b.lines[11].owned==1 and b.lines[11].self==2 and b.remaining[11]==1)
assert(b.resale.npcProceeds==7)
local cycle=recipe(4,{[11]=1},12);cycle.gray=1;cycle.yellow=1;cycle.green=1
b,_,m=run(1,{buyer,maker,cycle},{[11]=price(90),[12]=price(3),[21]=sale(21,5)},"value")
assert(m.cycle and m.totalExpansions<=1600)
local gated=recipe(7,{[11]=1},21,1,20)
b,_,m=run(2,{gated},{[11]=price(1,1,2),[21]=sale(21,0)},"cash",nil,19)
assert(m.plan.action=="funds" and m.plan.shortCash==1 and b.learning==20)
b,_,m=run(2,{gated},{[11]=price(1,1,2),[21]=sale(21,0)},"cash",nil,20)
assert(m.plan.action=="learn" and m.plan.due==20)
b,_,m=run(2,{buyer},{[11]=price(1,1,6),[21]=sale(21,0)},"cash",nil,20,1,15)
assert(m.plan.action=="rank" and m.plan.due==15 and b.tuition==15)
buyer.gray=2;buyer.green=2;buyer.yellow=2
b,_,m=run(3,{buyer},{[11]=price(1,1,3),[21]=sale(21,0)},"cash")
assert(not m.complete and m.plan.through==2 and m.plan.immediate==1)
print("PASS bundle, tier, mixed quote, stock, intermediate, cycle, rank, training, partial")
]=],"@rules"))()
