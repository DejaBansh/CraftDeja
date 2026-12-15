-- SPDX-License-Identifier: MIT
-- 5.6.4.1 / 5.7 raw record + the matching pre-hybrid overview. No live transport.
local app,model,boot,check,path,previous,archive,destination,review=...
local latest=arg[8]=="58"
local recent=arg[8]=="57"
local start,at=recent and 1797300359 or 1797296223,recent and 1797300510 or 1797296413
if latest then start,at=1797303214,1797303399 end
local previews={}
local actions,buys,gap,excluded=0,0,false,false
local saved,tests=CraftDejaForeverAHPhaseFivePrices,CraftDejaForeverAHPhaseFiveTests
local root={}
setfenv(assert(loadfile(archive)),root)()
local store=root.CraftDejaForeverAHPhaseFivePrices
local snap=store.overview
assert(snap.scope=="Forever/3/Normal/Horde" and snap.at==(latest and 1797303231 or recent and 1797300378 or 1797296247) and snap.build=="71427")
local levels,cache,amount,trace,logs,r,expected={},{},{},{},{},{},{}
local function key(id)return {itemID=id,itemLevel=levels[id],itemSuffix=0,battlePetSpeciesID=0} end
local function remember(id,row)
    cache[id]=cache[id] or {}
    table.insert(cache[id],row)
    amount[id]=(amount[id] or 0)+row.quantity
end
local function values(line)
    local f={}
    for v in (line.."|"):gmatch("(.-)|") do f[#f+1]=v end
    return f
end
local ids,planned,seen={},{},{}
check("original pair "..start.." and "..at,function()
    local raw,run,current
    local full,hybrid,m,n,z,uses,singles,tiers,items,net=0,0,0,0,0,0,0,0,0,0
    for line in io.lines(path) do
        if line=="=== Rohdaten ===" then raw=true end
        if raw and line:match("^START ") then
            run=tonumber(line:match(latest and "^START 1%.0%.0%-phase5%.8 | 1%.60%.1 / 71427 / 16001 | (%d+)$" or recent and "^START 1%.0%.0%-phase5%.7 | 1%.60%.1 / 71427 / 16001 | (%d+)$" or "^START 1%.0%.0%-phase5%.6%.4%.1 | 1%.60%.1 / 71427 / 16001 | (%d+)$"))
            if run==start then full=full+1 elseif run==at then hybrid=hybrid+1 end
        elseif run==start then
            if line:match("^M|") then
                local f=values(line)
                assert(f[3]~="key_changed")
                levels[tonumber(f[2])]=tonumber(f[15]:match("^%d+/(%d+)/"))
                m=m+1
            elseif line:match("^N|") then
                local f=values(line)
                local s=assert(snap.singles[tonumber(f[2])])
                assert(f[8]=="tradeable" and f[22]=="ok" and s.key==f[3] and s.ref==f[20] and s.low==tonumber(f[12]))
                n=n+1
            elseif line:match("^ENDE .*replica_read.*cleanup=complete") then r.full=true
            elseif line:match(latest and "^Replicate | gelesen 332905/332905 " or recent and "^Replicate | gelesen 360683/360683 " or "^Replicate | gelesen 394591/394591 ") then r.count=true end
        elseif run==at then
            if line:match("^profit%s") then break end -- exclude repeated display
            if latest then
                if line:match("^Bedienung |") then
                    actions=actions+1
                    assert(line:match("| 29 | 29 | 0$"))
                elseif line:match("^Zukauf |") then
                    buys=buys+1
                    assert(line:match("^Zukauf | %d+ | %d+ | 0 |"))
                    if line=="Zukauf | 14342 | 500 | 0 | 500 | 247 | 253 | ?" then gap=true end
                elseif line=="P|197|2963|other_output|-" then excluded=true end
            end
            if line:match("^Vorschau |") then
                local v=values(line:gsub(" | ","|"))
                v.inputs={}
                previews[#previews+1]=v
            elseif line:match("^Bedarf |") then
                local v=values(line:gsub(" | ","|"))
                previews[#previews].inputs[tonumber(v[2]:match("^%d+"))]=v
            elseif line:match("^Z|") then
                z=z+1
                expected[#expected+1]=line
                local f=values(line)
                for i=4,5 do
                    for t in f[i]:gmatch("[^,]+") do
                        local kind,k=t:match("^([IC]):(.+)$")
                        assert(kind and ((i==4 and not planned[k]) or (i==5 and planned[k]==kind)))
                        planned[k]=kind
                        if i==4 and kind=="I" then singles=singles+1 end
                        uses=uses+1
                    end
                end
            elseif line:match("^report%.") then
                local k,v=line:match("^report%.([^%s]+)%s+(.+)")
                if k then
                    r[k]=v
                    local i,f=k:match("^trace%.(%d+)%.(%a+)$")
                    local list=trace
                    if not i then i,f=k:match("^queue%.log%.(%d+)%.(%a+)$");list=logs end
                    if i then i=tonumber(i);list[i]=list[i] or {};list[i][f]=v end
                end
            elseif line:match("^A|") then
                local f=values(line)
                local id=tonumber(f[2]:match("^%d+"))
                assert(planned[f[2]]=="I")
                remember(id,{itemKey=key(id),auctionID=tonumber(f[3]),quantity=tonumber(f[4]),buyoutAmount=tonumber(f[5]),
                    minBid=tonumber(f[6]),bidAmount=tonumber(f[7]),containsOwnerItem=f[8]=="true",containsAccountItem=f[9]=="true",
                    containsSocketedItem=f[10]=="true",itemLink=f[12]})
                items=items+1
                expected[#expected+1]=line
            elseif line:match("^%d+/%d+/0/0 | Neu |") then
                assert(planned[line:match("^(%S+)")]=="C")
                current=tonumber(line:match("^%d+"))
            elseif line:match("^%d+ | %d+ | %d+ | %d+ | %a+$") then
                local aid,p,q,own,account=line:match("^(%d+) | (%d+) | (%d+) | (%d+) | (%a+)$")
                remember(current,{itemID=current,auctionID=tonumber(aid),unitPrice=tonumber(p),quantity=tonumber(q),
                    numOwnerItems=tonumber(own),containsOwnerItem=tonumber(own)>0,containsAccountItem=account=="true",
                    totalNumberOfOwners=1,owners={}}) -- seller lists are not in the TXT
                tiers=tiers+1
            elseif line:match("^Vergleich %d+ | Vorauswahl") then
                expected[#expected+1]=line
                net=net+1
            elseif line:match("^Kosten ") then expected[#expected+1]=line:gsub("%%","%%25") end
        end
    end
    for _,e in ipairs(trace) do
        if e.kind=="send" then
            assert(e.name=="SendSearchQuery" and planned[e.value] and not seen[e.value])
            seen[e.value]=true
            local id=tonumber(e.value:match("^%d+"))
            assert(cache[id] and e.value==id.."/"..levels[id].."/0/0")
            ids[#ids+1]=id
        end
    end
    local verified=0
    for i,e in ipairs(logs) do
        if e.code=="previous_item_pending" then
            assert(logs[i+1].code=="previous_item_verified" and logs[i+1].signal==e.signal and logs[i+2].code=="preparing")
            verified=verified+1
        end
    end
    assert(full==1 and hybrid==1 and r.full and r.count and n==(latest and 819 or recent and 822 or 826) and m==2434)
    if latest then
        assert(z==8 and uses==46 and singles==8 and items==84 and tiers==976 and net==8 and #expected==108)
        assert(actions==27 and buys==68 and #previews==17 and gap and excluded)
        print("LIVE 5.8 actions/buys/plans",actions,buys,#previews,"2963 excluded, 14342 500/247/253")
    elseif recent then
        print("5.7 raw plans/uses/items/tiers/previews",z,uses,singles,items,tiers,#previews)
        assert(z==9 and uses==51 and singles==9 and items==101 and tiers==1050 and net==9 and #expected==128 and #previews==56)
    else assert(z==11 and uses==55 and singles==11 and items==95 and tiers==993 and net==11 and #expected==128) end
    assert(#ids==29 and verified==(latest and 7 or recent and 8 or 10) and r["progress.completed"]=="29" and r["progress.excluded"]=="0")
    assert(r.state=="done" and r.registered=="59" and r.removed=="59" and r.cleanup=="complete" and r.nativeSends=="29" and r.nativeHook=="29")
    print("LIVE 71427",m,n,z,uses,singles,verified,items,tiers,"done 29/29 cleanup=59/59")
end)

-- Actual plan, rows and quote decisions. Event timing and native cache visibility are modeled.
local function simulation(personal)
    local records={}
    for k,v in pairs(store.records) do records[k]=v end
    CraftDejaForeverAHPhaseFivePrices={schema=1,records=records,overview=snap,lastRun=store.lastRun}
    CraftDejaForeverAHPhaseFiveTests={}
    local sim=model({series=true,profit=true,detailLevels=levels})
    if app.ownCalls then app.ownCalls=0 end -- each model is a fresh UI session
    sim.faction,sim.side,sim.build,sim.wallTime="Horde","Horde","71427",at
    local cmd=boot(sim)
    function C_Item.GetItemInfo(id)
        local s=snap.singles[id]
        if s then return "Model",s.ref,1,levels[id],1,nil,nil,1,s.slot,nil,1,s.class,s.sub,s.code end
    end
    function C_Item.GetDetailedItemLevelInfo(link)return levels[tonumber(link:match("item:(%d+)"))] end
    local a=sim.host.api
    function a.GetItemKeyInfo(k)
        local item=snap.singles[k.itemID]~=nil
        return {itemID=k.itemID,isPet=false,battlePetSpeciesID=0,isCommodity=not item,isEquipment=item,itemName="Model",quality=1,iconFileID=1}
    end
    function a.GetNumCommoditySearchResults(id)return sim.cache[id] and #cache[id] or 0 end
    function a.GetCommoditySearchResultsQuantity(id)return sim.cache[id] and amount[id] or 0 end
    function a.GetCommoditySearchResultInfo(id,i)return cache[id][i] end
    function a.GetNumItemSearchResults(k)return a.GetNumCommoditySearchResults(k.itemID) end
    function a.GetItemSearchResultsQuantity(k)return a.GetCommoditySearchResultsQuantity(k.itemID) end
    function a.GetItemSearchResultInfo(k,i)return cache[k.itemID][i] end
    function a.SendSearchQuery(k,sort,sell)
        sim.sends=sim.sends+1
        local id=k.itemID
        assert((personal and cache[id] or ids[sim.sends]==id) and sim.readyAt==sim.t and not sim.cache[id])
        sim.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
        sim.hooks.SendSearchQuery(k,sort,sell)
        local single=snap.singles[id]
        local event=single and "ITEM_SEARCH_RESULTS_UPDATED" or "COMMODITY_SEARCH_RESULTS_UPDATED"
        local function update()sim.emit(event,single and key(id) or id)end
        sim.host.timer(.08,function()
            sim.emit("AUCTION_HOUSE_NEW_RESULTS_RECEIVED",key(id))
            sim.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")
            sim.cache[id]=true
            if not single then sim.emit("COMMODITY_SEARCH_RESULTS_RECEIVED") end
            update()
        end)
        sim.host.timer(.18,function()sim.emit("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")end)
        if sim.sends<29 then sim.host.timer(.81,update) end
    end
    return sim,cmd
end

check("model hybrid and matching quote decisions",function()
    -- Independent simulations, each in a fresh model. No real timer or AH query.
    local sim,cmd,lines,text
    local samples,heapDelta,profitMs,profitDelta={},{},{},{}
    local rank,calls=app.profit.rank,0
    app.profit.rank=function(...)
        calls=calls+1
        return rank(...)
    end
    for i=1,5 do
        sim,cmd=simulation()
        local profit=app.testProfit
        local ms,kib=0,0
        app.testProfit=function(...)
            local before,heap=os.clock(),gcinfo()
            local function measured(...)
                ms,kib=ms+1000*(os.clock()-before),kib+gcinfo()-heap
                return ...
            end
            return measured(profit(...))
        end
        collectgarbage("collect")
        collectgarbage("stop")
        local before,heap=os.clock(),gcinfo()
        cmd("hybrid items all")
        cmd(function()sim.advance(180)end)
        samples[i],heapDelta[i]=1000*(os.clock()-before),gcinfo()-heap
        profitMs[i],profitDelta[i]=ms,kib
        collectgarbage("restart")
        app.testProfit=profit
        lines=CraftDejaForeverAHPhaseFiveTests[1]
        text=table.concat(lines,"\n")
        assert(sim.sends==29 and sim.register==0 and sim.liveAlarms()==0 and text:find("done |") and text:find("cleanup=complete"))
    end
    app.profit.rank=rank
    assert(calls==5,"one ranking per hybrid evaluation")
    local function range(data)
        table.sort(data)
        return ("%.1f/%.1f/%.1f"):format(data[1],data[3],data[5])
    end
    print(("MODEL %s 5x min/median/max os.clock ms, KiB allocated GC paused: hybrid %s %s, testProfit %s %s, rank calls total %d"):format(
        (previous or arg[6]=="57") and "reference" or "new",range(samples),range(heapDelta),range(profitMs),range(profitDelta),calls))
    for _,line in ipairs(expected) do assert(text:find(line,1,true),line) end
    if latest then
        assert(text:find("Rezeptabdeckung 7/8") and text:find("multi_price_unknown"))
    elseif recent then
        assert(text:find("Treffer 8/9") and text:find("Rezeptabdeckung 8/9"))
    else
        assert(text:find("Treffer 9/11",1,true) and text:find("Rezeptabdeckung 10/11",1,true))
        assert(text:find("Vergleich 24901 | Vorauswahl Preis/Tiefe offen | Detail kein Treffer | Netto -721",1,true))
        assert(text:find("Vergleich 26086 | Vorauswahl positiv | Detail offen | Netto ? | multi_price_unknown",1,true))
    end
    if latest then
        if review and app.captureLearning then
            review(sim,cmd,text,app,"58",previews,simulation,remember,check,destination)
        end
    elseif review then review(sim,cmd,text,app,recent and "57" or nil,previews) end
    assert(sim.sends==29 and sim.register==0 and sim.liveAlarms()==0)
    local file=assert(io.open(destination..".example.lua","wb"))
    file:write("CraftDejaForeverAHPhaseFiveTests = {\n{\n")
    for _,line in ipairs(lines) do
        file:write(("%q,\n"):format(line))
        if line:match("^CDJ5|START ") then file:write('"CDJ5|OFFLINE-SIMULATION: Originalpreise '..at..', Folgeereignisse und Zeiten modelliert",\n') end
    end
    file:write("}\n}\n")
    file:close()
end)
CraftDejaForeverAHPhaseFivePrices,CraftDejaForeverAHPhaseFiveTests=saved,tests
