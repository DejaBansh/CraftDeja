-- SPDX-License-Identifier: MIT
local addonName, addon = ...
local VERSION = "1.0.0-review.4"
-- Deliberate artifact-wide lock. A separately approved activation build is required.
local approved = false
local phase3 = false
local phase4 = false
local label=addon.profitPlan and "Phase 5" or phase4 and "Phase 4" or phase3 and "Phase 3" or "Phase 2"

local function timerIsValid(handle)
    local kind=type(handle)
    return (kind=="table" or kind=="userdata") and type(handle.Cancel)=="function"
        and type(handle.IsCancelled)=="function"
end
local function currentFrame()
    return AuctionHouseFrame
end
local function emptyBrowse()
    local frame=currentFrame()
    if not frame or not frame:IsShown() or frame:GetDisplayMode()~=AuctionHouseFrameDisplayMode.Buy or
        frame.isDisplayingFavorites then return false end
    local browse=frame:GetBrowseResultsFrame()
    local box=frame.SearchBar and frame.SearchBar.SearchBox
    return browse and browse.searchStarted==false and type(browse.browseResults)=="table"
        and next(browse.browseResults)==nil and box and box:GetText()==""
end
local function inPurchase()
    local frame=currentFrame()
    if not frame or not frame.BuyDialog then return nil end
    if frame.BuyDialog:IsShown() then return true end
    for _,popup in ipairs(AuctionHouseFramePopups) do
        if StaticPopup_FindVisible(popup) then return true end
    end
    return false
end
local function preflight()
    if not addon.clientBuild("transport")
        or type(GetTimePreciseSec)~="function" or type(GetServerTime)~="function"
        or not AuctionHouseFrameDisplayMode or not C_AuctionHouse or
        Enum.AuctionHouseSortOrder.Price~=0 or type(AuctionHouseFramePopups)~="table" then return false end
    for i=1,C_AddOns.GetNumAddOns() do
        if C_AddOns.IsAddOnLoaded(i) then
            local name=C_AddOns.GetAddOnInfo(i)
            if type(name)~="string" or (name~=addonName and not name:match("^Blizzard_")) then
                return false
            end
        end
    end
    local frame=currentFrame()
    return frame and frame:IsShown() and frame:GetDisplayMode()==AuctionHouseFrameDisplayMode.Buy
        and not frame.isDisplayingFavorites and inPurchase()==false
end

local function write(message)
    print("CraftDeja AH "..label.." · "..message)
end
local function priceStore()
    if CraftDejaForeverAHPhaseFourPrices==nil then
        CraftDejaForeverAHPhaseFourPrices={schema=1,records={}}
    end
    return addon.newNativeAHPriceStore(CraftDejaForeverAHPhaseFourPrices)
end
local function observationScope(selection,requireOpen)
    local book,reason=priceStore()
    if not book then return nil,reason end
    return addon.resolveMarket(CraftDejaForeverAHPhaseFourPrices,selection,requireOpen)
end
local scanMarket,scanOwner
local reused={}
local started,totalSeconds
local diagnostic,panel,plan,hybrid,targetCount
local saveCompletion,workshop
local journal
local session=addon.skillSession
local function fps()
    if type(GetFramerate)=="function" then return GetFramerate() end
end
local function saveLines(text)
    if not journal then return end
    for line in text:gmatch("[^\r\n]+") do
        -- One printable record per SavedVariables string, independent of Lua escaping.
        local safe=line:gsub("%%","%%25"):gsub('"',"%%22"):gsub("\\","%%5C"):gsub("\t","%%09")
        journal[#journal+1]="CDJ5|"..safe
        if session and not journal.skill and (line:find("^ENDE ") or line:find("cleanup=") or
            line:find("^Abfragebilanz") or line:find("^Detailgrenze") or line:find("^Berichtsfehler")) then
            session.write("scan",line)
        end
    end
end
local function memory(label)
    if type(gcinfo)=="function" then
        local ok,kib=pcall(gcinfo)
        if ok and type(kib)=="number" then saveLines(("Lua-Heap %s %.0f KiB (gesamt)"):format(label,kib)) end
    end
end
local function beginJournal(skill)
    if not CraftDejaForeverAHPhaseFiveTests then CraftDejaForeverAHPhaseFiveTests={} end
    local history=CraftDejaForeverAHPhaseFiveTests
    -- Keep legacy journals untouched. Bound this format to six runs.
    local first,n
    for i,run in ipairs(history) do
        if type(run)=="table" and run.format==VERSION and run.skill==skill then first=first or i;n=(n or 0)+1 end
    end
    if n and n>=6 then table.remove(history,first) end
    journal={format=VERSION,skill=skill}
    history[#history+1]=journal
    local version,build,_,interface=GetBuildInfo()
    saveLines(("START %s | %s / %s / %s | %s"):format(VERSION,version,build,interface,GetServerTime()))
    memory("Start")
    saveLines("Taschenplan = Zeit | Spell | Herstellungen | erlernt | Geld | Einkauf | Restgeld | Materialwert | Netto (Kupfer, ? unbekannt)")
    saveLines("Zukauf = Item | Bedarf | Taschenbestand | Zukaufbedarf | gedeckt | ungedeckt | Zahlung (Kupfer, ? unbekannt)")
end
-- One owner, one continuously observed queue, no price archive or profit input.
local replica
local function newReplica()
    local r={history=CraftDejaForeverAHPhaseFiveTests,unknown=0,read=0,rows={},generation=0,verified=0,tokens=0,loads=0,signals=0,blocks=0,maxBlock=0}
    r.overBudget,r.rechecked=0,0
    r.meta,r.seen,r.status,r.unsupported={},{},{},0
    local durations,counts={},{}
    r.previous={}
    local first,last,ended,frames,lowest,sum=nil,nil,nil,0,nil,0
    local sample={}
    local _,ids=addon.profitPlan()
    for _,id in ipairs(ids) do sample[id]=true end
    local player=UnitName and UnitName("player")
    function r.auction(id,key,link,n,lot,full,owner,realm,sale)
        local own=player and (owner==player or realm and realm:match("^[^-]+")==player)
        if r.variant then r.variant(id,link) end
        addon.itemHint(r,id,key,link,n,lot,full,own,sale)
    end
    function r.block(elapsed,part)
        r.blocks=r.blocks+1
        counts[part]=(counts[part] or 0)+1
        durations[part]=(durations[part] or 0)+elapsed
        local now=GetTimePreciseSec()
        if last~=part then
            if last then saveLines(("Abschnitt %s | %.3f s inkl. Frames | %.3f ms Blocksumme | %d Blöcke"):format(last,ended-first,durations[last]*1000,counts[last])) end
            last,first=part,now-elapsed
        end
        ended=now
        if r.blocks%30==1 then
            local value=fps()
            if value and value>0 then
                frames,sum=frames+1,sum+value
                lowest=math.min(lowest or value,value)
            end
        end
        if elapsed>0.002 then r.overBudget=r.overBudget+1 end
        if elapsed>=r.maxBlock then r.maxBlock,r.slowest=elapsed,part end
    end
    function r.reset(g,total,elapsed)
        saveLines(("Update G%d | %.6f s | n=%d | verworfen %d Zeilen"):format(g,elapsed,total,r.read))
        r.generation,r.total,r.response=g,total,elapsed
        r.rows,r.unknown,r.read={},0,0
    end
    function r.row(id,count,buyout,full,link)
        local entry=r.rows[id]
        if not entry then entry={quantity=0,tiers={},bad=0};r.rows[id]=entry end
        local linked=type(link)=="string" and tonumber(link:match("item:(%d+)"))
        if sample[id] then saveLines(("G%d Los | %d | %s | %s | Info=%s | LinkID=%s"):format(r.generation,id,tostring(count),tostring(buyout),tostring(full),tostring(linked))) end
        local issue
        if linked and linked~=id then issue="wrong_link"
        elseif type(count)~="number" or count<=0 or count%1~=0
            or type(buyout)~="number" or buyout<=0 or buyout%count~=0 then issue="invalid_lot"
        elseif link and not linked then issue="invalid_link"
        elseif full~=true or not linked then issue="missing_info" end
        if issue then
            entry.bad=entry.bad+1
            entry[issue]=(entry[issue] or 0)+1
            if issue=="missing_info" then
                -- Only a ranking hint after two matching raw passes, key and commodity checks.
                entry.hints=entry.hints or {}
                local unit=buyout/count
                entry.hints[unit]=(entry.hints[unit] or 0)+count
            end
            return
        end
        local unit=buyout/count
        entry.quantity=entry.quantity+count
        entry.tiers[unit]=(entry.tiers[unit] or 0)+count
    end
    -- Compact tier evidence for the expanded catalogue. One small batch per frame.
    local cursor=1
    local totals={}
    local function absent(id)
        if C_Item.DoesItemExistByID and C_Item.DoesItemExistByID(id)==false then return "unknown_item" end
        -- Only consult already cached native data. A missing listing never proves binding.
        if C_Item.IsItemDataCachedByID and C_Item.IsItemDataCachedByID(id) and C_Item.GetItemInfo then
            local bind=select(14,C_Item.GetItemInfo(id))
            if Enum.ItemBind and bind==Enum.ItemBind.OnAcquire and bind~=nil then return "bind_on_pickup" end
        end
        return "no_listing"
    end
    function r.exportNext()
        local start=GetTimePreciseSec()
        for i=cursor,math.min(cursor+79,#r.ids) do
            local id=r.ids[i]
            cursor=i+1
            if r.watchInfo then r.watchInfo(id) end
            local row=r.rows[id]
            local status=r.meta[id] or absent(id)
            if row then
                if row.wrong_link or row.invalid_link then status="invalid_link"
                elseif row.invalid_lot then status="invalid_lot"
                elseif row.bad>0 then status=next(row.tiers) and "partial" or "missing_info" end
            end
            r.status[id]=status
            totals[status]=(totals[status] or 0)+1
            local rec=r.perID[id]
            local checked=row~=nil
            saveLines(table.concat({"M",id,status,r.seen[id] or 0,r.keys[id] or "-",
                checked and (row.missing_info or 0) or "-",
                checked and ((row.wrong_link or 0)+(row.invalid_link or 0)) or "-",
                checked and (row.invalid_lot or 0) or "-",r.previous[id] or "-",
                r.meta[id] or "-",rec and rec.last or "-",rec and rec.reads or 0,
                rec and rec.events or 0,checked and r.seen[id] or 0,
                rec and rec.confirmed or "-",rec and rec.source or "-",
                rec and rec.requestOnly and "request_only" or "-"},"|"))
            if r.singles and r.singles[id] then saveLines(addon.itemEvidence(id,r.singles[id],r.seen[id])) end
            if row and row.hints then
                local hints={"H",id}
                for price,qty in pairs(row.hints) do hints[#hints+1]=price.."="..qty end
                saveLines(table.concat(hints,"|"))
            end
            if not sample[id] and r.keys[id] and row then
                local row=r.rows[id]
                local parts={"K",r.keys[id],tostring(row.bad)}
                for price,qty in pairs(row.tiers) do parts[#parts+1]=price.."="..qty end
                saveLines(table.concat(parts,"|"))
            end
            if GetTimePreciseSec()-start>=0.0015 then break end
        end
        return cursor>#r.ids
    end
    function r.finish(report)
        local valid=report.state=="replica_read" and report.cleanup=="complete" and report.nativeHook==1
            and report.nativeSends==1 and report.omitted==0 and r.read>0 and r.read==r.total and r.verified==r.total
        saveLines(("Rohprüfung %d/%s | Metadaten angefordert %d | Tokenstatus %d"):format(r.verified,tostring(r.total),r.loads,r.tokens))
        saveLines(("Signale %d | erstes %.6f s | letztes %.6f s | Lesestände %d"):format(r.signals,r.first or 0,r.last or 0,r.generation))
        saveLines(("Endstand %s | Blöcke %d | Max %.3f ms"):format(valid and ("G"..r.generation) or "unbestätigt",r.blocks,r.maxBlock*1000))
        saveLines(("Replicate | gelesen %d/%s | Antwort %s s | ID fehlt %d | Hypothese Lospreis/Menge | Vollkey und Frische offen"):format(
            r.read,tostring(r.total),tostring(r.response),r.unknown))
        saveLines(("Schlüssel | Infoabrufe %d | ereignisbasiert %d | davon aufgelöst %d | wiederverwendet %d | Losnachlesungen vermieden %d"):format(
            r.lookups or 0,r.eventReads or 0,r.eventHits or 0,r.cacheHits or 0,r.avoided or 0))
        saveLines(("Blockzeit inkl. Getter | >2ms %d | Spitze %s | Lose nachgeprüft %d"):format(r.overBudget,r.slowest or "?",r.rechecked))
        saveLines("Item-Metadatenereignisse "..(r.metadataEvents or 0).." | K=Vollkey|unklar|Kupfer=Stück")
        if last then saveLines(("Abschnitt %s | %.3f s inkl. Frames | %.3f ms Blocksumme | %d Blöcke"):format(last,ended-first,durations[last]*1000,counts[last])) end
        if frames>0 then saveLines(("FPS | n=%d | min %.1f | Mittel %.1f"):format(frames,lowest,sum/frames)) end
        if not valid then return end
        local localTime=totalSeconds-r.first
        if localTime and localTime>0 then
            saveLines(("Nach Antwort %.3f s | %.3f s je 100000 Lose inkl. Frames"):format(localTime,localTime*100000/r.read))
        end
        saveLines("M=ID|Status|Lose|Commodity-Key|Losinfo fehlt|Linkfehler|Losfehler|vor Nachprüfung|Schlüsselstatus|letzter Key|Infoabrufe|Signale|bewertete Lose|bestätigter Vollkey|Quelle|Rückfall · -=nicht geprüft · H=nur Vorauswahl")
        if r.singles then
            local total,possible,hints,bound,unknown,resolved=0,0,0,0,0,0
            for _,s in pairs(r.singles) do
                total=total+1
                if s.probe and s.bind~="bound" then possible=possible+1 end
                if not s.why and s.ref then resolved=resolved+1 end
                if s.low and s.bind=="tradeable" and not s.why then hints=hints+1 end
                if s.bind=="bound" then bound=bound+1 elseif s.bind=="unknown" then unknown=unknown+1 end
            end
            saveLines(("Einzelmarkt %d IDs | Rohziele %d | Handelsdaten komplett %d | vergleichbare Hinweise %d | gebunden %d | Bindung offen %d"):format(total,possible,resolved,hints,bound,unknown))
        end
        local reasons={}
        for name,n in pairs(totals) do reasons[#reasons+1]=name.."="..n end
        table.sort(reasons)
        saveLines("ID-Bilanz "..table.concat(reasons," "))
        local book=priceStore()
        saveLines("N=ID|Key|Klasse|Sub|Slot|BindCode|Bindung|Lose|gelesen|Hinweise|Min|Variante|Mehrstück|Gebot|Eigenhinweis|gebunden|offen|ungültig|Basis|Beispiel|Metadatenstatus|Abrufphase|Infoabrufe")
        local overview={watch=r.watch,source="replicate",build=select(2,GetBuildInfo()),singles=r.singles,scope=r.scope,at=r.at,items={},unknown=r.unknown,status=r.status}
        local latest=r.history.lastDetail
        local kept,open=0,0
        for id,state in pairs(r.meta) do
            if state~="non_commodity" and state~="identity_conflict" and state~="key_changed" and not r.keys[id] then open=open+1 end
        end
        for _,id in ipairs(r.ids or {}) do
            local row=r.rows[id]
            local key=r.keys and r.keys[id]
            if row and key and (next(row.tiers) or row.hints) then
                if next(row.tiers) then kept=kept+1 end
                overview.items[key]={id=id,tiers=row.tiers,bad=row.bad,hints=row.hints}
            end
            if sample[id] then
            local ref=key and r.scope and book.inspect(r.scope,key,GetServerTime())
            local expected={}
            local recent=latest and latest.scope==r.scope and latest.items[key]
            if recent and recent.updatedAt<=GetServerTime() and (not ref or recent.updatedAt>=ref.updatedAt) then
                ref=recent
                for price,qty in pairs(ref.tiers) do expected[price]=qty end
            end
            for _,tier in ipairs(ref and ref.rows or {}) do
                expected[tier.unitCopper]=(expected[tier.unitCopper] or 0)+tier.quantity
            end
            local delta,levels=0,0
            for price,count in pairs(row and row.tiers or {}) do
                delta=delta+math.abs(count-(expected[price] or 0))
                expected[price]=nil
                levels=levels+1
                saveLines(("R | %d | %d | %d"):format(id,price,count))
            end
            for _,count in pairs(expected) do delta=delta+count end
            saveLines(("Vergleich %s | Stufen %d | Stück %s | unklar %d | Detail %s Stück, Alter %s s | Summe absoluter Staffelabweichungen %s"):format(
                key or id,levels,row and row.quantity or "?",row and row.bad or 0,
                ref and ref.quantity or "?",ref and (GetServerTime()-ref.updatedAt) or "?",ref and row and r.unknown==0 and row.bad==0 and delta or "?"))
        end
        end
        saveLines(("Markt-IDs %d | keine Commodity %d | Metadaten offen %d | ohne Übersicht %d"):format(kept,r.unsupported,open,#r.ids-kept))
        if book and r.scope and r.unknown==0 and (next(overview.items) or r.singles) and addon.resolveMarket(CraftDejaForeverAHPhaseFourPrices)==r.scope then
            -- One bounded diagnostic snapshot. Never write these tiers to detail records.
            CraftDejaForeverAHPhaseFourPrices.overview=overview
            if r.watch then
                saveLines(("Watch Vollscan | Kandidaten %d | unbekannt %d | Überlauf %d"):format(r.watch.active,r.watch.unknown,r.watch.overflow))
            end
            if workshop then workshop.saved=true end
            saveLines("Marktübersicht gespeichert | nur Vorauswahl | "..r.scope.." | "..r.at)
        end
    end
    saveLines("Replicate | nur Vergleich | keine Preisübernahme")
    if addon.watch then addon.watch.attach(r) end
    return r
end
local benchmark
local function newBenchmark(start,delay)
    local b={deadline=start+420,previous={},due=start+delay}
    local stage,bestRate,s,waiting,confirmedTime=0,0,nil,nil,0
    local function progress()
        write(("Benchmark %d/2 · %.2f s · %d/29 · Bestwert %.2f/min"):format(stage,s.delay,s.n,bestRate))
    end
    local function begin(at)
        stage=stage+1
        s={items={},start=at,delay=delay,n=0,sum=0,max=0,response=0,blocked=0,rows=0}
        saveLines(("Durchlauf %d | Pause %.2f s | Start %.6f"):format(stage,s.delay,at))
        progress()
    end
    function b.ready(value,at)
        if value==false then waiting=waiting or at
        elseif value==true and waiting then s.blocked=s.blocked+at-waiting;waiting=nil end
    end
    local function summary(at)
        local elapsed=at-s.start
        local rate=elapsed>0 and s.n*60/elapsed or 0
        if s.n==29 then
            bestRate=math.max(bestRate,rate)
            confirmedTime=confirmedTime+elapsed
        end
        saveLines(("Stufe %d | %.2f s | voll %d/29 | %d Zeilen | Dauer %.4f s | %.3f/min | Mittel %s | Max %s | Antwort gesamt %.4f s | Ready=false beobachtet %.4f s"):format(
            stage,s.delay,s.n,s.rows,elapsed,rate,s.n>0 and ("%.4f"):format(s.sum/s.n) or "-",s.n>0 and ("%.4f"):format(s.max) or "-",
            s.response,s.blocked+(waiting and at-waiting or 0)))
    end
    function b.record(index,id,r,sent,at,response)
        local duration=at-sent
        s.n=s.n+1
        s.sum,s.max=s.sum+duration,math.max(s.max,duration)
        s.rows,s.response=s.rows+r.count,s.response+response-sent
        b.previous[id]={key=r.requestKey,count=r.count,quantity=r.quantity}
        saveLines(("%d | %s | Neu | %d | full=%s | %d Zeilen | %d Stück | Abfrage %.6f | Antwort %.6f"):format(
            index,r.requestKey,r.updatedAt or GetServerTime(),tostring(r.clientFull),r.count,r.quantity,duration,response-sent))
        local tiers={}
        s.items[r.requestKey]={quantity=r.quantity,updatedAt=r.observedAt,tiers=tiers}
        for _,row in ipairs(r.sample) do
            tiers[row.price]=(tiers[row.price] or 0)+row.quantity
            saveLines(table.concat({row.id,row.price,row.quantity,row.ownerQuantity,tostring(row.containsAccount)},"|"))
        end
        if s.n==29 then
            b.lastDetail={scope=b.scope,items=s.items}
            summary(at)
            progress()
            if stage<2 then begin(at) end
        elseif s.n%5==0 then progress() end
        b.due=at+s.delay
    end
    function b.finish(report,elapsed)
        if report.cleanup=="complete" and report.omitted==0 and b.lastDetail then
            CraftDejaForeverAHPhaseFiveTests.lastDetail=b.lastDetail
        end
        if s.n<29 then summary(start+elapsed) end
        local q=report.queue or {}
        local ok=report.state=="done" and report.cleanup=="complete" and stage==2 and s.n==29
            and report.nativeSends==58 and report.nativeHook==58 and report.omitted==0 and q.omitted==0
        local result="Keine bestätigte Einstellung"
        if ok then
            result=("Bestätigt %.2f s · konservativ 0.50 s · 58 Abfragen %.2f/min"):format(delay,58*60/confirmedTime)
        end
        saveLines(("Nachlauf nach Versand %d"):format(b.tails or 0))
        saveLines(("Benchmark %s | nativeSends=%d | nativeHook=%d | Archiv=0 | Filter/Profit aus | %s"):format(
            report.state,report.nativeSends,report.nativeHook,result))
        write(result)
    end
    saveLines("Benchmark | nur Testdaten | attribution/freshness unverified | ID, Kupfer, Menge, Eigenmenge, Account")
    begin(start)
    return b
end
local function reusable(book,scope,key,now)
    local quote=book.inspect(scope,key,now)
    return quote and quote.status=="recent_observation" and not quote.latestAttempt
        and quote.ageSeconds<=600 and quote.quantity>0
end
function addon.phaseTwoClientHost()
    local scope,owner
    return {
        authorized=approved,phase3=phase3,preflight=preflight,api=C_AuctionHouse,priceOrder=0,
        requestItem=phase4 and function(id) C_Item.RequestLoadItemDataByID(id) end or nil,
        captureScope=phase4 and function()
            local reason
            scope,reason,owner=observationScope(nil,true)
            if replica then replica.scope=scope end
            if benchmark then benchmark.scope=scope end
            saveLines("Markt "..(scope or reason or "unknown"))
            return reason or "bound"
        end or nil,
        marketMatches=function()
            local current,_,player=observationScope(nil,true)
            return scope~=nil and current==scope and owner==player
        end,
        selectMissing=addon.profitPlan and function(ids,keys)
            if not scope then return nil,"market_unknown" end
            local book,reason=priceStore()
            if not book then return nil,reason end
            local missing,now={},GetServerTime()
            if hybrid then
                if scope~=plan.overview.scope or now<plan.overview.at or now-plan.overview.at>900 then
                    return nil,"overview_missing_or_stale"
                end
                for _,id in ipairs(ids) do
                    if plan.expected[id]~=keys[id] then return nil,"overview_key_changed" end
                    if plan.itemKeys and plan.itemKeys[id] then
                        -- Fresh session only. Never seed this cache from a persisted overview.
                        plan.currentInfo=plan.currentInfo or {}
                        addon.captureAuctionInfo(plan.currentInfo,id,keys[id],"preload")
                    end
                end
            end
            for _,id in ipairs(ids) do
                local q=book.inspect(scope,keys[id],now,600)
                if not (plan.itemKeys and plan.itemKeys[id]) and addon.recentInput(q,hybrid and plan.overview.at or 0) then
                    reused[#reused+1]={itemID=id,itemKey=keys[id],cached=true}
                else
                    missing[#missing+1]=id
                end
            end
            if hybrid then saveLines("Detailplan neu "..#missing.." | Archiv "..#reused) end
            if #missing>29 then return nil,"archive_expired_over_budget" end
            if #missing==0 then scanMarket,scanOwner=scope,owner end
            return missing
        end or nil,
        archive=phase4 and function(result)
            if result.completed==0 and not (result.limitFailure or result.limits and #result.limits>0) then return 0,"no_completed_items" end
            local current,reason,player=observationScope(nil,true)
            if not scope or not current then return nil,reason or "scope_unknown" end
            if scope~=current or owner~=player then return nil,"scope_changed" end
            local book,reason=priceStore()
            if not book then return nil,reason end
            local stored,status=book.accept(scope,result,GetServerTime())
            local singles=0
            if plan and plan.itemKeys then
                plan.rawSingles={}
                for i=1,result.completed do
                    local item=result.items[i]
                    if item.report.kind=="item" and plan.itemKeys[item.id]==item.report.requestKey
                        and item.state=="valid" and item.completion.decision=="accepted"
                        and item.dispatch.reportValidated==true and item.dispatch.observedKey==item.report.requestKey
                        and addon.nativeAHValidateActiveReport(item.start,item.attempt,item.report,item.id) then
                        singles=singles+1
                        if not item.followup or item.followup=="verified" then
                            plan.rawSingles[item.id]=item.report
                        else
                            saveLines(("Einzelauktion gesperrt %s | Nachlauf %s"):format(item.report.requestKey,item.followup))
                        end
                    end
                end
                plan.singleCount=singles
            end
            if stored and stored+singles==result.completed then scanMarket,scanOwner=scope,owner end
            return stored,status
        end or nil,
        onComplete=phase3 and function(state,completed,total,elapsed,cleanup)
            if addon.profitPlan then
                totalSeconds=GetTimePreciseSec()-started
                local rate=fps()
                if rate then saveLines(("FPS Ende %.1f"):format(rate)) end
                saveLines(("ENDE %s | %s | %.3f s | cleanup=%s"):format(GetServerTime(),state,totalSeconds,cleanup))
                local ok,err=pcall(saveCompletion)
                memory("Ende")
                if not ok then saveLines("Berichtsfehler "..tostring(err)) end
                if workshop then
                    workshop:finish(state,cleanup,ok)
                    write(hybrid and hybrid.watchOnly and "/cdj-ahphasefive watch" or "/cdj-ahphasefive view")
                end
                write(("%s · %d/%d AH · %d Archiv · %.2f s · Rückbau %s"):format(state,completed,total,#reused,totalSeconds,cleanup))
                return
            end
            write(("%s · %d/%d Materialien · %.2f s · Rückbau %s"):format(state,completed,total,elapsed,cleanup))
        end or nil,
        isEventValid=function(event)return C_EventUtils.IsEventValid(event)end,
        now=GetTimePreciseSec,wall=GetServerTime,frame=function()return CreateFrame("Frame")end,
        hook=hooksecurefunc,timer=function(delay,callback)return C_Timer.NewTimer(delay,callback)end,
        validTimer=timerIsValid,cancelTimer=function(handle)handle:Cancel();return handle:IsCancelled()==true end,
        open=function()local frame=currentFrame();return frame and frame:IsShown()==true end,
        inCombat=function()return InCombatLockdown()==true end,inPurchase=inPurchase,
        emptyBrowse=emptyBrowse,
    }
end
local function formatReport(report)
    local v,b,_,ui=GetBuildInfo()
    local lines={"CraftDeja Forever AH "..label.."\t"..VERSION.."\tForever "..v.." / "..b.." / "..ui}
    local function append(path,value)
        if type(value)=="table" then
            local keys={}
            for key in pairs(value) do keys[#keys+1]=key end
            table.sort(keys,function(a,b)
                if type(a)==type(b) then return a<b end
                return type(a)<type(b)
            end)
            for _,key in ipairs(keys) do append(path.."."..key,value[key]) end
        else
            lines[#lines+1]=path.."\t"..tostring(value):gsub("[%c]"," ")
        end
    end
    append("report",report)
    return table.concat(lines,"\n")
end

local function incomplete(report)
    return (report.state~="done" and report.state~="cached") or report.cleanup~="complete"
        or (report.stored or 0)+(plan and plan.singleCount or 0)~=(report.progress and report.progress.completed or 0)
end

local function detailEvidence(report)
    local q=report.queue or {}
    local function limitLine(f,action)
        saveLines(("Detailgrenze | %s | %s | Grenze %d | beobachtet %d | full=%s | %s | %d/%d | %d fertig | %s"):format(
            f.api,f.itemKey,f.maximum,f.observed,tostring(f.clientFull),f.stage,f.index,f.total,f.completed,action))
    end
    for _,f in ipairs(q.limits or {}) do limitLine(f,"übersprungen, kein Preis") end
    if q.limitFailure then limitLine(q.limitFailure,"Abbruch, kein Preis") end
    if plan and plan.itemKeys then
        local c,i,blocked=0,0,0
        for _,m in ipairs(report.materials or {}) do
            if m.kind=="commodity" then c=c+1
            elseif m.kind=="item" then
                i=i+1
                if m.followup and m.followup~="verified" then blocked=blocked+1 end
            end
        end
        saveLines(("Abfragebilanz | gesendet %d | abgeschlossen %d | geplant %d inkl. Archiv"):format(report.nativeSends or 0,c+i,plan.targetCount))
        saveLines(("Detailbefunde | abgeschlossen %d | Commodity %d | Einzelauktionen %d | Commodity archiviert %d | Einzelpreise archiviert 0 | Nachlauf gesperrt %d | wiederverwendet %d"):format(
            c+i,c,i,report.stored or 0,blocked,#reused))
    end
    if incomplete(report) then
        local p=report.progress or {}
        saveLines(("TEILERGEBNIS UNVOLLSTÄNDIG | %s | %d/%d validiert | %d Commodity archiviert | %d Einzelresultate lauflokal | %d Limit-Auslassungen | %d ungesendet"):format(
            report.state,p.completed or 0,p.total or 0,report.stored or 0,plan and plan.singleCount or 0,#(q.limits or {}),
            math.max(0,(p.total or 0)-report.nativeSends)))
    end
end

saveCompletion=function()
    local report=diagnostic.read()
    if session then
        session.count("nativeSends",report.nativeSends or 0)
        session.write("scan","nativeSends="..tostring(report.nativeSends).." | cleanup="..tostring(report.cleanupStatus or report.cleanup))
    end
    if replica then saveLines(formatReport(report));replica.finish(report);return end
    if benchmark then
        benchmark.finish(report,totalSeconds)
        -- Keep only the diagnostic tail. Detailed measurements are journaled per item.
        for _,list in ipairs({report.trace,report.queue and report.queue.log}) do
            for i=1,#list-12 do list[i]=nil end
        end
        saveLines(formatReport(report))
        return
    end
    saveLines(formatReport(report))
    detailEvidence(report)
    local materials=report.materials or {}
    for _,entry in ipairs(reused) do materials[#materials+1]=entry end
    if not scanMarket then
        saveLines("Keine freigegebene Archivzuordnung")
        if plan and plan.itemKeys then saveLines(("Rezeptabdeckung 0/%d berechnet | offen %d"):format(#plan.entries,#plan.entries)) end
        return
    end
    local book=assert(priceStore())
    local now=GetServerTime()
    saveLines("Vollkey | Quelle | Zeitpunkt | Status | Herkunft | Frische")
    saveLines("Staffeln: Auktions-ID | Kupfer | Menge | Eigenmenge | Account")
    if plan.itemKeys then
        saveLines("Einzelpreise nur lauflokal | Testwerte ohne Absatznachweis")
        saveLines("A=Key|Auktions-ID|quantity (roh)|buyoutAmount (Kupfer, roh)|Mindestgebot|Gebot|Eigen|Account|Sockel|Status|Variante")
    end
    for _,item in ipairs(materials) do
        if plan.itemKeys and plan.itemKeys[item.itemID] then
            local raw=plan.rawSingles and plan.rawSingles[item.itemID]
            if raw and raw.kind=="item" and raw.requestKey==item.itemKey then
                item.observedAt=raw.observedAt
                item.single,item.singleReason=addon.auctionQuote(raw,plan.overview.singles[item.itemID],now,saveLines,plan.currentInfo)
                plan.singleQuotes=plan.singleQuotes or {}
                plan.singleQuotes[item.itemID]=item.single
                plan.singleReasons=plan.singleReasons or {}
                plan.singleReasons[item.itemID]=item.singleReason
                saveLines(("Einzelauktion %s | %d Zeilen | Summe quantity %d | %d vergleichbar | %s | Herkunft/Frische offen"):format(
                    item.itemKey,raw.count,raw.quantity,item.single and #item.single.rows or 0,raw.observedAt))
            end
        else
            local quote,reason=book.inspect(scanMarket,item.itemKey,now)
            if quote then
                local prior=plan.overview and plan.overview.items[item.itemKey]
                if prior then
                    local function market(tiers)
                        local low,qty=nil,0
                        for p,n in pairs(tiers or {}) do low=math.min(low or p,p);qty=qty+n end
                        return low or "?",qty
                    end
                    local low,qty=market(prior.tiers)
                    local hint,extra=market(prior.hints)
                    local dl,total=nil,0
                    for _,row in ipairs(quote.rows) do
                        dl=math.min(dl or row.unitCopper,row.unitCopper)
                        total=total+row.quantity
                    end
                    saveLines(("Abgleich %s | Übersicht %s/%d | Hinweise %s/%d | Detail %s/%d | Abstand %d s"):format(
                        item.itemKey,low,qty,hint,extra,dl or "?",total,quote.updatedAt-plan.overview.at))
                end
                saveLines(table.concat({item.itemKey,item.cached and "Archiv" or "Neu",quote.updatedAt,
                    quote.status,quote.source,quote.freshness}," | "))
                for _,tier in ipairs(quote.rows) do
                    saveLines(table.concat({tier.auctionID,tier.unitCopper,tier.quantity,tier.ownerQuantity,
                        tostring(tier.containsAccount)}," | "))
                end
            else saveLines(item.itemKey.." "..tostring(reason)) end
        end
    end
    if addon.watch then
        local ok,err=pcall(addon.watch.finish,plan,report,materials,book,scanMarket,now,saveLines)
        if not ok then saveLines("Watch error "..tostring(err)) end
        memory("Watch")
    end
    plan.rawSingles,plan.currentInfo=nil,nil
    if plan.watchOnly then return end
    local before=GetTimePreciseSec()
    local text,rows,quotes,settings=addon.testProfit(plan,scanMarket,book,materials,now)
    local evaluated=0
    for _,row in ipairs(rows) do if row.net then evaluated=evaluated+1 end end
    saveLines(("Rezeptabdeckung %d/%d berechnet | offen %d%s"):format(evaluated,#rows,#rows-evaluated,evaluated<#rows and " | UNVOLLSTÄNDIG" or ""))
    saveLines(text)
    saveLines(("Profitzeit %.2f ms"):format((GetTimePreciseSec()-before)*1000))
    if workshop and hybrid then
        if hybrid.personal then workshop:result(evaluated) end
        workshop:capture(plan,rows,quotes,settings,materials,report,scanOwner)
    end
end

local function export(report)
    if not panel then
        panel=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
        panel:SetSize(710,390);panel:SetPoint("CENTER");panel:SetFrameStrata("DIALOG")
        local scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",15,-36);scroll:SetPoint("BOTTOMRIGHT",-33,15)
        local box=CreateFrame("EditBox",nil,scroll)
        box:SetMultiLine(true);box:SetAutoFocus(false);box:SetFontObject(ChatFontNormal);box:SetWidth(645)
        box:SetScript("OnEscapePressed",function()panel:Hide()end)
        scroll:SetScrollChild(box)
        panel.box=box
    end
    panel:Show();panel.box:SetText(report.profitText or formatReport(report));panel.box:SetFocus();panel.box:HighlightText()
end
-- Same market, archive and budget path for a local preview and an explicit scan.
local function planHybrid(options,requireOpen)
    local before=GetTimePreciseSec()
    if options.watchOnly then
        local root=CraftDejaForeverAHPhaseFourPrices or {}
        local o=root.overview
        local scope=observationScope(nil,requireOpen)
        local now=GetServerTime()
        if not scope or not o or o.scope~=scope or o.at>now or now-o.at>900 then return nil,"overview_missing_or_stale" end
        local p={entries={},items={},itemKeys={},expected={},overview=o,watchOnly=true,startStamp=now}
        local targets={}
        if options.skillOnly then
            local ok,reason=addon.skillPlan.extend(p,targets,scope,now,saveLines)
            if not ok then return nil,reason end
        end
        if not options.skillOnly then addon.watch.extend(p,targets,scope,now,0,saveLines) end
        if #targets==0 then return nil,"no_watch_targets" end
        return p,targets,nil,p,targets,o,now,before,before
    end
    local full,ids=addon.profitPlan(options,nil,true)
    local indexed=GetTimePreciseSec()
    local book=priceStore()
    local overview=book and CraftDejaForeverAHPhaseFourPrices.overview
    local scope=observationScope(nil,requireOpen)
    local keys,ambiguous={},{}
    if overview and overview.scope==scope then
        for key,row in pairs(overview.items or {}) do
            if addon.phaseFourPriceBook.itemIDForKey(key)==row.id then
                if options.items and keys[row.id] and keys[row.id]~=key then ambiguous[row.id]=true end
                keys[row.id]=key
            end
        end
    end
    local stats,now=nil,GetServerTime()
    if full and overview and overview.scope==scope then
        -- A recent detail read may cover a product absent from the replica.
        local fallback={}
        if options.items then full.archived={} end
        for _,rec in pairs(CraftDejaForeverAHPhaseFourPrices.records) do
            local id=rec.itemID
            if full.archived and rec.scope==scope and rec.itemKey then full.archived[rec.itemKey]=true end
            if full.items[id] and not keys[id] and not (overview.singles and overview.singles[id]) and rec.scope==scope
                and addon.phaseFourPriceBook.itemIDForKey(rec.itemKey)==id then
                local q=book.inspect(scope,rec.itemKey,now,600)
                if q and q.status=="recent_observation" and not q.latestAttempt and q.updatedAt>=overview.at then
                    if options.items then
                        if fallback[id] and fallback[id]~=rec.itemKey then ambiguous[id]=true end
                        fallback[id]=rec.itemKey
                    else keys[id]=rec.itemKey end
                end
            end
        end
        for id,key in pairs(fallback) do keys[id]=key end
        for id in pairs(ambiguous) do keys[id]=false end
    end
    local chosen,targets
    if full then
        chosen,targets,stats=addon.shortlist(full,scope,overview,keys,now,book)
    else targets=ids end
    if chosen and requireOpen and options.personal and addon.watch then
        addon.watch.extend(chosen,targets,scope,now,stats.used,saveLines)
    end
    return chosen,targets,stats,full,ids,overview,now,before,indexed
end
local function personalOptions()
    local o=addon.hybridOptions("hybrid learned")
    o.items,o.personal=true,true
    return o
end

local commandKey=phase4 and "CDJFOREVERPHFOUR" or phase3 and "CDJFOREVERPHTHREE" or "CDJFOREVERPHTWO"
_G["SLASH_"..commandKey.."1"]=phase4 and "/cdj-ahphasefour" or phase3 and "/cdj-ahphasethree" or "/cdj-ahphasetwo"
if addon.newWorkshop then
    workshop=addon.newWorkshop(VERSION,function()
        local root=CraftDejaForeverAHPhaseFourPrices or {}
        local scope,reason,owner=addon.resolveMarket(root)
        return scope,reason,owner,root.overview
    end,saveLines)
end
SlashCmdList[commandKey]=function(input)
    if not approved then write(phase3 and "phase_3_locked" or "phase_2_locked");return end
    if not addon.clientBuild("market") and input~="stop" then
        write(GetLocale()=="deDE" and "Client nicht unterstützt. Build und Projekt prüfen." or "Unsupported client. Check build and project.")
        return
    end
    if addon.home and (input=="" or input=="home") then addon.home();return end
    if addon.watch and input=="watch" then addon.watch.show();return end
    if workshop and input=="view" then workshop:show();return end
    if workshop and (input=="profile" or input:match("^pick %d+$")) then
        if started then write("used · /cdj-ahphasefive view");return end
        local p,status
        if input=="profile" then p,status=addon.captureLearning()
        else p=addon.learningProfile() end
        if p then
            local pick=tonumber(input:match("^pick (%d+)$"))
            if pick then
                p.pick=p.byID[pick] and pick or nil
                if not p.pick then status="no_confirmed" end
                p.invalidPick=not p.pick
            end
        end
        local function preview()
            local chosen,why,stats=planHybrid(personalOptions(),false)
            return stats,not chosen and why or nil
        end
        workshop:profile(p,status,preview)
        return
    end
    if phase4 and (input=="market" or input:match("^market ")) then
        local scope,reason=observationScope(input:match("^market (.*)$"))
        write(scope or (reason.." · market <normal|pvp|rp|rp-pvp|hardcore> <alliance|horde|neutral>"))
        return
    end
    local key=phase4 and input:match("^price (%d+/%d+/%d+/%d+)$")
    if key then
        local book,reason=priceStore()
        local snapshot
        if book then
            local scope
            scope,reason=addon.resolveMarket(CraftDejaForeverAHPhaseFourPrices)
            if scope then snapshot,reason=book.inspect(scope,key,GetServerTime()) end
        end
        export({storedPrice=snapshot,priceStatus=snapshot and snapshot.status or reason})
        return
    end
    if not addon.clientBuild("transport") and input~="stop" and input~="report" then
        write(GetLocale()=="deDE" and "Für diesen Build ist nur die passive Ansicht geprüft." or "Only the passive view is verified for this build.")
        return
    end
    if addon.profitPlan and (input=="cache" or input=="profit" or input:match("^profit ")) then
        local gain,margin=input:match("^profit (%d+) (%d+)$")
        if input~="profit" and input~="cache" and not gain then write("profit <Kupfer> <Prozent>");return end
        local scope,reason,owner=observationScope()
        if not scope or scope~=scanMarket or owner~=scanOwner then write(reason or "no_current_scan");return end
        local book=priceStore()
        if book then
            local before=GetTimePreciseSec()
            local report=diagnostic.read()
            local materials=report.materials or {}
            for _,entry in ipairs(reused) do materials[#materials+1]=entry end
            local now=GetServerTime()
            if plan.itemKeys then
                if input=="cache" then write("Einzelauktionen nur im aktuellen Lauf · profit");return end
                for _,item in ipairs(materials) do
                    item.singleReason=plan.singleReasons and plan.singleReasons[item.itemID]
                    local q=plan.singleQuotes and plan.singleQuotes[item.itemID]
                    if q and now>=q.updatedAt and now-q.updatedAt<=600 then
                        item.single=q
                        q.ageSeconds=now-q.updatedAt
                    end
                end
            end
            local cached,sends=#reused,report.nativeSends
            if input=="cache" then
                local current={}
                for _,item in ipairs(materials) do
                    if reusable(book,scope,item.itemKey,now) then
                        current[#current+1]={itemID=item.itemID,itemKey=item.itemKey,cached=true}
                    end
                end
                materials,cached,sends=current,#current,0
            end
            local text,rows=addon.testProfit(plan,scope,book,materials,now,tonumber(gain),tonumber(margin))
            local evaluated=0
            for _,row in ipairs(rows) do if row.net then evaluated=evaluated+1 end end
            local duration=GetTimePreciseSec()-before
            if input~="cache" then duration=duration+totalSeconds end
            local summary=("%s · %d neue AH · %d Archiv · %d/%d berechnet · %.3f s"):format(
                input=="cache" and "Cache" or "Scan",sends,cached,evaluated,#rows,duration)
            if incomplete(report) or evaluated<#rows then summary="UNVOLLSTÄNDIG · "..summary end
            saveLines(input.." | "..now.."\n"..summary.."\n"..text)
            export({profitText=summary.."\n"..text})
        end
        return
    end
    if replica and input~="stop" and input~="report" then write("Replicate · stop | report");return end
    if benchmark and input~="stop" and input~="report" then write("Benchmark · stop | report");return end
    if addon.hybridOptions then
        if input=="start" then input="hybrid all"
        elseif input=="sample" then input="start" end
    end
    local skillOnly=addon.skillPlan and input=="skillscan"
    local watchOnly=skillOnly or addon.watch and input=="watchscan"
    if watchOnly then input="hybrid items all" end
    local personal=workshop and input=="personal"
    if personal then
        local p=addon.learningProfile()
        if not started and not p then p=addon.captureLearning("before_scan") end
        if not started and (not p or p.yes==0 or p.invalidPick) then
            beginJournal()
            saveLines(addon.learningReport(p))
            saveLines("ENDE personal | "..(p and "no_confirmed" or "open_profession").." | nativeSends=0 | cleanup=complete")
            workshop:profile(p,p and "no_confirmed" or "open_profession",function()
                local chosen,why,stats=planHybrid(personalOptions(),false)
                return stats,not chosen and why or nil
            end)
            return
        end
        input="hybrid items learned"
    end
    local wantHybrid=addon.hybridOptions and input:match("^hybrid")
    if input:match("^benchmark") then write("Benchmark gesperrt · max 29");return end
    local profile=(input=="benchmark" or input=="benchmark 0.50") and 0.50
    if (input=="start" or wantHybrid or profile or input=="replicate 15") and addon.profitPlan then
        if started then write("used");return end
        started=true
        started=GetTimePreciseSec()
        beginJournal()
        if workshop then
            if addon.skillView then addon.skillView.invalidate("scan") end
            workshop:begin()
            saveLines(addon.learningReport(addon.learningProfile()))
        end
        local rate=fps()
        if rate then saveLines(("FPS Start %.1f"):format(rate)) end
        if wantHybrid then
            local items=input:match("^hybrid items ")~=nil
            hybrid=addon.hybridOptions((input:gsub("^hybrid items ","hybrid ")))
            if hybrid then hybrid.items=items;hybrid.personal=personal;hybrid.watchOnly=watchOnly;hybrid.skillOnly=skillOnly end
            if personal then saveLines("Modus persönlich · erfasste Berufe · gezieltes Rezept zuerst") end
            saveLines("Filter "..input)
            if not hybrid then
                saveLines("invalid_filter | nativeSends=0 | cleanup=complete")
                if workshop then workshop:finish("invalid_filter","complete",false) end
                write("hybrid <all|professions|learned> <Beruf-ID> <Gewinn K> <Marge %> <Budget K> <Max>")
                return
            end
            input="start"
        end
        if input=="replicate 15" then replica=newReplica();input="start" end
        if profile then benchmark=newBenchmark(started,profile);input="start" end
        diagnostic=nil
        local scope,reason=observationScope()
        saveLines("Startkontext "..(scope or reason or "unknown"))
    end
    if not diagnostic then
        local host=addon.phaseTwoClientHost()
        if addon.profitPlan then
            if replica then
                host.scanIDs=addon.catalogueIDs()
                plan={entries={}}
                replica.ids=host.scanIDs
                host.replica=replica
                host.selectMissing,host.archive=nil,nil
                saveLines("Vollkatalog | Ziel-IDs "..#host.scanIDs)
            elseif hybrid then
                local full,ids,overview,now,before,indexed,stats
                plan,host.scanIDs,stats,full,ids,overview,now,before,indexed=planHybrid(hybrid,true)
                if hybrid.personal and workshop then workshop:coverage(addon.learningProfile(),stats,plan) end
                if overview then saveLines("Basisübersicht "..tostring(overview.scope).." | "..tostring(overview.at)) end
                if full then
                    host.hybrid=true

                    saveLines(("Planzeiten | Index %.2f ms | Auswahl %.2f ms"):format((indexed-before)*1000,(GetTimePreciseSec()-indexed)*1000))
                    if plan then host.itemKeys=plan.itemKeys;plan.targetCount=#host.scanIDs end
                    if stats then
                        if stats.eligible then
                            saveLines(("Einzelplan %d Kandidaten | %d mit partiellen Zutaten | %d ausgewählt | %d Produkte | %d Ziele"):format(
                                stats.eligible,stats.partial,stats.controls,stats.products,stats.targets))
                            saveLines(("Abfragebudget %d/29 neu | %d frei | Archiv %d | mehrfach genutzt %d | wegen Budget vertagt %d"):format(
                                stats.used+(plan and plan.observation and plan.observation.added or 0),plan and plan.observation and plan.observation.free or 29-stats.used,stats.cached,stats.shared,stats.deferred))
                            local counts,labels={},{}
                            for _,reason in pairs(stats.reason) do counts[reason]=(counts[reason] or 0)+1 end
                            for name,n in pairs(counts) do labels[#labels+1]=name.."="..n end
                            table.sort(labels)
                            saveLines("Planentscheidungen | "..table.concat(labels," | "))
                            saveLines("Z=Spell|zusätzlich|neu|geteilt|Archiv|Hinweis · I Einzelauktion, C Commodity · nur Vorauswahl")
                            for _,a in ipairs(stats.allocations) do
                                saveLines(table.concat({"Z",a.spell,a.extra,a.added,a.shared,a.cached,a.hint},"|"))
                            end
                        end
                        saveLines("P=Beruf|Spell|Entscheidung|offene ID:Grund")
                        if hybrid.mode=="all" then
                            for skill,list in pairs(addon.testCatalog) do
                                if hybrid.skill==0 or hybrid.skill==skill then
                                    for spell,record in pairs(list) do
                                        local ref=addon.referenceOutputs[spell]
                                        local reason
                                        if not ref then reason="no_output_mapping"
                                        elseif record.ingredients[ref[1]] then reason="self_input"
                                        elseif not next(record.ingredients) then reason="no_ingredients" end
                                        if reason then saveLines(("P|%d|%d|%s|-"):format(skill,spell,reason)) end
                                    end
                                end
                            end
                        end
                        for _,entry in ipairs(full.entries) do
                            saveLines(("P|%d|%d|%s|%s"):format(entry.skill,entry.id,stats.reason[entry.id],stats.gaps[entry.id] or "-"))
                        end
                        if not stats.eligible then
                            saveLines(("Vorauswahl %d/%d | fehlende Schlüssel %d | lückenhaft %d | Kontrollen %d | vertagt %d"):format(
                                stats.positive,#full.entries,stats.missing,stats.partial,stats.controls,stats.deferred))
                        end
                    end
                    if plan then
                        host.skipped=math.max(0,#ids-#host.scanIDs)
                        saveLines(("Katalog %d IDs | übersprungen %d | Detailziele %d | Übersicht %d s"):format(
                            #ids,host.skipped,#host.scanIDs,now-overview.at))
                    end
                end
            else
                plan,host.scanIDs=addon.profitPlan()
            end
            if benchmark then
                host.benchmark=benchmark
                host.selectMissing,host.archive=nil,nil
            end
            if plan then plan.startStamp=GetServerTime() end
            if not plan or (benchmark and #host.scanIDs~=29) then
                local reason=not plan and tostring(host.scanIDs) or "catalogue_size"
                saveLines("Planfehler "..reason.." | nativeSends=0 | cleanup=complete")
                if workshop then workshop:finish(reason,"complete",false) end
                write(reason);return
            end
        end
        targetCount=host.scanIDs and #host.scanIDs
        diagnostic=addon.newPhaseTwoDiagnostic(host)
    end
    local itemID=phase3 and tonumber(input:match("^report (%d+)$"))
    if input=="start" then
        local ok,reason=diagnostic.start()
        if ok then write(replica and "Replicate · /cdj-ahphasefive stop" or benchmark and "Benchmark · /cdj-ahphasefive stop" or addon.profitPlan and ("started · "..#plan.entries.." Rezepte") or phase3 and "started · 5 materials" or "started · 2840/10/0/0")
        elseif (addon.profitPlan and not scanMarket) or not phase3 or reason=="used" then
            if workshop and workshop.running then workshop:finish(reason or "not_started","unknown",false) end
            write(reason or "not started")
        end
    elseif input=="stop" then
        diagnostic.stop()
        if not phase3 then write("stop") end
    elseif input=="report" or itemID then export(diagnostic.read(itemID or nil))
    else write(workshop and "profile | pick <Spell> | personal | view | replicate 15 | hybrid items all | stop | report | profit | cache | price <ItemKey> | market" or phase4 and "start | stop | report [itemID] | price <ItemKey> | market"
        or phase3 and "start | stop | report [itemID]" or "start | stop | report") end
end
if approved and workshop and addon.skillView and addon.clientBuild("market") then
    addon.skillView.bind(workshop,SlashCmdList[commandKey],function()return started~=nil end,function(lines,area)
        if not session then return end
        session.start(VERSION)
        session.write(area or (lines:find("^Skill | %d") and "plans" or "errors"),lines)
    end)
    if addon.skillSales and addon.clientBuild("transport") then addon.skillSales.install() end
    if addon.skillAccess then addon.skillAccess.install(addon.skillView.log,VERSION) end
end
if approved and workshop and addon.enableGuide and addon.clientBuild("market") then
    -- Read-only status. The transport still performs its independent final guards.
    function addon.guideReadiness()
        if not addon.clientBuild("transport") then return "passive" end
        local frame=currentFrame()
        if not frame or not frame:IsShown() then return "closed" end
        if InCombatLockdown() then return "combat" end
        if frame:GetDisplayMode()~=AuctionHouseFrameDisplayMode.Buy then return "tab" end
        if frame.isDisplayingFavorites then return "favorites" end
        if inPurchase()~=false then return "dialog" end
        if not emptyBrowse() then return "browse" end
        if C_AuctionHouse.HasFullBidResults()~=true then return "bids" end
        if C_AuctionHouse.IsThrottledMessageSystemReady()~=true then return "throttle" end
        return "ready"
    end
    if not UIParent or not C_Timer or not C_Timer.After then return end
    addon.enableGuide(workshop,SlashCmdList[commandKey],function()
        local frame=currentFrame()
        local open=frame and frame:IsShown()
        local reason="busy"
        if not workshop.running and not started then
            local ok,value=pcall(addon.guideReadiness)
            reason=ok and value or "loading"
        end
        local sends,progress=0,nil
        if diagnostic then sends,progress=diagnostic.counters() end
        return {used=started~=nil,open=open,ready=reason=="ready",block=reason,sends=sends,progress=progress,
            total=replica and replica.total,read=replica and replica.read,verified=replica and replica.verified,
            detail=targetCount}
    end,saveLines)
end
