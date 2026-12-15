-- SPDX-License-Identifier: MIT
local function load(path) return assert(loadfile(path))() end
local scan=load("tools/NativeAHScanPlan.lua")
local app={}
assert(loadfile("src/NativeAHProbe.lua"))("CraftDeja",app)
local queue=load("tools/NativeAHQueue.lua")
local adapter=load("tools/ForeverAHAdapter.lua")
local _,base=load("tools/fixtures/NativeAHQueueScenarios.lua")(app,queue,load("tools/fixtures/NativeAHQueueLive.lua"))
local _,setup=load("tools/fixtures/ForeverAHAdapterScenarios.lua")(app,
    function(a,p) return adapter(a,queue,p) end,base,load("tools/fixtures/ForeverAHTraces.lua"))
local function recipe(id,groups)
    return {id=id,complete=true,groups=groups}
end
local copper=recipe(1,{{amount=2,choices={2770}},{amount=3,choices={2589,2840,2840}}})
copper.outputFromClient,copper.outputItemID,copper.outputMin,copper.outputMax=true,2840,1,2
local second=recipe(2,{{amount=4,choices={2770}},{amount=1,choices={9999}}})
local eligible={[2770]=true,[2589]=true,[2840]=true}
local function plan()
    return assert(scan.plan({{recipe=copper,crafts=2},{recipe=second,crafts=3}},eligible))
end
local cases={}
cases["aggregate and deduplicate, keep alternatives and verified yield"] = function()
    local p=plan()
    assert(p.items[2770].required==16 and p.items[9999].required==3)
    assert(p.items[2840].required==0 and p.items[2840].output and p.items[2840].material)
    assert(p.recipes[1].groups[2].quantity==6 and #p.recipes[1].groups[2].choices==2)
    assert(p.recipes[1].output.maxPerCraft==2)
    assert(#p.batches==1 and table.concat(p.batches[1],",")=="2589,2770,2840" and p.deferred[1]==9999)
    p.recipes[1].groups[2].choices[1]=0
    assert(copper.groups[2].choices[1]==2589)
end
cases["stable batches, material priority, no automatic dispatch"] = function()
    local r=recipe(3,{{amount=1,choices={4,9,2,5}}})
    r.outputFromClient,r.outputItemID,r.outputMin,r.outputMax=true,1,1,1
    local p=assert(scan.plan({{recipe=r,crafts=1}},{[1]=true,[2]=true,[4]=true,[5]=true,[9]=true}))
    assert(#p.batches==2 and table.concat(p.batches[1],",")=="2,4,5" and table.concat(p.batches[2],",")=="9,1")
    assert(#assert(scan.plan({},{})).batches==0)
end
cases["refuse incomplete recipes, duplicate requests and overflow"] = function()
    for _,bad in ipairs({{},recipe(3,{{amount=0,choices={5}}}),recipe(3,{{amount=1,choices={[2]=5}}}),
        recipe(3,{{amount=2,choices={5}}})}) do
        assert(not scan.plan({{recipe=bad,crafts=9007199254740991}},eligible))
    end
    assert(not scan.plan({{recipe=copper,crafts=1},{recipe=copper,crafts=2}},eligible))
    local r=recipe(3,{{amount=9007199254740991,choices={5}},{amount=1,choices={5}}})
    assert(not scan.plan({{recipe=r,crafts=1}},eligible))
end
local function run(order)
    local batch=plan().batches[1]
    local c=setup({order=order})
    assert(c.newQueue().start(batch))
    c.advance(90)
    local result=assert(c.queue.result())
    return batch,c,result
end
cases["accepted adapter results across both event orders"] = function()
    for _,order in ipairs({"b19","b16"}) do
        local batch,c,result=run(order)
        assert(result.state=="done" and result.cleanupStatus=="complete" and #c.sends==3 and c.more==0)
        local data=assert(scan.collect(batch,result,app.nativeAHValidateActiveReport))
        assert(data.origin=="offline" and data.diagnosticOnly and #data.missing==0)
        local price=data.observations[2840]
        assert(price.itemKey=="2840/10/0/0" and price.quantity==7162 and #price.rows==40)
        assert(price.rows[1].unitCopper==101 and price.rows[1].ownerQuantity==0 and price.attribution=="unverified")
        price.rows[1].quantity=0
        assert(result.items[3].report.sample[1].quantity==179)
    end
end
cases["stop after first item keeps predecessor and prevents next request"] = function()
    local batch=plan().batches[1]
    local c=setup()
    assert(c.newQueue().start(batch))
    for tick=1,600 do
        c.advance(tick/100)
        if c.queue.progress().completed==1 then break end
    end
    assert(c.queue.progress().completed==1 and #c.sends==1)
    c.queue.stop()
    c.advance(90)
    local result=assert(c.queue.result())
    local data=assert(scan.collect(batch,result,app.nativeAHValidateActiveReport))
    assert(data.observations[2589] and not data.observations[2770] and #data.missing==2 and #c.sends==1)
    assert(result.cleanupStatus=="complete")
end
cases["reject swapped items, missing evidence and invalid rows"] = function()
    local batch,_,result=run("b19")
    assert(not scan.collect({batch[2],batch[1],batch[3]},result,app.nativeAHValidateActiveReport))
    local first=result.items[1]
    first.completion.decision="rejected"
    assert(not scan.collect(batch,result,app.nativeAHValidateActiveReport))
    first.completion.decision="accepted"
    local acceptedAt=first.completion.at
    first.completion.at=nil
    assert(not scan.collect(batch,result,app.nativeAHValidateActiveReport))
    first.completion.at=acceptedAt
    first.report.sample[1].price=0
    assert(not scan.collect(batch,result,app.nativeAHValidateActiveReport))
end
local tested=0
for name,case in pairs(cases) do
    local ok,err=pcall(case)
    assert(ok,name..": "..tostring(err))
    print("PASS "..name)
    tested=tested+1
end
print(tested.." offline scan planner scenarios passed")
