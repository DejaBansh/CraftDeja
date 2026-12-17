-- SPDX-License-Identifier: MIT
-- Session snapshots are evidence, not receipts. Never store names, mail
-- subjects, links or buyers. No fetch, hook, refresh, automatic action or timer.
local _,app=...
local S={}
app.skillSales=S
local floor=math.floor
local function int(x) return type(x)=="number" and x>=0 and x<=1e12 and floor(x)==x end
local function log(text)
    if app.skillSession then app.skillSession.write("sales",text) end
end
local function fields(...)
    local t={"Sale"}
    for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end
    log(table.concat(t," | "))
end

local valid={listed=true,partial=true,pending=true,returned=true,expired=true,cancelled=true}
local function intact(row,closed)
    if type(row)~="table" or type(row.id)~="string" or not int(row.at) then return false end
    for _,k in ipairs({"qty","item","price","sold","cut","refund","gross","returned","cash","due","deposit"}) do
        if row[k]~=nil and not int(row[k]) then return false end
    end
    if row.verified==nil then
        if closed then return row.status=="expired" or row.status=="cancelled" end
        return row.status=="sold" or row.status=="active" or row.status=="created"
    end
    if row.verified~=true or not row.item or row.item==0 or not row.qty or row.qty==0 then return false end
    if closed then
        return (row.status=="npc" or row.status=="collected" or row.status=="returned") and
            row.cash~=nil and row.net==row.cash-(row.deposit or 0) and row.sold and row.sold<=row.qty
    end
    if not valid[row.status] or not row.deposit then return false end
    if row.status=="listed" then return not row.sold and not row.due end
    return row.sold and row.sold<=row.qty and row.gross and row.cut and row.refund and row.refund<=row.deposit
        and row.due==row.gross-row.cut+row.refund and ((row.status=="pending")== (row.sold==row.qty))
end

-- No mutation of the C/C.1/D roots. Cap contexts as well as detailed rows.
function S.open(db,owner,scope,build)
    if type(db)~="table" or type(owner)~="string" or owner=="" or type(scope)~="string" or scope=="" or
        type(build)~="string" or build=="" then return nil,"identity" end
    local container=db.saleHistory
    if container==nil then container={schema=1,books={}};db.saleHistory=container end
    if type(container)~="table" or container.schema~=1 or type(container.books)~="table" then return nil,"schema" end
    local k=#owner..":"..owner..#scope..":"..scope..build
    local book=container.books[k]
    if book==nil then
        local n=0
        for _ in pairs(container.books) do n=n+1;if n>=16 then return nil,"contexts" end end
        book={pending={},closed={},cash=0,net=0,seq=0,rotated=0}
        container.books[k]=book
    end
    if type(book)~="table" or type(book.pending)~="table" or type(book.closed)~="table" or
        not int(book.cash) or not int(book.seq) or not int(book.rotated) or type(book.net)~="number" or
        not int(math.abs(book.net)) or #book.closed>128 then return nil,"corrupt" end
    local n=0
    for id,row in pairs(book.pending) do
        n=n+1
        if n>64 or type(id)~="string" or type(row)~="table" or row.id~=id or
            not intact(row,false) then return nil,"pending" end
    end
    for _,row in ipairs(book.closed) do
        if not intact(row,true) or book.pending[row.id] then return nil,"closed" end
    end
    return book
end
local function put(b,row)
    local n=0
    if not b.pending[row.id] then
        for _ in pairs(b.pending) do n=n+1 end
        if n>=64 then return false,"pending_full" end
    end
    b.pending[row.id]=row
    return true
end
local function finish(b,r)
    b.pending[r.id]=nil
    if #b.closed>=128 then table.remove(b.closed,1);b.rotated=b.rotated+1 end
    b.closed[#b.closed+1]=r
end

-- Settlement adapter contract for a future uniquely linked receipt provider.
-- Cumulative per listing, with monotone per-book receipt sequence (including
-- after rotation). Native observations below cannot supply that proof.
function S.receipt(b,e)
    if not b or type(e)~="table" or e.verified~=true or e.origin~=true or not int(e.seq) or
        e.seq~=b.seq+1 or not int(e.at) or type(e.id)~="string" or e.id=="" or not int(e.item)
        or e.item==0 or not int(e.qty) or e.qty==0 then return false,"unlinked" end
    local old=b.pending[e.id]
    for _,r in ipairs(b.closed) do if r.id==e.id then return false,"duplicate" end end
    if old and (not old.verified or old.at>e.at or old.item~=e.item or old.qty~=e.qty or not intact(old,false)) then return false,"conflict" end
    local r={id=e.id,item=e.item,qty=e.qty,status=e.status,at=e.at,verified=true}
    local done=false
    if e.status=="listed" and not old and int(e.deposit) then
        r.deposit=e.deposit
    elseif e.status=="npc" and not old and int(e.gross) then
        r.net=e.gross;r.sold=e.qty;r.cash=e.gross;done=true
    elseif old and (old.status=="listed" or old.status=="partial") and
        (e.status=="pending" or e.status=="partial" or e.status=="expired" or e.status=="cancelled") then
        if not int(e.sold) or e.sold>e.qty or e.sold<(old.sold or 0) or not int(e.gross)
            or not int(e.cut) or not int(e.refund) or e.refund>old.deposit or e.gross<(old.gross or 0)
            or e.cut<(old.cut or 0) or e.refund<(old.refund or 0) or
            (e.status=="pending" and e.sold~=e.qty) or (e.status~="pending" and e.sold==e.qty)
            or (e.status=="partial" and e.sold==0) or (e.sold==0 and e.gross~=0) then return false,"incomplete" end
        r.gross,r.cut,r.refund,r.sold,r.deposit=e.gross,e.cut,e.refund,e.sold,old.deposit
        r.due=e.gross-e.cut+e.refund
        if not int(r.due) then return false,"charges" end
    elseif old and (old.status=="expired" or old.status=="cancelled") and e.status=="returned" and
        int(e.returned) and e.returned==e.qty-old.sold then
        for k,v in pairs(old) do if r[k]==nil then r[k]=v end end
        r.returned=e.returned
        if r.due==0 then r.cash=0;r.net=-r.deposit;done=true end
    elseif old and (old.status=="pending" or old.status=="returned") and e.status=="collected" and
        int(e.cash) and old.due==e.cash then
        for k,v in pairs(old) do if r[k]==nil then r[k]=v end end
        r.cash=e.cash;r.net=r.cash-r.deposit;done=true
    else return false,"sequence" end
    if done then
        if not int(b.cash+r.cash) or not int(math.abs(b.net+r.net)) then return false,"range" end
        b.cash=b.cash+r.cash;b.net=b.net+r.net;finish(b,r)
    else
        local ok,why=put(b,r);if not ok then return false,why end
    end
    b.seq=e.seq
    return true
end

-- Observations are bounded and deduplicated. A status notification with no
-- invoice key cannot close a receivable or establish a project sale.
function S.observe(b,id,status,at,item,qty,price,key)
    if status~="created" and status~="active" and status~="sold" and status~="expired" and status~="cancelled" then return false,"status" end
    if not b or not int(id) or id<1 or not int(at) then return false,"identity" end
    if (item~=nil and (not int(item) or item==0)) or (qty~=nil and not int(qty)) or
        (price~=nil and not int(price)) or (key and type(key)~="string") then return false,"fields" end
    local token="ah"..id
    local old=b.pending[token]
    if old then
        if old.verified or old.at>at or item and old.item and old.item~=item or
            key and old.key and key~=old.key then return false,"conflict" end
        if old.status=="sold" and status~="sold" then return false,"late" end
        if status=="created" then return false,"late" end
        if old.status==status and old.qty==qty and old.price==price and old.key==key then return false,"repeat" end
    end
    for _,r in ipairs(b.closed) do if r.id==token then return false,"closed" end end
    local row={id=token,status=status,at=at,item=item or old and old.item,qty=qty or old and old.qty,
        price=price or old and old.price,key=key or old and old.key}
    if status=="expired" or status=="cancelled" then
        -- Only listing status is terminal. Return and charges remain unknown.
        row.unsettled=true;finish(b,row)
    else
        local ok,why=put(b,row)
        if not ok then return false,why end
    end
    fields(status,id,item,qty,price,key,"unattributed",at)
    return true
end
local function book()
    local prices=CraftDejaForeverAHPhaseFivePrices
    local scope=prices and app.resolveMarket(prices)
    if not scope then return nil,"market" end
    return S.open(CraftDejaForeverAHPhaseFiveTests,UnitGUID("player"),scope,select(2,GetBuildInfo()))
end
-- Project attribution is deliberately absent. This is a market/character
-- ledger across sessions, not income attributable to the selected plan.
function S.summary(b)
    if not b then return end
    local t={pending=0,unlinked=0,listed=0,sold=0,due=0,locked=0,history={},closed=#b.closed,
        cash=b.cash,net=b.net,rotated=b.rotated}
    for _,r in pairs(b.pending) do
        t.pending=t.pending+1
        if not r.verified then t.unlinked=t.unlinked+1 end
        if r.status=="active" or r.status=="listed" then t.listed=t.listed+1 end
        if r.status=="sold" then t.sold=t.sold+1 end
        t.due=t.due+(r.due or 0)
        t.locked=t.locked+(r.deposit or 0)
    end
    for i=#b.closed,1,-1 do
        local r=b.closed[i]
        if r.verified and r.sold>0 and not t.history[r.item] then t.history[r.item]=r end
    end
    return t
end
function S.snapshot()
    local ok,b=pcall(book)
    if ok and b then return S.summary(b) end
end
local function sample(kind,...)
    local a={kind}
    for i=1,select("#",...) do a[#a+1]=tostring(select(i,...)) end
    local token=table.concat(a,"/")
    if S[kind]==token then return end
    S[kind]=token
    fields("unlinked",token,GetServerTime())
end
local notifications={AUCTION_CANCELED="cancelled",AUCTION_HOUSE_AUCTION_CREATED="created",
    AUCTION_HOUSE_AUCTIONS_EXPIRED="expired"}
local function event(ev,id)
    if ev=="MERCHANT_CLOSED" then S.buyback=nil;return end
    if ev=="MAIL_CLOSED" then S.invoice=nil;return end
    if ev=="MERCHANT_UPDATE" or ev=="MERCHANT_SHOW" then
        local n=GetNumBuybackItems and GetNumBuybackItems()
        if int(n) and n>0 and GetBuybackItemInfo and GetBuybackItemLink then
            local link=GetBuybackItemLink(n)
            local _,_,price,qty=GetBuybackItemInfo(n)
            sample("buyback",link and tonumber(link:match("item:(%d+)")),price,qty,n)
        end
        return
    end
    if ev=="MAIL_INBOX_UPDATE" or ev=="MAIL_SHOW" then
        local index=InboxFrame and InboxFrame.openMailID
        if not int(index) or index==0 or not GetInboxInvoiceInfo then sample("invoice","no_open_invoice");return end
        local kind,_,_,bid,buy,deposit,cut,delay,_,_,qty=GetInboxInvoiceInfo(index)
        if kind=="seller" or kind=="seller_temp_invoice" then
            sample("invoice",kind,bid,buy,deposit,cut,delay,qty)
        end
        return
    end
    local b,why=book()
    if not b then fields("open",ev,why);return end
    local now=GetServerTime()
    local function write(...)
        local ok,reason=S.observe(b,...)
        if not ok and reason~="repeat" and reason~="closed" then sample("issue",reason) end
    end
    if notifications[ev] then write(id,notifications[ev],now);return end
    local api=C_AuctionHouse
    local n=api.GetNumOwnedAuctions()
    if not int(n) then sample("issue","count");return end
    if n>48 then sample("issue","snapshot_limit",n) end
    for i=1,math.min(48,n) do
        local r=api.GetOwnedAuctionInfo(i)
        if r and r.itemKey and (r.status==0 or r.status==1) then
            local k=r.itemKey
            local key=("%s/%s/%s/%s"):format(tostring(k.itemID),tostring(k.itemLevel),tostring(k.itemSuffix),tostring(k.battlePetSpeciesID))
            write(r.auctionID,r.status==1 and "sold" or "active",now,k.itemID,r.quantity,r.buyoutAmount,key)
        end
    end
end
function S.install()
    if S.frame or not CreateFrame then return end
    local f=CreateFrame("Frame")
    S.frame=f
    for _,ev in ipairs({"AUCTION_CANCELED","AUCTION_HOUSE_AUCTION_CREATED","AUCTION_HOUSE_AUCTIONS_EXPIRED",
        "OWNED_AUCTIONS_UPDATED","MAIL_SHOW","MAIL_CLOSED","MAIL_INBOX_UPDATE","MERCHANT_UPDATE","MERCHANT_SHOW","MERCHANT_CLOSED"}) do
        pcall(f.RegisterEvent,f,ev)
    end
    f:SetScript("OnEvent",function(_,ev,id)
        if not pcall(event,ev,id) then fields("unavailable",ev) end
    end)
end
