-- SPDX-License-Identifier: MIT
-- Presentation only. Search uses the local snapshot, pins and bag slots.
local _,app=...
local W,L,H=app.watch,app.L,app.timeline
local panel,button,text=app.widgets.panel,app.widgets.button,app.widgets.text
local window
local function coin(n)
    if not n then return "–" end
    return ("%dg %02ds %02d%s"):format(math.floor(n/10000),math.floor(n/100)%100,n%100,L("k","c"))
end
local function category(f,cats)
    local c=cats[f.category]
    local locale=GetLocale()
    if c and not c.collision and c.signature==f.signature and c.name then
        f.label,f.locale=c.name,locale
        return c.name
    end
    local old=f.locale==locale and f.label or L("Kategorie","Category")
    return old..(c and L(" · Zuordnung prüfen"," · verify mapping") or L(" · noch nicht geladen"," · not loaded yet"))
end
local function clip(button,label)
    local font=button.GetFontString and button:GetFontString()
    if font then font:SetWordWrap(false);font:SetWidth(button:GetWidth()-14) end
    button:SetText(label)
    if font and font:IsTruncated() then
        button:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(label);GameTooltip:Show()
        end)
        button:SetScript("OnLeave",function()GameTooltip:Hide()end)
    elseif font then button:SetScript("OnEnter",nil);button:SetScript("OnLeave",nil) end
end
local function build()
    local f=panel(952,651,L("CraftDeja   /   Marktbeobachtung   ·   Testdaten","CraftDeja   /   Market watch   ·   Test data"))
    local function lab(x,y,w,h,body)return text(f,x,y,w,h,body,"GameFontHighlightSmall")end
    local function btn(x,y,w,body,fn)return button(f,x,y,w,body,fn)end
    local function field(x,y,w,n)
        local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
        e:SetPoint("TOPLEFT",x,-y);e:SetSize(w,23);e:SetAutoFocus(false);e:SetMaxLetters(n or 640)
        e:SetScript("OnEscapePressed",function()e:ClearFocus()end)
        return e
    end
    local T={L("Favoriten","Favorites"),L("AH-Kategorien","AH categories"),L("Gruppen","Groups"),L("Markt & Verlauf","Market & trends"),L("Lokale Suche","Local search"),L("Archiv","History")}
    local mode,offset,selected,expanded,interval,notice=1,0,nil,{},7,""
    local refresh,choose,source,tree,lookup,t,rows,map,o,scope
    local dirty,trade=true,false
    local title=lab(18,73,920,20)
    local body=lab(466,135,466,311)
    body:SetSpacing(3)
    local footer=lab(18,615,918,29)
    local input=field(23,99,287)
    local name=field(472,464,187,48)
    local quality,lo,hi=field(175,571,32,1),field(231,571,47,3),field(300,571,47,3)
    local function price(x,y)
        local gold,silver,copper=field(x,y,68,6),field(x+91,y,33,2),field(x+148,y,33,2)
        lab(x+69,y+5,16,19,"g");lab(x+127,y+5,16,19,"s");lab(x+184,y+5,15,19,L("k","c"))
        local function set(v)
            gold:SetText(math.floor(v/10000));silver:SetText(math.floor(v/100)%100);copper:SetText(v%100)
        end
        local function read()
            local function value(b)
                local s=b:GetText() or ""
                return s=="" and 0 or s:match("^%d+$") and tonumber(s)
            end
            local a,b,c=value(gold),value(silver),value(copper)
            if a and b and c then return a*10000+b*100+c end
        end
        set(0)
        return set,read
    end
    local showLimit,limit=price(158,463)
    local showCap,cap=price(490,571)
    local function finish(ok)
        notice=ok and L("Gespeichert","Saved") or L("Auswahl und Eingabe prüfen","Check selection and input")
        dirty=true;refresh()
    end
    local editing
    local function change(n)
        editing=false
        if not W.store() then refresh();return end
        mode,selected,offset,dirty,notice=n,nil,0,true,""
        showLimit(0);refresh()
    end
    local tabs={}
    for i,v in ipairs(T) do tabs[i]=btn(16+(i-1)*131,36,127,v,function()change(i)end) end
    btn(811,36,120,L("Übersicht","Home"),function()f:Hide();app.home()end)
    local function find()input:ClearFocus();change(5);if #source==1 then choose(1) end end
    btn(316,98,118,L("Suchen","Search"),find)
    input:SetScript("OnEnterPressed",find)
    local function drag()
        if not GetCursorInfo then return end
        local kind,id,link=GetCursorInfo()
        if kind=="item" and id then input:SetText(link or tostring(id));find() end
    end
    input:SetScript("OnReceiveDrag",drag)
    lab(467,99,467,32,L("Name, ID oder Link · Drag & Drop aus der Tasche. Suche nur in Taschen, Favoriten und lokaler Übersicht.",
        "Name, ID or link · drop a bag item. Only bags, saved items and local overview are searchable."))
    local buttons={}
    for i=1,10 do
        local y=133+(i-1)*28
        local b=btn(48,y,386,"",function()choose(i)end)
        local mark=btn(16,y,30,"",function()
            local a=source[offset+i]
            if not a then return end
            if mode==6 then choose(i)
            elseif a.node and a.parentNode then
                expanded[a.key]=not expanded[a.key];dirty=true;refresh()
            elseif mode==3 then W.select(a.id);dirty=true;refresh()
            elseif a.id or a.node then
                selected=a.star or (mode==4 and "I"..a.id or a.key)
                if t.stars[selected] then change(1);selected=a.star or (mode==4 and "I"..a.id or a.key);refresh()
                else finish(W.star(a.node or a.id)) end
            end
        end)
        buttons[i]={main=b,mark=mark}
    end
    local range=lab(145,422,210,22)
    btn(16,417,91,"<",function()offset=math.max(0,offset-10);refresh()end)
    btn(343,417,91,">",function()if source and offset+10<#source then offset=offset+10;refresh()end end)
    local function selectedKey()
        return mode~=3 and mode~=6 and selected and (t.stars[selected] and selected or type(selected)=="number" and "I"..selected)
    end
    lab(16,468,133,18,L("Limit · 0 = aus","Limit · 0 = off"))
    btn(361,462,74,L("Setzen","Apply"),function()finish(W.edit(selectedKey(),"max",limit()))end)
    btn(16,496,131,L("* Favorit","* Favorite"),function()
        local value=mode==2 and lookup[selected] or mode~=3 and selected or nil
        local price=limit()
        if mode==6 then value=selected and H.identity(selected)
        elseif not value or mode==1 then value=input:GetText() end
        if type(value)=="string" then value=value:match("item:(%d+)") or value end
        local k=price and W.star(value,price)
        if k then change(1);selected=k end
        finish(k)
    end)
    btn(153,496,139,L("* Link exakt","* Exact link"),function()
        local value=input:GetText() or ""
        local k=(value:find("item:",1,true) or value:match("^%d+/%d+/%d+/%d+$")) and W.star(value)
        if k then change(1);selected=k end;finish(k)
    end)
    btn(298,496,137,L("Entfernen","Remove"),function()finish(W.edit(selectedKey(),"drop"))end)
    local groupPage=0
    local cells,groupIDs={},{}
    local function membership()
        local k=selectedKey()
        for i,b in ipairs(cells) do
            local id=groupIDs[groupPage+i]
            if id and k and t.stars[k] then
                clip(b,(t.stars[k].groups[id] and "[x] " or "[ ] ")..t.groups[id].name)
                b:Show()
            else b:Hide() end
        end
    end
    -- Group membership editor replaces the detail pane only when requested.
    editing=false
    for i=1,12 do
        cells[i]=btn(468+(i-1)%2*231,169+math.floor((i-1)/2)*33,224,"",function()
            finish(W.member(selectedKey(),groupIDs[groupPage+i]))
        end)
    end
    local gp=btn(471,383,82,"<",function()groupPage=math.max(0,groupPage-12);membership()end)
    local gn=btn(838,383,82,">",function()if groupPage+12<#groupIDs then groupPage=groupPage+12;membership() end end)
    local join=btn(465,417,191,L("Zugehörigkeit","Membership"),function()
        editing=not editing;groupPage=0;refresh()
    end)
    local spans={}
    for i,span in ipairs({7,14,30}) do
        spans[i]=btn(661+(i-1)*92,417,88,span..L(" Tage"," days"),function()interval=span;editing=false;refresh()end)
    end
    btn(670,463,126,L("+ Gruppe","+ Group"),function()
        local id=W.group("new",nil,name:GetText())
        if id then W.select(id);name:SetText("")end
        finish(id)
    end)
    btn(801,463,130,L("Alle Gruppen","All groups"),function()W.select();dirty=true;refresh()end)
    btn(467,496,151,L("Aktivieren","Activate"),function()finish(mode==3 and selected and W.select(selected))end)
    btn(624,496,152,L("Umbenennen","Rename"),function()finish(mode==3 and W.group("rename",selected,name:GetText()))end)
    btn(782,496,149,L("Gruppe löschen","Delete group"),function()finish(mode==3 and W.group("delete",selected))end)
    lab(17,544,890,23,L("Filter für nächsten Scan      Qualität ab       Stufe von / bis                    Maximalpreis · 0 = aus","Next scan filters                 Min. quality        Level from / to                  Price cap · 0 = off"))
    local toggle=btn(17,570,145,"",function()trade=not trade;refresh()end)
    local function reset(filter)
        trade=filter.trade or false;quality:SetText(filter.quality or 0);lo:SetText(filter.min or 0)
        hi:SetText(filter.max or 0);showCap(filter.ceiling or 0)
    end
    btn(364,570,105,L("Zurück","Reset"),function()reset({});finish(W.filter(0,0,0,false,0))end)
    btn(700,570,230,L("Filter speichern","Save filters"),function()
        finish(W.filter(tonumber(quality:GetText()),tonumber(lo:GetText()),tonumber(hi:GetText()),trade,cap()))
    end)
    local requested,seen,meta={}, {}, {}
    local function display(id,star)
        local rec=o and o.watch and o.watch.items[id]
        local item=meta[id]
        if not item and C_Item and C_Item.GetItemInfo then
            local label,_,_,_,_,_,_,_,_,icon=C_Item.GetItemInfo(id)
            if label then item={name=label,icon=icon};meta[id]=item end
        end
        if not item and rec and rec.name then item=rec end
        if star and item then star.label,star.icon,star.locale=item.name,item.icon,GetLocale() end
        if not item and star and star.locale==GetLocale() then item={name=star.label,icon=star.icon} end
        seen[id]=true
        if not meta[id] and not requested[id] and C_Item and C_Item.RequestLoadItemDataByID then
            requested[id]=true;pcall(C_Item.RequestLoadItemDataByID,id)
        end
        return (item and item.icon and ("|T"..item.icon..":16|t ") or "")..(item and item.name or L("Name ausstehend","Name pending").." #"..id)
    end
    local function collect()
        source={};groupIDs={}
        local function add(a)source[#source+1]=a end
        for id in pairs(t.groups) do groupIDs[#groupIDs+1]=id end
        table.sort(groupIDs)
        if mode==1 then
            for key,star in pairs(t.stars) do add({key=key,id=star.id,star=key,node=lookup[key]}) end
            table.sort(source,function(a,b)return a.key<b.key end)
        elseif mode==2 then
            local visible={}
            for i,c in ipairs(tree) do
                if not c.parent or visible[c.parent] and expanded[c.parent.id] then
                    visible[c]=true;add({node=c,key=c.id,parentNode=tree[i+1] and tree[i+1].parent==c})
                end
            end
        elseif mode==3 then
            for _,id in ipairs(groupIDs) do add({key=id,id=id}) end
        elseif mode==4 then source=rows
        elseif mode==6 then
            for id,slot in pairs(H.index(t)) do
                local item,which,full,variant=H.identity(id)
                if which==scope and slot then add({key=id,id=item,full=full,variant=variant,series=id,stamp=t.history[slot].at}) end
            end
            table.sort(source,function(a,b)return a.stamp>b.stamp end)
        else
            local term=input:GetText() or ""
            local direct=tonumber(term:match("item:(%d+)") or term:match("^%s*(%d+)%s*$"))
            local found={}
            local lower=strlower or string.lower
            term=lower(term)
            local function test(id,label)
                if id and not found[id] and (direct==id or not direct and (term=="" or label and lower(label):find(term,1,true))) then
                    found[id]=true;add({key=id,id=id})
                end
            end
            if direct and direct>0 and direct<=2147483647 then test(direct)
            elseif not direct then
                for _,v in pairs(t.stars) do test(v.id,v.label) end
                for id,v in pairs(meta) do test(id,v.name) end
                for id,v in pairs(o and o.watch and o.watch.items or {}) do test(id,v.name) end
                if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID then
                    for bag=0,(NUM_BAG_SLOTS or 4) do
                        for slot=1,C_Container.GetContainerNumSlots(bag) do
                            local id=C_Container.GetContainerItemID(bag,slot)
                            if id then test(id,C_Item.GetItemNameByID(id)) end
                        end
                    end
                end
            end
            table.sort(source,function(a,b)return a.id<b.id end)
        end
        dirty=false
    end
    local function trend(a,now)
        local days=a.series and W.series(t,a.series,now) or {}
        local r=H.trend(days,now,interval)
        local out={}
        local function line(s)out[#out+1]=s end
        if mode~=6 then line(L("Übersicht (Hinweis) ","Overview hint ")..coin(a.low).."   /   "..(a.reason and app.reason(a.reason) or L("vergleichbar","comparable"))) end
        local z=days[#days]
        if z then
            line(L("Detail · Minimum ","Detail · minimum ")..coin(z.low).."   /   Median "..coin(z.median))
            line(date("%d.%m. %H:%M",z.at).." · "..(now-z.at).." s · "..z.qty..L(" Stück · "," units · ")..z.n..(z.n==1 and L(" Zeile"," row") or L(" Zeilen"," rows")))
        end
        line(("%d / %d"):format(r.n,interval)..L(" Tage · Lücken "," days · missing ")..r.gaps)
        if r.last then
            line(L("Bereich ","Range ")..coin(r.min).." – "..coin(r.max))
            line(L("Tagesmedian ","Daily median ")..coin(r.center).."   MAD "..coin(r.mad))
            if r.mean3 then line(L("3-Tage-Mittel ","3-day mean ")..coin(r.mean3)) end
            if r.ready then
                line(L("Seit ","From ")..date("%d.%m.",r.first.at).." ("..coin(r.first.low)..(")  %+.1f%%"):format(r.delta))
                line(L("Angebotsmenge ","Supply ")..("%+.1f%%"):format(r.volume)..(r.shift and L(" · starke Änderung"," · large change") or ""))
            end
            if r.thin then line(L("Dünner Markt · geringe Aussagekraft","Thin market · weak evidence")) end
            if r.outliers>0 then line(L("Auffällige Tage ","Unusual days ")..r.outliers) end
        end
        if not r.ready then line(L("Weitere aktuelle Beobachtungstage nötig.","More recent observation days needed.")) end
        line(L("Lokale Details · Aktualität und Zuordnung offen. Kein Verkaufssignal.","Local details · freshness and attribution open. No sales evidence."))
        return table.concat(out,"\n")
    end
    local rev,prior,market,expired,projected
    refresh=function()
        t=W.store()
        if not t then footer:SetText(L("Datenformat unbekannt oder beschädigt. Keine Änderung.","Unknown or invalid data format. No changes."));return end
        local root=CraftDejaForeverAHPhaseFivePrices or {}
        scope=app.resolveMarket(root)
        o=root.overview
        if o and (o.scope~=scope or o.build~=select(2,GetBuildInfo())) then o=nil end
        local now=GetServerTime()
        tree,lookup=W.categories()
        local stale=o and (now<o.at or now-o.at>900)
        if dirty or mode==1 and selected and not projected or expired~=stale or t.revision~=rev or prior~=o or market~=scope or not rows then
            -- Groups, search, archive and tree never need to price/sort all matches.
            projected=mode==4 or mode==1 and selected~=nil
            if projected then rows,map=W.project(t,o,scope,now) else rows,map={},{} end
            collect()
            prior,market,rev,expired=o,scope,t.revision,stale
        end
        for i,b in ipairs(tabs) do b:SetText((mode==i and "> " or "")..T[i]) end
        for i,b in ipairs(spans) do b:SetText((interval==({7,14,30})[i] and "> " or "")..({7,14,30})[i]..L(" Tage"," days")) end
        toggle:SetText(L("Handelbar ","Tradeable ")..(trade and L("ja","yes") or L("egal","any")))
        local g=t.groups[t.active]
        local last=t.outcome and t.outcome.scope==scope and t.outcome
        local summary=last and last.saved and ((last.shared+last.added).."/"..last.total.."   +"..last.added.."   "..last.held..L(" vertagt"," deferred").."   "..last.saved..L(" gespeichert"," saved")) or "-"
        title:SetText((scope or "?").."   /   "..(g and L("Aktiv   ","Active   ")..g.name or L("Alle Gruppen","All groups"))..(projected and "   /   "..#rows..L(" Ziele"," targets") or "")..L("    Letzter Plan  ","    Last plan  ")..summary)
        offset=math.min(offset,math.max(0,math.floor((#source-1)/10)*10))
        range:SetText(math.min(offset+1,#source).." – "..math.min(offset+10,#source).." / "..#source)
        seen={}
        local chosen
        for i,b in ipairs(buttons) do
            local a=source[i+offset]
            if a then
                local id=a.key
                if mode==4 then id=a.id end
                local mark,label
                if mode==6 then
                    mark=">";label=display(a.id).." · "..(a.variant=="-" and L("Stück","Unit") or L("Einzelangebot","Single"))
                elseif mode==3 then mark=t.active==id and ">" or "o";label=t.groups[id].name
                elseif mode==2 then
                    mark=a.parentNode and (expanded[id] and "-" or "+") or "*"
                    label=string.rep("    ",a.node.depth)..(t.stars[id] and "* " or "")..(a.node.name or "?")
                else
                    local v=t.stars[a.star or "I"..a.id]
                    mark=v and "*" or "+"
                    label=v and v.category and category(v,lookup) or display(a.id,v)
                    if v and t.active then label=(v.groups[t.active] and "[x] " or "[ ] ")..label end
                    if v and v.exact then label=label..L(" (exakt)"," (exact)") end
                end
                if selected==id then chosen=a end
                clip(b.main,(selected==id and "> " or "")..label)
                b.mark:SetText(mark);b.main:Show();b.mark:Show()
            else b.main:Hide();b.mark:Hide() end
        end
        local v=t.stars[selectedKey()]
        local info=L("Eintrag auswählen. * markiert Favoriten. [+] öffnet Unterkategorien.","Select a row. * marks favorites. [+] expands categories.")
        if mode==3 and selected and t.groups[selected] then
            local names={}
            for key,star in pairs(t.stars) do
                if star.groups[selected] then
                    if #names==11 then names[12]=L("Weitere unter Favoriten ...","More under Favorites ...");break end
                    names[#names+1]=star.id and display(star.id,star) or category(star,lookup)
                end
            end
            info=t.groups[selected].name.."\n"..table.concat(names,"\n")
        elseif mode==6 and chosen then
            local ref=chosen.variant=="-" and L("Stück","Unit") or L("Einzelangebot","Single")
            info=display(chosen.id).." · "..chosen.full.." · "..ref.."\n"..trend(chosen,now)
        elseif chosen then
            local a=chosen.id and map[chosen.id]
            info=chosen.id and display(chosen.id,v) or chosen.node and chosen.node.name or category(v,lookup)
            if v then
                local names={}
                for _,id in ipairs(groupIDs) do if v.groups[id] then names[#names+1]=t.groups[id].name end end
                info=info.."   /   "..((v.max or 0)>0 and coin(v.max) or L("kein Limit","no cap")).."\n"..
                    (t.active and not v.groups[t.active] and L("Inaktiv · ","Inactive · ") or "")..table.concat(names,", ",1,math.min(2,#names))..(#names>2 and " +"..(#names-2) or "")
            end
            if a and (not v or not v.exact or v.exact==a.ref or not a.item and v.exact==a.key) then
                local result=last and last.ids[a.id]
                info=info.."\n"..(result and app.reason(result) or L("Noch kein Detailbeleg im letzten Plan","No detail in last plan")).."\n"..trend(a,now)
            elseif mode==2 then info=info..L("\nEinschließlich Unterkategorien. Mit * Favorit speichern.","\nIncludes children. Save via * Favorite.")
            else info=info..L("\nGruppe, Variante oder Übersicht prüfen.","\nCheck group, variant or overview.") end
        end
        editing=editing and v~=nil and mode~=3
        join:SetEnabled(v~=nil);join:SetText(editing and L("Zurück","Back") or L("Zugehörigkeit","Membership"))
        if editing then
            info=L("Gruppen ankreuzen. Änderungen werden sofort gespeichert.","Tick memberships. Changes saved immediately.")
            membership();gp:Show();gn:Show()
        else
            for _,b in ipairs(cells) do b:Hide() end
            gp:Hide();gn:Hide()
        end
        body:SetText(info)
        footer:SetText(notice~="" and notice or L("Aktive Gruppe bestimmt den Scan. [x] = Mitglied. Preisgrenzen in Gold, Silber, Kupfer. Keine Kaufempfehlung.",
            "Active group defines the scan. [x] = member. Price limits in gold, silver, copper. No buying advice."))
    end
    choose=function(i)
        local a=source[offset+i]
        if not a then return end
        selected=mode==4 and a.id or a.key
        editing=false;notice=""
        local v=t.stars[selectedKey()]
        showLimit(v and v.max or 0)
        if mode==3 then name:SetText(t.groups[selected].name) end
        refresh()
    end
    local queued=false
    f:SetScript("OnEvent",function(_,event,id)
        if event=="ITEM_DATA_LOAD_RESULT" and seen[id] then
            meta[id]=nil
            if not queued then
                queued=true;C_Timer.After(0,function()queued=false;if f:IsShown() then refresh() end end)
            end
        end
    end)
    f:SetScript("OnHide",function()f:UnregisterEvent("ITEM_DATA_LOAD_RESULT") end)
    function f.open(n)
        local state=W.store()
        if not state then print(L("CraftDeja · Archiv nicht lesbar. Daten bleiben erhalten.","CraftDeja · Invalid archive. Data preserved."));return end
        reset(state.filter)
        f:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        f:Show();editing=false;change(n or 1)
    end
    function f.update()dirty=true;refresh()end
    return f
end
function W.show(tab)
    window=window or build()
    window.open(tab)
end
function W.hide()if window then window:Hide() end end
function W.refresh()if window and window:IsShown() then window.update() end end
