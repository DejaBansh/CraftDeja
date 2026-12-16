-- SPDX-License-Identifier: MIT
local _,app=...
local V,P,L={},app.skillPlan,app.L
app.skillView=V
local button,text=app.widgets.button,app.widgets.text
local f,view,command,used,log,job,timer,subject,report
local skills,held={},{}
local index,mode,page,tab=1,1,1,1
local modes={"value","cash","reliable","few"}
local labels={L("Verbrauch günstig","Lowest value used"),L("Wenig Zukaufgeld","Least cash"),L("Sichere Farben","Prefer orange"),L("Wenige Aktionen","Fewest crafts")}
local tabs={L("Skillweg","Route"),L("Material","Materials"),L("Vergleich","Compare"),L("Preisbedarf","Price gaps")}
local tints={orange="ffff9933",yellow="ffffff44",green="ff69cf6c"}
local function money(v)
    if not v then return "?" end
    local n=math.abs(v)
    local major=n>=10000 and math.floor(n/10000).."g " or ""
    local minor=n>=100 and math.floor(n/100)%100 .."s " or ""
    return (v<0 and "-" or "")..major..minor..(("%.1f"):format(n%100):gsub("%.0$",""))..L("k","c")
end
local function value(n) return money(n and n/5) end
local function name(id)
    local label=C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    return label and label.." (#"..id..")" or L("Gegenstand ","Item ")..id
end
local function reason(code)
    local reasons={variant=L("Variante nicht eindeutig","Ambiguous variant"),bags=L("Taschenstand offen","Bag count unknown"),
        depth=L("Markttiefe reicht nicht","Insufficient depth"),stale=L("Preis zu alt","Stale quote"),
        future=L("Zeitstempel prüfen","Check timestamp"),incomplete=L("Unvollständige Abfrage","Incomplete search"),
        multi_price_unknown=L("Einzelauktion oder Preisbasis offen","Single auction or uncertain basis")}
    return reasons[code] or app.reason(code)
end
local function clear()
    report=nil;page=1;tab=1
end
local function describe(m)
    local list={{},{},{},{}}
    local function add(i,s) local rows=list[i];rows[#rows+1]=s end
    local b=m.best
    if b then
        for i,s in ipairs(b.segments) do
            local r=m.recipes[s.recipe]
            for _,ex in ipairs(b.extras) do if ex.at==s.from then add(1,L("Zuerst ","First ")..ex.crafts.." x "..m.rows[ex.id].name) end end
            local color=app.skillData.color(r.info,s.from)
            local opt={}
            for _,id in ipairs(P.ids(m.recipes)) do
                local a=m.recipes[id]
                if id~=r.id and a.skill<=s.from and a.grey>=s.to and #opt<2 then opt[#opt+1]=a.info.name end
            end
            add(1,("|c%s%d → %d   %d x %s|r     %s / %s"):format(tints[color] or "ffffffff",s.from,s.to,s.crafts,r.info.name,
                value(b.steps[i].ticks),money(b.steps[i].cash)))
            local details=b.steps[i]
            add(1,labels[mode]..L(" über den Weg · Gelb "," across route · yellow ")..details.yellow..L(" · Grün "," · green ")..details.green..
                (r.info.note and " · "..r.info.note or ""))
            for _,id in ipairs(r.list) do add(1,"    "..(s.crafts*r.inputs[id]).." x "..name(id)) end
            if #opt>0 then add(1,L("Auch möglich: ","Also eligible: ")..table.concat(opt,", ")) end
        end
        add(2,L("Taschen ohne Bank. Reserven gelten für diese Sitzung. Händlerpreise sind Annahmen.","Bags only. Reservations apply this session. Vendor prices are estimates."))
        for _,id in ipairs(P.ids(b.lines)) do
            local p,a=m.prices[id],b.lines[id]
            local q=a.quote
            add(2,("%s   x%d   "..L("Tasche %s · frei genutzt %d · reserviert %d · selbst %d","bags %s · used %d · held %d · made %d")):format(
                name(id),a.total,tostring(p.bags or "?"),a.owned,p.reserved,a.self))
            add(2,L("Zukauf ","Need ")..a.buy.."   "..(q and ("AH "..q.auctionQuantity.." / "..money(q.auctionCopper)..
                L(" · Händler "," · vendor ")..q.vendorPacks.." x "..(p.vendor and p.vendor.packQuantity or 0).." / "..money(q.vendorCopper)..
                L(" · Rest "," · spare ")..q.vendorRemainder) or reason(a.reason)))
            if p.curve then
                add(2,p.key.."   "..p.curve.quantity..L(" verfügbar · Alter "," available · age ")..(m.at-p.at).."s")
                local n=q and q.auctionQuantity or a.buy
                local previous=0
                for _,tier in ipairs(p.curve.tiers) do
                    if previous>=n then break end
                    add(2,"    "..(math.min(n,tier.quantity)-previous).." x "..money(tier.unit))
                    previous=tier.quantity
                end
            end
            if p.vendorUnknown then add(2,L("Händlergebinde offen, hier ohne Händler.","Vendor pack unknown, vendor excluded.")) end
        end
        for _,id in ipairs(P.ids(b.remaining)) do
            if b.remaining[id]>0 then add(2,L("Übrig: ","Left: ")..b.remaining[id].." x "..name(id)) end
        end
        add(3,L("Gleicher Zielskill · Verbrauch / Zahlung · nur gelernte Rezepte","Same target · value used / cash · learned recipes only"))
        for i,path in ipairs({b,m.alt}) do
            add(3,(i==1 and labels[mode] or L("Alternative","Alternative")).."   "..value(not path.unknown and path.ticks).." / "..money(not path.unpriced and path.cash))
            for _,s in ipairs(path.segments) do add(3,("   %d → %d   %d x %s"):format(s.from,s.to,s.crafts,m.rows[s.recipe].name)) end
            for _,ex in ipairs(path.extras) do add(3,"   + "..ex.crafts.." x "..m.rows[ex.id].name) end
        end
        if not m.alt then add(3,L("Kein zweiter vollständiger Weg im Suchfenster.","No second complete route in search window.")) end
        if b.sale and not b.unknown then
            add(3,L("Optionaler Verkauf zum Minimum, geschätzt 5 % je Stück. Absatz offen.","Optional sale at minimum, estimated 5% per unit. Demand unknown."))
            add(3,L("Erlös nach Gebühr ","After fee ")..money(b.sale)..L(" · Restaufwand "," · Remaining cost ")..value(b.ticks-b.sale*5))
        else add(3,L("Wiederverkauf offen. Kein Verkaufserlös im Startkapital.","Resale unknown. Proceeds never fund purchases.")) end
        if m.cycle then add(3,L("Zyklische oder zu tiefe Kette ausgeschlossen.","Cyclic or excessively deep branch excluded.")) end
    end
    if m.reason=="rank" then add(1,m.page.nextRank) end
    if m.goal>m.cap and b then add(1,L("Über dem aktuellen Rang neu planen, sobald er erlernt ist.","Recalculate beyond this cap after training.")) end
    if m.reason=="gap" then
        add(1,L("Kein durchgehender Weg. Trainer und unbekannte Rezepte prüfen.","Route interrupted. Check trainer and unknown recipes."))
        local level=b and b.target or m.start
        for _,r in ipairs(m.page.rows) do
            if r.blocked and r.required and r.required<=level and r.gray and r.gray>level then add(1,r.name.." · "..r.note) end
        end
    end
    add(4,L("Nur fehlende Preisziele. + geplant, … vertagt, - offen. Belegt den Detailauftrag.","Only price gaps. + planned, … deferred, - unresolved. Uses the detail session."))
    local selected={}
    for i,id in ipairs(m.scan) do selected[id]=i<=29 and "+" or "…" end
    for _,a in ipairs(m.missing) do add(4,(selected[a.id] or "-").."   "..name(a.id).."   "..reason(a.reason)) end
    if #m.missing==0 then add(4,L("Keine offenen Preisziele im betrachteten Weg.","No pending prices in this search.")) end
    return list
end
local function redraw()
    local m=report
    local b=m and m.best
    f.prof:SetText(subject and (subject.name.."   "..subject.level.."/"..subject.maximum) or L("Beruf öffnen","Open profession"))
    f.mode:SetText(labels[mode])
    f.go:SetText(job and L("Abbrechen","Cancel") or m and L("Neu berechnen","Recalculate") or L("Berechnen","Calculate"))
    for i,control in ipairs(f.tabs) do control:SetText((i==tab and "> " or "")..tabs[i]) end
    f.scan:SetText(L("Preise prüfen","Scan prices").." ("..(m and math.min(#m.scan,29) or 0)..")")
    f.scan:SetEnabled(not job and m and #m.scan>0 and not used() and not view.running or false)
    f.info:SetText("")
    f.next:SetText(f.message or (job and L("Suche läuft …","Planning …") or not subject and L("Eigenen Beruf öffnen und erfassen.","Open and capture your profession.") or
        subject.level>=subject.maximum and subject.nextRank or L("Ziel eingeben und berechnen. Änderungen erfordern eine neue Berechnung.","Set a target and calculate. Recalculate after changes.")))
    if m and not f.message then
        if b then
            local gap=m.reason=="gap" and L("Teilweg · ","Partial · ") or ""
            local first=b.segments[1]
            local action=m.reason=="rank" and L("Danach Rang prüfen. ","Check rank next. ") or ""
            f.next:SetText(gap..action..(b.unpriced and L("Preisbedarf prüfen.","Check missing prices.") or b.funds and b.funds>0 and
                L("Geld fehlt. Einkauf prüfen.","Insufficient funds. Review purchases.") or L("Material prüfen, dann ","Check supplies, then ")..m.rows[first.recipe].name))
            f.info:SetText((L("Verbrauch %s   ·   pro Punkt %s   ·   Zukauf %s   ·   Geld %s   ·   fehlt %s","Value %s   ·   per point %s   ·   cash %s   ·   wallet %s   ·   short %s")):format(
                value(not b.unknown and b.ticks),value(not b.unknown and b.ticks/(b.target-m.start)),money(not b.unpriced and b.cash),money(m.money),money(b.funds)).."\n"..
                ("%d → %d   ·   %d x   ·   AH %s   ·   %s %s   ·   %s 0   ·   %s"):format(m.start,b.target,b.crafts,money(not b.unpriced and b.ah),
                L("Händler","Vendor"),money(not b.unpriced and b.vendor),L("Lernen","Learning"),m.scope or "?"))
        elseif m.reason=="gap" then f.next:SetText(L("Kein verfügbarer Skillweg ab diesem Stand.","No route from this skill.")) end
    end
    local lines=m and m.display[tab] or {}
    local pages=math.max(1,math.ceil(#lines/6))
    page=math.max(1,math.min(page,pages))
    f.num:SetText(page.." / "..pages)
    for i=1,6 do f.rows[i]:SetText(lines[(page-1)*6+i] or "") end
end

local function stop()
    if timer then timer:Cancel();timer=nil end
    if job then job.cancel();job=nil;log("Skill | cancelled") end
end
local function reset()
    stop();clear();f.message=nil
end
local function selectSkill()
    reset()
    subject=skills[index] and app.skillData.page(skills[index])
    f.target:SetText(tostring(subject and math.min(450,subject.level+10) or 1))
    redraw()
end
local function record(m,t)
    local b=m.best
    local out={}
    local function line(...)
        local a={"Skill"}
        for i=1,select("#",...) do a[#a+1]=tostring(select(i,...)) end
        out[#out+1]=table.concat(a," | ")
    end
    line(m.skill,m.start,m.cap,m.goal,m.mode,m.reason or "scenario",m.scope,m.at,m.money,m.compared,m.expansions,m.limited,m.trimmed,m.cycle)
    line("blocks",t.blocks,t.elapsed*1000,t.peak*1000,"ms",#m.scan,#m.missing)
    if b then
        line("cost",not b.unknown and b.ticks or "?", "fifths",not b.unpriced and b.cash or "?",b.funds,b.crafts)
        for _,s in ipairs(b.segments) do line("step",s.from,s.to,s.recipe,s.crafts) end
        for _,s in ipairs(b.extras) do line("make",s.id,s.crafts,s.at) end
        for _,id in ipairs(P.ids(b.lines)) do
            local a,p=b.lines[id],m.prices[id]
            local q=a.quote or {}
            line("item",id,p.key,p.source,p.at,a.total,p.bags,p.reserved,a.owned,a.self,a.buy,q.auctionCopper,q.vendorPacks,q.vendorCopper,q.vendorRemainder,a.reason)
        end
    end
    for i=1,math.min(29,#m.missing) do line("gap",m.missing[i].id,m.missing[i].reason) end
    log(table.concat(out,"\n"))
end
local function calculate()
    if job then reset();f.message=L("Abgebrochen","Cancelled");redraw();return end
    reset()
    if view.running then f.message=L("Scan zuerst abschließen.","Finish scan first.");redraw();return end
    local goal=tonumber(f.target:GetText())
    app.captureLearning("skill")
    subject=skills[index] and app.skillData.page(skills[index])
    if not subject or not goal or goal<=subject.level or goal>450 then
        log("Skill | invalid_target_or_profile")
        f.message=subject and subject.level>=subject.maximum and subject.nextRank or L("Beruf öffnen und höheres Ziel bis 450 angeben.","Open profession and enter a higher target up to 450.")
        redraw();return
    end
    local pageStamp=app.learningProfile().pages[subject.skill]
    local t=P.job(subject,goal,modes[mode],P.inputs(subject.skill,held))
    job=t
    local function tick()
        if job~=t then return end
        timer=nil
        if not t.step(GetTimePreciseSec) then timer=C_Timer.NewTimer(0,tick);return end
        job=nil
        local own=app.learningProfile()
        if t.error or not own or own.pages[subject.skill]~=pageStamp then
            f.message=L("Stand geändert oder Suchgrenze erreicht. Neu berechnen.","Data changed or search limit reached. Recalculate.")
            log("Skill | failed | "..(t.error or "changed"))
        else
            report=t.result
            report.display=describe(report)
            record(report,t)
        end
        redraw()
    end
    redraw();tick()
end
local function field(x,y,w,digits)
    local box=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
    box:SetPoint("TOPLEFT",x,-y);box:SetSize(w,23);box:SetAutoFocus(false)
    box:SetNumeric(true);box:SetMaxLetters(digits);box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return box
end
local function build()
    f=app.widgets.panel(790,606,"CraftDeja   /   "..L("Beruf skillen","Level profession"))
    f:SetScript("OnHide",stop)
    f.prof=button(f,18,37,206,"",function() index=index<#skills and index+1 or 1;selectSkill() end)
    text(f,235,41,47,20,L("Ziel","Goal"))
    f.target=field(288,38,53,3)
    f.target:SetScript("OnTextChanged",function(_,user)if user then reset();redraw() end end)
    f.mode=button(f,353,37,211,"",function()reset();mode=mode%#modes+1;redraw()end)
    f.go=button(f,575,37,193,"",calculate)
    f.next=text(f,20,74,750,36,"","GameFontNormal")
    f.info=text(f,20,110,750,52)
    f.tabs={}
    for i,label in ipairs(tabs) do f.tabs[i]=button(f,18+(i-1)*188,161,182,label,function()tab=i;page=1;redraw()end) end
    f.rows={}
    for i=1,6 do f.rows[i]=text(f,22,201+(i-1)*38,744,37) end
    button(f,20,435,50,"<",function()page=page-1;redraw()end)
    f.num=text(f,79,440,72,21)
    button(f,151,435,50,">",function()page=page+1;redraw()end)
    text(f,219,440,174,23,L("Reservieren · Item-ID","Reserve · Item ID"))
    local item=field(394,435,77,8)
    text(f,483,440,73,23,L("Anzahl","Units"))
    local qty=field(559,435,66,6)
    button(f,639,435,129,L("Setzen","Apply"),function()
        local id,n=tonumber(item:GetText()),tonumber(qty:GetText())
        if id and id>0 and n then reset();held[id]=n;f.message=name(id).." x "..n..L(" reserviert. Neu berechnen."," reserved. Recalculate.");redraw() end
    end)
    text(f,20,475,752,62,L("Test · Näherung für erlernte Rezepte. Ein Punkt je erfolgreichem Schritt, keine Erfolgsquote. Gelb und Grün können mehr Versuche kosten. Nach jedem Versuch neu rechnen. AH-Zuordnung und Frische offen. Ranggebühren nicht enthalten.",
        "Test · Approximation for learned recipes. One point per successful step, no probability assumed. Yellow and green may take extra attempts. Recalculate after each try. AH attribution and freshness unverified. Rank fees excluded."))
    button(f,18,555,195,L("Zur Übersicht","Overview"),function()f:Hide();app.home()end)
    button(f,224,555,247,L("Offenen Beruf erfassen","Capture open profession"),function()app.captureLearning("manual");V.show()end)
    f.scan=button(f,482,555,285,"",function()
        if not report or used() or job or view.running or #report.scan==0 then return end
        local ok,state=pcall(app.guideReadiness)
        if not ok or state~="ready" then
            f.next:SetText(L("AH-Bereitschaft auf der Übersicht prüfen. Kein Auftrag gestartet.","Check AH status on Overview. No order started."));return
        end
        if GetServerTime()-report.at>600 then
            f.next:SetText(L("Plan zu alt, bitte neu berechnen.","Plan expired. Recalculate."));return
        end
        P.pending=report
        f:Hide();command("skillscan");P.pending=nil;app.home()
    end)
end
function V.bind(w,cmd,busy,logger) view,command,used,log=w,cmd,busy,logger end
function V.setDefault(key)
    for i,k in ipairs(modes) do
        if key==k then mode=i;return end
    end
    mode=1
end
function V.show()
    if not f then build() end
    local profile=app.learningProfile()
    skills=P.ids(profile and profile.pages or {})
    index=1
    for i,k in ipairs(skills) do if subject and subject.skill==k then index=i end end
    selectSkill();f:Show()
end
