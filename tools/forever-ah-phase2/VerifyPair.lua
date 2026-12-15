-- SPDX-License-Identifier: MIT
-- Input: cumulative TXT. Only the last raw Phase 5.6.3 pair is evidence.
local app,model,boot,check,path,red=...
local full,detail=1797284093,1797284289
local snap={build="71427",scope="Forever/3/Normal/Horde",at=1797284127,source="replicate",items={},status={},singles={}}
local keys,levels,counts,sources,requests={}, {}, {}, {}, {}
local selected,cache,times,labels={}, {}, {}, {}
local raw,run,current,filter,plans=false,nil,nil,false,0
local function number(v)return tonumber(v) end
for l in io.lines(path) do
    if l=="=== Rohdaten ===" then raw=true end
    if raw and l:find("^START ") then
        run=number(l:match("^START 1%.0%.0%-phase5%.6%.3 | 1%.60%.1 / 71427 / 16001 | (%d+)$"))
    elseif raw and run==full then
        local v={}
        if l:match("^[MN]|") then
            for x in l:gmatch("[^|]+") do v[#v+1]=x end
            local id=number(v[2])
            if v[1]=="M" then
                snap.status[id]=v[3]
                counts[id]=number(v[4])
                levels[id]=number(v[15]:match("^%d+/(%d+)/"))
                sources[id],requests[id]=v[16],v[17]=="request_only"
                if v[5]~="-" then
                    keys[id]=v[5]
                    snap.items[v[5]]={id=id,bad=v[3]=="commodity" and 0 or 1,tiers={}}
                end
            else
                assert(v[3]==keys[id] or not keys[id])
                assert(v[3]==id.."/"..levels[id].."/0/0")
                -- probe is not exported by .3. Reconstruct the 831 diagnostic targets from its summary.
                snap.singles[id]={key=v[3],class=number(v[4]),sub=number(v[5]),slot=v[6]~="-" and v[6] or nil,code=number(v[7]),
                    bind=v[8],seen=number(v[10]),low=number(v[12]),ref=v[20]~="-" and v[20] or nil,probe=true}
            end
        end
    elseif raw and run==detail then
        if l=="Filter hybrid items all" then filter=true end
        local spell,reason=l:match("^P|%d+|(%d+)|([^|]+)")
        if spell then
            plans=plans+1
            if reason=="auction_check" then selected[number(spell)]=true end
            labels[number(spell)]=reason
        end
        local i,t=l:match("^report.trace%.(%d+)%.clockBefore%s+([%d%.]+)")
        if i then times[number(i)]=number(t) end
        local id=l:match("^(%d+)/%d+/0/0 | Neu |")
        if id then current=number(id);cache[current]={} end
        local aid,p,q,own,account=l:match("^(%d+) | (%d+) | (%d+) | (%d+) | (%a+)$")
        if aid and current then
            local rows=cache[current]
            rows[#rows+1]={itemID=current,auctionID=number(aid),unitPrice=number(p),quantity=number(q),
                numOwnerItems=number(own),containsOwnerItem=number(own)>0,containsAccountItem=account=="true",
                totalNumberOfOwners=1,owners={}} -- seller lists were not exported
        end
        if l:match("^A|2853/") then
            local x={}
            for field in l:gmatch("[^|]+") do x[#x+1]=field end
            cache[2853]=cache[2853] or {}
            table.insert(cache[2853],{itemKey={itemID=2853,itemLevel=7,itemSuffix=0,battlePetSpeciesID=0},
                auctionID=number(x[3]),quantity=number(x[4]),buyoutAmount=number(x[5]),minBid=number(x[6]),
                bidAmount=number(x[7]),containsOwnerItem=x[8]=="true",containsAccountItem=x[9]=="true",
                containsSocketedItem=x[10]=="true",itemLink=x[12]})
        end
    end
end
assert(run==detail and filter and plans==2512 and labels[2149]=="deferred" and labels[3449]=="other_output")
assert(#cache[1529]==77 and #cache[2605]==8 and #cache[2840]==37 and #cache[2853]==41 and times[35])
local function setup(m)
    m.faction,m.side,m.build="Horde","Horde","71427"
    return boot(m)
end
local function static(id,s)
    return "Model",s.ref or "item:"..id..":::::::::",1,levels[id],1,nil,nil,1,s.slot or "INVTYPE_WRIST",nil,1,s.class or 4,s.sub or 3,s.code or 0
end
local function level(link)return levels[number(link:match("item:(%d+)"))] end
local function journal()
    local logs=CraftDejaForeverAHPhaseFiveTests
    return table.concat(logs[#logs],"\n")
end

local oldLogs=CraftDejaForeverAHPhaseFiveTests
CraftDejaForeverAHPhaseFiveTests={}
check("live 563 metadata: 831 exact ID counts, transient C_Item plus unresolved control",function()
    local old=CraftDejaForeverAHPhaseFivePrices
    CraftDejaForeverAHPhaseFivePrices=nil
    local ids,lots,lookup,calls={}, {}, {},0
    local event,warm,known=0,0,0
    for id,row in pairs(snap.singles) do
        assert(row.seen==counts[id] and (row.bind=="unknown")==requests[id])
        if not requests[id] then known=known+1
        elseif sources[id]=="event" then event=event+1 else warm=warm+1 end
        ids[#ids+1]=id
    end
    table.sort(ids)
    assert(#ids==831 and event==811 and warm==1 and known==19 and requests[2302] and requests[13867])
    for _,id in ipairs(ids) do for j=1,counts[id] do lots[#lots+1]=id end end
    local m=model({series=true,profit=true,benchmark=true})
    m.wallTime=full
    local timer,blockMax,blockSum,blocks=m.host.timer,0,0,0
    m.host.timer=function(delay,fn)
        return timer(delay==0 and 1/79.3 or delay,function()
            local at=os.clock()
            fn()
            local dt=os.clock()-at
            blocks,blockMax,blockSum=blocks+1,math.max(blockMax,dt),blockSum+dt
        end)
    end
    local cmd=setup(m)
    local ah=m.host.api
    local n,reads,links=0,0,0
    function ah.ReplicateItems()m.hooks.ReplicateItems()end
    function ah.GetNumReplicateItems()return n end
    function ah.GetReplicateItemInfo(i)
        reads=reads+1
        return nil,nil,1,nil,nil,nil,nil,1,nil,100,nil,nil,nil,nil,nil,0,lots[i+1],true
    end
    function ah.GetReplicateItemLink(i)
        links=links+1
        local id=lots[i+1]
        return snap.singles[id].ref or "item:"..id..":::::::::"
    end
    function ah.MakeItemKey(id)
        lookup[id]=(lookup[id] or 0)+1
        local cold=(sources[id]=="event" and lookup[id]==1) or (requests[id] and lookup[id]>(sources[id]=="event" and 2 or 1))
        return {itemID=id,itemLevel=cold and 0 or levels[id],itemSuffix=0,battlePetSpeciesID=0}
    end
    function ah.GetItemKeyInfo(k)
        if k.itemLevel==0 then m.emit("ITEM_KEY_ITEM_INFO_RECEIVED",k.itemID);return end
        return {itemID=k.itemID,isCommodity=false,battlePetSpeciesID=0}
    end
    -- Synthetic availability only: 13867 always cold, 2302 once warm then cold,
    -- another item cold once and ready later. No new claims about live bindings.
    local delayed,tries=0,0
    for _,id in ipairs(ids) do if requests[id] and id~=13867 and id~=2302 then delayed=id;break end end
    function C_Item.GetItemInfo(id)
        calls=calls+1
        if id==delayed then tries=tries+1;if tries>1 then return static(id,snap.singles[id]) end end
        if id==13867 or requests[id] and (id==delayed or lookup[id]>(sources[id]=="event" and 2 or 1)) then return end
        return static(id,snap.singles[id])
    end
    C_Item.GetDetailedItemLevelInfo=level
    collectgarbage("collect")
    local mem,start=gcinfo(),os.clock()
    cmd("replicate 15")
    cmd(function()n=#lots;m.emit("REPLICATE_ITEM_LIST_UPDATE");m.advance(500)end)
    local elapsed=os.clock()-start
    collectgarbage("collect")
    local retained=gcinfo()-mem
    local singles=assert(CraftDejaForeverAHPhaseFivePrices.overview,journal():sub(-650)).singles
    local unknown=0
    for _,id in ipairs(ids) do
        local row=assert(singles[id],id)
        assert(row.key==snap.singles[id].key and row.seen==counts[id])
        if row.bind=="unknown" then unknown=unknown+1 end
    end
    print(("563 metadata %d IDs %d lots | unknown %d | 2302 %s 13867 %s | GetItemInfo %d keyInfo %d raw %d links %d reread %d Lua %.4fs retained %dKiB"):format(
        #ids,n,unknown,singles[2302].bind,singles[13867].bind,calls,tonumber(journal():match("Infoabrufe (%d+)")),reads,links,reads-2*n,elapsed,retained))
    print(("563 timer callbacks %d elapsed_sum_ms %.2f max_ms %.2f simulated_including_frames_s %s"):format(
        blocks,blockSum*1000,blockMax*1000,journal():match("replica_read | ([%d%.]+) s")))
    assert(singles[8214].ref and singles[8215].ref and singles[13867].bind=="unknown" and reads==2*n and m.register==0 and m.liveAlarms()==0)
    if red then assert(unknown==812 and singles[2302].bind=="unknown")
    else assert(unknown==1 and singles[2302].hint==22 and singles[delayed].ref and singles[13867].why=="item_info_missing") end
    CraftDejaForeverAHPhaseFivePrices=old
end)

-- Keep the original five targets fixed for event order tests even after changing ranking.
if app.recentInput then
    local products={}
    for id in pairs(selected) do products[app.referenceOutputs[id][1]]=true end
    for id,s in pairs(snap.singles) do if not products[id] then s.probe=false end end
end
local function replay(mode)
    local old=CraftDejaForeverAHPhaseFivePrices
    CraftDejaForeverAHPhaseFivePrices={schema=1,records={},overview=snap}
    local m=model({series=true,profit=true,detailLevels=levels})
    m.wallTime=detail
    local cmd=setup(m)
    local opts=app.hybridOptions("hybrid all")
    opts.items=true
    local plan=assert(app.profitPlan(opts,nil,true))
    local copy={}
    for id,k in pairs(keys) do copy[id]=k end
    local result,ids,stats=app.shortlist(plan,snap.scope,snap,copy,detail,{inspect=function()end})
    assert(#ids==16 and (stats.allocations or stats.eligible==800 and stats.partial==304) and ids[4]==2853)
    for _,e in ipairs(result.entries) do assert(selected[e.id]) end
    if not red then assert(stats.reason[2149]==(stats.allocations and "no_single_buyout" or "deferred_product_cap") and stats.reason[3449]=="other_output") end
    local a,seen=m.host.api,{}
    local detailReads=0
    function C_Item.GetItemInfo(id)
        if id==2853 then
            detailReads=detailReads+1
            if mode=="stable" and detailReads>1 then return end
            if mode=="rebound" and detailReads>1 then
                return "Model",snap.singles[id].ref,1,7,1,nil,nil,1,"INVTYPE_WRIST",nil,1,4,3,1
            end
        end
        return static(id,snap.singles[id])
    end
    C_Item.GetDetailedItemLevelInfo=level
    function a.GetItemKeyInfo(k)
        return {itemID=k.itemID,isPet=false,battlePetSpeciesID=0,isCommodity=not snap.singles[k.itemID],
            isEquipment=snap.singles[k.itemID]~=nil,itemName="Model",quality=1,iconFileID=1}
    end
    local function key(id)return {itemID=id,itemLevel=levels[id],itemSuffix=0,battlePetSpeciesID=0} end
    local function rows(id)return seen[id] or {} end
    local function qty(id)local n=0;for _,r in ipairs(rows(id)) do n=n+r.quantity end;return n end
    function a.HasSearchResults(k)return seen[k.itemID]~=nil end
    function a.GetNumItemSearchResults(k)return #rows(k.itemID) end
    function a.HasFullItemSearchResults(k)return seen[k.itemID]~=nil and not (m.tail and mode=="partial") end
    function a.GetItemSearchResultsQuantity(k)return qty(k.itemID) end
    local reads=0
    function a.GetItemSearchResultInfo(k,i)
        reads=reads+1
        m.readsInCallback=m.readsInCallback+1
        local r=rows(k.itemID)[i]
        if m.tail and k.itemID==2853 and i==41 then
            if mode=="nested" then m.foreign("SendSearchQuery",key(2853),{},false) end
            if mode=="price" or mode=="variant" then
                local changed={}
                for name,v in pairs(r) do changed[name]=v end
                if mode=="price" then changed.buyoutAmount=1 else changed.itemLink="item:2853:254:" end
                return changed
            end
        end
        return r
    end
    function a.GetNumCommoditySearchResults(id)return #rows(id) end
    function a.HasFullCommoditySearchResults(id)return seen[id]~=nil end
    function a.GetCommoditySearchResultsQuantity(id)return qty(id) end
    function a.GetCommoditySearchResultInfo(id,i)return rows(id)[i] end
    function a.SendSearchQuery(k,sort,sell)
        if m.tail and (mode=="search" or mode=="nested") then
            m.external=(m.external or 0)+1
            m.hooks.SendSearchQuery(k,sort,sell);return
        end
        m.sends=m.sends+1
        local id=k.itemID
        assert(ids[m.sends]==id and levels[id]==k.itemLevel and not seen[id] and m.readyAt==m.t)
        local single=snap.singles[id]
        local live=cache[id]
        local start=({1,10,19,28})[m.sends]
        local function later(offset,fn)
            m.host.timer(start and times[start+offset]-times[start] or offset*.025,fn)
        end
        m.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
        m.hooks.SendSearchQuery(k,sort,sell)
        later(3,function()m.emit("AUCTION_HOUSE_NEW_RESULTS_RECEIVED",key(id))end)
        later(4,function()m.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")end)
        if not single then later(5,function()m.emit("COMMODITY_SEARCH_RESULTS_RECEIVED")end) end
        local event=single and "ITEM_SEARCH_RESULTS_UPDATED" or "COMMODITY_SEARCH_RESULTS_UPDATED"
        later(single and 5 or 6,function()
            -- Only the first four snapshots are reconstructed from TXT. Later results are synthetic.
            seen[id]=live or {single and {itemKey=key(id),auctionID=id,quantity=1,buyoutAmount=400,
                itemLink=single.ref,containsOwnerItem=false,containsAccountItem=false,containsSocketedItem=false}
                or {itemID=id,auctionID=id,quantity=100,unitPrice=50,containsOwnerItem=false,
                    containsAccountItem=false,numOwnerItems=0,totalNumberOfOwners=1,owners={}}}
            m.emit(event,single and key(id) or id)
        end)
        later(single and 6 or 7,function()m.emit("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")end)
        if live then later(single and 7 or 8,function()
            if single then
                m.tail=true
                if mode=="search" then m.foreign("SendSearchQuery",key(id),{},false);return end
                local k=key(id)
                if mode=="suffix" then k.itemSuffix=1 end
                if mode=="other" then k=key(1529) end
                if mode=="newID" then m.emit(event,k,9999);return end
                m.emit(event,k)
                if mode=="duplicate" then m.emit(event,k) end
            else m.emit(event,id) end
        end) end
    end
    cmd("hybrid items all")
    cmd(function()m.advance(180)end)
    local s=journal()
    local state=s:match("ENDE %d+ | ([^ ]+)")
    print(("563 transition %s state=%s sends=%d itemRows=%d maxRows=%d listeners=%d timers=%d"):format(
        mode,tostring(state),m.sends,reads,m.peak,m.register,m.liveAlarms()))
    assert(m.register==0 and m.liveAlarms()==0 and m.peak<=40 and s:find("cleanup=complete",1,true))
    for j,c in ipairs({"reading","recorded","transition"}) do assert(s:find("report.queue.log."..(17+j)..".code%09"..c,1,true)) end
    if mode=="rebound" then
        assert(state=="done" and not s:find("Netto %-363") and s:find("metadata_conflict",1,true))
    elseif red or mode=="stable" then
        local _,same=s:gsub("A|2853/7/0/0|[^\n]-|comparable|","")
        local _,different=s:gsub("A|2853/7/0/0|[^\n]-|variant|","")
        local file=assert(io.open(arg[3]..".pair.lua","wb"))
        file:write("CraftDejaForeverAHPhaseFiveTests = {\n")
        for _,list in ipairs(CraftDejaForeverAHPhaseFiveTests) do
            file:write("{\n")
            for _,line in ipairs(list) do file:write(("%q,\n"):format(line)) end
            file:write("},\n")
        end
        file:write("}\n")
        file:close()
        assert(same==24 and different==17 and s:find("Kosten 406 | Erlös 45 | Gebühr 2 | Netto %-363"),s:sub(-920))
        if red then
            assert(m.sends==4 and state=="foreign" and s:find("report.queue.log.21.signal%09ITEM_SEARCH_RESULTS_UPDATED",1,true))
        else
            assert(state=="done" and m.sends==16 and s:find("previous_item_verified",1,true))
            assert(s:find("Handelsdaten 2853/7/0/0 | ok | preload",1,true) and reads==131)
            assert(s:find("P|165|2149|"..(stats.allocations and "no_single_buyout" or "deferred_product_cap"),1,true) and s:find("P|171|3449|other_output",1,true))
        end
    else
        if mode=="search" or mode=="nested" then assert(m.external==1) end
        local changed=mode=="variant" or mode=="price" or mode=="partial"
        assert(state==(changed and "changed" or "foreign") and m.sends==4)
        assert(s:find("abgeschlossen 4 | Commodity 3 | Einzelauktionen 1 | Commodity archiviert 3 | Einzelpreise archiviert 0",1,true))
        if changed or mode=="nested" or mode=="duplicate" or mode=="newID" then assert(not s:find("Netto %-363")) end
    end
    CraftDejaForeverAHPhaseFivePrices=old
end
check("live 563 prior item transition, four original snapshots plus synthetic continuation",function()replay("stable")end)
if not red then
    for _,mode in ipairs({"other","suffix","newID","search","price","variant","partial","nested","duplicate","rebound"}) do
        check("563 follow-up "..mode,function()replay(mode)end)
    end
end

CraftDejaForeverAHPhaseFiveTests=oldLogs
