-- SPDX-License-Identifier: MIT
-- Compare the independent ranking entry point on identical input and measure a joint order.
local function load(path) return assert(loadfile(path))() end
local scan=load("tools/NativeAHScanPlan.lua")
local old=load(assert(arg[1],"previous profit module path required"))
local current=load("tools/OfflineAHProfit.lua")
local book=load("tools/OfflineAHPriceBook.lua").new(32)
local settings={items={},vendors={},market="benchmark",now=110,maxAge=60,
    feeBps=0,feeSource="simulation",depositCopper=0,lostDepositCopper=0}
for id=1,12 do
    local key=id.."/1/0/0"
    settings.items[id]={key=key,kind="commodity",tradeable=true}
    assert(book.put({itemID=id,itemKey=key,source="simulation",market="benchmark",updatedAt=100,
        clientFull=true,quantity=3000,rows={
            {auctionID=id*2,unitCopper=id,quantity=1000,ownerQuantity=0,containsOwner=false,containsAccount=false},
            {auctionID=id*2+1,unitCopper=id+10,quantity=2000,ownerQuantity=0,containsOwner=false,containsAccount=false},
        }}))
end
local recipes, selection, quantities = {},{},{}
for id=1,320 do
    local a,b = (id%4)*3+1,(id%4)*3+2
    recipes[id]={id=id,complete=true,groups={
        {amount=1,choices={a,b}},
        {amount=2,choices={a+2,b}},
    }}
    quantities[id]=8
    selection[id]={recipeID=id,crafts=8}
end
local list=assert(scan.profession(recipes,{},quantities))
local order=assert(scan.order(recipes,selection,{}))
local function measure(label,action)
    action()
    collectgarbage()
    local before,peak=collectgarbage("count"),0
    local times={}
    for run=1,15 do
        local start=os.clock()
        local result=action()
        times[run]=(os.clock()-start)*1000
        assert(result)
        peak=math.max(peak,collectgarbage("count"))
    end
    collectgarbage()
    table.sort(times)
    print(("%s | median=%.3f ms max=%.3f ms heap_before=%.2f observed_peak=%.2f after_gc=%.2f KiB")
        :format(label,times[8],times[#times],before,peak,collectgarbage("count")))
end
measure("baseline rank 320 x 8",function()return old.rank(list,book,settings)end)
measure("candidate rank 320 x 8",function()return current.rank(list,book,settings)end)
measure("joint order 320 x 8",function()
    local r=assert(current.order(order,book,settings))
    assert(r.availability=="available" and r.optimality=="bounded_candidate")
    return r
end)
