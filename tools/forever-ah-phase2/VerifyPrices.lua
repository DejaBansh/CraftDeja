-- SPDX-License-Identifier: MIT
-- Replay one exported pair only. No account data or native transport.
local app,model,boot,check,path,previous,archive=...
local start,at=1797292107,1797292360
local oldPrices,oldTests=CraftDejaForeverAHPhaseFivePrices,CraftDejaForeverAHPhaseFiveTests
local root={}
local load=assert(loadfile(archive))
setfenv(load,root)()
local store=root.CraftDejaForeverAHPhaseFivePrices
local snap=store.overview
assert(snap.scope=="Forever/3/Normal/Horde" and snap.at==1797292136 and snap.build=="71427")
local raw,run,first,second,items,materials,uses=false,nil,0,0,0,0,0
local z,planned,trace,logs,r,cache,levels,amount={},{},{},{},{},{},{},{}
local auctionLines={}
local current,n,m,archiveRows=nil,0,0,0
local function fields(l)
    local f={}
    for v in (l.."|"):gmatch("(.-)|") do f[#f+1]=v end
    return f
end
local function key(id)return {itemID=id,itemLevel=levels[id],itemSuffix=0,battlePetSpeciesID=0} end
local function add(id,row)
    cache[id]=cache[id] or {}
    table.insert(cache[id],row)
    amount[id]=(amount[id] or 0)+row.quantity
end
for l in io.lines(path) do
    if l=="=== Rohdaten ===" then raw=true end
    if raw and l:find("^START ") then
        run=tonumber(l:match("^START 1%.0%.0%-phase5%.6%.4 | 1%.60%.1 / 71427 / 16001 | (%d+)$"))
        if run==start then first=first+1 elseif run==at then second=second+1 end
    elseif run==start then
        if l:match("^M|") then
            local f=fields(l)
            assert(f[3]~="key_changed")
            levels[tonumber(f[2])]=tonumber(f[15]:match("^%d+/(%d+)/"))
            m=m+1
        elseif l:match("^N|") then
            local f=fields(l)
            local s=assert(snap.singles[tonumber(f[2])])
            assert(f[8]=="tradeable" and f[22]=="ok" and s.key==f[3] and s.ref==f[20] and s.low==tonumber(f[12]))
            n=n+1
        elseif l:find("replica_read",1,true) and l:find("cleanup=complete",1,true) then r.full=true end
    elseif run==at then
        if l:match("^profit%s") then run=nil
        elseif l:match("^Z|") then
            local f=fields(l)
            z[#z+1]=l
            for i=4,5 do
                for target in f[i]:gmatch("[^,]+") do
                    local t,k=target:match("^([IC]):(.+)$")
                    assert((i==4 and not planned[k]) or (i==5 and planned[k]==t))
                    if i==4 then
                        planned[k]=t
                        if t=="I" then items=items+1 else materials=materials+1 end
                    end
                    uses=uses+1
                end
            end
        elseif l:match("^report%.") then
            local name,v=l:match("^report%.([^%s]+)%s+(.+)")
            if name then
                r[name]=v
                local i,f=name:match("^trace%.(%d+)%.(%a+)$")
                local list=trace
                if not i then i,f=name:match("^queue%.log%.(%d+)%.(%a+)$");list=logs end
                if i then i=tonumber(i);list[i]=list[i] or {};list[i][f]=v end
            end
        elseif l:match("^A|") then
            local f=fields(l)
            local id=tonumber(f[2]:match("^%d+"))
            assert(planned[f[2]]=="I")
            auctionLines[#auctionLines+1]=l
            add(id,{itemKey=key(id),auctionID=tonumber(f[3]),quantity=tonumber(f[4]),buyoutAmount=tonumber(f[5]),
                minBid=tonumber(f[6]),bidAmount=tonumber(f[7]),containsOwnerItem=f[8]=="true",containsAccountItem=f[9]=="true",
                containsSocketedItem=f[10]=="true",itemLink=f[12]})
        elseif l:match("^%d+/%d+/0/0 | Neu |") then
            current=tonumber(l:match("^%d+"))
            archiveRows=archiveRows+1
        elseif l:match("^%d+ | %d+ | %d+ | %d+ | %a+$") then
            local aid,p,q,own,account=l:match("^(%d+) | (%d+) | (%d+) | (%d+) | (%a+)$")
            add(current,{itemID=current,auctionID=tonumber(aid),unitPrice=tonumber(p),quantity=tonumber(q),
                numOwnerItems=tonumber(own),containsOwnerItem=tonumber(own)>0,containsAccountItem=account=="true",
                totalNumberOfOwners=1,owners={}}) -- seller lists were not exported
        end
    end
end
local ids,seen,verified={},{},0
for _,e in ipairs(trace) do
    if e.kind=="send" then
        assert(e.name=="SendSearchQuery" and planned[e.value] and not seen[e.value])
        seen[e.value]=true
        ids[#ids+1]=tonumber(e.value:match("^%d+"))
    end
end
local after=0
for i,e in ipairs(logs) do
    if e.code=="previous_item_pending" then
        assert(logs[i+1].code=="previous_item_verified" and logs[i+1].signal==e.signal and logs[i+2].code=="preparing")
        verified=verified+1
    end
    if e.code=="recorded" and tonumber(e.index)>8 then after=after+1 end
end
assert(first==1 and second==1 and r.full and n==827 and m==2434 and #z==8 and uses==41 and items==8 and materials==21)
assert(#ids==29 and verified==7 and after==21 and ids[8]==12360 and not cache[12360] and archiveRows==20)
assert(r["queue.limits.1.clientFull"]=="true" and r["queue.limits.1.observed"]=="144" and r["queue.limits.1.maximum"]=="128")
assert(r["progress.remaining"]=="0" and r["progress.completed"]=="28" and r["progress.excluded"]=="1" and r.state=="partial")
assert(r.registered=="59" and r.removed=="59" and r.cleanup=="complete" and r.nativeSends=="29" and r.nativeHook=="29")
local function exact(id,values)
    for i,row in ipairs(cache[id]) do
        assert(row.quantity==values[i][1] and row.buyoutAmount==values[i][2])
    end
end
exact(279271,{{4,124900},{1,179049}})
exact(21341,{{4,280000},{7,289892},{3,289893},{2,289894}})
local singles,example=0,false
for _,row in ipairs(cache[16206]) do
    if row.quantity==1 then singles=singles+1 end
    if row.quantity==5 and row.buyoutAmount==892100 then example=true end
end
assert(singles==14 and example)
assert(#cache[279271]==2 and amount[279271]==5 and #cache[21341]==4 and amount[21341]==16 and #cache[16206]==27 and amount[16206]==66)
print("LIVE 71427 pair 1797292107/1797292360: M=2434 N=827 Z=8 uses=41 targets=29 (8+21) tails=7 12360=144/128 remaining completions=21 partial 28+1 cleanup=59/59")
local function setup()
    CraftDejaForeverAHPhaseFivePrices={schema=1,records=store.records,overview=snap,lastRun=store.lastRun}
    CraftDejaForeverAHPhaseFiveTests={}
    local sim=model({series=true,profit=true,detailLevels=levels})
    sim.faction,sim.side,sim.build,sim.wallTime="Horde","Horde","71427",at
    local cmd=boot(sim)
    function C_Item.GetItemInfo(id)
        local s=snap.singles[id]
        if s then return "Model",s.ref,1,levels[id],1,nil,nil,1,s.slot,nil,1,s.class,s.sub,s.code end
    end
    function C_Item.GetDetailedItemLevelInfo(link)return levels[tonumber(link:match("item:(%d+)"))] end
    function sim.host.api.GetItemKeyInfo(k)
        local item=snap.singles[k.itemID]~=nil
        return {itemID=k.itemID,isPet=false,battlePetSpeciesID=0,isCommodity=not item,isEquipment=item,itemName="Model",quality=1,iconFileID=1}
    end
    return sim,cmd
end
local function journal()
    local lines=CraftDejaForeverAHPhaseFiveTests[1]
    local text=table.concat(lines,"\n")
    for _,line in ipairs(z) do assert(text:find(line,1,true),line) end
    return text,lines
end

-- Capture only existing boundaries, with a separate untimed call-count pass.
local function measure()
    local timings,counts={},{}
    local function calls(event)
        local info=debug.getinfo(2,"nf")
        local k=info.name
        if info.func==app.phaseFourPriceBook.itemIDForKey then k="keyParser" end
        if k then counts[k]=(counts[k] or 0)+1 end
    end
    local shortlist=app.shortlist
    local selectRecipes=app.selectProfitRecipes
    for i=-1,21 do
        local sim,cmd=setup()
        local tick,heap={},{}
        local clock=GetTimePreciseSec
        GetTimePreciseSec=function()
            if #tick<4 then
                tick[#tick+1]=os.clock()
                heap[#tick]=gcinfo()
                if i==0 and #tick==2 then debug.sethook(calls,"c")
                elseif i==0 and #tick==4 then debug.sethook() end
            end
            return clock()
        end
        local entering,leaving,recipesDone
        if i>0 then
            app.shortlist=function(...)
                entering=os.clock()
                local a,b,c=shortlist(...)
                leaving=os.clock()
                return a,b,c
            end
            app.selectProfitRecipes=function(...)
                local list=selectRecipes(...)
                recipesDone=os.clock()
                return list
            end
        end
        collectgarbage("collect")
        if i==-1 then collectgarbage("stop") end
        local before=os.clock()
        cmd("hybrid items all")
        local duration=os.clock()-before
        if i==-1 then
            collectgarbage("restart")
            print(("alloc KiB GC stopped index=%d selection=%d"):format(heap[3]-heap[2],heap[4]-heap[3]))
        elseif i>0 then
            timings[i]={(tick[3]-tick[2])*1000,(tick[4]-tick[3])*1000,(tick[4]-tick[2])*1000,duration*1000,
                (recipesDone-tick[2])*1000,(entering-tick[3])*1000,(leaving-entering)*1000}
            app.shortlist,app.selectProfitRecipes=shortlist,selectRecipes
        end
        assert(sim.sends==0 and journal():find("Detailplan neu 29 | Archiv 0",1,true))
        cmd("stop");cmd(function()sim.advance(100)end)
        assert(sim.sends==0 and sim.register==0 and sim.liveAlarms()==0)
    end
    for _,k in ipairs({"sort","max","inspect","keyParser","cost","better","target","integer","GetItemInfo","GetRecipeInfo","GetItemKeyInfo","SendSearchQuery"}) do
        print("calls "..k.."="..(counts[k] or 0))
    end
    for j,key in ipairs({"index","selection","both","slash","recipe list","before shortlist","shortlist"}) do
        table.sort(timings,function(a,b)return a[j]<b[j]end)
        print(("%s ms min/median/max %.1f/%.1f/%.1f"):format(key,timings[1][j],timings[11][j],timings[21][j]))
    end
end

local function replay()
    local sim,cmd=setup()
    -- Writes go to the simulated book only.
    local records={}
    for k,v in pairs(store.records) do records[k]=v end
    CraftDejaForeverAHPhaseFivePrices.records=records
    local a=sim.host.api
    local function count(id)return sim.cache[id] and (id==12360 and 144 or #cache[id]) or 0 end
    local function total(id)return sim.cache[id] and (amount[id] or 144) or 0 end -- model header for skipped result
    function a.GetNumItemSearchResults(k)return count(k.itemID) end
    function a.GetItemSearchResultsQuantity(k)return total(k.itemID) end
    function a.GetItemSearchResultInfo(k,i)return cache[k.itemID][i] end
    a.GetNumCommoditySearchResults=count
    a.GetCommoditySearchResultsQuantity=total
    function a.GetCommoditySearchResultInfo(id,i)return cache[id][i] end
    function a.SendSearchQuery(k,sort,sell)
        sim.sends=sim.sends+1
        local id=k.itemID
        assert(ids[sim.sends]==id and sim.readyAt==sim.t and not sim.cache[id])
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
        if id~=12360 and sim.sends<29 then sim.host.timer(.81,update) end
    end
    cmd("hybrid items all")
    cmd(function()sim.advance(180)end)
    local text,lines=journal()
    for _,line in ipairs(auctionLines) do
        if not previous then line=line:gsub("|stack|","|multi_price_unknown|") end
        assert(text:find(line,1,true),line)
    end
    print("A raw quantities, prices and item strings checked: "..#auctionLines)
    print("REPLAY "..tostring(text:match("ENDE [^\n]+")).." sends="..sim.sends.." "..tostring(text:match("Rezeptabdeckung[^\n]+")))
    for line in text:gmatch("Vergleich %d+ | [^\n]+") do print(line) end
    assert(sim.sends==29 and sim.register==0 and sim.liveAlarms()==0 and text:find("partial |") and text:find("cleanup=complete"))
    for spell,net in pairs({[26279]=220089,[16993]=187390,[1252348]=110620,[24903]=19059}) do
        assert(text:match("Vergleich "..spell.." | [^\n]+Netto "..net.."\n"))
    end
    assert(text:find("Kosten 231727 | Erlös ?",1,true) and text:find("12360 missing_price",1,true))
    assert(text:match("Vergleich 20201 | [^\n]+Netto %?") and text:match("Vergleich 16729 | [^\n]+Netto %?"))
    if previous then
        assert(text:find("Kosten 75066 | Erlös 179049 | Gebühr 8952 | Netto 95031",1,true))
        assert(text:find("Kosten ? | Erlös 894300",1,true))
    else
        assert(text:find("Kosten 75066 | Erlös ? | Gebühr ? | Netto ?",1,true))
        assert(text:find("Treffer 4/8",1,true) and not text:find("Netto 95031",1,true))
        for _,id in ipairs({279271,21341,16206}) do
            assert(text:match("Preisbezug "..id.."/[^\n]+multi_price_unknown"))
        end
        cmd("profit")
        assert(sim.export:find("multi_price_unknown") and not sim.export:find("Netto 95031"))
    end
    local file=assert(io.open(arg[3]..".example.lua","wb"))
    file:write("CraftDejaForeverAHPhaseFiveTests = {\n{\n")
    for _,line in ipairs(lines) do
        file:write(("%q,\n"):format(line))
        if line:match("^CDJ5|START ") then file:write('"CDJ5|OFFLINE-SIMULATION: Originalpreise 1797292360, Folgeereignisse und Zeiten modelliert",\n') end
    end
    file:write("}\n}\n")
    file:close()
end
-- Hypothetical detail rows. These tests do not assume any server purchase unit.
local function edgeCases()
    setup()
    local id=16206
    local hint=snap.singles[id]
    local function row(i,n,buyout)
        return {id=i,quantity=n,price=buyout,containsOwner=false,containsAccount=false,extra={link=hint.ref,socket=false}}
    end
    local function quote(rows,ref,full)
        local sum=0
        for _,v in ipairs(rows) do sum=sum+(v.quantity or 0) end
        local r={itemID=id,requestKey=hint.key,observedKey=hint.key,observedAt=at,clientFull=full~=false,
            count=#rows,quantity=sum,sample=rows}
        if not app.validAuctionReport(r) then return nil,"invalid" end
        return app.auctionQuote(r,ref or hint,at,function()end)
    end
    local one,many=row(1,1,894300),row(2,3,101)
    local q=assert(quote({one}))
    assert(q.rows[1].unitCopper==894300)
    assert(not quote({one},nil,false) and not quote({one,one}))
    assert(not quote({row(2,nil,500)}) and not quote({row(3,0,500)}) and not quote({row(3,1,nil)}))
    assert(not quote({one},{key=hint.key,ref=hint.ref,bind="bound",code=1}))
    assert(not quote({one},{key=hint.key.."/0",ref=hint.ref,bind=hint.bind,code=hint.code}))
    for _,rows in ipairs({{one,many},{many,one},{many}}) do
        local out,reason=quote(rows)
        assert(not out and reason=="multi_price_unknown" and many.price==101 and many.quantity==3)
    end
    for _,field in ipairs({"containsOwner","containsAccount"}) do
        many[field]=true
        assert(quote({one,many}).rows[1].unitCopper==894300)
        many[field]=false
    end
    many.extra.link=hint.ref.."42"
    assert(quote({many,one}).quantity==1)
    many.extra.link=nil
    assert(not quote({one,many}))
    local plan=assert(app.profitPlan({mode="all",skill=0,gain=0,margin=0,maxCrafts=1},nil,true))
    for _,entry in ipairs(plan.entries) do
        if entry.id==20201 then
            local single=assert(app.profitPlan(plan.options,{entry}))
            single.itemKeys={[id]=hint.key}
            local lines=app.testProfit(single,snap.scope,{inspect=function()end},{{itemID=id,itemKey=hint.key,single=q}},at)
            local t=lines
            assert(t:find("12360 missing_price",1,true) and t:find("Kosten ? | Erlös 894300",1,true) and t:find("Netto ?",1,true))
            -- Hypothetical output: two units at 111, two individual auctions, 5 copper each.
            local unit=assert(quote({row(3,1,111)}))
            local output=single.recipes[1].output
            output.minPerCraft,output.maxPerCraft=2,2
            local _,rows=app.testProfit(single,snap.scope,{inspect=function()end},{{itemID=id,itemKey=hint.key,single=unit}},at)
            assert(rows[1].gross==222 and rows[1].fee==10 and rows[1].saleCount==2 and not rows[1].net)
            return
        end
    end
    error("missing recipe")
end
if not previous then check("564 hypothetical prices, variants, owners, invalid rows and missing 12360",edgeCases) end
check("564 raw partial and original A rows",replay)
check("564 identical plan and no transport in planning",measure)
CraftDejaForeverAHPhaseFivePrices,CraftDejaForeverAHPhaseFiveTests=oldPrices,oldTests
