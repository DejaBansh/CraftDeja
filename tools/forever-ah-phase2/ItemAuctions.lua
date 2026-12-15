-- SPDX-License-Identifier: MIT
-- Phase 5 diagnostic only. Item lots never enter the commodity price book.
local _,app=...
local function integer(x,min)
    return type(x)=="number" and x>=min and x<=9007199254740991 and x==math.floor(x)
end

function app.matchesDetailEvent(kind,event)
    if kind=="item" then return event=="ITEM_SEARCH_RESULTS_UPDATED" or event=="ITEM_SEARCH_RESULTS_ADDED" end
    return event=="COMMODITY_SEARCH_RESULTS_UPDATED" or event=="COMMODITY_SEARCH_RESULTS_ADDED"
end

function app.coldItem(api,key)
    if api.HasSearchResults(key())~=false or api.GetNumItemSearchResults(key())~=0
        or api.GetItemSearchResultsQuantity(key())~=0 or api.HasFullItemSearchResults(key())~=false then return "warm" end
end

local function payload(link)
    if type(link)~="string" then return end
    local text=link:match("|H(item:[^|]+)|h") or link:match("^(item:[^|]+)$")
    if text and #text<=512 and text:match("^item:%d+:[%d:%-]*$") then return text end
end
local function reference(id,key)
    local s={key=key,bind="unknown",class="?",seen=0}
    local level=key and key:match("^"..id.."/([1-9]%d*)/0/0$")
    if not level or not C_Item.GetItemInfo then s.why="no_reference_api_or_key";return s end
    local _,link,_,base,_,_,_,_,slot,_,_,class,sub,bind=C_Item.GetItemInfo(id)
    if not link and class==nil and bind==nil then s.why="item_info_missing";return s end
    s.class,s.sub,s.slot,s.code=class or "?",sub,slot,bind
    -- ItemBind as declared by both Forever builds. Quest/account restrictions are not market goods.
    if bind==0 or bind==2 or bind==3 then s.bind="tradeable"
    elseif bind==1 or bind==4 or bind==7 or bind==8 or bind==9 then s.bind="bound" end
    local ref=payload(link)
    s.why="reference_modified"
    -- Strict byte comparison includes suffix, unique data, gems, enchants and bonus fields.
    -- No equivalence inferred from identical IDs or displayed level alone.
    -- Reject non-empty modification slots even on a malformed reference.
    if ref then
        local slot=0
        for field in ref:gmatch(":([^:]*)") do
            slot=slot+1
            if slot>=2 and slot<=8 and field~="" and field~="0" then return s end
        end
    end
    if not ref then s.why="link_missing"
    elseif not ref:match("^item:"..id..":") then s.why="reference_id_conflict"
    elseif base==nil then s.why="base_level_missing"
    elseif base~=tonumber(level) then s.why="base_level_conflict"
    elseif not C_Item.GetDetailedItemLevelInfo then s.why="no_level_api"
    else
        local actual=C_Item.GetDetailedItemLevelInfo(link)
        if not actual then s.why="level_missing"
        elseif actual~=base then s.why="level_conflict"
        else
            s.ref=ref
            if not integer(class,0) or not integer(sub,0) or type(slot)~="string" then s.why="class_or_slot_missing"
            elseif s.bind=="unknown" then s.why="binding_unknown"
            else s.why=nil end
        end
    end
    return s
end

-- Cache positive metadata in this scan only. A cold later ID lookup is
-- not evidence against a previously verified full key. Never merge fields
-- from inconsistent responses. Retry only incomplete data at pass boundaries.
function app.captureAuctionInfo(r,id,key,stage)
    r.references=r.references or {}
    local old=r.references[id]
    if old and old.key~=key then error("metadata key changed") end
    if old and (not old.why and stage~="detail" or old.bind=="bound" or (old.why and old.why:find("conflict",1,true))
        or old.why=="reference_modified" or old.stage==stage) then return end
    local s=reference(id,key)
    s.stage=stage
    s.reads=(old and old.reads or 0)+1
    if old then
        for _,field in ipairs({"code","sub","slot","class","ref"}) do
            local a,b=old[field],s[field]
            if a~=nil and a~="?" and b~=nil and b~="?" and a~=b then
                s.why="metadata_conflict";s.ref=nil;s.bind="unknown"
                break
            end
        end
        if s.why=="item_info_missing" then
            old.reads=s.reads
            if old.why then old.stage=stage end
            return
        end
    end
    r.references[id]=s
end

function app.itemHint(r,id,key,link,n,lot,full,owner,sale)
    r.singles=r.singles or {}
    local s=r.singles[id] or (r.references and r.references[id]) or reference(id,key)
    assert(s.key==key,"auction key conflict")
    r.singles[id]=s
    s.seen=s.seen+1
    local variant=payload(link)
    if n==1 and integer(lot,1) and sale==0 and not owner and (not variant or not s.ref or variant==s.ref) then s.probe=true end
    local reason
    if not integer(n,1) or not integer(lot,0) or sale~=0 then reason="invalid"
    elseif lot==0 then reason="bid"
    elseif s.bind=="bound" then reason="bound"
    elseif owner then reason="own"
    elseif n~=1 then reason="stack"
    elseif full~=true or not variant or not s.ref or s.why then reason="missing"
    elseif variant~=s.ref then reason="variant";s.example=s.example or variant
    else
        reason="hint"
        s.low=math.min(s.low or lot,lot)
    end
    s[reason]=(s[reason] or 0)+1
end

function app.itemEvidence(id,s,total)
    return table.concat({"N",id,s.key,s.class,s.sub or "-",s.slot or "-",s.code or "-",s.bind,total,
        s.seen,s.hint or 0,s.low or "-",s.variant or 0,s.stack or 0,s.bid or 0,s.own or 0,s.bound or 0,
        s.missing or 0,s.invalid or 0,s.ref or "-",s.example or "-",s.why or "ok",s.stage or "-",s.reads or 0},"|")
end

function app.readAuction(row)
    if type(row.containsSocketedItem)~="boolean" or (row.itemLink~=nil and type(row.itemLink)~="string")
        or (row.minBid~=nil and not integer(row.minBid,0))
        or (row.bidAmount~=nil and not integer(row.bidAmount,0)) then return end
    return {link=row.itemLink,socket=row.containsSocketedItem,bid=row.bidAmount,min=row.minBid}
end
function app.sameAuction(a,b)
    return a.link==b.link and a.socket==b.socket and a.bid==b.bid and a.min==b.min
end
-- A full key does not identify a cache revision. Compare all fields used by
-- the quote, in order, against the detached two-pass snapshot. No new request.
function app.checkAuctionSlice(report,get,first)
    local function header()
        return get("HasSearchResults")==true and get("HasFullItemSearchResults")==true
            and get("GetNumItemSearchResults")==report.count
            and get("GetItemSearchResultsQuantity")==report.quantity
    end
    if not header() then return nil,"previous_item_header" end
    local last=math.min(first+39,report.count)
    for i=first,last do
        local row=get("GetItemSearchResultInfo",i)
        local old=report.sample[i]
        local extra=type(row)=="table" and app.readAuction(row)
        if not extra or app.nativeAHValidateKey(row.itemKey,report.itemID)~=report.requestKey
            or row.auctionID~=old.id or row.quantity~=old.quantity or row.buyoutAmount~=old.price
            or row.containsOwnerItem~=old.containsOwner or row.containsAccountItem~=old.containsAccount
            or not app.sameAuction(old.extra,extra) then return nil,"previous_item_row_"..i end
    end
    if not header() then return nil,"previous_item_header" end
    return last+1
end

function app.validAuctionReport(report)
    if report.requestKey~=report.observedKey or type(report.sample)~="table"
        or not integer(report.count,1) or report.count>128 or #report.sample~=report.count
        or not integer(report.quantity,1) then return false,"auction_header" end
    local seen,total={},0
    for i=1,report.count do
        local row=report.sample[i]
        if type(row)~="table" or not integer(row.id,1) or seen[row.id] or not integer(row.quantity,1)
            or (row.price~=nil and not integer(row.price,0)) or type(row.containsOwner)~="boolean"
            or type(row.containsAccount)~="boolean" or type(row.extra)~="table"
            or type(row.extra.socket)~="boolean" then return false,"auction_row" end
        seen[row.id]=true
        total=total+row.quantity
    end
    if total~=report.quantity then return false,"auction_quantity" end
    return true
end

-- Diagnostic sale comparables only. Never split stacks or infer turnover.
function app.auctionQuote(report,hint,now,log,current)
    local key,id=report.requestKey,report.itemID
    current=current or {}
    app.captureAuctionInfo(current,id,key,"detail")
    local s=current.references[id]
    log(("Handelsdaten %s | %s | %s | Abrufe %d"):format(key,s.why or "ok",s.stage,s.reads))
    local rows,unknown,multi={},false,0
    for _,row in ipairs(report.sample) do
        local v=payload(row.extra.link)
        local why
        if row.containsOwner or row.containsAccount then why="own"
        elseif not row.price or row.price==0 then why="bid"
        elseif not v or not s.ref or not v:match("^item:"..id..":") then why="missing";unknown=true
        elseif v~=s.ref or row.extra.socket then why="variant"
        elseif s.why or s.bind~="tradeable" or not hint or hint.why or hint.bind~=s.bind or hint.code~=s.code
            or hint.key~=key or hint.ref~=s.ref then why="unconfirmed"
        elseif row.quantity~=1 then
            -- The buy UI passes the raw amount and ID. It does not specify
            -- how many units a purchase of this result row would deliver.
            why="multi_price_unknown"
            multi=multi+1
        else
            why="comparable"
            rows[#rows+1]={quantity=1,unitCopper=row.price,ownerQuantity=0,containsAccount=false,auctionID=row.id}
        end
        log(table.concat({"A",key,row.id,row.quantity,row.price or "-",row.extra.min or "-",row.extra.bid or "-",
            tostring(row.containsOwner),tostring(row.containsAccount),tostring(row.extra.socket),why,v or "-"},"|"))
    end
    if multi>0 then
        log(("Preisbezug %s | multi_price_unknown | %d Mehrfachzeilen, %d Einzelzeilen | Kaufmenge je ID offen, kein Marktpreis"):format(key,multi,#rows))
        return nil,"multi_price_unknown"
    end
    if unknown or #rows==0 or not report.clientFull or now<report.observedAt or now-report.observedAt>600 then
        return nil,"no_verified_comparable"
    end
    table.sort(rows,function(a,b)return a.unitCopper<b.unitCopper end)
    return {rows=rows,status="recent_observation",updatedAt=report.observedAt,ageSeconds=now-report.observedAt,
        quantity=#rows,single=true}
end

-- An explicit mixed run. Reserve complete recipes, including all inputs. We
-- deliberately do not model purchases of indivisible equipment lots.
-- Identity is scoped to this single build/market/overview. The native queue
-- accepts one key per ID, so a second identity must never win by pairs order.
function app.auctionPlan(plan,overview,keys,vial,book,now)
    local singles,scope=overview.singles or {},overview.scope
    local stats={missing=0,partial=0,positive=0,controls=0,deferred=0,reason={},gaps={},
        allocations={},targets=0,products=0,shared=0,cached=0,used=0}
    local targets,conflicts={},{}
    for k,row in pairs(overview.items) do
        if keys[row.id]~=k then conflicts[row.id]=true end
    end
    local function target(id,s)
        local k=s and s.key or keys[id]
        local kind=s and "I" or "C"
        local t=targets[id]
        if t then
            if t.key==k and t.kind==kind then return t end
            return
        end
        if keys[id]==false or conflicts[id] or app.phaseFourPriceBook.itemIDForKey(k)~=id
            or not k:match("/%d+/0/0$") then return end
        t={id=id,key=k,kind=kind,label=kind..":"..k}
        targets[id]=t
        if s then return t end
        local rec=overview.items[k]
        local q=book and (not plan.archived or plan.archived[k]) and book.inspect(scope,k,now,600)
        local tiers={}
        if app.recentInput(q,overview.at) then
            t.cached=true
            for _,r in ipairs(q.rows) do
                if not r.containsAccount and r.quantity>r.ownerQuantity then
                    tiers[#tiers+1]={r.unitCopper,r.quantity-r.ownerQuantity}
                end
            end
        elseif rec and rec.id==id then
            t.partial=overview.status[id]=="partial" or rec.bad>0
            t.raw=rec.tiers
            for price,n in pairs(t.raw) do
                if type(price)=="number" and (not t.low or price<t.low) and integer(price,1) and integer(n,1) then
                    t.low,t.stock=price,n
                end
            end
        end
        if t.cached then table.sort(tiers,function(a,b)return a[1]<b[1]end) end
        t.tiers=tiers
        return t
    end
    -- Indicative cost of ONE craft only. No hint enters the detail book.
    local function cost(t,n)
        if t.raw then
            if not t.low then return end
            if n<=t.stock then return n*t.low end
            -- Only sort price levels for ingredients that actually need depth.
            if #t.tiers==0 then
                for price,qty in pairs(t.raw) do
                    if integer(price,1) and integer(qty,1) then t.tiers[#t.tiers+1]={price,qty} end
                end
                table.sort(t.tiers,function(a,b)return a[1]<b[1]end)
            end
        end
        local amount=0
        for _,tier in ipairs(t.tiers) do
            local take=math.min(n,tier[2])
            amount=amount+take*tier[1]
            n=n-take
            if n==0 then return amount end
        end
    end
    local faction=scope:match("/(Horde)$") or scope:match("/(Alliance)$")
    local rate=faction and app.vendorReagents[vial][faction]
    local candidates={}
    local personal=plan.options.personal
    local stock,cash={},personal and GetMoney and GetMoney()
    local function purchase(id,n,t)
        if stock[id]==nil then stock[id]=app.bagCount(id) or false end
        local held=stock[id]
        if not held then return end
        local buy=math.max(0,n-held)
        if buy==0 then return 0 end
        if id==vial then
            if rate then return math.ceil(buy/5)*math.floor(rate*5+0.5) end
            return
        end
        return cost(t,buy)
    end
    for _,e in ipairs(plan.entries) do
        local id=e.output
        local s=singles[id]
        local why="other_output"
        local commodity=personal and not s and overview.status[id]~="non_commodity" and target(id)
        if commodity then
            local low=commodity.low or (commodity.tiers[1] and commodity.tiers[1][1])
            if not low then commodity=nil;why="no_sale_price" end
        elseif personal and not s then
            why=keys[id]==false and "key_conflict" or overview.status[id] or "missing_key"
        end
        if s or commodity then
            if s and s.bind=="bound" then why="bound"
            elseif s and (not s.key or not s.key:match("^"..id.."/[1-9]%d*/0/0$") or keys[id]) then why="key_conflict"
            elseif s and not s.probe then why="no_single_buyout"
            elseif s and (s.why or s.bind~="tradeable" or not s.ref) then why="unconfirmed_reference"
            else
                local output=target(id,s)
                local needs,gaps={output},{}
                local partial,unknown,total=commodity and commodity.partial or false,false,0
                local pay=personal and 0
                local unsupported=false
                for input,n in pairs(e.ingredients) do
                    if input==vial then
                        if pay then local v=purchase(input,n);pay=v and pay+v end
                        if rate then total=total+math.ceil(n/5)*math.floor(rate*5+0.5) else unknown=true end
                    elseif singles[input] or overview.status[input]=="non_commodity" then
                        gaps[#gaps+1]=input..":single_input"
                        unsupported=true
                    else
                        local t=target(input)
                        if not t then
                            gaps[#gaps+1]=input..":"..(keys[input]~=nil and "key_conflict" or overview.status[input] or "missing_key")
                        else
                            needs[#needs+1]=t
                            if pay then local v=purchase(input,n,t);pay=v and pay+v end
                            partial=partial or t.partial
                            -- Only this plan shares the same immutable tiers and fee inputs.
                            local amount=t.costs and t.costs[n]
                            if amount==nil then
                                amount=cost(t,n) or false
                                t.costs=t.costs or {}
                                t.costs[n]=amount
                            end
                            if amount then total=total+amount else unknown=true end
                        end
                    end
                end
                if not output then why="key_conflict"
                elseif #gaps>0 then
                    why=unsupported and "single_input" or "missing_key"
                    stats.missing=stats.missing+1
                    table.sort(gaps);stats.gaps[e.id]=table.concat(gaps,",")
                else
                    if partial then stats.partial=stats.partial+1 end
                    local mixed=s and (s.stack or 0)>0
                    local low=(s or commodity).low or (commodity and commodity.tiers[1] and commodity.tiers[1][1])
                    local gross=not mixed and faction and integer(low,1) and low*e.units
                    local net=not unknown and integer(gross,1) and gross-app.profit.saleFee(gross,s and e.units or 1,500,math.floor)-total or nil
                    local hit=net and net>0 and net>=plan.options.gain and net/gross>=plan.options.margin/100
                        and (not plan.options.budget or total<=plan.options.budget)
                    if hit then stats.positive=stats.positive+1 end
                    local group=hit and 1 or not net and 3 or 5
                    local rank=group+(partial and 1 or 0)
                    local hint=(mixed and "Mehrfachmenge im Vollscan offen" or hit and "positiv" or not net and "Preis/Tiefe offen" or "Kontrolle")
                        ..(partial and ", partiell" or "")..(s and s.seen>128 and ", Limitrisiko" or "")
                    candidates[#candidates+1]={entry=e,needs=needs,rank=rank,large=s and s.seen>128 or false,net=net,hint=hint,
                        pin=e.id==plan.options.pick,pay=pay,canPay=pay and type(cash)=="number" and pay<=cash or false,
                        quality=partial and 2 or not net and 1 or 0}
                    why="deferred_query_budget"
                end
            end
        end
        stats.reason[e.id]=why
    end
    -- Greedy marginal selection. Shared targets change the next comparison.
    -- Prefer complete evidence and lower limit risk, then return per new search.
    local chosen,itemKeys,checks,expected={},{},{},{}
    local function better(c,b)
        if not b then return true end
        if personal then
            if c.pin~=b.pin then return c.pin end
            if c.quality~=b.quality then return c.quality<b.quality end
            if c.canPay~=b.canPay then return c.canPay end
            if c.pay~=b.pay then return (c.pay or math.huge)<(b.pay or math.huge) end
        end
        if c.rank~=b.rank then return c.rank<b.rank end
        if c.large~=b.large then return not c.large end
        if c.rank<=2 then
            -- Only sharing another target can change this priority.
            c.priority=c.priority or c.net/math.max(1,c.extra)
            b.priority=b.priority or b.net/math.max(1,b.extra)
            if c.priority~=b.priority then return c.priority>b.priority end
        end
        if c.extra~=b.extra then return c.extra<b.extra end
        if c.net~=b.net then return c.net>b.net end
        return c.entry.id<b.entry.id
    end
    for _,c in ipairs(candidates) do
        c.extra=0
        for _,t in ipairs(c.needs) do
            if not t.cached then
                c.extra=c.extra+1
                t.users=t.users or {}
                t.users[#t.users+1]=c
            end
        end
    end
    for _=1,#candidates do
        local best
        for _,c in ipairs(candidates) do
            if not c.selected then
                if stats.used+c.extra<=29 and better(c,best) then best=c end
            end
        end
        if not best then break end
        local e=best.entry
        best.selected=true
        chosen[#chosen+1]=e
        checks[e.id]=best.hint
        stats.reason[e.id]="auction_check"
        local extra=best.extra
        stats.used=stats.used+extra
        local added,shared,cached={},{},{}
        table.sort(best.needs,function(a,b)return a.id<b.id end)
        for _,t in ipairs(best.needs) do
            if t.used then
                shared[#shared+1]=t.label
                stats.shared=stats.shared+1
            else
                t.used=true
                expected[t.id]=t.key
                stats.targets=stats.targets+1
                if t.kind=="I" then
                    itemKeys[t.id]=t.key
                    stats.products=stats.products+1
                end
                if t.cached then
                    stats.cached=stats.cached+1
                    cached[#cached+1]=t.label
                else
                    added[#added+1]=t.label
                    for _,user in ipairs(t.users) do user.extra,user.priority=user.extra-1,nil end
                end
            end
        end
        stats.allocations[#chosen]={spell=e.id,extra=extra,added=table.concat(added,","),
            shared=table.concat(shared,","),cached=table.concat(cached,","),hint=best.hint}
    end
    for _,c in ipairs(candidates) do
        if not c.selected then stats.gaps[c.entry.id]="extra="..c.extra end
    end
    stats.controls,stats.deferred,stats.eligible=#chosen,#candidates-#chosen,#candidates
    local pick=plan.options.pick
    if pick and stats.reason[pick]~="auction_check" then
        local why=stats.reason[pick] or "no_confirmed"
        return nil,why..(stats.gaps[pick] and " "..stats.gaps[pick] or ""),stats
    end
    if #chosen==0 then return nil,personal and "no_prices" or "no_single_candidates",stats end
    local selected,ids=app.profitPlan(plan.options,chosen)
    assert(#ids==stats.targets and #ids==stats.used+stats.cached)
    for _,id in ipairs(ids) do assert(expected[id]) end
    selected.itemKeys,selected.expected,selected.overview,selected.checks=itemKeys,expected,overview,checks
    return selected,ids,stats
end
