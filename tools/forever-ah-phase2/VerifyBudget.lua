-- SPDX-License-Identifier: MIT
-- Two actual run IDs. Never use the summary, repeated profit display or later archive.
local app,model,boot,check,path,previous=...
local full,hybrid=1797288274,1797288466
local scope="Forever/3/Normal/Horde"
local overview={build="71427",scope=scope,at=1797288302,source="replicate",items={},status={},singles={}}
local raw,run,first,second,rows=false,nil,0,0,0
local live,prices,logs,levels,keys={},{},{},{},{}
local mCount,nCount,hints,retained,plans,deferred,selected=0,0,0,0,0,0,{}
local fallback,rawHints={},{}
local result={}
local function fields(l)
    local f={}
    for v in l:gmatch("[^|]+") do f[#f+1]=v end
    return f
end
for l in io.lines(path) do
    if l=="=== Rohdaten ===" then raw=true end
    if raw and l:find("^START ") then
        run=tonumber(l:match("^START 1%.0%.0%-phase5%.6%.3%.1 | 1%.60%.1 / 71427 / 16001 | (%d+)$"))
        if run==full then first=first+1 elseif run==hybrid then second=second+1 end
    elseif run==full then
        if l:match("^M|") then
            local f=fields(l)
            local id=tonumber(f[2])
            assert(not overview.status[id] and f[3]~="key_changed")
            overview.status[id]=f[3]
            if f[5]~="-" then keys[id]=f[5] end
            levels[id]=tonumber(f[15]:match("^%d+/(%d+)/"))
            fallback[id]=f[17]=="request_only" and f[11]==id.."/0/0/0"
            mCount=mCount+1
        elseif l:match("^N|") then
            local f=fields(l)
            local id=tonumber(f[2])
            assert(f[8]=="tradeable" and f[22]=="ok" and not overview.singles[id] and f[3]==id.."/"..levels[id].."/0/0")
            overview.singles[id]={key=f[3],class=tonumber(f[4]),sub=tonumber(f[5]),slot=f[6],code=tonumber(f[7]),
                bind=f[8],seen=tonumber(f[10]),hint=tonumber(f[11]),low=tonumber(f[12]),ref=f[20],probe=true}
            nCount=nCount+1
            if tonumber(f[11])>0 then hints=hints+1 end
            if fallback[id] then retained=retained+1 end
        elseif l:match("^K|") then
            local key,bad=l:match("^K|([^|]+)|(%d+)")
            local id=tonumber(key:match("^%d+"))
            local rec={id=id,bad=tonumber(bad),tiers={}}
            keys[id],overview.items[key]=key,rec
            for p,n in l:gmatch("|(%d+)=(%d+)") do rec.tiers[tonumber(p)]=tonumber(n) end
        elseif l:match("^H|") then
            local id=tonumber(l:match("^H|(%d+)"))
            rawHints[id]={}
            for p,n in l:gmatch("|(%d+)=(%d+)") do rawHints[id][tonumber(p)]=tonumber(n) end
        elseif l:match("^R |") then
            local id,p,n=l:match("^R | (%d+) | (%d+) | (%d+)")
            id=tonumber(id)
            local key=keys[id]
            overview.items[key]=overview.items[key] or {id=id,tiers={}}
            overview.items[key].tiers[tonumber(p)]=tonumber(n)
        elseif l:match("^Vergleich ") then
            local key,bad=l:match("^Vergleich ([^ ]+) .-unklar (%d+)")
            if overview.items[key] then overview.items[key].bad=tonumber(bad) end
        elseif l:match("^ENDE ") then assert(l:find("replica_read") and l:find("cleanup=complete"));live.full=true
        elseif l:find("gelesen 427153/427153",1,true) then live.lots=true
        elseif l:find("Rohziele 829",1,true) then live.probes=true end
    elseif run==hybrid and not live.duplicate then
        if l:match("^profit%s") then live.duplicate=true end
        if l=="Filter hybrid items all" then live.filter=true end
        if l:find("ENDE ")==1 then assert(l:find("done") and l:find("cleanup=complete"));live.done=true end
        local spell,reason=l:match("^P|%d+|(%d+)|([^|]+)")
        if spell then
            plans=plans+1
            if reason=="auction_check" then selected[tonumber(spell)]=true end
            if reason=="deferred_product_cap" then deferred=deferred+1 end
        end
        local k,v=l:match("^report%.([^%s]+)%s+(.+)")
        if k then
            local i,field=k:match("^queue%.log%.(%d+)%.(%a+)$")
            if i then
                i=tonumber(i)
                logs[i]=logs[i] or {}
                logs[i][field]=v
            else live[k]=v end
        end
        if l:find("Detailbefunde | abgeschlossen 8 | Commodity 3 | Einzelauktionen 5",1,true) then live.details=true end
        local id,net=l:match("^Vergleich (%d+) | .- | Netto ([-%d]+)")
        if id and not result[id] then result[id]=tonumber(net);rows=rows+1 end
        local key,num=l:match("^Einzelauktion ([^ ]+) | (%d+) Lose")
        if key then prices[key]=tonumber(num) end
        key=l:match("^(%d+/%d+/0/0) | Neu |")
        if key then live.current=key;prices[key]=0 end
        if l:match("^%d+ | %d+ | %d+ | %d+ | %a+$") then prices[live.current]=prices[live.current]+1 end
    end
end
for id,h in pairs(rawHints) do
    if keys[id] and overview.items[keys[id]] then overview.items[keys[id]].hints=h end
end
for id,k in pairs(keys) do
    local rec=overview.items[k]
    if not rec or not (next(rec.tiers) or rec.hints) then keys[id]=nil;overview.items[k]=nil end
end
assert(first==1 and second==1 and live.full and live.probes and live.lots and live.done and live.filter)
assert(mCount==2434 and nCount==829 and hints==689 and retained==809 and plans==2512 and deferred==793)
assert(live.registered=="59" and live.removed=="59" and live.nativeSends=="8" and live.details)
assert(live.freshness=="unverified" and live.attribution=="unverified")
assert(rows==5 and result["2149"]==-60 and result["2153"]==107 and result["2160"]==-124 and result["2162"]==-45 and result["2385"]==57)
local tails,max,count=0,0,0
for key,n in pairs(prices) do max=math.max(max,n);count=count+1 end
for i,r in ipairs(logs) do
    if r.code=="previous_item_pending" then
        assert(logs[i-1].code=="transition" and logs[i+1].code=="previous_item_verified" and logs[i+1].signal==r.signal
            and logs[i+2].code=="preparing" and logs[i+3].code=="returned" and prices[r.signal])
        tails=tails+1
    end
end
assert(tails==5 and max==126 and count==8)
print("LIVE 71427 427153/427153 M=2434 N=829 hint=689 request_only=809 P=2512 8/8 tails=5 peak=126 59/59")
local old=CraftDejaForeverAHPhaseFivePrices
local function setup(m)
    m.faction,m.side,m.build,m.wallTime="Horde","Horde","71427",hybrid
    return boot(m)
end
setup(model({series=true,profit=true}))
local opts=app.hybridOptions("hybrid all")
opts.items=true
local plan=assert(app.profitPlan(opts,nil,true))
local function copy(t)local u={};for k,v in pairs(t) do u[k]=v end;return u end
local book=app.newNativeAHPriceStore({schema=1,records={}})
if arg[7] then
    -- Optional local comparison with the saved pre-hybrid overview.
    local chunk=assert(loadfile(arg[7]))
    local env={}
    setfenv(chunk,env)()
    local root=env.CraftDejaForeverAHPhaseFivePrices
    local snap=root.overview
    assert(snap.scope==scope and snap.at==overview.at and snap.build==overview.build)
    for id,s in pairs(overview.singles) do
        local rec=snap.singles[id]
        for k,v in pairs(s) do assert((rec[k] or (k=="hint" and 0))==v,id.." "..k.." "..tostring(rec[k]).." "..tostring(v)) end
    end
    for key,s in pairs(overview.items) do
        local rec=snap.items[key]
        assert(rec.id==s.id and rec.bad==s.bad)
        for p,q in pairs(rec.tiers) do assert(s.tiers[p]==q) end
        for p,q in pairs(s.tiers) do assert(rec.tiers[p]==q) end
    end
    for k in pairs(snap.items) do assert(overview.items[k],k) end
    overview,book=snap,app.newNativeAHPriceStore(root)
    print("MATCH pre-hybrid saved overview N/K")
end
local function choose()
    return app.shortlist(plan,scope,overview,copy(keys),hybrid,book)
end
local chosen,ids,stats=choose()
assert(chosen and #ids<=29)
local function audit(p,targets,s,verbose)
    local seen,n,uses={},0,0
    local spells={}
    for i,e in ipairs(p.entries) do
        local add,share={},{}
        local function need(id)
            if id==3371 then return end
            local key=p.expected[id]
            assert(key and (key==keys[id] or p.itemKeys[id]==key))
            uses=uses+1
            if not seen[id] then add[#add+1]=key;seen[id]=key;n=n+1
            else assert(seen[id]==key);share[#share+1]=key end
        end
        need(e.output)
        for id in pairs(e.ingredients) do need(id) end
        if s.allocations then assert(#add==s.allocations[i].extra) end
        if previous then assert(selected[e.id]) end
        table.sort(add);table.sort(share)
        spells[#spells+1]=e.id
        if verbose then print(("spell %d add %s shared %s"):format(e.id,table.concat(add,","),table.concat(share,","))) end
    end
    for _,id in ipairs(targets) do assert(seen[id]);seen[id]=nil end
    assert(not next(seen) and n==#targets)
    if verbose then print(("PLAN candidates=%d partial=%d selected=%d targets=%d uses=%d shared=%d deferred=%d"):format(
        s.eligible,s.partial,#spells,n,uses,uses-n,s.deferred)) end
    return table.concat(spells,",")
end
local order=audit(chosen,ids,stats,true)
if previous then assert(#ids==8 and #chosen.entries==5 and stats.eligible==798 and stats.partial==295) end
local samples={}
for i=1,21 do
    collectgarbage("collect")
    local t=os.clock()
    local p,targets,s=choose()
    samples[i]=(os.clock()-t)*1000
    assert(audit(p,targets,s)==order)
end
table.sort(samples)
print(("21 plans min/median/max ms %.2f/%.2f/%.2f"):format(samples[1],samples[11],samples[21]))
if previous then return end
local partial,other=0,0
for _,e in ipairs(plan.entries) do
    local why=stats.reason[e.id]
    if why=="auction_check" or why=="deferred_query_budget" then
        local marked,incomplete=false,false
        for id in pairs(e.ingredients) do
            local rec=overview.items[keys[id]]
            marked=marked or overview.status[id]=="partial"
            incomplete=incomplete or rec and rec.bad>0
        end
        if marked then partial=partial+1 elseif incomplete then other=other+1 end
    end
end
print(("Quality full-scan marked partial=%d other incomplete tiers=%d"):format(partial,other))
assert(partial==295 and partial+other==stats.partial)

check("564 actual plan: exact budget, only complete bundles, shared targets",function()
    assert(stats.products>5 and #ids==29 and stats.used==29 and stats.shared==24 and stats.deferred==787)
    for id,reason in pairs(stats.reason) do
        if reason=="deferred_query_budget" then assert(tonumber(stats.gaps[id]:match("extra=(%d+)"))>0) end
    end
    local text=app.testProfit(chosen,scope,book,{},hybrid)
    assert(not text:match("Netto %-?%d"))
    local reversed={entries={},options=opts}
    for i=#plan.entries,1,-1 do table.insert(reversed.entries,plan.entries[i]) end
    local a,b,c=app.shortlist(reversed,scope,overview,copy(keys),hybrid,book)
    assert(audit(a,b,c)==order)
end)
check("564 marginal cost 29/30, time, variants, unsupported and partial targets",function()
    local s={items={},status={},singles={},scope=scope,at=overview.at,build=overview.build,source="replicate"}
    local k={[20]="20/1/0/0"}
    local input={id=20,tiers={[1]=1,[400]=2},bad=0}
    s.items[k[20]]=input
    local p={options=opts,entries={}}
    for i=1,29 do
        local id=1000+i
        s.singles[id]={key=id.."/1/0/0",ref="item:"..id,low=100,bind="tradeable",seen=1,probe=true}
        p.entries[i]={skill=165,output=id,id=i,units=1,ingredients={[20]=1}}
    end
    local function run(b)return app.shortlist(p,scope,s,k,hybrid,b or book) end
    local a,b,c=run()
    assert(#a.entries==28 and #b==29 and c.shared==27 and c.used==29 and not a.expected[1029]
        and c.reason[29]=="deferred_query_budget" and c.gaps[29]=="extra=1")
    local q={status="recent_observation",updatedAt=hybrid,quantity=10,
        rows={{quantity=10,ownerQuantity=0,unitCopper=1,containsAccount=false}}}
    local cached={inspect=function(m,key,t,age)
        assert(m==scope and key==k[20] and t==hybrid and age==600)
        return q
    end}
    a,b,c=run(cached)
    assert(#b==30 and #a.entries==29 and c.used==29 and c.cached==1)
    q.updatedAt=s.at-1
    assert(select(3,run(cached)).used==29 and select(3,run(cached)).cached==0)
    q.updatedAt=hybrid;q.latestAttempt="incomplete"
    assert(select(3,run(cached)).cached==0)
    p.entries={p.entries[1],p.entries[2]}
    p.entries[1].ingredients[20]=2
    a,b,c=run()
    assert(a.entries[1].id==2 and c.positive==1) -- second tier makes spell 1 unprofitable
    p.entries[1].output=1002
    a,b,c=run()
    assert(#a.entries==2 and c.products==1 and #b==2 and c.allocations[2].extra==0)
    input.bad=1;input.tiers={}
    a,b,c=run()
    assert(c.partial==2 and c.positive==0 and a.checks[1]:find("offen"))
    s.items["20/2/0/0"]={id=20,tiers={},bad=0}
    a,b,c=run()
    assert(not a and c.gaps[1]=="20:key_conflict" and c.used==0)
    s.items["20/2/0/0"]=nil
    s.singles[20]=s.singles[1001]
    assert(select(3,run()).reason[1]=="single_input")
    s.singles[20]=nil
    s.singles[1002].probe=false
    assert(select(3,run()).reason[1]=="no_single_buyout")
    s.singles[1002].probe=true
    k[1002]="1002/1/0/0"
    assert(select(3,run()).reason[1]=="key_conflict")
    k[1002]=nil;k[20]=nil;s.items={}
    assert(select(3,run()).reason[1]=="missing_key")
    assert(not app.shortlist(p,"wrong",s,k,hybrid,book))
    assert(not app.shortlist(p,scope,s,k,s.at+901,book))
end)

-- Run the real client entry point with synthetic replies for ALL selected keys.
local function simulate(mode)
    CraftDejaForeverAHPhaseFivePrices={schema=1,records={},overview=overview}
    CraftDejaForeverAHPhaseFiveTests={}
    local m=model({series=true,profit=true,detailLevels=levels})
    local cmd=setup(m)
    local a=m.host.api
    local function key(id)return {itemID=id,itemLevel=levels[id],itemSuffix=0,battlePetSpeciesID=0} end
    function C_Item.GetItemInfo(id)
        local s=overview.singles[id]
        if s then return "Model",s.ref,1,levels[id],1,nil,nil,1,s.slot,nil,1,s.class,s.sub,s.code end
    end
    function C_Item.GetDetailedItemLevelInfo(link)return levels[tonumber(link:match("item:(%d+)"))] end
    function a.GetItemKeyInfo(k)
        local item=overview.singles[k.itemID]~=nil
        return {itemID=k.itemID,isPet=false,battlePetSpeciesID=0,isCommodity=not item,isEquipment=item,itemName="Model",quality=1,iconFileID=1}
    end
    local function size(id)return m.cache[id] and 1 or 0 end
    function a.GetNumItemSearchResults(k)return size(k.itemID) end
    function a.GetItemSearchResultsQuantity(k)return size(k.itemID) end
    function a.GetItemSearchResultInfo(k,i)
        assert(i==1)
        local id=k.itemID
        return {itemKey=key(id),auctionID=id,quantity=1,buyoutAmount=1,itemLink=overview.singles[id].ref,
            containsOwnerItem=false,containsAccountItem=false,containsSocketedItem=false}
    end
    function a.SendSearchQuery(k,sort,sell)
        m.sends=m.sends+1
        local id=k.itemID
        assert(ids[m.sends]==id and not m.cache[id] and m.readyAt==m.t and k.itemLevel==levels[id])
        m.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
        m.hooks.SendSearchQuery(k,sort,sell)
        local single=overview.singles[id]
        m.host.timer(.08,function()
            if mode=="abort" and m.sends==2 then m.foreign("PostItem");return end
            m.emit("AUCTION_HOUSE_NEW_RESULTS_RECEIVED",key(id))
            m.emit("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")
            m.cache[id]={}
            if single then m.emit("ITEM_SEARCH_RESULTS_UPDATED",key(id))
            else
                for i=1,(mode=="partial" and id==14048 and 129 or 1) do
                    m.cache[id][i]={itemID=id,auctionID=id*1000+i,quantity=100,unitPrice=100+i,
                        containsOwnerItem=false,containsAccountItem=false,numOwnerItems=0,totalNumberOfOwners=1,owners={}}
                end
                m.emit("COMMODITY_SEARCH_RESULTS_RECEIVED")
                m.emit("COMMODITY_SEARCH_RESULTS_UPDATED",id)
            end
        end)
        m.host.timer(.18,function()m.emit("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")end)
    end
    local view=arg[6]=="new" and app.newWorkshop and assert(loadfile("tools/forever-ah-phase2/VerifyView.lua"))()
    if view and mode=="done" then view(m,cmd,nil,app,"pre") end
    cmd("hybrid items all")
    cmd(function()m.advance(180)end)
    local lines=CraftDejaForeverAHPhaseFiveTests[1]
    local s=table.concat(lines,"\n")
    local state=s:match("ENDE %d+ | ([^ ]+)")
    print(("SIMULATED %s state=%s sends=%d listeners=%d timers=%d %s"):format(mode,tostring(state),m.sends,m.register,m.liveAlarms(),
        s:match("Rezeptabdeckung[^\n]+") or s:sub(-430)))
    assert(m.register==0 and m.liveAlarms()==0 and s:find("cleanup=complete",1,true))
    assert(not s:find("Berichtsfehler") and s:find("Abfragebudget 29/29") and s:find("Abfragebilanz | gesendet "..m.sends,1,true))
    if view and mode~="done" then view(m,cmd,s,app,mode) end
    if mode=="abort" then assert(state=="foreign" and m.sends==2)
    elseif mode=="partial" then
        assert(state=="partial" and m.sends==29 and s:find("TEILERGEBNIS") and s:find("Detailgrenze"))
        assert(s:match("Vergleich 1292941 [^\n]+Detail offen | Netto %?"))
    else
        assert(state=="done" and m.sends==29 and s:find("Rezeptabdeckung 11/11") and s:find("Treffer 0/11"))
        assert(s:match("Vergleich 1292941 | Vorauswahl positiv [^\n]+Netto %-"))
        local file=assert(io.open(arg[3]..".example.lua","wb"))
        file:write("CraftDejaForeverAHPhaseFiveTests = {\n{\n")
        for _,line in ipairs(lines) do
            file:write(("%q,\n"):format(line))
            if line:match("^CDJ5|START ") then file:write('"CDJ5|OFFLINE-SIMULATION: alle Detailantworten, Preise und Laufzeiten simuliert",\n') end
        end
        file:write("}\n}\n")
        file:close()
    end
end
local saved=CraftDejaForeverAHPhaseFiveTests
for _,mode in ipairs({"done","partial","abort"}) do
    check("564 simulated detail path "..mode,function() simulate(mode) end)
end
CraftDejaForeverAHPhaseFivePrices=old
CraftDejaForeverAHPhaseFiveTests=saved
