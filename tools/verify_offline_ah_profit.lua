-- SPDX-License-Identifier: MIT
local function load(path) return assert(loadfile(path))() end
local scan = load("tools/NativeAHScanPlan.lua")
local priceBook = load("tools/OfflineAHPriceBook.lua")
local profit = load("tools/OfflineAHProfit.lua")
local render = load("tools/OfflineAHProfitView.lua")
local scenario = load("tools/fixtures/OfflineAHProfitScenario.lua")
local cases = {}
local function case(name, action) cases[#cases+1] = {name,action} end
local function record(id, prices, key, time, market)
    local rows, total = {},0
    for i, level in ipairs(prices) do
        rows[i] = {auctionID=id*100+i,unitCopper=level[1],quantity=level[2],ownerQuantity=0,containsOwner=false,containsAccount=false}
        total = total+level[2]
    end
    return {itemKey=key or id.."/1/0/0",itemID=id,source="simulation",market=market or "test",clientFull=true,
        updatedAt=time or 100,rows=rows,quantity=total}
end
local function recipe(groups, output, minimum, maximum)
    return {id=1, complete=true, learned=true, groups=groups,outputFromClient=output~=nil,
        outputItemID=output,outputMin=minimum or 1,outputMax=maximum or minimum or 1}
end
local function run(r, book, items, vendors, settings, crafts)
    local p = assert(scan.profession({[1]=r},{},{[1]=crafts or 1}))
    local config = {items=items,vendors=vendors or {},market="test",now=150,maxAge=60,
        feeBps=500,feeSource="fixture",depositCopper=0,lostDepositCopper=0}
    for key, value in pairs(settings or {}) do config[key] = value end
    local result = assert(profit.rank(p,book,config))
    return result.rows[1], result.ranked
end
local function item(id)
    return {key=id.."/1/0/0",kind="commodity",tradeable=true}
end
local function group(quantity, ...)
    return {amount=quantity,choices={...}}
end
local function rowsByRecipe(rows)
    local result = {}
    for _, row in ipairs(rows) do result[row.recipeID] = row end
    return result
end

case("complete profession through adapter, ranking and both locales",function()
    local full = assert(scenario(171,2,false))
    local plan, summary, count = full.plan,full.summary,full.metrics
    assert(#plan.recipes+#plan.rejected==195 and #summary.rows==195)
    assert(#summary.ranked==4 and summary.ranked[1].recipeID==2331)
    local mana = summary.ranked[1]
    assert(mana.cost==51 and mana.gross==202 and mana.fee==11 and mana.net==140 and mana.capital==53)
    assert(mana.materials[3371].vendorPacks==1 and mana.materials[3371].vendorQuantity==5)
    assert(count.batches==3 and count.sends==8 and count.more==0 and count.maxCallbackReads<=40)
    for locale, names in pairs({deDE=full.names.de,enUS=full.names.en}) do
        local page = render(summary,locale,names,1)
        local _, separators = page:match("([^\n]+)$"):gsub("\t","")
        local _, lines = page:gsub("\n","")
        assert(separators==7 and lines==26)
        assert(page:find(names[2331],1,true) and page:find(locale=="deDE" and "69,31%" or "69.31%",1,true))
        assert(not render(summary,locale,names,2):find(names[2331],1,true))
    end
    print(("Alchemy: %d recipes, %d sends, %d row reads, max %d/callback"):format(#summary.rows,count.sends,count.reads,count.maxCallbackReads))
end)

case("partial batch keeps prior costs and excludes missing sale",function()
    local partial = assert(scenario(171,2,true))
    assert(partial.metrics.sends==5 and partial.metrics.more==0 and #partial.summary.ranked==0)
    local mana = rowsByRecipe(partial.summary.rows)[2331]
    assert(mana.cost==51 and mana.saleUnit==nil and mana.net==nil and mana.status=="missing_price")
end)

case("unpriced profession still emits every catalogue entry",function()
    local full = assert(scenario(164,1,false))
    assert(#full.summary.rows>100 and #full.summary.ranked==0 and full.metrics.sends==0)
    assert(full.summary.rows[1].cost==nil and full.summary.rows[1].status=="item_data_missing")
end)

case("catalogue rejects only malformed recipes and keeps distinct batch IDs",function()
    local r=recipe({group(3,10,11,11)})
    local p=assert(scan.profession({[1]=r,[2]={id=2},[3]={id=3,complete=true,groups={group(2,10)}}},
        {[10]=true,[11]=true},{[1]=4}))
    assert(#p.rejected==1 and p.rejected[1].recipeID==2 and #p.recipes==2)
    assert(p.recipes[1].groups[1].quantity==12 and p.items[10].required==2)
    assert(table.concat(p.batches[1],",")=="10,11")
end)

case("complete, partial, aged, uncertain and partitioned records",function()
    local book=priceBook.new(6)
    local a=record(1,{{30,3},{10,4}})
    assert(book.put(a))
    a.rows[2].unitCopper=1
    local read=assert(book.get("test","1/1/0/0",150,50))
    assert(read.rows[1].unitCopper==10)
    read.rows[1].unitCopper=0
    assert(book.get("test","1/1/0/0",150,50).rows[1].unitCopper==10)
    local different=record(1,{{1,4}},"1/2/0/0",110,"other")
    assert(book.put(different))
    assert(not book.get("test","1/2/0/0",150,50))
    assert(book.get("other","1/2/0/0",150,50).rows[1].unitCopper==1)
    local _, stale=book.get("test","1/1/0/0",151,50)
    local _, future=book.get("test","1/1/0/0",99,50)
    assert(stale=="stale_price" and future=="future_price")
    local unknown=record(3,{{3,4}}); unknown.market=nil
    assert(book.put(unknown))
    local _, reason=book.get("test","3/1/0/0",150,50)
    assert(reason=="market_unknown")
    local newer=record(1,{{30,1}},nil,110)
    newer.clientFull,newer.quantity=false,5
    assert(book.put(newer))
    local _, partial=book.get("test","1/1/0/0",150,60)
    assert(partial=="partial_price" and not book.put(record(1,{{10,2}},nil,105)))
    assert(book.prune(111)==0)
end)

case("protect quantities, identity, ownership, scope and capacity",function()
    local book=priceBook.new(2)
    local other=record(1,{{2,1},{5,1}})
    other.rows[1].containsAccount=true
    assert(book.put(other) and #book.get("test","1/1/0/0",100,1).rows==1)
    local bad=record(1,{{5,1}},"2/1/0/0",101)
    assert(not book.put(bad) and not book.put(record(1,{{5,1}},"1/01/0/0",101)))
    bad=record(1,{{5,1},{5,1}},nil,101)
    bad.rows[2].auctionID=bad.rows[1].auctionID
    assert(not book.put(bad))
    bad=record(1,{{5,1}},nil,101); bad.quantity=2
    assert(not book.put(bad))
    bad=record(1,{{5,1}},nil,101); bad.rows[1].ownerQuantity=1
    assert(not book.put(bad))
    local ghost=record(1,{{1,1}},nil,105);ghost.source="offline_diagnostic"
    local ok, conflict=book.put(ghost)
    assert(not ok and conflict=="source_conflict")
    ghost=record(2,{{1,1}});ghost.source="offline_diagnostic"
    assert(book.put(ghost))
    local _, diagnostic=book.get("test","2/1/0/0",150,60)
    local _, capacity=book.put(record(3,{{1,1}}))
    assert(diagnostic=="diagnostic_only" and capacity=="capacity")
end)

case("exact staircase cost, fixed output, assumed fee and deposit",function()
    local book=priceBook.new(5)
    assert(book.put(record(1,{{2000,70},{1000,5},{1500,25}})))
    assert(book.put(record(2,{{30000,10}})))
    local row=run(recipe({group(100,1)},2,10),book,{[1]=item(1),[2]=item(2)},nil,
        {depositCopper=1000,lostDepositCopper=300})
    assert(row.cost==182500 and row.gross==300000 and row.fee==15000 and row.capital==183500 and row.net==102200)
    assert(row.margin==102200/300000 and row.outputQuantity==10 and row.availability=="available")
end)

case("shared stock across choice groups, no greedy double use",function()
    local book=priceBook.new(3)
    assert(book.put(record(1,{{1,2}})) and book.put(record(2,{{4,10}})) and book.put(record(3,{{10,10}})))
    local row=run(recipe({group(2,1,2),group(2,1,3)}),book,{[1]=item(1),[2]=item(2),[3]=item(3)})
    assert(row.cost==10 and row.materials[1].auctionQuantity==2 and row.materials[2].auctionQuantity==2)
end)

case("different crafts can use different alternatives without splitting a craft",function()
    local book=priceBook.new(3)
    assert(book.put(record(1,{{2,3}})) and book.put(record(2,{{3,2}})))
    local row=run(recipe({group(2,1,2)}),book,{[1]=item(1),[2]=item(2)},nil,nil,2)
    assert(row.cost==10 and row.materials[1].auctionQuantity==2 and row.materials[2].auctionQuantity==2)
    row=run(recipe({group(4,1,2)}),book,{[1]=item(1),[2]=item(2)})
    assert(row.cost==nil and row.status=="insufficient_stock")
end)

case("whole vendor bundles plus the cheapest available AH units",function()
    local book=priceBook.new(3)
    assert(book.put(record(1,{{1,2},{10,15}})))
    local row=run(recipe({group(10,1)}),book,{[1]=item(1)},
        {[1]={packQuantity=4,packCopper=16,updatedAt=100,stockPacks=2}})
    assert(row.cost==34 and row.materials[1].vendorPacks==2 and row.materials[1].auctionQuantity==2)
    local unknown=run(recipe({group(6,2)}),book,{[2]={kind="vendor"}},
        {[2]={packQuantity=5,packCopper=17,updatedAt=100,stockPacks=1}})
    assert(unknown.cost==nil and unknown.status=="insufficient_stock" and unknown.availability=="insufficient")
end)

case("vendor optimization matches exhaustive pack enumeration",function()
    local book=priceBook.new(4)
    assert(book.put(record(1,{{2,4},{7,7},{13,12}})))
    for demand=1,30 do
        for _, step in ipairs({1,3,7}) do
            for _, price in ipairs({3,17,45}) do
                local actual=run(recipe({group(demand,1)}),book,{[1]=item(1)},
                    {[1]={packQuantity=step,packCopper=price,stockPacks=4,updatedAt=100}})
                local expected
                for packs=0,4 do
                    local need=math.max(0,demand-packs*step)
                    if need<=23 then
                        local cost=packs*price+2*math.min(need,4)+7*math.min(7,math.max(0,need-4))+13*math.max(0,need-11)
                        expected=math.min(expected or cost,cost)
                    end
                end
                assert(actual.cost==expected,("pack %d x %d demand %d"):format(step,price,demand))
            end
        end
    end
end)

case("missing sources and unsupported sales stay explicit",function()
    local book=priceBook.new(3)
    assert(book.put(record(1,{{5,3}})) and book.put(record(2,{{100,3}})))
    local items={[1]=item(1),[2]=item(2)}
    local row=run(recipe({group(2,1,99)},2),book,items)
    assert(row.status=="profitable" and row.quality=="priced_options_only")
    row=run(recipe({group(4,1)},2),book,items)
    assert(row.status=="insufficient_stock" and row.cost==nil)
    row=run(recipe({group(2,1)},2,1,2),book,items)
    assert(row.status=="variable_yield" and row.net==nil)
    row=run(recipe({group(2,1)},3),book,items)
    assert(row.status=="unsupported_output" and row.net==nil)
    items[2].key=items[1].key
    row=run(recipe({group(2,1)},2),book,items)
    assert(row.status=="item_key_unknown" and row.net==nil)
    items[2]=item(2);items[2].tradeable=false
    row=run(recipe({group(2,1)},2),book,items)
    assert(row.status=="tradeability_unknown" and row.net==nil)
end)

case("unlearned and loss scenarios stay out of ranking",function()
    local book=priceBook.new(2)
    assert(book.put(record(1,{{10,4}})) and book.put(record(2,{{12,4}})))
    local r=recipe({group(1,1)},2)
    local items={[1]=item(1),[2]=item(2)}
    r.learned=false
    local row,ranked=run(r,book,items)
    assert(row.status=="learned_unconfirmed" and #ranked==0)
    r.learned=true
    row,ranked=run(r,book,items,nil,{feeBps=10000})
    assert(row.status=="not_profitable" and row.net==-10 and #ranked==0)
end)

case("large alternative sets give a bounded explicit result",function()
    local groups={}
    for i=1,16 do groups[i]=group(1,1,2) end
    local book=priceBook.new(2)
    assert(book.put(record(1,{{1,20}})) and book.put(record(2,{{2,20}})))
    local row=run(recipe(groups),book,{[1]=item(1),[2]=item(2)})
    assert(row.status=="search_limit" and row.cost==nil)
end)

local fails=0
for _, entry in ipairs(cases) do
    local ok, err=pcall(entry[2])
    if not ok then fails=fails+1 end
    print((ok and "PASS " or "FAIL ")..entry[1]..(ok and "" or " | "..tostring(err)))
end
print(("%d passed, %d failed (%d cases)"):format(#cases-fails,fails,#cases))
assert(fails==0)
