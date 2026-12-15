-- SPDX-License-Identifier: MIT
-- Real recipe/reference data, explicitly simulated output facts and AH observations.
local function load(path) return assert(loadfile(path))() end
local scan = load("tools/NativeAHScanPlan.lua")
local priceBook = load("tools/OfflineAHPriceBook.lua")
local profit = load("tools/OfflineAHProfit.lua")
local app = {campingLessons={}}
function app.copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, entry in pairs(value) do result[key] = app.copy(entry) end
    return result
end
function app.accessInfo() return {} end
for _, path in ipairs({"Data/Catalog","Data/VendorReagents","Data/Names_de","Data/Names_en","Client","NativeAHProbe"}) do
    assert(loadfile("src/"..path..".lua"))("CraftDeja",app)
end
local queue = load("tools/NativeAHQueue.lua")
local adapter = load("tools/ForeverAHAdapter.lua")
local _, base = load("tools/fixtures/NativeAHQueueScenarios.lua")(app,queue,load("tools/fixtures/NativeAHQueueLive.lua"))
local _, setup = load("tools/fixtures/ForeverAHAdapterScenarios.lua")(app,
    function(a,p) return adapter(a,queue,p) end,base,load("tools/fixtures/ForeverAHTraces.lua"))

local offers = {
    [765]={{2,8},{70,20}}, [785]={{2,11},{70,31}}, [2447]={{2,6},{70,16}}, [2449]={{4,9},{70,28}},
    [2454]={{12,68}}, [2455]={{12,101}}, [2456]={{12,120}}, [2458]={{12,90}},
}
local outputs = {[2329]=2454,[2331]=2455,[2332]=2456,[2334]=2458}
local catalogCases = {
    [171]={offers=offers,outputs=outputs,vendors={[3371]={quantity=5,stock=nil}}},
    [197]={
        offers={[2996]={{2,8},{70,20}},[2318]={{3,10},{70,60}},[2568]={{20,85}},[2569]={{20,120}}},
        outputs={[2385]=2568,[2386]=2569},
        vendors={[2320]={quantity=5,stock=4}},
    },
    [129]={
        offers={[2589]={{3,8},{60,19}},[1251]={{20,39}},[2581]={{30,61}}},
        outputs={[3275]=1251,[3276]=2581},vendors={},
    },
}
local epoch = 1796876200

local function newSimulation(profession, crafts, partial, collector, options)
    options = options or {}
    if not app.catalog[profession] then return nil,"unknown_profession" end
    local recipes, quantities, eligible, items = {},{},{},{}
    for id in pairs(app.catalog[profession]) do
        recipes[id], quantities[id] = app.referenceRecipe(profession,id), crafts
    end
    local dataset = catalogCases[profession]
    local offers = dataset and dataset.offers or {}
    if dataset then
        for id, output in pairs(dataset.outputs) do
            local recipe = assert(recipes[id])
            recipe.learned, recipe.outputFromClient, recipe.outputItemID = true,true,output
            recipe.outputMin, recipe.outputMax = 1,1
        end
        for id in pairs(offers) do
            eligible[id],items[id] = true,{kind="commodity", key=id.."/1/0/0", tradeable=true}
        end
        for id in pairs(dataset.vendors) do items[id] = {kind="vendor"} end
    end
    local plan, err
    if options.selection then plan,err=scan.order(recipes,options.selection,eligible)
    else plan,err=scan.profession(recipes,eligible,quantities) end
    if not plan then return nil,err end
    local book = priceBook.new(256)
    local market = "profession-"..profession.."-simulation"
    local counters = {batches=#plan.batches, sends=0, more=0, reads=0, maxCallbackReads=0}
    local seen = {}
    local function startBatch(index,batch)
        local c = setup({count=2,onSend=function(client,key)
            local id = key.itemID
            local data = {}
            for n, offer in ipairs(offers[id]) do
                data[n] = {itemID=id, auctionID=id*100+n, quantity=offer[1], unitPrice=offer[2],
                    numOwnerItems=0, containsOwnerItem=false, containsAccountItem=false, totalNumberOfOwners=1, owners={}}
            end
            client.data[id] = data
        end, onTrace=function(client,key,_,name)
            if partial and index == 2 and key.itemID == batch[2] and name == "COMMODITY_SEARCH_RESULTS_UPDATED" then
                if options.cleanupFailure then client.throwUnregister=true end
                client.emit("AUCTION_HOUSE_CLOSED")
                return true
            end
        end})
        c.api.GetCommoditySearchResultsQuantity = function(id)
            local total = 0
            for _, row in ipairs(c.data[id] or {}) do total = total+row.quantity end
            return total
        end
        for _, id in ipairs(batch) do
            c.keys[id] = {itemID=id,itemLevel=1,itemSuffix=0,battlePetSpeciesID=0}
        end
        assert(c.newQueue().start(batch))
        return c
    end

    local state, index, active, covered = "scanning",1,nil,0
    local function publish(c,batch)
        local result = assert(c.queue.result())
        counters.cleanupStatus = result.cleanupStatus
        local collected = assert((collector or scan.collect)(batch,result,app.nativeAHValidateActiveReport))
        counters.sends,counters.more = counters.sends+#c.sends,counters.more+c.more
        counters.maxCallbackReads = math.max(counters.maxCallbackReads,c.maxRead())
        for _, send in ipairs(c.sends) do
            assert(not seen[send.id],"duplicate simulated search")
            seen[send.id] = true
        end
        for _, reads in pairs(c.reads) do counters.reads = counters.reads+reads end
        if result.cleanupStatus~="complete" then state="blocked";return end
        for _, row in pairs(collected.observations) do
            row.market,row.source,row.updatedAt = market,"simulation",epoch+index
            assert(book.put(row))
            covered=covered+1
        end
        if result.state ~= "done" then
            state = result.state=="stopped" and "stopped" or "partial"
        end
    end

    local simulation = {}
    local total = 0
    for _, batch in ipairs(plan.batches) do total=total+#batch end
    if total==0 then state="complete" end
    function simulation.progress()
        local child=active and active.queue.progress()
        return {state=state,total=total,covered=covered,sends=counters.sends+(active and #active.sends or 0),
            itemID=child and child.itemID, batch=math.min(index,#plan.batches), batches=#plan.batches}
    end

    function simulation.step(seconds)
        if state~="scanning" then return simulation.progress() end
        local batch = plan.batches[index]
        active = active or startBatch(index,batch)
        active.advance(seconds)
        if active.queue.progress().terminal then
            publish(active,batch)
            active=nil
            index=index+1
            if state=="scanning" and index>#plan.batches then state="complete" end
        end
        return simulation.progress()
    end

    function simulation.stop()
        if state=="scanning" then
            if active then
                active.queue.stop()
                publish(active,plan.batches[index])
                active=nil
            end
            if state~="blocked" then state="stopped" end
        end
        return simulation.progress()
    end

    local vendors = {}
    if dataset then
        for id,offer in pairs(dataset.vendors) do
            -- The simulation fixes pack size and stock. The per-unit copper is a catalogue fact.
            vendors[id] = {packQuantity=offer.quantity,packCopper=math.floor(app.vendorReagents[id].Horde*offer.quantity+.5),
                unlimited=offer.stock==nil,stockPacks=offer.stock,updatedAt=epoch}
        end
    end
    local settings={items=items,vendors=vendors,now=epoch+30,maxAge=60,
        market=market,feeBps=500,feeSource="simulation: 5%",depositCopper=2,lostDepositCopper=0}
    if options.feeUnknown then settings.feeBps=nil end
    simulation.plan,simulation.metrics,simulation.names=plan,counters,app.names
    function simulation.rank()
        return profit.rank(plan,book,settings)
    end
    function simulation.order(selection)
        local selected, reason = plan
        if selection then selected,reason=scan.order(recipes,selection,eligible) end
        if not selected then return nil,reason end
        return profit.order(selected,book,settings)
    end
    return simulation
end

local function run(profession, crafts, partial, collector, options)
    local simulation,reason=newSimulation(profession,crafts,partial,collector,options)
    if not simulation then return nil,reason end
    while simulation.progress().state=="scanning" do simulation.step(90) end
    local session={plan=simulation.plan, metrics=simulation.metrics, names=simulation.names}
    if options and options.selection then session.order=assert(simulation.order())
    else session.summary=assert(simulation.rank()) end
    return session
end

return run,newSimulation
