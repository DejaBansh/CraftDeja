-- SPDX-License-Identifier: MIT
-- Session-only, read-only consumer of the same evaluation used by the TXT export.
local _,app=...
local MAX_AGE=600
local english=GetLocale and (GetLocale()=="enUS" or GetLocale()=="enGB")
local function L(de,en)return english and en or de end
local function number(n)return n~=nil and tostring(n) or "?" end
local function name(id)
    local f=C_Item and C_Item.GetItemNameByID
    if f then
        local ok,value=pcall(f,id)
        if ok and type(value)=="string" and value~="" then return value end
    end
    return L("Name ausstehend ","Name pending ").."#"..id
end

local View={}
View.__index=View
function app.newWorkshop(version,context,save)
    local self=setmetatable({version=version,context=context,save=save,filter=1,page=1,count=1},View)
    return self
end
function View:begin()
    self.running=true
    if self.frame then self.frame:Hide() end
end
function View:finish(state,cleanup,ok)
    self.running=false
    self.state,self.cleanup=state,cleanup
    if app.notify then pcall(app.notify) end
    if not ok or cleanup~="complete" or (state~="done" and state~="cached" and state~="partial") then
        self.snapshot=nil
    end
    if self.frame then self.frame:Hide() end
end

function View:capture(plan,rows,quotes,settings,materials,report,owner)
    local p=report.progress
    if report.cleanup~="complete" or not owner or not plan.expected
        or (report.state~="done" and report.state~="partial" and report.state~="cached")
        or (report.state~="cached" and (not p or p.remaining~=0 or
            (report.stored or 0)+(plan.singleCount or 0)~=p.completed)) then return end
    local sources,limits,observed={},{},{}
    for _,limit in ipairs(report.queue and report.queue.limits or {}) do
        limits[limit.itemKey]=("limit %d/%d"):format(limit.observed,limit.maximum)
    end
    for _,m in ipairs(materials) do
        if sources[m.itemID] or plan.expected[m.itemID]~=m.itemKey then return end
        observed[m.itemID]=m.observedAt
        sources[m.itemID]=m.cached and L("Archiv","Archive") or L("Detail","Detail")
    end
    local s={rows={},market=settings.market,build=select(2,GetBuildInfo()),owner=owner,at=settings.now,
        overviewAt=plan.overview.at,options=plan.options,settings=settings,book=quotes,data={},computed=0}
    for id in pairs(plan.items) do
        local key=plan.expected[id]
        local q,why=quotes.get(s.market,id)
        local vendor=settings.vendors[id]
        if q and (not key or not sources[id] or q.itemID~=id or limits[key]) then return end
        s.data[id]={key=key,source=vendor and L("Händler","Vendor") or sources[id],vendor=vendor,
            at=q and q.updatedAt,observed=observed[id],reason=not q and not vendor and (limits[key] or why or "missing_price") or nil}
    end
    for _,row in ipairs(rows) do
        local e=plan.entries[row.index]
        local product=s.data[e.output]
        local record={entry=e,row=row,product=product,at=product.at}
        local reasons={}
        if product.reason then reasons[#reasons+1]=product.reason end
        for id in pairs(e.ingredients) do
            local d=s.data[id]
            if d.at then record.at=math.min(record.at or d.at,d.at) end
            if d.reason then reasons[#reasons+1]=id.." "..d.reason end
        end
        if row.net==nil then
            if #reasons==0 then reasons[1]=row.saleStatus or row.status end
            record.reason=table.concat(reasons," / ")
        else s.computed=s.computed+1 end
        s.rows[#s.rows+1]=record
    end
    table.sort(s.rows,function(a,b)
        if a.row.net==b.row.net then return a.entry.id<b.entry.id end
        return (a.row.net or -math.huge)>(b.row.net or -math.huge)
    end)
    self.snapshot=s
    if plan.options.pick then
        for i,r in ipairs(s.rows) do
            if r.entry.id==plan.options.pick then
                self.selected,self.page,self.target=r,math.ceil(i/6),r.entry.id
            end
        end
    end
end

local function expired(d,now)
    return d.at and (now<d.at or now-d.at>MAX_AGE)
end
local function category(record,now)
    if expired(record,now) or record.row.net==nil then return 4 end
    return record.row.net>0 and 2 or 3
end
-- Current scope is rechecked on every interaction. Nothing is scheduled in the background.
function View:read()
    local market,why,owner,overview=self.context()
    local now,build=GetServerTime(),select(2,GetBuildInfo())
    local s=self.snapshot
    local age=overview and type(overview.at)=="number" and overview.scope==market and overview.build==build and now-overview.at
    local text=("%s   ·   %s   ·   %s %s"):format(self.version,market or why or "?",L("Build","Build"),build)
    if age then text=text..L("   ·   Übersicht ","   ·   Overview ")..age.." s" end
    if self.running then return nil,text,L("Messung läuft. Bei Störung ","Running. To stop ").."/cdj-ahphasefive stop" end
    if not s then
        if self.saved and self.state=="replica_read" and self.cleanup=="complete" and age and age>=0 and age<=900 then
            return nil,text,L("Übersicht gespeichert. WoW regulär beenden und neu starten. Dann im selben AH den Hybridscan starten.",
                "Overview saved. Exit WoW normally and restart. Run the hybrid scan in the same AH.")
        end
        if self.state then return nil,text,app.reason(self.state).." / "..app.reason(self.cleanup)..L(" · Keine Vorschau. Bericht sichern, kein Neustart."," · No preview. Save report and stop.") end
        if not market then return nil,text,L("Markt offen. AH öffnen und Ansicht erneut aufrufen.","Market unknown. Open the AH and reopen the view.") end
        if age and age>=0 and age<=900 then
            return nil,text,L("2  ·  In frischer Sitzung bei leerer Kaufen-Ansicht","2  ·  In a fresh session with empty Buy tab").."\n/cdj-ahphasefive hybrid items all"
        end
        return nil,text,L("1  ·  Übersicht fehlt oder ist veraltet. Erst nach Sperrfrist (>15 min) im leeren AH","1  ·  Missing or stale overview. Wait for cooldown (>15 min), open empty AH").."\n/cdj-ahphasefive replicate 15"
    end
    if market~=s.market or owner~=s.owner or build~=s.build or now<s.at then
        return nil,text,L("Gesperrt · Markt, Charakter, Build oder Zeit abweichend","Blocked · market, player, build or time mismatch")
    end
    local list={}
    for _,r in ipairs(s.rows) do
        if self.refreshSkills then
            local known,craftable=app.recipeKnowledge(r.entry.id)
            r.entry.learned=known
            r.entry.craftable=craftable
        end
        if self.filter==1 or self.filter==category(r,now) or self.filter==5 and r.entry.learned==true then list[#list+1]=r end
    end
    return list,text,now
end

-- Cache exactly one scaled order. The book holds detached, already filtered rows.
local function preview(self,r,now)
    local s,count=self.snapshot,self.count
    local prev=self.last
    if prev and prev.recipe==r and prev.count==count and now>=prev.at and now<=prev.untilAt then return prev.order end
    local untilAt=math.huge
    local book={get=function(scope,id)
        local d=s.data[id]
        if expired(d,now) then return nil,"stale" end
        if d.at then untilAt=math.min(untilAt,d.at+MAX_AGE) end
        return s.book.get(scope,id)
    end}
    local plan=assert(app.profitPlan(s.options,{r.entry},nil,count))
    local order=assert(app.profit.order(plan,book,s.settings))
    self.last={recipe=r,book=book,count=count,at=now,untilAt=untilAt,order=order}
    local sale=order.sales[1]
    local lines={table.concat({"Vorschau",now,r.entry.id,count,sale.outputQuantity,number(order.cost),
        number(order.gross),number(order.fee),number(order.net),sale.saleStatus or "-",order.materialStatus or "-"}," | ")}
    for id,line in pairs(order.purchaseLines) do
        lines[#lines+1]=table.concat({"Bedarf",s.data[id].key or id,line.quantity,line.shortage,
            number(line.quote and line.quote.cost),line.reason or "-"}," | ")
    end
    -- Keep manual interaction records bounded. The full scan log is untouched.
    self.logged=(self.logged or 0)+1
    if self.logged<=100 then self.save(table.concat(lines,"\n"))
    elseif self.logged==101 then self.save("Vorschau | weitere Eingaben nicht protokolliert") end
    return order
end

local gold="|cffffd36b"
local dim="|cffb4becb"
local green="|cff72df98"
local red="|cffff9381"
local function money(v)
    if v==nil then return "?" end
    local n=math.abs(v)
    return ("%s%dg %02ds %02d%s"):format(v<0 and "-" or "",math.floor(n/10000),math.floor(n/100)%100,n%100,L("k","c"))
end
local function priceReason(reason)
    local key=tostring(reason):match("^limit (%d+/%d+)$")
    if key then return app.reason("limit").." "..key end
    local id,cause=tostring(reason):match("^(%d+) (.+)$")
    if id then return name(tonumber(id)).." · "..priceReason(cause) end
    if reason=="multi_price_unknown" then
        return L("Kaufmenge je ID offen","Purchase units unknown")
    elseif reason=="insufficient_stock" then return L("Preistiefe reicht nicht","Insufficient depth")
    elseif reason=="missing_price" then return L("Preis fehlt","Missing price")
    elseif reason=="stale" then return L("Preis veraltet","Stale price")
    elseif reason=="no_verified_comparable" then return L("Kein vergleichbares Fremdangebot","No comparable external offer") end
    return app.reason and app.reason(reason) or reason or "?"
end
local function base(d,now)
    if d.vendor then
        return ("%s · %d × %s / %s"):format(d.source,d.vendor.packQuantity,L("Stück","units"),money(d.vendor.packCopper))
    end
    local why=expired(d,now) and "stale" or d.reason
    local seen=d.at or d.observed
    return (d.key or "?").." · "..(d.source or "AH")..(seen and (" · "..(now-seen).." s") or "")
        ..(why and (" · "..priceReason(why)) or "")
end
local function readCount(fn,...)
    if type(fn)~="function" then return nil end
    local ok,n=pcall(fn,...)
    if ok and type(n)=="number" and n>=0 and n%1==0 then return n end
end

-- Same bag-only contract as src/Inventory.lua and src/Procurement.lua.
-- A count by ID cannot identify a particular equipment variant.
local function personal(self,e,order,now)
    local s,last=self.snapshot,self.last
    local stock,changed={},not last.shopping
    local copper=readCount(GetMoney)
    for id in pairs(e.ingredients) do
        if not s.settings.items[id].individual then
            stock[id]=app.bagCount(id)
        end
        if last.stock and stock[id]~=last.stock[id] then changed=true end
    end
    if changed then
        last.shopping=app.profit.replenish(order,last.book,s.settings,stock)
        last.stock=stock
    end
    local shop=last.shopping
    local budget=shop.cost and copper and copper-shop.cost
    if changed or copper~=last.gold or e.learned~=last.learned then
        last.gold,last.learned=copper,e.learned
        last.economy=app.personalEconomy(order,shop,e.ingredients,stock,copper,last.book,s.settings,s.options.maxCrafts or 100)
        self.plans=(self.plans or 0)+1
        if self.plans<=100 then
            local lines={table.concat({"Taschenplan",now,e.id,self.count,tostring(e.learned),number(copper),
                number(shop.cost),number(budget),number(order.cost),number(order.net)}," | ")}
            for id,line in pairs(shop.lines) do
                lines[#lines+1]=table.concat({"Zukauf",id,line.quantity,number(line.held),number(line.need),
                    number(line.covered),number(line.shortage),number(line.cost)}," | ")
            end
            local a=last.economy
            lines[#lines+1]=table.concat({"Wirtschaft",e.id,self.count,"Wert/5="..number(a.value5),"Netto/5="..number(a.net5),
                "Marge="..number(a.margin),"ROI="..number(a.roi),"Tasche="..number(a.bags),"Max="..number(a.max),
                "Limit="..a.limit,a.why}," | ")
            for id,pack in pairs(a.packs) do
                lines[#lines+1]=table.concat({"Gebinde",id,"Referenz="..pack.price.."/5","Packungen="..pack.packs,
                    "Kauf="..pack.bought,"Rest="..pack.spare,"Restwert/5="..pack.credit5}," | ")
            end
            self.save(table.concat(lines,"\n"))
        elseif self.plans==101 then self.save("Taschenplan | weitere Eingaben nicht protokolliert") end
    end
    return shop,copper,budget
end

local function tiers(line)
    local parts={}
    for _,step in ipairs(line.auctionTiers or {}) do
        parts[#parts+1]=step.quantity.." × "..money(step.unitCopper)
    end
    if line.quote and line.quote.vendorPacks>0 then
        parts[#parts+1]=line.quote.vendorPacks..L(" Packung(en), Rest "," pack(s), left ")..line.quote.vendorRemainder
    end
    return table.concat(parts," + ")
end

local function fifth(n)
    if n==nil then return "?" end
    local v=money(math.floor(math.abs(n)/5))
    if n%5~=0 then v=v:sub(1,-2)..L(",",".")..(math.abs(n)%5*2)..v:sub(-1) end
    return n<0 and "-"..v or v
end
-- Round only the display. Preserve the sign of a loss below half a copper.
local function rounded(n)
    if n==nil then return "?" end
    if n==0 or n%5==0 then return money(n/5) end
    if math.abs(n)<3 then return fifth(n) end
    return "~ "..money((n<0 and -1 or 1)*math.floor((math.abs(n)+2)/5))
end
local function pct(n)
    if n==nil then return "?" end
    local v=("%.1f%%"):format(100*n)
    if english then return v end
    return (v:gsub("%.",","))
end
local function crafts(n)
    return n..(n==1 and L(" Herstellung"," craft") or L(" Herstellungen"," crafts"))
end
local function renderDetails(self,record,now)
    local s,e=self.snapshot,record.entry
    local order=preview(self,record,now)
    local sale=order.sales[1]
    local shop,cash,budget=personal(self,e,order,now)
    local learned=e.learned and L("Erlernt","Learned") or e.learned==false and L("Nicht erlernt","Not learned")
        or L("Lernstatus offen","Learning unknown")
    local a=self.last.economy
    local ids,short,depth={}, {},nil
    for id,n in pairs(e.ingredients) do
        ids[#ids+1]=id
        local line,need=order.purchaseLines[id],n*self.count
        local available=shop.lines[id].depth
        if available<9007199254740991 then depth=math.min(depth or math.huge,math.floor(available/n)) end
        if line.shortage>0 then
            short[#short+1]=gold..name(id).." · "..need..L(" benötigt, "," needed, ")..
                (need-line.shortage)..L(" gedeckt, "," priced, ")..line.shortage..L(" fehlen"," missing").."|r"
        end
    end
    table.sort(ids)
    local profit=a.net5
    local label=profit and profit<0 and L("Geschätzter Verlust","Estimated loss") or L("Geschätzter Gewinn","Estimated profit")
    local lines={
        gold..e.name.."|r  ·  "..learned,
        crafts(self.count).." = "..sale.outputQuantity.." × "..name(e.output),
        gold..L("Einkauf jetzt  ","To buy now  ")..money(shop.cost).."|r   ·   "..L("Geld ","Cash ")..money(cash),
        budget and (budget<0 and red..L("Fehlbetrag ","Missing funds ")..money(-budget)
            or green..L("Gedeckt · Restgeld ","Covered · cash left ")..money(budget)).."|r" or
            gold..L("Geldvergleich offen","Budget unknown").."|r",
        L("Ohne Zukauf ","From bags ")..number(a.bags)..L(" · Plan bis "," · Plan up to ")..a.limit,
        gold..L("Max. bezahlbar ","Max affordable ")..(a.why=="depth" and L("mind. ","at least ") or "")..number(a.max).."|r "..
        (({cap=L("Eingabegrenze","input cap"),depth=L("weitere Preise offen","depth unknown"),money=L("Geldgrenze","cash limit"),
          bags=L("Bestand offen","bags unknown"),gold=L("Geld offen","cash unknown")})[a.why]),
        " ",
        gold..L("Wirtschaftlichkeit inkl. eigenem Material","Estimate including owned materials").."|r",
        L("Wiederbeschaffung  ","Replacement cost  ")..money(order.cost),
        L("Verbrauchswert  ","Materials consumed  ")..rounded(a.value5),
        L("Erlös geschätzt  ","Est. revenue  ")..money(order.gross).."   ·   "..L("Gebühr ","Fee ")..money(order.fee),
        (profit and (profit>0 and green or profit<0 and red) or gold)..label.."  "..rounded(profit).."|r",
        L("Marge ","Margin ")..pct(a.margin).."   ·   ROI "..pct(a.roi)..L(" auf Verbrauch"," on consumption"),
        L("Preistiefe für Gesamtbedarf · ","Full demand depth · ")..
            (depth and ("max. "..crafts(depth)) or L("Händler","Vendor"))..L(" (ohne Geldlimit)"," (before budget)"),
    }
    for _,v in ipairs(short) do lines[#lines+1]=v end
    if record.product.reason or expired(record.product,now) then
        lines[#lines+1]=gold..priceReason(expired(record.product,now) and "stale" or record.product.reason).."|r"
    end
    lines[#lines+1]=dim..L("Bei voller Wiederbeschaffung netto  ","Net after full replacement  ")..money(order.net).."|r"
    lines[#lines+1]=dim..L("Taschen jetzt · Alter Preise ","Bags now · Price age ")..
        (record.at and (now-record.at).." s" or "?")..L(" · Absatz offen"," · Demand unknown").."|r"
    lines[#lines+1]=gold..L("Zutat   ·   Bedarf / Tasche / Zukauf   ·   Zahlung","Input   ·   Need / Bags / Buy   ·   Payment").."|r"
    for _,id in ipairs(ids) do
        local line=shop.lines[id]
        lines[#lines+1]=name(id)
        lines[#lines+1]="   "..line.quantity.." / "..number(line.held).." / "..number(line.need).."   "..money(line.cost)
        local pack=a.packs[id]
        if pack then
            lines[#lines+1]=L("Händlerannahme ","Vendor estimate ")..money(pack.price)..L(" für 5 · "," for 5 · ")..pack.packs..
                L(" Gebinde",pack.packs==1 and " pack" or " packs")
            lines[#lines+1]=L("Einkaufsmenge ","Units bought ")..pack.bought..L(" · Überschuss "," · Surplus ")..pack.spare..
                L(" · Restwert "," · Value ")..(self.expanded and fifth(pack.credit5) or rounded(pack.credit5))
        end
        if not line.held then
            lines[#lines+1]=dim..(s.settings.items[id].individual and L("Taschenvariante offen","Bag variant unknown")
                or L("Taschenbestand offen","Bag count unknown")).."|r"
        elseif line.shortage>0 then
            lines[#lines+1]=gold..L("Zukauf ohne Preisdeckung ","Unpriced purchase ")..line.shortage.."|r"
        end
        local full=order.purchaseLines[id]
        if full.shortage>0 then
            local part=full.quote and (L(" · nur "," · only ")..(full.quantity-full.shortage).." = "..money(full.quote.cost)) or ""
            lines[#lines+1]=dim..priceReason(s.data[id].reason or full.reason)..part.."|r"
        end
    end
    lines[#lines+1]=dim..(e.craftable==true and L("Client meldet herstellbar · Werkzeuge prüfen","Client reports craftable · check tools") or e.craftable==false and L("Client meldet nicht herstellbar","Client reports not craftable")
        or L("Herstellbarkeit offen · Werkzeug und Station prüfen","Crafting unknown · check tools and station")).."|r"
    if self.expanded then
        lines[#lines+1]=" "
        lines[#lines+1]=gold..L("Exakte Rechnung","Exact calculation").."|r  #"..e.id
        lines[#lines+1]=L("Verbrauchswert ","Consumption cost ")..fifth(a.value5)
        lines[#lines+1]=L("Erlös − Gebühr − Verbrauch = ","Revenue − fee − consumption = ")..fifth(a.net5)
        lines[#lines+1]=dim..L("Marge auf Erlös · ROI auf Verbrauch","Margin on revenue · ROI on consumption").."|r"
        lines[#lines+1]=gold..L("Preisgrundlagen · Wiederbeschaffung","Price basis · replacement").."|r"
        lines[#lines+1]=base(record.product,now)
        lines[#lines+1]=L("Stückannahme ","Unit estimate ")..money(sale.saleUnit)..
            (sale.saleCount and (" · "..sale.saleCount..(sale.saleCount==1 and L(" Verkauf angenommen"," assumed sale") or L(" Verkäufe angenommen"," assumed sales"))) or "")
        for _,id in ipairs(ids) do
            local full,buy=order.purchaseLines[id],shop.lines[id]
            lines[#lines+1]=gold..name(id).."|r · "..base(s.data[id],now)
            if full.quote then
                lines[#lines+1]=L("Wert für ","Value for ")..(full.quantity-full.shortage).." = "..money(full.quote.cost)
                lines[#lines+1]=dim..tiers(full).."|r"
            end
            if buy.quote and buy.need~=full.quantity then
                lines[#lines+1]=L("Kauf für ","Buy for ")..buy.covered.." = "..money(buy.quote.cost)
                lines[#lines+1]=dim..tiers(buy).."|r"
            end
        end
    end
    return table.concat(lines,"\n")
end

local function label(parent,x,y,w,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    f:SetPoint("TOPLEFT",x,-y)
    f:SetWidth(w)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    return f
end
local function button(parent,x,y,w,text,action)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,24)
    b:SetText(text)
    b:SetScript("OnClick",action)
    return b
end
local filters={L("Alle","All"),L("Gewinn","Profit"),L("<= 0","<= 0"),L("Offen","Open"),L("Erlernt","Learned")}
local PAGE=6
local function create(self)
    local f=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
    f:Hide()
    f:SetSize(874,514)
    if UIParent and UIParent.GetWidth then f:SetScale(math.min(1,UIParent:GetWidth()/906,UIParent:GetHeight()/548)) end
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    local title=f.TitleText or label(f,16,5,724,"GameFontNormal")
    title:SetText(L("CraftDeja   ·   Rezeptvorschau   /   TEST","CraftDeja   ·   Recipe preview   /   TEST"))
    if app.home then button(f,602,1,122,L("Übersicht","Home"),app.home) end
    if app.watch then button(f,730,1,112,L("Markt","Market"),function()app.watch.show()end) end
    f.header=label(f,18,35,837)
    f.context=label(f,18,55,837,"GameFontNormal")
    f.empty=label(f,30,129,798,"GameFontHighlightLarge")
    local body=CreateFrame("Frame",nil,f)
    f.body=body
    body:SetPoint("TOPLEFT",0,-83)
    body:SetSize(874,389)
    f.filters={}
    for i,title in ipairs(filters) do
        f.filters[i]=button(body,16+(i-1)*70,0,68,title,function()
            self.filter,self.page,self.selected,self.count=i,1,nil,1
            self:draw("filter")
        end)
    end
    f.rows={}
    for i=1,PAGE do
        local b=CreateFrame("Button",nil,body)
        b:SetSize(340,48)
        b:SetPoint("TOPLEFT",16,-36-(i-1)*50)
        b:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight","ADD")
        b.caption=label(b,5,4,326)
        b.caption:SetWordWrap(false)
        b:SetScript("OnEnter",function()
            if b.entry and (b.caption:IsTruncated() or b.values:IsTruncated()) then
                GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                GameTooltip:SetText(b.entry.entry.name)
                GameTooltip:AddLine(b.values:GetText(),1,1,1,true)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave",function()GameTooltip:Hide()end)
        b.values=label(b,5,25,326,"GameFontHighlightSmall")
        b.values:SetWordWrap(false)
        b:SetScript("OnClick",function()
            self.selected,self.count=b.entry,1
            self:draw("select")
        end)
        f.rows[i]=b
    end
    f.prev=button(body,16,347,70,"<",function()self.page=self.page-1;self.selected=nil;self.count=1;self:draw()end)
    f.page=label(body,136,353,128)
    f.next=button(body,287,347,70,">",function()self.page=self.page+1;self.selected=nil;self.count=1;self:draw()end)
    f.preview=CreateFrame("Frame",nil,body)
    local right=f.preview
    right:SetPoint("TOPLEFT",375,0)
    right:SetSize(484,389)
    label(right,0,6,148,"GameFontNormal"):SetText(L("Gesamtrechnung","Order total"))
    local function change(n)
        if not n or n<1 or n>self.maximum or n~=math.floor(n) then
            self:draw()
            f.context:SetText(L("Bitte ganze Zahl eingeben · 1 bis ","Use a whole number · 1 to ")..self.maximum)
            return
        end
        self.count=n
        self:draw("quantity")
    end
    f.minus=button(right,154,0,32,"-",function()change(self.count-1)end)
    local input=CreateFrame("EditBox",nil,right,"InputBoxTemplate")
    f.input=input
    input:SetPoint("TOPLEFT",right,"TOPLEFT",199,0)
    input:SetSize(62,23)
    input:SetAutoFocus(false)
    input:SetNumeric(true)
    input:SetMaxLetters(6)
    input:SetScript("OnEnterPressed",function()change(tonumber(input:GetText()))end)
    input:SetScript("OnEscapePressed",function()input:ClearFocus();input:SetText(tostring(self.count))end)
    f.plus=button(right,265,0,32,"+",function()change(self.count+1)end)
    f.apply=button(right,305,0,106,L("Berechnen","Calculate"),function()change(tonumber(input:GetText()))end)
    f.max=label(right,0,34,149,"GameFontHighlightSmall")
    f.afford=button(right,153,28,147,L("Max. bezahlbar","Max affordable"),function()
        self:draw("budget")
        local a=self.last and self.last.economy
        if a and a.max and a.max>0 then change(a.max) end
    end)
    f.expand=button(right,307,28,143,L("Details","Details"),function()
        self.expanded=not self.expanded
        self:draw("details")
    end)
    local scroll=CreateFrame("ScrollFrame",nil,right,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",0,-61)
    scroll:SetPoint("BOTTOMRIGHT",-26,9)
    local child=CreateFrame("Frame",nil,scroll)
    child:SetSize(447,319)
    scroll:SetScrollChild(child)
    f.details=label(child,0,0,445)
    f.details:SetWordWrap(true)
    f.details:SetSpacing(3)
    f.child,f.scroll=child,scroll
    f:SetScript("OnHide",function()
        self.watching=false
        f:UnregisterAllEvents()
        input:ClearFocus()
    end)
    f:SetScript("OnEvent",function(_,event)
        if self.watching and self.frame==f and not self.running and self.snapshot then self:draw(event) end
    end)
    label(f,18,481,842,"GameFontHighlightSmall"):SetText(L("Test · Herkunft und Frische offen · 5 % je Verkauf abgerundet (Schätzung) · Details mit Mausrad",
        "Test · Origin and freshness unverified · 5% per sale, rounded down (estimate) · scroll with mouse wheel"))
    return f
end

local function explain(code)
    local messages={
        open_profession=L("Eigenen Beruf öffnen, Rezepte laden lassen und /cdj-ahphasefive profile eingeben.",
            "Open your profession, wait for recipes, then enter /cdj-ahphasefive profile."),
        profile_changed=L("Beruf gewechselt. Profil erneut lesen.","Profession changed. Read the profile again."),
        no_confirmed=L("Kein passendes Rezept als erlernt bestätigt.","No matching recipe confirmed learned."),
        no_output_mapping=L("Produktzuordnung fehlt","No output mapping"),
        unsupported_inputs=L("Zutaten nicht planbar","Unsupported inputs"),
        no_supported_recipes=L("Erlernt, aber kein vollständiger Rezeptplan.","Learned, but no complete recipe plan."),
        no_prices=L("Erlernt, aber kein Rezept preislich prüfbar.","Learned, but no priceable recipe."),
        overview_missing_or_stale=L("Aktuelle Marktübersicht fehlt.","Current overview missing."),
        overview_build_mismatch=L("Übersicht aus anderem Build.","Overview from a different build."),
        missing_key=L("Zutat ohne Marktschlüssel","Missing ingredient key"),
        single_input=L("Einzelauktion als Zutat nicht unterstützt","Individual auction input unsupported"),
        no_listing=L("Kein Angebot","No listing"),
        no_sale_price=L("Kein nutzbarer Produktpreis","Missing output price"),
        deferred_query_budget=L("Abfragebudget erschöpft","Query budget exhausted"),
        auction_check=L("Im Detailplan","In detail plan"),
        unconfirmed_reference=L("Preisbezug ungeklärt","Unconfirmed price reference"),
        no_single_buyout=L("Kein Einzelpreis","No individual buyout"),
        key_conflict=L("Schlüsselkonflikt","Key conflict"),
        bound=L("Gebunden","Bound"),
        unready=L("Beruf noch nicht lesbar","Profession not ready"),
    }
    local key,extra=tostring(code):match("^(%S+)(.*)$")
    return (messages[key] or app.reason(key))..extra:gsub("(%d+):([%w_]+)",function(id,v)return name(tonumber(id)).." · "..app.reason(v)end)
end
function View:coverage(p,stats,plan)
    local eligible=stats and stats.eligible or 0
    local n=plan and #plan.entries or 0
    self.coverageText=("%d %s · %d %s · %d %s · %d %s · %d %s"):format(p.yes,L("erlernt","learned"),
        eligible,L("geeignet","eligible"),n,L("geplant","planned"),p.yes-eligible,L("vorab gesperrt","blocked"),
        eligible-n,L("vertagt","deferred"))
    self.save("Persönlich | "..self.coverageText)
end
function View:result(n)
    self.save("Persönlich | "..self.coverageText.." | berechnet="..n)
end

-- The picker is a local view. Its buttons never enter the transport path.
function View:profile(p,status,preview)
    self.picking,self.preview=true,preview
    if not self.frame then self.frame=create(self) end
    local f=self.frame
    f.body:Hide()
    if not f.picker then
        local panel=CreateFrame("Frame",nil,f)
        f.picker=panel
        panel:SetPoint("TOPLEFT",16,-91)
        panel:SetSize(842,382)
        panel.rows={}
        for i=1,PAGE do
            panel.rows[i]=button(panel,0,(i-1)*45,348,"",function()
                local state=app.learningProfile()
                if not state or state~=panel.owner then f:Hide();return end
                state.pick,state.invalidPick=panel.rows[i].id,nil
                panel.redraw(true)
            end)
        end
        panel.prev=button(panel,0,277,64,"<",function()panel.page=panel.page-1;panel.redraw()end)
        panel.next=button(panel,282,277,64,">",function()panel.page=panel.page+1;panel.redraw()end)
        panel.pageText=label(panel,112,283,162)
        panel.text=label(panel,372,0,462)
        panel.text:SetSpacing(3)
        panel.help=label(panel,0,331,832)
    end
    local panel=f.picker
    panel.owner=p
    f:Show()
    f.header:SetText(self.version.."   ·   "..(p and (p.build.."  /  "..L("Eigene Berufe","My professions")) or "?").."   ·   "..L("Nur diese Sitzung","This session only"))
    if not p or p.yes==0 then
        f.context:SetText(p and (p.no..L(" nicht erlernt · offen "," not learned · unknown ")..p.unknown) or L("Lernstand nicht erfasst","Profile not captured"))
        panel:Hide()
        local prior=app.watch and app.watch.prior()
        f.empty:SetText((prior and (prior.."\n") or "")..(status=="profile_changed" and explain(status) or p and explain("no_confirmed") or "").."\n"..explain("open_profession"))
        f.empty:Show()
        return
    end
    f.empty:Hide()
    panel:Show()
    local stats,why=preview()
    local ids={}
    for skill in pairs(p.pages) do ids[#ids+1]=skill end
    table.sort(ids)
    f.context:SetText(L("Berufe ","Skills ")..table.concat(ids,",").."  ·  "..p.yes..L(" erlernt"," learned").."  ·  "..p.no
        ..L(" nicht erlernt"," not learned").."  ·  "..p.unknown..L(" offen"," unknown").."  ·  "..p.usable..L(" mit Produktplan"," mapped"))
    local function score(e)
        if e.reason then return 4 end
        local r=stats and stats.reason[e.id]
        return not r and 1 or r=="auction_check" and 1 or r=="deferred_query_budget" and 2 or 3
    end
    table.sort(p.rows,function(a,b)
        if score(a)==score(b) then return a.id<b.id end
        return score(a)<score(b)
    end)
    panel.page=1
    for i,e in ipairs(p.rows) do if e.id==p.pick then panel.page=math.ceil(i/PAGE) end end
    panel.redraw=function(changed)
        if changed then stats,why=preview();status=nil end
        local pages=math.ceil(#p.rows/PAGE)
        panel.pageText:SetText(panel.page.." / "..pages)
        panel.prev:SetEnabled(panel.page>1)
        panel.next:SetEnabled(panel.page<pages)
        for i,b in ipairs(panel.rows) do
            local e=p.rows[(panel.page-1)*PAGE+i]
            b.id=e and e.id
            if e then
                b:SetText((p.pick==e.id and "> " or "")..e.name.. "  #"..e.id)
                b:Show()
            else b:Hide() end
        end
        local e=p.byID[p.pick]
        local lines={}
        if e then
            local page=p.pages[e.skill]
            lines[1]=gold..e.name.."  #"..e.id.."|r"
            lines[2]=e.skill.." · "..app.reason(page.status).." · "..date("%H:%M",page.at)
            lines[3]=L("Erlernt laut ","Learned via ")..(e.proof=="GetRecipeInfo" and L("Berufsfenster","Profession window") or e.proof=="session_positive" and L("Sitzung","Session") or L("Zauberbuch","Spellbook"))
            local reason=e.reason or why or stats and stats.reason[e.id]
            lines[4]=gold..explain(reason).."|r"
            if e.output then lines[5]=L("Produkt ","Output ")..e.units.." × "..name(e.output).." #"..e.output end
            lines[#lines+1]=L("Zutat   ·   Bedarf / Tasche","Input   ·   Need / bags")
            for id,n in pairs(e.ingredients) do
                lines[#lines+1]=name(id).." #"..id.."   ·   "..n.." / "..number(app.bagCount(id))
            end
        else
            lines[1]=L("Links ein Ziel auswählen. Kein automatischer Scan.","Choose a target on the left. No automatic scan.")
            lines[2]=stats and (stats.eligible..L(" preislich prüfbar"," priceable")) or explain(why)
            for _,skill in ipairs(ids) do
                local pg=p.pages[skill]
                lines[#lines+1]=skill.." · "..app.reason(pg.status).." · "..date("%H:%M",pg.at).." · "..pg.yes..L(" erlernt"," learned")
            end
        end
        local page=e and p.pages[e.skill] or p.pages[ids[1]]
        if page and page.unknown>0 then
            local gaps={}
            for id,why in pairs(page.gaps) do
                gaps[#gaps+1]="#"..id.." "..app.reason(why)
                if #gaps==2 then break end
            end
            lines[#lines+1]=L("Offen ","Unknown ")..table.concat(gaps,", ")..L(" · alle IDs im TXT"," · all IDs in TXT")
        end
        if status=="open_profession" or status=="no_confirmed" or status=="unready" then lines[#lines+1]=explain(status) end
        panel.text:SetText(table.concat(lines,"\n"))
        panel.help:SetText(L("Rezept anklicken, dann oben zur Übersicht. Nach Neustart Beruf erneut öffnen.",
            "Click a recipe, then Home. Reopen your profession after restarting.").."\n"..
            (stats and L("Im leeren AH für den persönlichen Scan ","In empty AH for personal scan ").."/cdj-ahphasefive personal"
                or L("Erst Marktübersicht nach Sperrfrist ","First get overview after cooldown ").."/cdj-ahphasefive replicate 15"))
    end
    panel.redraw()
end

local function draw(self)
    self.picking=false
    if self.frame.picker then self.frame.picker:Hide() end
    local f=self.frame
    local list,text,now=self:read()
    f.header:SetText(text)
    f.input:ClearFocus()
    if not list then
        f.context:SetText(L("Nur Testdaten   ·   Nächster Schritt","Test data only   ·   Next step"))
        f.body:Hide()
        if self.state and self.cleanup=="complete" and not self.saved and not self.running then
            now=(self.coverageText or "").."\n"..explain(self.state).." · "..app.reason(self.cleanup)
        elseif not self.state and not self.running then
            now=now.."\n"..explain("open_profession")
        end
        f.empty:SetText(now)
        f.empty:Show()
        return
    end
    f.empty:Hide()
    f.body:Show()
    self.visible=#list
    local pages=math.max(1,math.ceil(#list/PAGE))
    self.page=math.max(1,math.min(self.page,pages))
    local first=(self.page-1)*PAGE
    local s=self.snapshot
    local selected,open=nil,0
    for _,r in ipairs(s.rows) do if category(r,now)==4 then open=open+1 end end
    f.context:SetText(("AH %s · %s %s    /    %d %s · %d %s    /    %s"):format(app.reason(self.state),
        L("Rückbau","cleanup"),app.reason(self.cleanup),#s.rows-open,L("berechnet","calculated"),open,L("offen","open"),
        L("Netto bei Neukauf","Net if repurchased")).."   /   Filter  "..filters[self.filter])
    if self.coverageText then f.header:SetText(self.coverageText.." · "..s.computed..L(" berechnet"," calculated")) end
    for i,b in ipairs(f.filters) do
        b:SetText(i==self.filter and gold..">"..filters[i].."|r" or filters[i])
    end
    f.prev:SetEnabled(self.page>1)
    f.next:SetEnabled(self.page<pages)
    f.page:SetText(("%d / %d  ·  %d"):format(self.page,pages,#list))
    for i,b in ipairs(f.rows) do
        local r=list[first+i]
        b.entry=r
        if r then
            b:Show()
            if r==self.selected then selected=r end
        else b:Hide() end
    end
    if not selected then selected=list[first+1];self.count=1 end
    self.selected=selected
    for _,b in ipairs(f.rows) do
        local r=b.entry
        if r then
            local kind=category(r,now)
            b.caption:SetText((r==selected and gold.."> " or "")..(r.entry.id==self.target and "[Z] " or "")..r.entry.name.."|r")
            local value=expired(r,now) and priceReason("stale") or (r.reason and priceReason(r.reason)) or
                (L("Netto ","Net ")..money(r.row.net).."   ·   "..pct(r.row.margin))
            b.values:SetText((kind==2 and green or kind==3 and red or gold)..value.."|r")
        end
    end
    if not selected then
        f.preview:Hide()
        local p=app.learningProfile()
        local why=L("Durch Filter ausgeblendet","Hidden by filter")
        if self.filter==5 then
            why=not p and explain("open_profession") or p.yes==0 and explain("no_confirmed")
                or L("Erlernte Rezepte fehlen im aktuellen Detailbestand.","Learned recipes absent from current details.")
        end
        f.empty:SetText(why)
        f.empty:Show()
        return
    end
    f.preview:Show()
    self.maximum=s.options.maxCrafts
    f.input:SetText(tostring(self.count))
    f.max:SetText(L("Menge 1–","Crafts 1–")..self.maximum)
    f.expand:SetText(self.expanded and L("Kompakt","Compact") or "Details")
    f.minus:SetEnabled(self.count>1)
    f.plus:SetEnabled(self.count<self.maximum)
    f.details:SetText(renderDetails(self,selected,now))
    f.afford:SetEnabled(self.last.economy.max~=nil and self.last.economy.max>0)
    f.child:SetHeight(math.max(319,math.ceil(f.details:GetStringHeight())+22))
    f.scroll:SetVerticalScroll(0)
end

-- Same outbound boundary counter as the transport, also after logical detach.
-- No persistent AH hook or timer for the preview.
function View:draw(action)
    local before=app.ownCalls
    self.refreshSkills=action=="open" or action=="filter" or action=="SKILL_LINES_CHANGED"
    draw(self)
    if self.snapshot and not self.running and before then
        local after=app.ownCalls
        self.actions=(self.actions or 0)+1
        if self.actions<=200 or after~=before then
            if action=="filter" then self.save(("Filterwahl | %s | %d | %s | %d Treffer"):format(GetServerTime(),self.filter,filters[self.filter],self.visible or 0)) end
            self.save(("Bedienung | %s | %s | %d | %d | %d"):format(GetServerTime(),action or "page",before,after,after-before))
        elseif self.actions==201 then self.save("Bedienung | weitere Null-Deltas ausgelassen") end
    end
end

function View:show()
    if not self.frame then self.frame=create(self) end
    self:draw("open")
    self.frame:Show()
    if self.snapshot and not self.running and not self.watching then
        self.watching=true
        for _,event in ipairs({"BAG_UPDATE_DELAYED","PLAYER_MONEY","SKILL_LINES_CHANGED"}) do
            self.frame:RegisterEvent(event)
        end
    end
end
