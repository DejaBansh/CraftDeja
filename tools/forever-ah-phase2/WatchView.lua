-- SPDX-License-Identifier: MIT
local _,app=...
local W=app.watch
local window
local function L(de,en)return GetLocale()=="deDE" and de or en end
local function coin(n)
    if not n then return "?" end
    return ("%dg %02ds %02d%s"):format(math.floor(n/10000),math.floor(n/100)%100,n%100,L("k","c"))
end
local function build()
    local f=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
    f:SetClampedToScreen(true);f:SetSize(884,580);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG")
    f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
    local mode,offset,selected=1,0,nil
    local refresh
    local function label(x,y,w,h,body)
        local v=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        v:SetPoint("TOPLEFT",x,-y);v:SetSize(w,h)
        v:SetJustifyH("LEFT");v:SetJustifyV("TOP");v:SetText(body or "")
        return v
    end
    local function button(x,y,w,name,action)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,24);b:SetText(name);b:SetScript("OnClick",action)
        return b
    end
    local function field(x,y,w,n)
        local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
        e:SetPoint("TOPLEFT",x,-y);e:SetSize(w,23);e:SetAutoFocus(false)
        e:SetMaxLetters(n or 640);e:SetScript("OnEscapePressed",function()e:ClearFocus()end)
        return e
    end
    local tabs={L("Favoriten","Favorites"),L("AH-Kategorien","AH categories"),L("Gruppen","Groups"),L("Markt","Market")}
    label(14,5,745,18,"CraftDeja   /   "..L("Marktbeobachtung   ·   Testdaten, keine Kaufempfehlung","Market watch   ·   Test data, no buy advice"))
    local function choose(n)mode=n;offset=0;selected=nil;refresh()end
    for i,name in ipairs(tabs) do button(14+(i-1)*149,32,144,name,function()choose(i)end) end
    button(618,32,246,L("Alle Gruppen anzeigen","Show all groups"),function()W.select(nil);choose(1)end)
    local title=label(17,68,841,32)
    local list={}
    for i=1,11 do
        local y=98+(i-1)*26
        local b=button(41,y,360,"",function()selected=offset+i;refresh()end)
        local icon=f:CreateTexture(nil,"ARTWORK")
        icon:SetSize(20,20);icon:SetPoint("TOPLEFT",16,-y-2)
        list[i]={button=b,icon=icon}
    end
    button(15,390,64,"<",function()offset=math.max(0,offset-11);selected=nil;refresh()end)
    local range=label(100,396,212,20)
    button(337,390,64,">",function()offset=offset+11;selected=nil;refresh()end)
    local pane=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
    pane:SetPoint("TOPLEFT",421,-98);pane:SetSize(423,279)
    local inner=CreateFrame("Frame",nil,pane);inner:SetWidth(402)
    local detail=inner:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    detail:SetPoint("TOPLEFT");detail:SetWidth(400);detail:SetJustifyH("LEFT")
    pane:SetScrollChild(inner)
    local status=label(415,389,445,36)
    label(17,424,848,18,L("ID, Vollkey, exakter item:-Link oder Gruppenname     |     Preisgrenze in Kupfer, 0 = aus","ID, full key, exact item: link or group name     |     Price ceiling in copper, 0 = off"))
    local input,ceiling=field(21,442,267),field(306,442,100,12)
    ceiling:SetText("0")
    local active
    local function done(ok)
        input:ClearFocus();ceiling:ClearFocus()
        refresh()
        status:SetText(ok and L("Gespeichert","Saved") or L("Eingabe, Auswahl und aktive Gruppe prüfen","Check input, selection and active group"))
    end
    button(417,442,112,L("Merken","Save item"),function()
        local value=input:GetText()
        if value=="" and active then value=active.category or active.id end
        local k=W.star(value,tonumber(ceiling:GetText()))
        if k then input:SetText("") end
        done(k)
    end)
    button(532,442,106,L("Limit setzen","Set ceiling"),function()done(active and W.edit(active.key,"max",tonumber(ceiling:GetText())))end)
    button(641,442,110,L("Gruppe +/-","Group +/-"),function()done(active and W.edit(active.key,"toggle"))end)
    button(754,442,110,L("Entfernen","Remove"),function()done(active and W.edit(active.key,"drop"))end)
    button(15,471,166,L("Gruppe anlegen","New group"),function()
        local gid=W.group("new",nil,input:GetText());done(gid and W.select(gid))
    end)
    button(185,471,133,L("Auswählen","Select group"),function()done(active and active.group and W.select(active.group))end)
    button(322,471,164,L("Umbenennen","Rename group"),function()done(active and W.group("rename",active.group,input:GetText()))end)
    button(491,471,154,L("Gruppe löschen","Delete group"),function()done(active and W.group("delete",active.group))end)
    button(651,471,213,L("Ansicht aktualisieren","Refresh view"),function()refresh()end)
    label(17,505,855,18,L("Filter   Mindestqualität · Stufe von / bis · Limit (Kupfer) · 0 = aus    /    Kategorie über Gruppen","Filters   Min quality · required level from / to · limit (copper) · 0 = off    /    categories via groups"))
    local q,lo,hi,max=field(21,527,50,1),field(88,527,54,3),field(158,527,54,3),field(230,527,100,12)
    local trade
    local tradeButton
    local function tradeText()tradeButton:SetText(L("Handelshinweis ","Trade evidence ")..(trade and L("an","on") or L("aus","off")))end
    tradeButton=button(347,527,171,"",function()trade=not trade;tradeText()end)
    button(525,527,160,L("Filter speichern","Apply filters"),function()
        done(W.filter(tonumber(q:GetText()),tonumber(lo:GetText()),tonumber(hi:GetText()),trade,tonumber(max:GetText())))
    end)
    label(17,558,844,19,L("Nur lokal. Details im AH ausdrücklich starten mit /cdj-ahphasefive watchscan","Local only. Start details explicitly at the AH with /cdj-ahphasefive watchscan"))
    local last,ordered
    local function redraw()
        local t=W.store()
        if not t then status:SetText("schema?");return end
        local root=CraftDejaForeverAHPhaseFivePrices or {}
        local scope=app.resolveMarket(root)
        local now=GetServerTime()
        local o=root.overview
        local rows,map=W.project(t,o,scope,now)
        local tree,lookup=W.categories()
        local group=t.groups[t.active]
        local output=t.outcome and t.outcome.scope==scope and t.outcome.revision==t.revision and t.outcome
        title:SetText(tabs[mode].."   /   "..(group and group.name or L("Alle","All")).."   /   "..(scope or "?").."   /   "..#rows..
            L(" Treffer   ·   Letzter Plan "," matches   ·   Last plan ")..(output and output.summary or "-"))
        if last~=t.revision or not ordered or ordered.tree~=tree then
            ordered={stars={},groups={},tree=tree};last=t.revision
            for key in pairs(t.stars) do ordered.stars[#ordered.stars+1]=key end
            for gid in pairs(t.groups) do ordered.groups[#ordered.groups+1]=gid end
            table.sort(ordered.stars);table.sort(ordered.groups)
        end
        local source=({ordered.stars,tree,ordered.groups,rows})[mode]
        if offset>=#source then offset=math.max(0,math.floor((#source-1)/11)*11) end
        selected=math.min(selected or offset+1,#source)
        active=nil
        range:SetText(("%d - %d / %d"):format(math.min(offset+1,#source),math.min(offset+11,#source),#source))
        for i,b in ipairs(list) do
            local j=i+offset
            local k=source[j]
            if not k then b.button:Hide();b.icon:Hide()
            else
                local a={}
                if mode==1 then a.key=k;a.id=t.stars[k].id;a.category=lookup[k]
                elseif mode==2 then a.key=k.id;a.category=k
                elseif mode==3 then a.group=k
                else a.id=k.id;a.key="I"..k.id end
                local f=t.stars[a.key]
                local icon
                if a.group then a.name=t.groups[k].name
                elseif a.category then a.name=string.rep("  ",a.category.depth)..a.category.name
                elseif a.id then
                    a.market=map[a.id]
                    local name,_,_,_,_,_,_,_,_,texture=C_Item.GetItemInfo(a.id)
                    a.name=a.id.."  "..(name or "?")..(f and f.exact and " [=]" or "")
                    icon=texture
                else a.name=L("Kategorie · AH öffnen","Category · open AH") end
                if icon then b.icon:SetTexture(icon);b.icon:Show() else b.icon:Hide() end
                if b.button.GetFontString and b.button:GetFontString() then b.button:GetFontString():SetMaxLines(1) end
                b.button:SetText((selected==j and "> " or "")..(f and (f.groups[t.active] and "[+] " or "[*] ") or "")..a.name)
                b.button:Show()
                if selected==j then active=a end
            end
        end
        local lines={}
        local function line(s)lines[#lines+1]=s end
        if not active then line(L("Keine Einträge. Zum Laden der Kategorien AH öffnen.","No entries. Open the AH to load categories."))
        else
            local a=active.market
            local f=t.stars[active.key]
            line("|cffffcd68"..active.name.."|r")
            if active.category and (active.category.collision or active.category.signature=="") then line(L("Filter nicht eindeutig","Ambiguous filter")) end
            if active.group then
                for _,key in ipairs(ordered.stars) do if t.stars[key].groups[active.group] then line(lookup[key] and lookup[key].name or key) end end
            end
            if active.category then
                local cat=active.category
                while cat do line(cat.name);cat=cat.parent end
                line(L("Inklusive Unterkategorien. Eingabefeld leeren, dann Merken.","Includes children. Clear input, then save."))
            end
            if f then
                line(L("Persönliche Grenze ","Personal limit ")..(f.max>0 and coin(f.max) or "-"))
                for id in pairs(f.groups) do line("+ "..t.groups[id].name) end
                if f.exact then line(f.exact) end
            end
            if a then
                local info=output and output.ids[a.id]
                local exact=f and f.exact
                local same=not exact or a.ref==exact or not a.item and a.key==exact
                line((a.key or "-").."   "..(a.reason or info or L("offen / Budget","pending / budget")))
                if same then
                    line(L("Übersicht (Hinweis) ","Overview hint ")..coin(a.low)..(o and "  "..date("%d.%m %H:%M",o.at) or ""))
                    local days=a.series and W.series(t,a.series,now) or {}
                    local v=days[#days]
                    if v then
                        line(L("Lokale Details, Frische offen","Local detail, freshness unknown"))
                        line(date("%d.%m.%Y %H:%M",v.at).."   "..coin(v.low).."   × "..v.qty)
                        line("Median "..coin(v.median).."   /   "..v.n..L(" Zeilen"," rows"))
                        if a.limit and v.low>a.limit then line(L("Über Limit","Over limit")) end
                    end
                    local low,high
                    for _,day in ipairs(days) do low=math.min(low or day.min,day.min);high=math.max(high or day.max,day.max) end
                    line(#days..L(" Beobachtungstage"," days observed"))
                    if #days<2 then line(L("Sammle weitere Daten","Collecting more observations"))
                    else
                        line(coin(low).." - "..coin(high))
                        for i=#days,1,-1 do line(date("!%d.%m",days[i].at).." UTC   "..coin(days[i].low)) end
                    end
                else line(L("Exakte Variante ohne vergleichbare Preisdaten","No comparable price for this variant")) end
                for ref in pairs(a.meta.variants or {}) do line(ref) end
                if a.meta.truncated then line(L("Weitere Varianten vorhanden (>32)","More variants present (>32)")) end
            elseif active.id then line(L("Andere Gruppe oder noch keine Übersicht","Other group or no overview")) end
        end
        detail:SetText(table.concat(lines,"\n"))
        inner:SetHeight(math.max(280,detail:GetStringHeight()+12));pane:SetVerticalScroll(0)
        status:SetText("")
    end
    refresh=redraw
    function f:open()
        local t=W.store()
        if not t then return end
        local filter=t.filter
        q:SetText(filter.quality or 0);lo:SetText(filter.min or 0);hi:SetText(filter.max or 0);max:SetText(filter.ceiling or 0)
        trade=filter.trade or false;tradeText()
        self:SetScale(math.min(1,UIParent:GetWidth()/900,UIParent:GetHeight()/600))
        self:Show();refresh()
    end
    return f
end
function W.show()
    window=window or build()
    window:open()
end
