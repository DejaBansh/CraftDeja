-- SPDX-License-Identifier: MIT
local function load(path) return assert(loadfile(path))() end
local scan=load("tools/NativeAHScanPlan.lua")
local profit=load(arg[1] or "tools/OfflineAHProfit.lua")
local bookFactory=load("tools/OfflineAHPriceBook.lua")
local _,render=load("tools/OfflineAHProfitView.lua")
local scenario=load("tools/fixtures/OfflineAHProfitScenario.lua")
local function group(n,...)
    return {amount=n,choices={...}}
end
local function recipe(id,output,...)
    return {id=id,groups={...},complete=true,learned=true,outputFromClient=output~=nil,
        outputItemID=output,outputMin=1,outputMax=1}
end
local function fixtures()
    local book=bookFactory.new(50)
    local settings={items={},vendors={},market="job",now=150,maxAge=60,
        feeBps=0,feeSource="simulation",depositCopper=0,lostDepositCopper=0}
    local function put(id,...)
        local rows,total={},0
        for i,level in ipairs({...}) do
            rows[i]={auctionID=id*100+i,unitCopper=level[1],quantity=level[2],ownerQuantity=0,containsOwner=false,containsAccount=false}
            total=total+level[2]
        end
        local key=id.."/1/0/0"
        settings.items[id]={key=key,kind="commodity",tradeable=true}
        assert(book.put({itemID=id,itemKey=key,source="simulation",market="job",updatedAt=100,
            clientFull=true,quantity=total,rows=rows}))
    end
    return book,settings,put
end
local function selection(...)
    local result={}
    for i,amount in ipairs({...}) do result[i]={recipeID=i,crafts=amount} end
    return result
end
local function cases()
    local book,settings,put=fixtures()
    put(11,{1,1},{100,1})
    put(21,{50,3})
    put(22,{50,3})
    return book,settings,{[1]=recipe(1,21,group(1,11)),[2]=recipe(2,22,group(1,11))}
end
local function shortage()
    local book,settings,put=fixtures()
    put(11,{3,2})
    settings.vendors[11]={packQuantity=5,packCopper=10,stockPacks=1,updatedAt=100}
    return book,settings,{[1]=recipe(1,nil,group(4,11)),[2]=recipe(2,nil,group(4,11))}
end
local function mana()
    local book,settings,put=fixtures()
    put(2447,{6,2})
    put(785,{11,2})
    settings.vendors[3371]={packQuantity=5,packCopper=17,unlimited=true,updatedAt=100}
    settings.items[3371]={kind="vendor"}
    settings.items[2455]={key="2455/1/0/0",kind="commodity",tradeable=true}
    settings.depositCopper=2
    return book,settings,{[1]=recipe(1,2455,group(1,2447),group(1,785),group(1,3371))}
end

if arg[1] then
    local book,settings,recipes=cases()
    local rank=assert(profit.rank(assert(scan.profession(recipes,{})),book,settings))
    assert(rank.ranked[1].net==49 and rank.ranked[2].net==49 and not profit.order)
    print("RED shared tiers: each 49, missing combined calculation")
    book,settings,recipes=shortage()
    rank=assert(profit.rank(assert(scan.profession(recipes,{})),book,settings))
    assert(rank.rows[1].availability=="available" and rank.rows[2].availability=="available" and not profit.order)
    print("RED shared scarcity: both four-unit lines available independently, no combined shortage")
    book,settings,recipes=cases()
    settings.feeBps=nil
    local missing,reason=profit.rank(assert(scan.profession(recipes,{})),book,settings)
    assert(not missing and reason=="invalid_settings")
    print("RED unknown fee: invalid_settings")
    book,settings,recipes=mana()
    rank=assert(profit.rank(assert(scan.profession(recipes,{},{[1]=2})),book,settings))
    assert(rank.rows[1].cost==51 and not rank.rows[1].capital and not rank.rows[1].net)
    print("RED mana partial: cost 51, absent capital")
    return
end

local function order(book,settings,recipes,chosen)
    return assert(profit.order(assert(scan.order(recipes,chosen,{})),book,settings))
end
local tests={}
local function test(name,call)
    tests[#tests+1]={name,call}
end
test("original shared tiers: 101 spent, 100 gross, -1 profit",function()
    local book,settings,recipes=cases()
    local result=order(book,settings,recipes,selection(1,1))
    local line=result.purchaseLines[11]
    assert(result.cost==101 and result.capital==101 and result.gross==100 and result.net==-1)
    assert(line.quantity==2 and #line.auctionTiers==2 and line.auctionTiers[2].unitCopper==100)
    assert(result.status=="order_loss" and result.optimality=="optimal")
    local orientation=profit.rank(assert(scan.profession(recipes,{})),book,settings)
    assert(orientation.ranked[1].net==49 and orientation.ranked[2].net==49)
    assert(render(result,"deDE",{}):find("Gesamtauftrag ist unrentabel",1,true))
    assert(render(result,"enUS",{}):find("combined order makes a loss",1,true))
end)
test("original shortage: vendor five plus AH two leaves one missing",function()
    local book,settings,recipes=shortage()
    local r=order(book,settings,recipes,selection(1,1))
    local line=r.purchaseLines[11]
    assert(r.availability=="insufficient" and r.stockShortage==1 and not r.cost and not r.capital)
    assert(line.quantity==8 and line.quote.vendorPacks==1 and line.quote.auctionQuantity==2 and r.knownPayment==16)
end)
test("unknown fee preserves both gross and acquisition",function()
    local book,settings,recipes=cases()
    settings.feeBps=nil
    local rank=assert(profit.rank(assert(scan.profession(recipes,{})),book,settings))
    assert(rank.rows[1].cost==1 and rank.rows[1].gross==50 and rank.rows[1].capital==1)
    assert(rank.rows[1].net==nil and rank.rows[1].status=="fee_unknown" and #rank.ranked==0)
    local r=order(book,settings,recipes,selection(1,1))
    assert(r.cost==101 and r.gross==100 and r.capital==101 and r.fee==nil and r.net==nil and r.margin==nil)
    settings.depositCopper=nil
    r=order(book,settings,recipes,selection(1,1))
    assert(r.capital==nil and r.cost==101 and r.gross==100)
end)
test("original mana partial: cost 51, deposit 2, capital 53",function()
    local book,settings,recipes=mana()
    local rank=assert(profit.rank(assert(scan.profession(recipes,{},{[1]=2})),book,settings))
    local r=rank.rows[1]
    assert(r.cost==51 and r.capital==53 and r.deposit==2 and r.net==nil and r.margin==nil)
    r=order(book,settings,recipes,selection(2))
    assert(r.cost==51 and r.capital==53 and r.gross==nil and r.net==nil and r.margin==nil)
    assert(math.abs(r.consumedCopper-40.8)<1e-8 and r.purchaseLines[3371].quote.vendorRemainder==3)
end)
test("reuse leftover units and price economic use separately",function()
    local book,settings,put=fixtures()
    put(21,{50,10})
    settings.vendors[11]={packQuantity=5,packCopper=50,stockPacks=1,updatedAt=100}
    local two = {[1]=recipe(1,21,group(1,11)),[2]=recipe(2,21,group(1,11))}
    local r=order(book,settings,two,selection(1,3))
    assert(r.cost==50 and r.consumedCopper==40 and r.purchaseLines[11].quote.vendorRemainder==1 and r.capital==50)
    assert(r.net==150 and r.economicNet==160 and r.purchaseLines[11].quote.vendorPacks==1)
end)
test("feasible alternative assignments do not split individual crafts",function()
    local book,settings,put=fixtures()
    put(11,{1,3})
    put(12,{4,2})
    local r=order(book,settings,{[1]=recipe(1,nil,group(2,11,12)),[2]=recipe(2,nil,group(1,11))},selection(2,1))
    local witness=r.assignments[1]
    assert(r.cost==11 and r.purchaseLines[11].quantity==3 and r.purchaseLines[12].quantity==2)
    assert(witness.byItem[11]==1 and witness.byItem[12]==1 and witness.crafts==2)
end)
test("known sales and fees survive unproved ingredients",function()
    local book,settings,put=fixtures()
    put(21,{100,5})
    local r=order(book,settings,{[1]=recipe(1,21,group(5,11))},selection(3))
    assert(r.gross==300 and r.fee==0 and r.cost==nil and r.net==nil and r.availability=="unproved")
    assert(r.purchaseLines[11].shortage==15 and r.purchaseLines[11].reason=="item_data_missing")
end)
test("unknown deposit-loss is separate from known capital",function()
    local book,settings,recipes=cases()
    settings.depositCopper=4
    settings.lostDepositCopper=nil
    local r=order(book,settings,recipes,selection(1,1))
    assert(r.cost==101 and r.capital==109 and r.deposit==8 and r.net==nil and r.status=="deposit_loss_unknown")
    settings.depositCopper=nil
    settings.lostDepositCopper=0
    r=order(book,settings,recipes,selection(1,1))
    assert(r.capital==nil and r.net==-1 and r.deposit==nil)
end)
test("real Tailoring and First Aid catalogue orders",function()
    local tailor=assert(scenario(197,1,false,nil,{selection={{recipeID=2385,crafts=3},{recipeID=2386,crafts=2}}}))
    assert(tailor.order.cost==221 and tailor.order.net==249 and tailor.metrics.sends==4 and tailor.metrics.more==0)
    local firstAid=assert(scenario(129,1,false,nil,{selection={{recipeID=3275,crafts=8},{recipeID=3276,crafts=12}}}))
    assert(firstAid.order.purchaseLines[2589].quantity==32 and firstAid.order.cost==575 and firstAid.metrics.sends==3)
    assert(firstAid.order.capital==579 and #firstAid.order.sales==2)
    assert(render(tailor.order,"deDE",tailor.names.de):find("Braune Leinenweste",1,true))
end)
test("blocked batch keeps earlier confirmed materials and no successor",function()
    local partial=assert(scenario(171,2,true,nil,{cleanupFailure=true}))
    assert(partial.metrics.sends==5 and partial.metrics.cleanupStatus=="failed")
    for _, row in ipairs(partial.summary.rows) do
        if row.recipeID==2331 then assert(row.cost==51 and row.capital==53 and row.net==nil);return end
    end
    error("missing mana recipe")
end)
test("changing order quantities and invalid selections",function()
    local book,settings,recipes=cases()
    assert(not scan.order(recipes,{{recipeID=1,crafts=1},{recipeID=1,crafts=1}},{}))
    assert(not scan.order(recipes,{{recipeID=1,crafts=0}},{}))
    assert(not scan.order(recipes,{{recipeID=999,crafts=2}},{}))
    assert(order(book,settings,recipes,selection(1,1)).cost==101)
    assert(order(book,settings,recipes,selection(1,2)).stockShortage==1)
end)
test("large repeated alternatives converge to a feasible bounded candidate",function()
    local book,settings,put=fixtures()
    put(11,{1,6000})
    put(12,{3,6000})
    local recipes,chosen={},{}
    for id=1,320 do
        recipes[id]=recipe(id,nil,group(2,11,12))
        chosen[id]={recipeID=id,crafts=10}
    end
    local r=order(book,settings,recipes,chosen)
    assert(r.optimality=="bounded_candidate" and r.cost==7200 and r.availability=="available")
    assert(r.purchaseLines[11].quantity==6000 and r.purchaseLines[12].quantity==400)
    assert(r.assignments[1].byItem[11]==3000 and r.assignments[1].byItem[12]==200)
end)

test("joint alternatives agree with an exhaustive small-order oracle",function()
    for stock=1,6 do
        for first=1,3 do
            for second=1,3 do
                local book,settings,put=fixtures()
                put(11,{1,stock});put(12,{4,2});put(13,{7,6})
                local r=order(book,settings,
                    {[1]=recipe(1,nil,group(1,11,12)),[2]=recipe(2,nil,group(2,11,13))},selection(first,second))
                local expected
                for a=0,first do
                    for b=0,second do
                        if a+b*2<=stock and first-a<=2 and (second-b)*2<=6 then
                            local cost=a+b*2+(first-a)*4+(second-b)*14
                            expected=math.min(expected or cost,cost)
                        end
                    end
                end
                assert(r.cost==expected)
                if expected then assert(r.optimality=="optimal" and r.availability=="available") end
            end
        end
    end
end)

test("bounded loss describes only the material selection in both languages",function()
    local book,settings,put=fixtures()
    put(11,{1,24},{100,6});put(12,{10,30});put(13,{20,30});put(14,{30,30});put(21,{3,30})
    local r=order(book,settings,{recipe(1,21,group(1,11,12,13,14))},selection(30))
    assert(r.cost==273 and r.gross==90 and r.net==-183 and r.status=="selection_loss")
    local alternative=order(book,settings,{recipe(1,21,group(1,11)),recipe(2,21,group(1,12))},selection(24,6))
    assert(alternative.cost==84 and alternative.net==6)
    assert(render(r,"deDE",{}):find("Eine günstigere Kombination ist möglicherweise verfügbar.",1,true))
    assert(render(r,"enUS",{}):find("A cheaper combination may be available.",1,true))
    assert(not render(r,"deDE",{}):find("Gesamtauftrag ist unrentabel",1,true))
    assert(not render(r,"enUS",{}):find("combined order makes a loss",1,true))
end)
test("sales can determine oldest price and visible subtotals",function()
    local book,settings,put=fixtures()
    put(21,{50,5})
    settings.vendors[11]={packQuantity=1,packCopper=10,stockPacks=10,updatedAt=145}
    local r=order(book,settings,{recipe(1,21,group(1,11)),recipe(2,nil,group(1,11))},selection(1,1))
    assert(r.updatedAt==100 and r.gross==nil and r.knownGross==50 and r.fee==nil and r.knownFee==0)
    local en=render(r,"enUS",{})
    local de=render(r,"deDE",{})
    assert(en:find("Known gross revenue subtotal\t50",1,true) and en:find("Known AH fee subtotal\t0",1,true))
    assert(de:find("Bekannter Brutto-Teilerlös\t50",1,true) and de:find("Bekannte AH-Gebührenteilsumme\t0",1,true))
end)

local failures=0
for _, entry in ipairs(tests) do
    local passed, err=pcall(entry[2])
    if not passed then failures=failures+1 end
    print((passed and "PASS " or "FAIL ")..entry[1]..(passed and "" or " | "..tostring(err)))
end
print(("%d passed, %d failed (%d cases)"):format(#tests-failures,failures,#tests))
assert(failures==0)
