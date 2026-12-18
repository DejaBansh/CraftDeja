-- SPDX-License-Identifier: MIT
local _,app=...
local V,P,L={},app.skillPlan,app.L
app.skillView=V
local button,text=app.widgets.button,app.widgets.text
local f,view,command,used,log,job,timer,subject,report
local skills,held={},{}
local index,mode,page,tab=1,1,1,1
local modes={"value","cash","reliable","few","profit"}
local labels={L("Verbrauch günstig","Lowest value used"),L("Wenig Zukaufgeld","Least cash"),L("Sichere Farben","Prefer orange"),L("Wenige Aktionen","Fewest crafts"),L("Gewinnbringend","Level for profit")}
local tabs={L("Skillweg","Route"),L("Material","Materials"),L("Vergleich","Compare"),L("Preisbedarf","Price gaps"),L("Verkauf & Bilanz","Sales & balance")}
local tints={orange="ffff9933",yellow="ffffff44",green="ff69cf6c"}
local function actions(n)
    return n..(n==1 and L(" Aktion"," craft") or L(" Aktionen"," crafts"))
end
local function number(s)
    if L(true,false) then return (s:gsub("(%d)%.(%d)","%1,%2")) end
    return s
end
local function money(v)
    if not v then return L("offen","unknown") end
    local n=math.abs(v)
    local major=n>=10000 and math.floor(n/10000).."g " or ""
    local minor=n>=100 and math.floor(n/100)%100 .."s " or ""
    return (v<0 and "-" or "")..major..minor..number((("%.1f"):format(n%100):gsub("%.0$","")))..L("k","c")
end
local function value(n) return money(n and n/5) end
local function name(id)
    local label=C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    return label and label.." (#"..id..")" or L("Gegenstand ","Item ")..id
end
local function reason(code)
    local reasons={overview_missing_or_stale=L("Marktübersicht fehlt oder ist veraltet","Market overview missing or stale"),
        request_only=L("Kein eindeutiger Marktschlüssel","Market key missing"),
        missing_price=L("Detailpreis fehlt","Missing detail price"),historical=L("Angebot erneut prüfen","Recheck offer"),
        variant=L("Variante nicht eindeutig","Ambiguous variant"),bags=L("Taschenstand offen","Bag count unknown"),
        depth=L("Markttiefe reicht nicht","Insufficient depth"),stale=L("Preis zu alt","Stale quote"),
        future=L("Zeitstempel prüfen","Check timestamp"),incomplete=L("Unvollständige Abfrage","Incomplete search"),
        multi_price_unknown=L("Einzelauktion oder Preisbasis offen","Single auction or uncertain basis")}
    return reasons[code] or app.reason(code)
end
local selectedPages={}
local overview,checkQueued,dirty,stamp,inputs,learned
local home
local function activeView() return f and (home or f:IsShown()) end
local function count(key,n)
    if app.skillSession then app.skillSession.count(key,n) end
end
local function audit(area,message)
    if app.skillSession then app.skillSession.write(area,message.." | tab="..tab.." | page="..page) end
end
local function forget()
    report,overview=nil,nil
    selectedPages={};tab,page=1,1
end
local generation=0
local function waiting() return app.skillAttempts and app.skillAttempts.busy() end
local function goalFor(skill,n)
    if app.skillAttempts then return app.skillAttempts.goal(skill,n) end
end
local function reached(goal)
    return L("Ziel ","Goal ")..goal..L(" erreicht. Neues Ziel eingeben."," reached. Choose another goal.")
end
local function resultText()
    local a=app.skillAttempts and app.skillAttempts.last
    if not a or not subject or a.prof~=subject.skill then return "" end
    if a.status=="partial" then return L("Serie teilweise belegt","Partial batch") end
    if not a.gain then return L("Vorgang ungeklärt oder abgebrochen","Unresolved or cancelled") end
    return a.actions..(a.actions==1 and L(" Herstellung"," craft") or L(" Herstellungen"," crafts"))..
        (a.gain>0 and " · +"..a.gain.." Skill" or L(" · kein Skillanstieg"," · no skill gain"))..
        (a.status=="aggregate" and L(" · nur Summe"," · total only") or "")
end
local function summary(m)
    if not m.complete then
        if m.reason=="limited" then return L("Suchgrenze · Ziel offen","Search limited · goal unresolved") end
        if m.reason=="rank" then return L("Ausbildungsgrenze","Rank cap") end
        if m.best then return L("Teilweg","Partial") end
        return L("Offen","Open")
    end
    if m.best.estimated then return L("Händlerpreis geschätzt","Estimated vendor price") end
    if m.best.provisional then return L("Kosten offen","Cost unknown") end
    if m.limited then return L("Suche begrenzt","Search limited") end
    if m.optimal then return L("Günstigster Modellweg im Modus","Best in modeled set") end
    return L("Bester gefundener Weg","Best found")
end
local function explanation(k)
    local reasons={fee=L("Gebühr offen","Unknown fee"),unavailable=L("Gesperrt","Blocked"),
        requirements=L("Voraussetzungen prüfen","Check requirements"),sold=L("Ausverkauft","Sold out"),
        stock=L("Bestand offen","Stock unknown"),binding=L("Bindung / Lernkosten offen","Binding / training cost unknown"),
        reserved=L("Vorlage reserviert","Template reserved"),currency=L("Zusatzkosten offen","Check extra costs"),
        conflict=L("Widerspruch","Conflict"),mapping=L("Zuordnung offen","Identity uncertain"),faction=L("Falsche Fraktion","Faction mismatch"),
        market=L("Handel prüfen · Detailpreis fehlt","Verify trade · detail price missing"),template=L("Vorlagenpreis / Handel offen","Template price / trade unknown"),
        owned=L("Im Beutel · Nutzung / Wert offen","In bags · eligibility / value unknown"),
        shared=L("Zugleich Material","Also a material"),bundle=L("Gebinde prüfen","Check bundle")}
    return reasons[k] or L("Preis oder Zugang offen","Check price or access")
end
local function compare(m,add)
    add(3,L("Ausbildung und Bezugswege bis ","Training and sources to ")..m.target)
    for _,rank in ipairs(m.rankEvents) do
        if rank.confirmed then
            add(3,L("Rang bis ","Rank to ")..rank.to.." · "..rank.location.." · "..money(rank.cost))
        else add(3,L("Ausbildung offen · ","Training pending · ")..explanation(rank.reason)) end
    end
    if m.target<m.goal then add(3,L("Vergleich nur bis Ranggrenze ","Compare to rank cap only ")..m.target) end
    local function route(label,q)
        if not q then add(3,label..L(" · kein vollständiger Weg belegt"," · no full route verified"));return end
        local state=q.unpriced and L("Preis offen","Unpriced") or not q.funds and L("Geld offen","Funds unknown")
            or q.funds>0 and (L("Fehlt ","Short ")..money(q.funds)) or L("Finanzierbar","Affordable")
        if q.estimated then state=state..L(" (Händler geschätzt)"," (vendor estimate)") end
        add(3,label..L(" · Verbrauch "," · value ")..value(not q.unknown and q.ticks)..L(" · Kapital "," · upfront ")..money(q.capital).."   "..state)
        add(3,L("Material ","Materials ")..value(not q.unknown and q.material5)..L(" · einmalig "," · one-off ")..value(q.once5)..
            L(" · Kauf geplant "," · Planned purchase ")..money(q.acquisition)..L(" · Lernen geplant "," · Training planned ")..money(q.learning))
        for _,entry in ipairs(q.events) do
            local a=entry.learn
            local label=({trainer=L("Lehrer","Trainer"),owned=L("Eigene Vorlage","Owned"),auction="AH",vendor=L("Händler","Vendor")})[a.kind]
            add(3,L("Skill ","Skill ")..entry.at.."   "..m.rows[a.id].name.." · "..label.." · "..a.location..(a.kind=="trainer" and L(" · lernbar"," · trainable") or L(" · belegt"," · verified")),1)
            add(3,(a.template and name(a.template).."   " or "")..L("Kauf ","Buy ")..money(a.cost)..L(" · Lernen "," · learn ")..money(a.fee)..
                (a.kind=="owned" and L(" · Vorlagenwert "," · Owned value ")..value(a.value5) or ""))
        end
    end
    route(L("Erlernt","Learned"),m.baseline)
    route(L("Mit Freischaltung","With unlock"),m.newRoute)
    if m.newRoute and m.baseline and not m.baseline.provisional and not m.newRoute.provisional then
        local a,b=m.baseline,m.newRoute
        add(3,L("Ersparnis Verbrauch / Zahlung   ","Saving value / cash   ")..value(not a.unknown and not b.unknown and a.ticks-b.ticks).." / "..money(not a.unpriced and not b.unpriced and a.cash-b.cash))
    end
    if m.affordable and m.best~=m.affordable then
        route(L("Im Budget","Within budget"),m.affordable)
        for _,step in ipairs(m.affordable.segments) do add(3,step.crafts.." x "..m.rows[step.recipe].name) end
    end
    if m.baseline and m.baseline~=m.best and m.baseline~=m.alt and m.baseline~=m.affordable then
        add(3,L("Erlernter Vergleichsweg","Learned route"))
        for _,step in ipairs(m.baseline.segments) do add(3,step.crafts.." x "..m.rows[step.recipe].name) end
    end
    if m.newRoute and m.newRoute~=m.best and m.newRoute~=m.alt and m.newRoute~=m.affordable then
        add(3,L("Weg mit Freischaltung","Unlock route"))
        for _,step in ipairs(m.newRoute.segments) do add(3,step.crafts.." x "..m.rows[step.recipe].name) end
    end
    for _,lim in ipairs(m.limits) do
        add(3,m.rows[lim.id].name.." · "..lim.source.." · "..value(lim.total5)..(lim.cash and L(" · Zahlung"," · Cash") or L(" · Verbrauch"," · Value"))..
            (lim.estimated and L(" · Schätzung"," · Estimate") or ""))
        add(3,L("A · Ohne Rezept · Gleichstand ","A · Without recipe · Break-even ")..value(lim.delta5)..L(" · günstiger bis "," · saves through ")..
            (lim.open and "?" or lim.strict and money(lim.strict) or L("nie","never")))
        add(3,L("B · Alternative ","B · Alternative ")..(lim.other and lim.other.location or L("ohne Rezept","no recipe")).." · "..
            value(lim.competitor5)..L(" · günstiger bis "," · saves through ")..(not lim.competitor5 and "?" or lim.bid and money(lim.bid) or L("nie","never")))
        add(3,L("C · Budget beliebiger Weg ","C · Budget any path ")..money(lim.budget)..L(" · gleicher Weg "," · same path ")..money(lim.samePath))
    end
    if m.noFixedPrice then add(3,L("Angebot nicht preisfest · Kaufgrenze offen","Variable supply · purchase limit open")) end
    if #m.limits>0 then add(3,L("Je Vorlage separat, andere Preise fest. Grenzen nicht addieren.","One template at a time, other prices fixed. Do not sum limits.")) end
    if m.limited then
        local labels={time=L("Zeitbudget","Time budget"),depth=L("Zwischenstufen","Depth"),width=L("Suchbreite","Beam width"),expansions=L("Arbeitsbudget","Work budget")}
        for _,k in ipairs(P.ids(m.cuts)) do add(3,L("Suche begrenzt · ","Limited search · ")..labels[k]) end
    end
    if m.hasGap then add(3,L("Kosten oder Bestandszuordnung teilweise offen.","Some costs or stock allocations are unknown.")) end
    local groups={}
    for _,id in ipairs(P.ids(m.sources or {})) do
        local h=m.sources[id]
        if h.kind=="trainer" then
            local r=h.row
            local current=not h.historical and r.state=="available" and r.met~=false and not r.mapping and r.fee
                and r.required and r.required<=m.start
            local label=current and L("Jetzt angeboten · Plan getrennt prüfen","Offered now · check route separately") or
                r.required and r.required>m.start and r.required<=m.target and L("Bis Ziel prüfen","Recheck before target") or
                r.required and r.required>m.target and L("Nach dem Ziel","Later") or L("Zugang prüfen","Check access")
            local key=h.location.." · "..(h.at and (date and date("%d.%m.%y %H:%M",h.at) or tostring(h.at)) or L("Zeit offen","Unknown time"))..
                (h.historical and L(" · letzter Besuch, Zugang unbestätigt"," · last visit, access unverified") or L(" · geöffnet"," · open")).." · "..label
            local rows=groups[key] or {}
            groups[key]=rows
            rows[#rows+1]=m.rows[id].name.." · "..money(r.fee)..
                (r.required and L(" · Skill ab "," · skill from ")..r.required or L(" · Voraussetzung offen"," · requirements unknown"))..
                (r.from and L(" · Rang ab "," · rank from ")..r.from or "")..
                (h.historical and (r.state=="available" and L(" · damals verfügbar"," · then offered") or L(" · damals gesperrt"," · then locked"))
                or r.state~="available" and L(" · gesperrt"," · locked") or "")..
                (m.rows[id].conflict and L(" · Farbkonflikt"," · color conflict") or "")
        end
    end
    for _,key in ipairs(P.ids(groups)) do
        add(3,key,1)
        for _,s in ipairs(groups[key]) do add(3,s) end
    end
    local gaps=P.ids(m.open or {})
    if #gaps>0 then
        add(3,#gaps..L(" nicht freigegeben · aktuelle Quelle, Bedingungen oder Preis offen."," excluded · current source, requirements or price unverified."))
        for _,id in ipairs(gaps) do
            local r=m.rows[id]
            local h=m.sources[id]
            if not h or h.kind~="trainer" then
                add(3,r.name.." · "..explanation(m.open[id]))
            elseif m.open[id]~="unavailable" and m.open[id]~="requirements" then
                add(3,r.name.." · "..explanation(m.open[id]))
            end
            local paper=m.paper and m.paper[id]
            if paper and ((paper.bags or 0)>0 or paper.price) then
                add(3,name(r.scroll)..L(" · Tasche "," · Bags ")..(paper.bags or "?")..L(" · reserviert "," · held ")..paper.held..
                    L(" · AH-Hinweis "," · AH hint ")..money(paper.price))
            end
            if h and h.kind~="trainer" then add(3,(h.historical and L("Früher · ","Previous · ") or L("Sichtbar · ","Visible · "))..h.location.." · "..money(h.row.cost or h.row.fee)) end
        end
    end
end
V.comparison=compare
local choices={"min","mean",80,90,95}
local choice=1
local function planName()
    if choice==1 then return L("Minimum","Minimum") end
    if choice==2 then return L("Mittelwert","Mean") end
    return choices[choice].."%"
end
local function outlook(m,add)
    local r=m.forecast
    if not r then return end
    local h=r.first or r.sample
    add(1,L("Szenario: +1 je Aktion. Keine Mengenzusage. ","Scenario: +1 per craft. Quantities uncertain. ")..
        (m.best.target-m.start)..(m.best.target-m.start==1 and L(" Punkt"," point") or L(" Punkte"," points")))
    if h and h.n then
        add(1,L("Versuche mit Skillanstieg: ","Crafts gaining skill: ")..h.k.." / "..h.n..L(" · keine Prognose"," · no prediction"))
        add(1,L("Am Startskill beobachtet. Stichprobe oder Bonusnachweis reicht nicht.","At starting skill. Sample or modifier evidence insufficient."))
    end
    if m.adaptive then return end
    if r.status~="model" then
        local why=r.status=="blocked" and L("Kein Fortschritt im Modell.","No progress in model.") or
            r.status=="dependencies" and L("Abhängige Schritte offen.","Dependent steps unresolved.") or
            L("Skillchance noch unbekannt ab ","Skill chance still unknown from ")..(r.at or m.start)
        add(1,why..L(" · Zusatzbedarf offen"," · extra attempts unknown"))
        return
    end
    local k=choices[choice]
    local count=r.q[k] or k=="min" and r.minimum or k=="mean" and r.mean
    add(1,("Min %d · Ø %.2f · %s %s · %s"):format(r.minimum,r.mean,planName(),count and ("%.2f"):format(count) or "?",r.first.source))
    if r.expectedCash then add(2,L("Ø Zahlung (Näherung) ","Mean payment (approx.) ")..money(r.expectedCash)) end
    if r.value then add(1,L("Erwarteter Verbrauch inkl. Lernen ","Expected value incl. training ")..money(r.value)) end
    if r.bestKey and r.bestKey~=m.best.routeKey then add(1,L("Alternative mit geringerem Erwartungswert ","Lower expected alternative ")..money(r.bestValue)) end
    local p=r.purchases[k]
    if not p then add(1,L("Reserve außerhalb Rechengrenze.","Reserve outside computation limit."));return end
    add(1,L("Zusatzversuche ggü. Minimum ","Extra attempts over minimum ")..("%.2f"):format(count-r.minimum)..
        (r.conservative and choice>=3 and L(" · konservativer Materialpuffer"," · conservative materials") or ""))
    add(2,planName()..L(" · separater Plan, Zahlung "," · separate plan, payment ")..money(p.cash)..
        L(" · fehlt "," · short ")..money(p.short)..(p.estimate and L(" (geschätzt)"," (estimate)") or ""))
    for _,id in ipairs(P.ids(r.items)) do
        local x=p.lines[id]
        add(2,name(id)..(" · Ø %.2f"):format(r.items[id])..L(" · Bedarf "," · required ")..(x and x.need or 0)..
            L(" · Kauf "," · buy ")..(x and (x.units or "?") or 0)..L(" · Rest "," · spare ")..(x and (x.left or "?") or 0))
    end
end
local scenario=0
local ledger
local Q=app.skillProject
local function accountSeries(rec)
    local x=ledger
    if not x or rec.prof~=x.skill or rec.id==x.last or not Q.matches(x) or goalFor(x.skill)~=x.goal then return end
    if rec.product~=x.product then x.mixed=true end
    x.last=rec.id
    if not rec.gain or x.start+x.gain~=rec.before or rec.actions~=rec.covered or not rec.consumed then
        x.gap=true;return
    end
    if rec.units then x.units=x.units+rec.units else x.gap=true;return end
    x.actions=x.actions+rec.actions
    x.gain=x.gain+rec.gain
    x.resolved=x.resolved+rec.resolved
    x.aggregate=x.aggregate+(rec.covered-rec.resolved)
    for id,n in pairs(rec.consumed) do x.used[id]=(x.used[id] or 0)+n end
end
local function track(m)
    local b=m.best
    if not b or m.goal~=goalFor(m.skill) then
        Q.stop("draft");ledger=nil;return
    end
    local old=ledger
    ledger=Q.attach(m)
    -- Without a market, preserve in-session craft counts only. No
    -- purchase attribution, persistence or linkage across contexts.
    if not ledger and not m.scope and m.plan.owner then
        if old and old.temporary and Q.matches(old) and old.goal==m.goal and old.skill==m.skill then ledger=old
        else
            ledger={temporary=true,owner=m.plan.owner,build=m.plan.build,faction=UnitFactionGroup("player"),created=m.at,
                skill=m.skill,goal=m.goal,wallet=m.money,start=m.start,through=b.target,planned=b.crafts,
                actions=0,gain=0,resolved=0,aggregate=0,used={},units=0,open=0,moves={},plausible=0,rotated=0}
        end
    end
    local x=ledger
    if not x then return end
    if x.start+x.gain~=m.start then x.gap=true end
    m.changed=x.prev and x.prev~=nextID and x.prev or nil
    m.priorCash=x.cash
    x.prev=nextID;x.cash=b.capital
    m.actual=x
    m.plan.project=x
    m.plan.move=x.moves[#x.moves]
    m.plan.walletDelta=m.money and x.wallet and m.money-x.wallet
end
local function cause(s)
    if s=="craft_stable" then return L("Herstellung und Taschenstand","Craft and bags") end
    if s=="manual" then return L("Manuell geprüft","Manual check") end
    if s=="initial" then return L("Gespeichertes Ziel","Saved goal") end
    if s=="reserved" then return L("Reservierung","Reservation") end
    if s=="model" then return L("Modellwahl","Model selection") end
    if s=="mode" then return L("Strategiewahl","Strategy") end
    if s and s:find("access",1,true) then
        local c=app.skillAccess.change
        return c=="closed" and L("Besuch beendet","Visit ended") or c=="opened" and L("Besuch begonnen","Visit started") or L("Angebot aktualisiert","Offer refreshed")
    end
    if s and s:find("BAG",1,true) then return L("Taschenstand","Bag stock") end
    return L("Ziel, Beruf oder Preise aktualisiert","Goal, profession or prices updated")
end
local function difference(m,add)
    local x=m.actual
    if not x then return end
    add(1,L("Start ","Start ")..x.start..(x.start~=m.start and L(" / jetzt "," / now ")..m.start or "")..L(" · Plan bis "," · planned to ")..x.through..
        L(" mit "," in ")..actions(x.planned))
    if x.gap then add(1,L("Beobachtung lückenhaft. Nur belegte Serien gezählt.","Incomplete history. Verified batches only.")) end
    add(1,L("Ist: ","Observed: ")..actions(x.actions)..", +"..x.gain..
        (x.gain==1 and L(" Punkt · einzeln "," point · individual ") or L(" Punkte · einzeln "," points · individual "))..x.resolved..L(" · nur Summe "," · aggregate only ")..x.aggregate)
    if not x.gap and m.best.target==x.through then
        add(1,L("Abweichung mit neuem Restplan ","Change incl. revised plan ")..
            ("%+d"):format(x.actions+m.best.crafts-x.planned)..
            (math.abs(x.actions+m.best.crafts-x.planned)==1 and L(" Aktion"," craft") or L(" Aktionen"," crafts")))
    end
    if m.changed then add(1,L("Wechsel von ","Switched from ")..(m.rows[m.changed] and m.rows[m.changed].name or '?').." · "..cause(m.trigger)) end
    if m.priorCash and m.priorCash~=m.best.capital then
        add(2,L("Zukauf vorher ","Previous cash ")..money(m.priorCash)..L(" / jetzt "," / now ")..money(m.best.capital).." · "..cause(m.trigger))
    end
    for _,id in ipairs(P.ids(x.used)) do
        add(2,name(id)..L(" · verbraucht "," · consumed ")..x.used[id]..L(" · übrig "," · left ")..tostring(m.prices[id] and m.prices[id].bags or "?"))
    end
end
-- Fixed recipe illustration. Never impute the ingredients of the first
-- recipe to the remainder of an adaptive or mixed path.
local function reserve(m,add)
    local h=m.illustration
    local d=m.plan
    d.hypothesis=nil
    if scenario==0 or not d.route then return end
    local k=choices[choice]
    local n=h and (k=="min" and h.minimum or k=="mean" and h.actions or h.q[k])
    if not n or not d.route or #d.route.segments~=1 or #d.route.extras>0 or #d.route.events>0 then
        add(3,L("Zusatzmengen offen · kein durchgehendes Einzelmodell.","Extra needs unknown without a single-recipe model."))
        return
    end
    local count=math.ceil(n)
    local q=app.skillChance.purchase(m,m.best,{[h.id]=count})
    q.attempts,q.chance,q.model=count,scenario,k
    d.hypothesis=q
    local extra=count-h.minimum
    add(3,L("Simulation · kein Einkauf · ","What if · no order · ")..planName().." · "..actions(count)..
        (k=="mean" and L(" aufgerundet"," rounded up") or "").." · "..extra..
        (extra==1 and L(" zusätzlicher Versuch"," extra attempt") or L(" zusätzliche Versuche"," extra attempts")),1)
    for _,id in ipairs(P.ids(q.lines)) do
        local r=q.lines[id]
        add(3,name(id)..L(" · frei "," · free ")..(r.free or "?")..L(" · Bedarf "," · need ")..r.need..
            L(" · fehlt "," · missing ")..(r.buy or "?")..
            (r.packs and r.packs>0 and (r.estimate and L(" · Schätzung "," · estimate ") or " · ")..
                r.packs.." x "..r.pack..L(" für "," for ")..money(r.vendor)..L(" · Rest "," · spare ")..r.left or
                not r.units and L(" · Preis offen"," · price unknown") or ""))
    end
end
local function reserveLog(m,line)
    local q=m.plan.hypothesis
    if not q then return end
    for _,id in ipairs(P.ids(q.lines)) do
        local r=q.lines[id]
        line("what_if_only",q.chance,q.model,q.attempts,id,r.free,r.need,r.buy,r.packs,r.pack,r.vendor,r.left,q.cash,q.estimate)
    end
end
local function adaptive(m,add)
    local o=m.policy
    if m.sensitivity and not (o and o.grade=="C") then
        local h=m.sensitivity
        add(3,L("Nur bei konstanten Einzelkosten, +1 sicher mit ","Only at fixed cost and +1 certain with ")..m.rows[h.a].name)
        add(3,m.rows[h.b].name..L(" günstiger über "," cheaper above ")..("%.4f%%"):format(100*h.p)..
            L(" für +1. Keine Spielchance."," for +1. Hypothetical."))
    end
    if not o or o.grade=="D" then return end
    local k=choices[choice]
    local title=o.grade=="C" and L("Was wäre wenn? Kein Einkaufsplan.","What if? Not a shopping list.") or
        L("Prognose im Modell ","Modeled forecast ")..o.grade
    add(3,title..(o.assumption and (" +1 %.0f%%"):format(100*o.assumption) or ""))
    if o.status~="model" then
        add(3,o.status=="limited" and L("Rechengrenze. Grundplan bleibt.","Computation limit. Base plan retained.") or
            L("Vollständige Deckung oder Daten fehlen.","Insufficient coverage or data."))
        local h=m.illustration
        if h then
            local t=k=="min" and h.minimum or k=="mean" and h.actions or h.q[k]
            add(3,L("Nur bei stets genug Material: ","Assuming unlimited materials: ")..m.rows[h.id].name)
            add(3,("Ø %.2f · %s %s"):format(h.actions,planName(),t and ("%.2f"):format(t) or "?")..
                L(" Versuche. Kosten offen."," attempts. Cost unknown."))
        end
        return
    end
    add(3,L("Start ","First ")..m.rows[o.first].name..L(" · jetzt "," · now ")..money(o.immediate)..
        L(" · fehlt "," · short ")..money(o.short))
    add(3,("Ø %.2f"):format(o.actions)..L(" Aktionen · Wert "," crafts · value ")..money(o.value)..
        L(" · Zahlung "," · payment ")..money(o.cash))
    add(3,L("Darin Ø Lernen ","Includes mean training ")..money(o.training)..
        L(" · Vorlagen "," · scrolls ")..money(o.template)..L(" · Ränge "," · ranks ")..money(o.rank))
    local lastID
    for i,r in ipairs(o.routes) do
        if r.id~=lastID then add(3,L("Modellast ab ","Example branch from ")..r.level.." · "..m.rows[r.id].name) end
        if r.retry and r.retry~=r.id then add(3,L("Ohne Punkt weiter mit ","After a miss use ")..m.rows[r.retry].name) end
        lastID=r.id
    end
    if o.priceTie then
        add(3,L("Andere Quelle desselben Rezepts · günstiger bis ","Same recipe from another source · cheaper through ")..money(o.strict))
    end
    add(3,L("Niedrigste beobachtete Zahlung ","Lowest modeled spend ")..money(o.minimumCash)..
        L(" · Budget deckt mind. "," · wallet covers at least ")..("%.2f%%"):format(math.floor(o.withinWallet*10000)/100))
    if o.alternative then add(3,L("Alternative ","Alternative ")..m.rows[o.alternative].name..
        L(" · Mehrbedarf im Modus "," · extra in mode ")..("%.2f"):format(o.other-o.cost)) end
    local a=o.plans[k]
    if a then
        add(3,planName()..L(" · bis "," · up to ")..a.at..L(" Aktionen · Vorrat "," crafts · stock ")..money(a.cash)..
            L(" · Deckung >= "," · covered >= ")..("%.2f%%"):format(math.floor(a.covered*10000)/100))
        for _,id in ipairs(P.ids(a.need)) do
            add(3,name(id)..L(" · Ø Bedarf im Messbereich "," · mean in range ")..("%.2f"):format(o.expected[id] or 0)..L(" · Bedarf bis "," · need up to ")..a.need[id]..L(" · Kauf "," · buy ")..a.units[id])
        end
    else add(3,L("Reserve außerhalb Modellgrenze","Reserve unavailable")) end
    if o.short and o.short>0 then add(3,L("Zukauf jetzt nicht finanzierbar.","First purchase unaffordable.")) end
    if o.grade=="B" then add(3,("n=%d · +Skill %.1f%% .. %.1f%%"):format(o.n,100*o.lo,100*o.hi)..L(" · Schätzbereich"," · estimate interval")) end
    if o.tail or o.partial then add(3,L("Begrenzte Auswertung. Offene Wege.","Limited comparison. Unresolved paths.")) end
    add(3,L("Nur im Modell, bei gleichbleibendem Angebot.","Model only, assuming stable offers."))
end
local function sales(m,add)
    local b,x=m.best,m.actual
    local t=b and b.resale
    if not t then return end
    local function row(s,keep) add(5,s,keep) end
    local d=m.plan
    if x then
        local r=d.move
        row((x.temporary and L("Nur Sitzung · Geldänderung ","Session only · wallet change ") or
            L("Seit Projektbeginn · Geldänderung ","Since project start · wallet change "))..money(d.walletDelta)..
            L(" · plausible Einkäufe "," · plausible spend ")..money(x.plausible)..L(" · unklar "," · unresolved ")..x.open,r and 1)
        if m.mode=="profit" then
            row(t.open and L("Kein ausreichend belegter Gewinnweg. Nur gedeckte Werte zählen.",
            "No supported profit forecast. Only supported values count.") or
            L("Geringster gefundener Nettoaufwand im Budget bevorzugt.","Lowest net cost found within budget preferred."))
        end
        if r then
            local proof=r.status=="plausible" and L("Plausibel, ohne Beleg","Plausible, no receipt") or L("Zuordnung offen","Unattributed")
            row(proof..(r.npc and " · NPC #"..r.npc or "").." · "..money(r.delta)..(r.item and " · "..r.units.." x "..name(r.item) or "")..
                (r.pack and L(" · Gebinde "," · pack ")..r.pack..L(" für "," for ")..money(r.price) or ""))
        end
    else row(L("Projektstand offen · Ziel und Kontext prüfen","Project unavailable · check target and context")) end
    row(L("Restplan ab jetzt · Zukauf und Lernen ","From now · shopping and training ")..money(d.cash)..
        L(" · realisierter Gewinn offen"," · realized profit unknown"),d.npcDifference and 3)
    if d.npcDifference then
        row(L("Direktverkauf der Materialien als Vergleich · ","Compared with selling materials · ")..
            (d.npcDifference<0 and L("Vorteil ","saving ") or L("Nachteil ","extra cost "))..money(math.abs(d.npcDifference)))
        row(L("Neue Produkte minus Zukauf ","New output less purchases ")..
            (t.npcProceeds>d.cash and "+" or "")..money(t.npcProceeds-d.cash)..L(" · möglicher Geldfluss, kein Gewinnbeleg"," · possible cash flow, not realized profit"))
        row(L("Eigene Ware ","Own items ")..money(d.npcOwned)..L(" · neue Produkte "," · new output ")..money(t.npcProceeds)..
            L(" · Restverkauf "," · spare sale ")..money(d.npcSpare)..L(" · nur Händlerwert"," · vendor only"))
    end
    row(L("Weg mit +1 je Aktion · Mindestproduktion · kein automatischer Verkauf",
          "Route with +1 per craft · minimum output · no automatic sale"))
    row(L("Verbrauch ","Gross cost ")..value(not b.unknown and b.ticks)..L(" · Einkauf und Gebühren "," · purchases and training ")..money(not b.unpriced and b.cash))
    row(L("Startkapital ","Upfront ")..money(b.capital)..L(" · fehlt "," · short ")..money(b.funds)..
        L(" · ohne künftige Erlöse"," · no future receipts"))
    if b.funds and b.funds>0 then
        row(L("Nur gedeckten Abschnitt planen. Nach Geldeingang neu rechnen.","Stop at funded steps. Replan after actual receipt."))
    end
    if b.material5 and not b.unknown then
        row(L("Material allein ","Materials alone ")..value(b.material5)..L(" · Einmalkosten "," · one-time costs ")..value(b.once5))
    end
    if t.cost then
        row(L("Nettoerlös bei Verwertung ","Net proceeds if sold ")..money(t.net)..
            (t.cost<0 and L(" · möglicher Gewinn "," · potential gain ") or L(" · Nettoaufwand "," · net cost "))..money(math.abs(t.cost)))
        if t.advantage then row(L("Nettoabstand zur Alternative ","Net saving vs alternative ")..money(t.advantage)) end
        if t.count>0 then
            row(L("Nur Modell · Einheitspreis zum Ausgleich bei 5 % je Stück abgerundet, ohne Verluste ",
                "Model only · break-even per unit at 5% rounded down, no losses ")..money(t.unitTie))
        end
    else
        row(L("Verwertung oder Materialwert offen. Kein Gewinn belegt.","Proceeds or material value unknown. No demonstrated profit."))
    end
    if b.lowerBound then
        row(L("Händlerwerte sind nur Untergrenzen. Wiederbeschaffung offen.",
              "Vendor values are lower bounds. Replacement cost unknown."))
    end
    if t.cashDelta and not d.npcDifference then
        row(L("Bei Verkauf abzüglich Zukauf ","Sale less cash purchases ")..
            (t.cashDelta>0 and "+" or "")..money(t.cashDelta)..L(" · kein Gewinnbeleg"," · not realized profit"))
    end
    if m.alt and m.mode=="profit" then
        row(L("Alternative beginnt mit ","Alternative starts with ")..m.rows[m.alt.segments[1].recipe].name)
        row(L("Startkapital der Alternative ","Alternative capital ")..money(m.alt.capital)..
            L(" · Nettoaufwand "," · net cost ")..money(m.alt.resale.cost))
    end
    if t.book then
        local h=t.book
        row(L("Marktweit offen ","Open on this market ")..h.pending..L(" · ohne Zuordnung "," · unlinked ")..h.unlinked..
            L(" · als verkauft gemeldet "," · reported sold ")..h.sold)
        row(L("Erfasste Zahlungseingänge im Markt ","Recorded receipts on market ")..money(h.cash)..
            L(" · dem Weg nicht zugerechnet"," · not credited to route"))
        if h.due>0 then row(L("Belegter offener Eingang, noch nicht verfügbar ","Documented but uncollected ")..money(h.due)) end
    end
    if t.lockedOut then
        row(L("Ohne AH-Verkauf geplant. Zusätzlich benötigte Liquidität für Einstellungen ",
            "No auction resale planned. Posting would require additional capital of ")..money(t.lockedOut))
    end
    if t.model then row(L("Nur Annahme · Erlös von ","Model only · proceeds from ")..money(t.low)..L(" bis "," to ")..money(t.high)) end
    for _,id in ipairs(P.ids(b.lines)) do
        local line=b.lines[id]
        local p=m.prices[id]
        if (line.owned or 0)>0 and p.floor then
            row(name(id)..L(" · eigener Bestand im Weg "," · own units in route ")..line.owned..
                L(" · Händlerwert "," · vendor alternative ")..money(p.floor*line.owned))
        end
        if line.maxUnit then row(name(id)..L(" · maximal je Stück bei sonst gleichem Weg "," · max per unit on fixed route ")..money(line.maxUnit)) end
    end
    if m.policy and m.policy.status=="model" and m.mode=="profit" then
        row(L("Getrenntes Chancenmodell · Ø Nettoaufwand ","Separate chance model · mean net cost ")..money(m.policy.netValue)..
            L(" · keine Kaufzusage"," · no order"))
    end
    for _,id in ipairs(P.ids(t.rows)) do
        local r,p=t.rows[id],m.prices[id]
        row(name(id)..L(" · geplant "," · planned ")..r.produced..L(" · weiterverarbeitet "," · reused ")..r.used)
        row(L("Zur Verwertung geplant ","Planned for sale ")..r.free..L(" · ohne gesicherten Absatzweg "," · without supported outlet ")..r.left..
            L(" · reserviert "," · held ")..r.held)
        row(L("Bereits in Taschen ","Already in bags ")..tostring(p.bags or "?")..
            (p.floor and p.bags and L(" · separater Händlerwert "," · separate vendor value ")..money(p.bags*p.floor) or ""))
        local old=t.book and t.book.history[id]
        if old then
            row(L("Früherer Zufluss nach Abzügen ","Past proceeds after costs ")..money(old.net)..
                L(" · Menge "," · quantity ")..old.sold..L(" · kein heutiger Preis"," · not a current price"))
        end
        if r.minSold then
            row(r.enough and L("Zum Ausgleich bei sonst gleichen Erlösen verkaufen ","Units to sell to break even ")..r.minSold or
                L("Dieser Händlererlös allein reicht nicht zum Ausgleich.","These vendor proceeds cannot cover the remaining cost."))
        end
        if p.floor then
            row(L("Händlerankauf je Stück ","Vendor pays per unit ")..money(p.floor)..
                L(" · für geplante Stücke "," · planned units ")..money(p.floor*r.npc))
        else
            row(p.npc and L("Händlerwert je Stück ","Vendor quote per unit ")..money(p.npc.unit)..
                L(" · bedingt für "," · conditional for ")..r.free.." x = "..money(p.npc.unit*r.free)..
                L(" · Händlerzugang prüfen"," · check vendor access") or L("Händlerankauf offen.","Vendor proceeds unknown."))
        end
        local history=r.marketHistory
        if history then
            row(L("Angebote über 14 Tage · Beobachtungstage ","14-day asks · days observed ")..history.n..
                L(" · Median "," · median ")..money(history.center)..L(" · Streuung (MAD) "," · spread (MAD) ")..money(history.mad))
        end
        if p.curve then
            row(L("AH-Angebot ab ","AH ask from ")..money(p.curve.lowest)..L(" · Menge "," · quantity ")..p.curve.quantity..
                L(" · Absatz und Gebühren offen"," · demand and fees unknown"))
            if r.example and r.example>=0 and r.example<=1 then
                row(L("Modell für 1 Stück · 5 % abgerundet, 1k Verlust bei Ablauf · AH besser über ",
                    "One-unit model · 5% rounded down, 1c expiry loss · AH better above ")..("%.2f%%"):format(100*r.example))
            end
        else
            row(L("AH-Preis offen · ","AH price unavailable · ")..reason(p.reason or "missing_price"))
        end
    end
    if t.count==0 then row(L("Kein belegter verkäuflicher Überschuss.","No demonstrated surplus for sale.")) end
    if x then
        local r=d.move
        if r then
            local why={matched=L("Menge und Preis passen zum Besuch","Pack and price match the visit"),
                pack=L("Gebinde weicht ab","Pack mismatch"),price=L("Preis weicht ab","Price mismatch"),
                multiple=L("Mehrere Warenbewegungen","Multiple goods changed"),
                incomplete=L("Geld- oder Warenbeleg fehlt","Missing cash or goods evidence"),
                stock=L("Bestand ungeklärt","Insufficient supply evidence"),
                no_quote=L("Kein eindeutiges Angebot","No unique offer"),
                late=L("Zeitfenster überschritten","Observation expired"),
                changed=L("Händlerwechsel oder neues Angebot","Vendor or offer changed")}
            row((date and date("%d.%m.%y %H:%M",r.at) or tostring(r.at)).." · "..
                (why[r.reason] or L("Zuordnung unterbrochen oder mehrdeutig","Interrupted or ambiguous"))..
                L(" · kein Kaufbeleg"," · no receipt"))
        end
        if x.rotated>0 then row(L("Ältere Bewegungen nur als Summe · ","Older movements summarized · ")..x.rotated) end
        if x.initial and not x.mixed then
            row(name(x.product)..L(" · Altbestand bei Beginn "," · initial stock ")..x.initial..
                L(" · seither hergestellt "," · made since ")..x.units)
        end
        row(L("Bilanz seit Planbeginn · Geld ","Session wallet · start ")..money(x.wallet)..L(" · jetzt "," · now ")..money(m.money))
        row(L("Herstellungen ","Crafts ")..x.actions..L(" · erzeugt "," · produced ")..(x.units or "?")..
            L(" · Skillpunkte "," · skill gains ")..x.gain)
        row(L("Eingänge und tatsächlicher Gewinn offen. Goldänderungen sind kein Verkaufsbeleg.",
            "Receipts and actual profit unresolved. A gold change is not proof of sale."))
    end
end
local function saleLog(m,line)
    local b,x=m.best,m.actual
    local t=b and b.resale
    if not t then return end
    line("resale",m.mode,m.scope,m.at,"gross5",not b.unknown and b.ticks or nil,"payment",not b.unpriced and b.cash or nil,
        "capital",b.capital,"short",b.funds,"quoted_net",t.net,"open_units",t.unknown,"net_cost",t.cost,
        "pessimistic",t.worst,"optimistic",t.best,"deposit_post",t.capital,"fees",t.fees,"lost",t.loss,
        "deposit_excluded",t.lockedOut,"vs_alt",t.advantage,"tie_5pct_unit_model",t.unitTie,"ask_only",b.sale,"no_wallet_credit",true)
    local o=m.policy
    if o and m.mode=="profit" then
        line("policy_net","one_surplus_per_gain",o.status,o.cut,o.cost,o.netValue,o.proceeds,o.penalty,o.exposure,o.unpricedSales,o.forecastOpen,
            "fallback",not m.adaptive,"first",o.first,"second",o.alternative,o.other,"wallet_mass",o.withinWallet)
    end
    line("npc_flow","incremental",t.npcProceeds,"cash_difference",t.cashDelta,"not_profit",true,
        "lower_bound",b.lowerBound,"checks",m.npcChecks,"cold",m.npcMiss)
    local logged={}
    local function metadata(id,p)
        if logged[id] then return end
        logged[id]=true
        local a=p.npcMeta or {}
        line("npc",id,p.npcStatus or "unavailable","cached",a.cached,"stack",a.stack,"equip",a.slot,
            "bind",a.bind,"field11",a.unit,"active",p.floor,"build",m.context and m.context.build)
    end
    local book=t.book
    if book then line("market_book",book.pending,book.unlinked,book.sold,book.locked,book.due,book.cash,book.net,book.rotated,"not_project_income") end
    for i,id in ipairs(P.ids(b.lines)) do
        if i>24 then line("basis_limit",24);break end
        local p=m.prices[id]
        metadata(id,p)
        line("basis",id,"owned",b.lines[id].owned,p.reserved,"npc_buys",p.floor,"pack",p.vendor and p.vendor.packQuantity,
            p.vendor and p.vendor.packCopper,p.vendorState,"max_unit_fixed",b.lines[id].maxUnit)
    end
    if x then line("wallet",x.wallet,m.money,x.units,x.gain,x.gap,m.plan.move and m.plan.move.status or "no_evidence","actual_net_unknown") end
    for i,id in ipairs(P.ids(t.rows)) do
        if i>24 then line("resale_detail_limit",24);break end
        local r,p=t.rows[id],m.prices[id]
        metadata(id,p)
        line("npc_inventory",id,"bags_separate",p.bags and p.floor and p.bags*p.floor,
            "planned",p.floor and r.npc*p.floor,"combined_only",p.bags and p.floor and (p.bags+r.npc)*p.floor)
        line("output",id,r.produced,r.used,r.held,r.free,r.left,"bags",p.bags,"npc",p.floor,r.npc,p.npc and p.npc.source,
            p.npc and p.npc.unit,p.npc and p.npc.at,"auction",r.auction,r.sold,"gross",r.gross,"net",r.net,r.grade,
            "ask",p.curve and p.curve.lowest,p.source,p.at,p.at and m.at-p.at,p.key,p.reason,p.ownRows,p.ownUnits,
            "no_demand_inferred","tie_model_1c",r.example,"sales_to_tie",r.minSold,r.enough)
        local h=r.marketHistory
        line("market_signals",id,p.externalRows,p.curve and p.curve.quantity,"14d",h and h.n,h and h.center,h and h.mad,h and h.delta,
            "demand_and_fees",r.auction>0 and "model" or "unverified")
        for _,a in ipairs(p.resale.tiers) do
            line("outlet",id,a.source,a.grade,a.n,a.hours,a.sold,a.fees,a.loss,a.capital,a.low,a.high,a.lower,a.upper)
            for _,u in ipairs(a.trials) do line("terms",id,u.price,u.hours,u.p,u.bps,u.round,u.post,u.deposit,u.refund) end
        end
    end
end
-- Shorten labels by UTF-8 code point. Keep the identity when names collide.
local function guidance(m)
    local criteria={
        value=L("Material und Gebühren","Material and fees"),cash=L("Wenig Zukaufgeld","Cash needed"),
        reliable=L("Weniger Grün, dann Gelb · keine Garantie","Fewer greens, then yellows · no guarantee"),
        few=L("Wenige Aktionen bei +1","Few crafts assuming +1"),
        profit=L("Nettoaufwand im Budget","Net cost within budget")}
    local a,b=m.best,m.alt
    local why=criteria[m.mode].." · "
    if m.mode=="profit" and a.resale and a.resale.open then
        why=why..L("Netto offen · ","Net unknown · ")
    end
    if not b or b.target~=a.target then
        return why..(a.provisional and L("Preise offen. Deckung prüfen.","Prices missing. Check coverage.") or
            L("Kein Vergleich bis zum selben Ziel.","No comparison to the same target."))
    end
    if a.finance and b.finance and a.finance~=b.finance then return why..L("Finanzierung entscheidet","Funding decides") end
    if a.provisional~=b.provisional or a.unpriced~=b.unpriced then
        return why..L("Preislücken der Alternative","Alternative missing prices")
    end
    if a.provisional then
        why=why..L("Preislücken · Hauptweg ","Unpriced units · route ")..a.missingUnits..L(" Stück · Alternative "," units · alternative ")..b.missingUnits
        if a.missingUnits~=b.missingUnits then return why end
        if a.priority~=b.priority then return why..L(" · Strategie entscheidet"," · strategy decides") end
    elseif a.net~=b.net then
        local format=(m.mode=="cash" and money) or ((m.mode=="few" or m.mode=="reliable") and tostring) or value
        return why..(m.mode=="reliable" and L("Farbgewicht ","Color score ") or "")..L("Hauptweg ","Route ")..format(a.net)..L(" · Alternative "," · alternative ")..format(b.net)
    end
    if a.cash~=b.cash then return why..(a.unpriced and L(" · geringere belegte Teilkosten"," · lower known subtotal") or
        L(" · Zukauf "," · cash ")..money(a.cash)..L(" · Alternative "," · alternative ")..money(b.cash)) end
    if not a.provisional and a.ticks~=b.ticks then return why..L(" · Verbrauch entscheidet"," · material value decides") end
    if a.unlockCount~=b.unlockCount then return why..L(" · weniger Freischaltungen"," · fewer unlocks") end
    return why..L(" · Gleichstand der Kriterien"," · tied on criteria")
end
local function seen(v)
    return v.location.." / "..v.zone.." · "..(date and date("%d.%m.%y %H:%M",v.at) or tostring(v.at))
end
local function headline(m)
    local d=m.plan
    local why=d.action
    local label=d.recipe and m.rows[d.recipe].name
    if why=="funds" then
        return d.shortCash and L("Vorab fehlt ","Short before purchase ")..money(d.shortCash)..L(" · benötigt "," · required ")..money(d.due)
            or L("Vorab Budget prüfen.","Check funds first.")
    elseif why=="rank" then
        return L("Ausbildung bis ","Train to ")..d.offer.to.." · "..d.offer.location.." · "..money(d.due)
    elseif why=="learn" then
        return L("Zuerst lernen · ","Learn first · ")..m.rows[d.item].name.." · "..d.offer.location.." · "..money(d.due)
    elseif why=="supply" or why=="price" then
        local gap=L("Nächste Aktion · fehlt ","Next craft · missing ")..d.amount.." x "..name(d.item)
        if why=="price" then
            return gap..(d.reason=="historical" and L(" · Händlerangebot prüfen"," · verify vendor offer") or L(" · Preis prüfen"," · check price"))
        end
        local source=d.reason=="auction" and "AH" or d.reason=="mixed" and L("Händler + AH","Vendor + AH") or L("Händler","Vendor")
        return gap.."\n"..source.." · "..d.purchase.." x · "..money(d.due)..L(" für den Plan"," for the plan")
    elseif why=="verify" or why=="craft" then
        local first=(d.intermediate and L("Vorstufe · ","Intermediate · ") or "")..label.." · "..d.immediate..
            (why=="craft" and L(" jetzt möglich"," ready now") or L(" laut Material, im Beruf prüfen"," covered by bags, check profession"))
        if d.single and not d.bagsUnknown then
            local p,l=m.prices[d.single],m.best.lines[d.single]
            local q=l.quote
            local offer=""
            if d.visit and p.vendorState=="visit" and q and q.vendorPacks>0 then
                offer=" · "..d.visit.location.." "..q.vendorQuantity..L(" für "," for ")..money(q.vendorCopper)..
                    L(" · Rest "," · spare ")..q.vendorRemainder
                if d.funds and d.funds>0 then offer=offer..L(" · zu wenig "," · short ")..money(d.funds) end
            end
            return first.."\n"..L("Bis ","To ")..d.through..L(" (+1) fehlt "," (+1) missing ")..d.missing.." x "..name(d.single)..offer
        elseif d.missing==0 and not d.bagsUnknown and m.best.capital==0 then
            return first..L(" · Kein Zukauf nötig"," · No purchases needed")
        end
        return first.."\n"..summary(m)..L(" · Details unter Material"," · see Materials")
    elseif why=="rank_check" then return m.page.nextRank or L("Ausbildung prüfen","Check training")
    elseif d.reason=="disabled" then return label..L(" · Sperre und Werkzeuge prüfen"," · check restrictions and tools")
    elseif d.reason=="bags" then return L("Taschenstand prüfen","Check bag contents")
    elseif d.limit then return L("Suchgrenze · näheres Ziel prüfen.","Search limit · try a nearer goal.") end
    return L("Kein belegter Weg. Beruf und Voraussetzungen prüfen.","No verified route. Check profession and requirements.")
end
local function describe(m)
    local list={{},{},{},{},{},{}}
    local function add(i,s,keep)
        local rows=list[i]
        rows[#rows+1]=number(s)
        if keep then rows.keep=rows.keep or {};rows.keep[#rows]=keep end
    end
    local b=m.best
    local options=P.ids(m.recipes)
    if b then
        add(1,guidance(m))
        local d=m.plan
        if d.capacity then
            add(1,L("Erstes Rezept · aus Material möglich ","First recipe · bag capacity ")..d.capacity..
                L(" · im nächsten Schritt nutzbar "," · usable next ")..d.immediate)
        end
        for _,id in ipairs(P.ids(b.lines)) do
            local l=b.lines[id]
            if l.free and l.retry and l.retry>l.buy then
                add(1,name(id)..(l.retry==1 and L(" · ohne Punkt fehlt dann "," · after a miss short ") or L(" · ohne Punkt vor Einkauf fehlen "," · after a miss before shopping, short "))..l.retry..(l.retry==1 and L(" Stück"," unit") or L(" Stück"," units")))
            end
        end
    end
    sales(m,add)
    local function sources(i,s,keep) add(6,s,keep) end
    compare(m,sources)
    if b then outlook(m,add) end
    for _,r in ipairs(m.rankEvents) do if r.confirmed then add(1,r.at..L(" · Ausbildung bis "," · Training to ")..r.to.." · "..money(r.cost).." · "..r.location) end end
    if b then
        if m.limited then add(1,m.complete and L("Weg im +1-Modell. Alternativen nur teilweise geprüft.","Route in +1 model. Alternatives partly checked.") or L("Suche begrenzt. Weiterer Weg offen.","Limited search. Further progress unresolved.")) end
        if b.funds and b.funds>0 then
            add(1,L("Planbudget reicht bis mind. ","Within budget to at least ")..(m.funded and m.funded.target or m.start)..L(" · Fehlbetrag für Plan "," · Plan shortfall ")..money(b.funds))
        end
        if b.unknown then add(1,L("Kein gesichertes Kostenminimum. Zahlungsdeckung und Fehlmengen zuerst.","No proven minimum. Payment coverage and shortages first.")) end
        difference(m,add)
        local d=m.plan
        if d.reason=="catalog" then add(1,L("Zutaten aus Katalog. Im Beruf prüfen.","Catalog reagents. Verify in profession.")) end
        if not m.complete then
            add(1,L("Belegt bis ","Verified to ")..d.through.." / "..d.goal.." · "..summary(m)..
                (m.reason=="rank" and L(" · Ausbildung prüfen"," · check training") or L(" · Zugänge prüfen"," · check access")))
        end
        if d.limit then add(3,L("Suchgrenze erreicht. Kein Nachweis für ein Minimum.","Search limited. No proven minimum.")) end
        if m.materialRoute then
            local q=m.materialRoute
            add(3,L("Verbrauchsvergleich im selben Suchlauf · brutto ","Same-search comparison · gross ")..value(q.ticks)..
                L(" · netto "," · net ")..value(q.net)..L(" · Kapital "," · capital ")..money(q.capital))
        end
        if d.visit and d.visit.kind=="vendor" and b.vendor>0 then
            add(2,L("Aktuelles Angebot · ","Current offer · ")..(d.visit.location or "?").." · "..(d.visit.zone or "?").." · "..money(b.vendor))
        end
        for _,event in ipairs(b.events) do
            add(1,L("Geplant vor Skill ","Planned before skill ")..event.at..L(" lernen · "," learn · ")..m.rows[event.learn.id].name.." · "..event.learn.location)
        end
        for i,s in ipairs(b.segments) do
            local r=m.recipes[s.recipe]
            for _,ex in ipairs(b.extras) do if ex.at==s.from then add(1,L("Zuerst ","First ")..ex.crafts.." x "..m.rows[ex.id].name) end end
            local color=app.skillData.color(r.info,s.from)
            local opt={}
            for _,id in ipairs(options) do
                if #opt==2 then break end
                local a=m.recipes[id]
                if a.info.learned and id~=r.id and a.skill<=s.from and a.grey>=s.to then opt[#opt+1]=a.info.name end
            end
            add(1,(L("|c%s%d - %d   %d x %s|r · Verbrauch %s · Zahlung %s","|c%s%d - %d   %d x %s|r · value %s · cash %s")):format(tints[color] or "ffffffff",s.from,s.to,s.crafts,r.info.name,
                value(b.steps[i].ticks),money(b.steps[i].cash)),1+#r.list)
            local details=b.steps[i]
            add(1,labels[mode]..L(" über den Weg · Gelb "," across route · yellow ")..details.yellow..L(" · Grün "," · green ")..details.green..
                (r.info.note and " · "..r.info.note or ""))
            for _,id in ipairs(r.list) do add(1,"    "..(s.crafts*r.inputs[id]).." x "..name(id)) end
            if #opt>0 then add(1,L("Auch möglich: ","Also eligible: ")..table.concat(opt,", ")..
                ((b.unknown or not m.alt or m.alt.unknown) and L(" · Vollkostenvergleich offen"," · total costs unresolved") or "")) end
        end
        local extraLines=list[2]
        list[2]={}
        -- Two consecutive rows per item, six slots per page.
        for _,id in ipairs(P.ids(b.lines)) do
            local p,a=m.prices[id],b.lines[id]
            local q,h=a.quote,p.history
            add(2,(#list[2]%6==0 and L("Taschen ohne Bank · ","Bags only · ") or "")..name(id)..L(" · Bedarf "," · need ")..a.total..L(" · Tasche "," · bags ")..(p.bags or "?")..
                L(" · reserviert "," · held ")..p.reserved..L(" · frei "," · free ")..(a.free or "?")..L(" · genutzt "," · used ")..a.owned..
                L(" · selbst "," · made ")..a.self..L(" · fehlt "," · missing ")..a.buy..L(" · Reserve "," · spare ")..(a.reserve or "?"),1)
            local detail=a.buy==0 and L("Gedeckt · kein Einkauf","Covered · no purchase") or reason(a.reason or "missing_price")
            if q and a.buy>0 then
                detail=q.auctionQuantity>0 and "AH "..q.auctionQuantity.." / "..money(q.auctionCopper) or ""
                if q.vendorPacks>0 then
                    local who=p.vendorState=="visit" and m.plan.visit.location or L("Schätzung","Estimate")
                    detail=detail.." "..who.." "..q.vendorPacks.." x "..p.vendor.packQuantity..L(" für "," for ")..
                        money(q.vendorCopper)..L(" · Rest "," · spare ")..q.vendorRemainder
                end
            elseif h then
                detail=(a.buy==0 and L("Gedeckt · ","Covered · ") or "")..L("Zuletzt ","Last seen ")..seen(h.visit).." · "..(h.item.pack or "?")..
                    L(" für "," for ")..money(h.item.cost)..L(" · Verfügbarkeit unbestätigt"," · availability unconfirmed")
            end
            if p.bags==nil then detail=L("Taschenstand offen · Mengen prüfen","Bags unknown · check quantities") end
            if a.buy>0 and not q then detail=L("Preis offen · ","Price unknown · ")..detail end
            if a.retry and a.retry>a.buy and a.free then
                detail=detail..L(" · ohne Punkt vor Einkauf fehlen "," · after a miss before shopping, short ")..a.retry.." x "..name(id)
            end
            add(2,detail)
            if p.curve then
                add(4,name(id).." · AH "..p.curve.quantity..L(" verfügbar · Alter "," available · age ")..(m.at-p.at).."s")
                local n=q and q.auctionQuantity or a.buy
                local previous=0
                for _,tier in ipairs(p.curve.tiers) do
                    if previous>=n then break end
                    add(4,name(id).."   "..(math.min(n,tier.quantity)-previous).." x "..money(tier.unit))
                    previous=tier.quantity
                end
            end
        end
        add(2,L("Gesamtplan · Einkauf und Gebühren ","Whole plan · purchases and training ")..money(d.cash)..
            L(" · Startkapital "," · upfront ")..money(d.capital)..L(" · ungedeckt "," · short ")..money(d.funds))
        add(2,L("Nur Taschen. Reserven gelten für diese Sitzung. Preisstaffeln unter Preisbedarf.",
            "Bags only. Reservations last this session. See Price gaps for tiers."))
        for _,detail in ipairs(extraLines) do add(2,detail) end
        if b.unpriced and b.cash>0 then
            add(2,(b.estimated and L("Geschätzte Teilzahlung ","Estimated subtotal ") or L("Bekannte Teilzahlung ","Known subtotal "))..money(b.cash)..L(" + offen für "," + unknown for ")..b.missingUnits..L(" Stück"," units"))
        end
        for _,id in ipairs(P.ids(b.remaining)) do
            if b.remaining[id]>0 then add(2,L("Geplante Ausgabe ","Planned output ")..b.remaining[id].." x "..name(id)) end
        end
        reserve(m,add)
        for i,path in ipairs({b,m.alt}) do
            add(3,(i==1 and L("Hauptweg","Route") or L("Alternative","Alternative"))..
                L(" · Verbrauch "," · value ")..value(not path.unknown and path.ticks)..
                L(" · Zahlung "," · cash ")..money(not path.unpriced and path.cash),#path.segments)
            for _,s in ipairs(path.segments) do add(3,("   %d - %d   %d x %s"):format(s.from,s.to,s.crafts,m.rows[s.recipe].name)) end
            for _,ex in ipairs(path.extras) do add(3,"   + "..ex.crafts.." x "..m.rows[ex.id].name) end
        end
        add(3,guidance(m))
        if m.alt then
            local diff={}
            for _,route in ipairs({b,m.alt}) do for id in pairs(route.lines) do diff[id]=true end end
            for _,id in ipairs(P.ids(diff)) do
                local x,y=(b.lines[id] or {}).total or 0,(m.alt.lines[id] or {}).total or 0
                if x~=y then add(3,name(id)..L(" · Hauptweg "," · route ")..x..L(" · Alternative "," · alternative ")..y) end
            end
        end
        if not m.alt then add(3,L("Kein zweiter vollständiger Weg im Suchfenster.","No second complete route in search window.")) end
        if b.sale and not b.unknown and m.mode~="profit" then
            add(3,L("Optionaler Verkauf zum Minimum, geschätzt 5 % je Stück. Absatz offen.","Optional sale at minimum, estimated 5% per unit. Demand unknown."))
            add(3,L("Erlös nach Gebühr ","After fee ")..money(b.sale)..L(" · Restaufwand "," · Remaining cost ")..value(b.ticks-b.sale*5))
        else add(3,L("Siehe Verkauf & Bilanz. Erlöse finanzieren keinen Zukauf.","See Sales & balance. Proceeds never fund purchases.")) end
        if m.cycle then add(3,L("Zyklische oder zu tiefe Kette ausgeschlossen.","Cyclic or excessively deep branch excluded.")) end
    end
    if m.reason=="rank" then add(1,(m.rankEvents[#m.rankEvents] or {}).hint or L("Nächsten Rang prüfen","Check next rank")) end
    if m.goal>m.target and b then add(1,L("Über dem aktuellen Rang neu planen, sobald er erlernt ist.","Recalculate beyond this cap after training.")) end
    if m.reason=="gap" then
        add(1,L("Kein durchgehender Weg. Trainer und unbekannte Rezepte prüfen.","Route interrupted. Check trainer and unknown recipes."))
        local level=b and b.target or m.start
        for _,r in ipairs(m.page.rows) do
            if r.blocked and r.required and r.required<=level and r.gray and r.gray>level then add(1,r.name.." · "..r.note) end
        end
    end
    for _,r in ipairs(m.page.rows) do
        if r.conflict then
            local color=({orange="Orange",yellow=L("Gelb","Yellow"),green=L("Grün","Green"),gray=L("Grau","Gray")})[r.currentColor]
            add(6,r.name.." · "..(color or "?")..L(" bei "," at ")..m.start..L(" · Katalog weicht ab, Verlauf offen"," · catalog disagrees, progression unknown"))
        end
    end
    adaptive(m,add)
    local selected={}
    for i,id in ipairs(m.scan) do selected[id]=i<=29 and L("bereit","ready") or L("vertagt","deferred") end
    add(4,L("Preisziele · Material, Produkte und Alternativen. Nur bestätigte Schlüssel prüfbar.",
        "Price targets include inputs, outputs and alternatives. Verified keys only."))
    for _,a in ipairs(m.missing) do
        local kind=b and b.lines[a.id] and L("Material","Material") or b and b.remaining[a.id] and L("Verkauf","Sale") or L("Alternative","Alternative")
        add(4,kind.." · "..name(a.id).." · "..reason(a.reason)..
            (b and b.lines[a.id] and b.lines[a.id].buy==0 and L(" · aus Bestand gedeckt"," · covered from inventory") or "").." · "..(selected[a.id] or L("zuerst Daten prüfen","check data first")))
    end
    if #m.missing==0 then add(4,L("Keine offenen Preisziele im betrachteten Weg.","No pending prices in this search.")) end
    return list
end
-- Pack measured localized rows. Only the current tab needs measurement.
-- A companion line travels with its heading when the pair fits on a page.
function V.pages(lines,measure)
    local all={{}}
    local h,used={},0
    local function height(i)
        if not h[i] then h[i]=math.min(224,math.max(19,math.ceil(measure(lines[i]) or 34)+4)) end
        return h[i]
    end
    for i=1,#lines do
        local total=height(i)
        for k=i+1,math.min(#lines,i+(lines.keep and lines.keep[i] or 0)) do total=total+height(k) end
        if total>224 then total=height(i)+(lines[i+1] and lines.keep and lines.keep[i] and height(i+1) or 0) end
        if used>0 and used+total>224 then all[#all+1]={};used=0 end
        local cur=all[#all]
        cur[#cur+1]={index=i,y=used,h=height(i)}
        used=used+height(i)
    end
    return all
end
local function layout(lines)
    local metric=f.measure
    if not metric or not metric.GetStringHeight then return end
    local scale=f.GetEffectiveScale and f:GetEffectiveScale() or 1
    if not lines.pages or lines.scale~=scale then
        lines.pages=V.pages(lines,function(s)
            metric:SetText(s)
            return metric:GetStringHeight()
        end)
        lines.scale=scale
    end
    return lines.pages
end
local function draw()
    if home and app.refreshSkillHome then app.refreshSkillHome() end
    if not dirty and report and report.valid and not report.valid() then V.invalidate("expired");return end
    local m=report
    local b=m and m.best
    f.prof:SetText(subject and (subject.name.."   "..subject.level.."/"..subject.maximum) or L("Beruf öffnen","Open profession"))
    f.mode:SetText(labels[mode])
    f.go:SetText(job and L("Abbrechen","Cancel") or m and L("Neu berechnen","Recalculate") or L("Berechnen","Calculate"))
    for i,control in ipairs(f.tabs) do control:SetText((i==tab and "> " or "")..tabs[i]) end
    f.scan:SetText(L("Preise prüfen","Scan prices").." ("..(m and math.min(#m.scan,29) or 0)..")")
    f.scan:SetEnabled(not dirty and not job and m and #m.scan>0 and not used() and not view.running or false)
    f.info:SetText(subject and not m and not job and subject.level>=subject.maximum and f.message and subject.nextRank or "")
    f.next:SetText(f.message or (job and L("Suche läuft.","Planning.") or not subject and L("Eigenen Beruf öffnen und erfassen.","Open and capture your profession.") or
        subject.level>=subject.maximum and subject.nextRank or L("Ziel eingeben und berechnen. Änderungen erfordern eine neue Berechnung.","Set a target and calculate. Recalculate after changes.")))
    if m and not f.message then
        f.next:SetText(m.plan.headline)
        if b then
            local worth=b.unknown and L("Materialwert offen","Material value unknown") or
                L("Verbrauch inkl. Gebühren ","Gross incl. fees ")..value(b.ticks)
            f.info:SetText(worth..L(" · Zukauf "," · cash ")..money(m.plan.cash)..
                L(" · Kapital "," · capital ")..money(b.capital)..L(" · fehlt "," · short ")..money(b.funds).."\n"..
                L("Skill ","Skill ")..m.start..L(" bis "," to ")..b.target..L(" · Ziel "," · target ")..m.goal.." · "..actions(b.crafts).." · "..
                summary(m)..L(" · +1 ohne Garantie"," · +1 not guaranteed"))
        end
    end
    if f.result then f.result:SetText(resultText()) end
    if waiting() then
        f.next:SetText(L("Bestand wird aktualisiert …","Updating inventory …"))
        f.info:SetText("");f.scan:SetEnabled(false)
        for _,r in ipairs(f.rows) do r:SetText("") end
        return
    end
    local visible=not dirty and m
    local section=tab==3 and f.sources and 6 or tab
    local lines=visible and visible.display[section] or {}
    f.source:SetText(section==6 and L("Zum Vergleich","Comparison") or L("Quellen und Konflikte","Sources and conflicts"))
    f.source:SetEnabled(visible and not job or false)
    if visible and tab==4 then
        local ready,state=pcall(app.guideReadiness)
        local why=state=="passive" and L("Nur Ansicht · AH gesperrt","View only · AH disabled") or view.running and L("Scan läuft","Scan active") or used() and L("Detailauftrag bereits genutzt","Detail session already used") or
            #m.scan==0 and L("Keine prüfbaren Detailziele","No eligible detail targets") or
            ready and state=="ready" and L("Optional manuell prüfen","Optional manual check") or
            L("AH öffnen und Bereitschaft prüfen","Open AH and check readiness")
        f.scan:SetEnabled(not view.running and not used() and #m.scan>0 and ready and state=="ready")
        f.info:SetText(L("Nur fehlende AH-Preise anfragen · ","Request missing AH prices only · ")..why..L(" · Preislücke bedeutet nicht Materialmangel."," · a price gap is not a shortage."))
    end
    local grid=visible and layout(lines)
    local pages=grid and #grid or math.max(1,math.ceil(#lines/6))
    if visible then page=math.max(1,math.min(page,pages));selectedPages[section]=page end
    f.num:SetText(visible and page.." / "..pages or "-")
    if grid then
        for i,spec in ipairs(grid[page]) do
            local row=f.rows[i] or text(f,22,201,744,37)
            f.rows[i]=row
            row:ClearAllPoints();row:SetPoint("TOPLEFT",22,-201-spec.y)
            row:SetHeight(spec.h-1);row:SetText(lines[spec.index]);row:Show()
            if f.hits[row] then f.hits[row]:Show() end
        end
        for i=#grid[page]+1,#f.rows do
            local row=f.rows[i]
            row:SetText("");row:Hide()
            if f.hits[row] then f.hits[row]:Hide() end
        end
    else
        for i,row in ipairs(f.rows) do row:SetText(lines[(page-1)*6+i] or "") end
    end
end
local function redraw()
    local t=GetTimePreciseSec()
    draw()
    local us=math.floor((GetTimePreciseSec()-t)*1e6+.5)
    count("uiCalls");count("uiUs",us)
    local c=app.skillSession and app.skillSession.counts
    if c and us>(c.uiPeakUs or 0) then c.uiPeakUs=us end
end

local function stop()
    if timer then timer:Cancel();timer=nil end
    if job then
        local t=job;job=nil;t.cancel()
        count("cancelled");audit("actions","cancelled | generation="..generation.." | blocks="..t.blocks)
        log(("Skill | cancelled | %d blocks | %.3f ms | %.3f peak"):format(t.blocks,t.elapsed*1000,t.peak*1000))
    end
end
local function reset()
    generation=generation+1
    checkQueued=nil;dirty=nil
    Q.stop("reset")
    stop();overview=nil;report=nil;f.message=nil
end
local calculate
local function sameProfile(a,b)
    if a==b then return true end
    if not a or not b then return false end
    local equal=app.skillAccess.equal
    return a.level==b.level and a.maximum==b.maximum and a.name==b.name and a.skillModifier==b.skillModifier
        and equal(a.values,b.values) and equal(a.observed,b.observed) and equal(a.gaps,b.gaps)
end
local function ownWindow()
    local frame=ProfessionsFrame or TradeSkillFrame
    return not frame or not frame:IsShown() or not app.skillProfession or app.skillProfession(C_TradeSkillUI or {})~=nil
end
local function statusChanged(d)
    return d.recipe and (d.action=="verify" or d.craftable~=nil) and inputs.status and d.craftable~=inputs.status(d.recipe)
end
function V.current()
    local m=report or overview
    if not m or m.savedGoal~=goalFor(m.skill) or m.generation~=generation or m.mode~=modes[mode] or job or dirty or waiting() or view.running or not ownWindow() then return end
    local profile=app.learningProfile()
    local current=app.skillProfession and app.skillProfession(C_TradeSkillUI or {})
    if current and current~=m.skill then return end
    if not profile or not sameProfile(stamp,profile.pages[m.skill]) or not inputs.valid() or inputs.bagsChanged() then return end
    if statusChanged(m.plan) then return end
    return m.plan
end
function V.homeText()
    local d=V.current()
    if d then
        return d.headline.."\n"..L("Skillweg ","Skill path ")..d.start.." - "..d.through.." / "..d.goal..
            L(" · +1 je Versuch nur angenommen"," · +1 per attempt assumed")
    end
    if home and (dirty or job or checkQueued or waiting()) then return L("Skillweg wird geprüft …","Checking skill path …") end
    if home and not subject then return L("Eigenen Beruf öffnen und erfassen.","Open and capture your profession.") end
    if home and not goalFor(subject.skill) then return L("Beruf skillen öffnen und Ziel bestätigen.","Open Level profession and confirm a target.") end
    if subject and goalFor(subject.skill) then
        local p=app.learningProfile()
        local page=p and p.pages[subject.skill]
        if page and page.level and page.level>=goalFor(subject.skill) then return reached(goalFor(subject.skill)) end
        return L("Skillweg öffnen · Bestände und Beruf prüfen","Open skill path · check inventory and profession")
    end
end
local function schedule(reason)
    if checkQueued then count("coalesced");return end
    local token={}
    checkQueued=token
    local function flush()
        if token~=checkQueued then return end
        if Q.settle() then C_Timer.After(.24,flush);return end
        if waiting() then checkQueued=nil;count("heldPlans");return end
        local changes=dirty
        dirty,checkQueued=nil,nil
        if not activeView() or view.running then return end
        local profile=app.learningProfile()
        local sheet=profile and profile.pages[skills[index]]
        if changes and changes.profile then
            if changes.capture then
                profile=app.captureLearning("skill-event")
                sheet=profile and profile.pages[skills[index]]
            end
        end
        if changes and changes.events.PLAYER_LEVEL_UP and inputs and UnitLevel("player")~=inputs.level then changes.force=true end
        local changed=not ownWindow() or not changes or changes.force or not inputs or not inputs.valid()
            or changes.bags and inputs.bagsChanged() or not sameProfile(stamp,sheet)
            or report and statusChanged(report.plan)
        if changed then
            local why=changes and table.concat(P.ids(changes.events),",") or reason
            if job then reset() end
            calculate(why)
        else
            stamp=sheet
            count("unchangedBundles")
            count("irrelevant",changes.n)
            f.message=nil
            if job and job.resume then job.resume() else redraw() end
        end
    end
    C_Timer.After(.24,flush)
end
function V.invalidate(event)
    overview=nil
    if waiting() then count("heldPlans");return end
    if not activeView() or not (job or report) then
        count("irrelevant")
        if event=="access" and app.refreshSkillHome then app.refreshSkillHome() end
        return
    end
    Q.note(event)
    if event=="scan" or event=="expired" or event=="PLAYER_ENTERING_WORLD" then
        reset()
        f.message=L("Stand geändert. Bitte neu berechnen.","Data changed. Recalculate.")
        redraw();return
    end
    if not dirty then
        dirty={events={},n=0}
        f.message=L("Daten geändert? Prüfung läuft.","Checking for changes.")
    end
    local change=dirty
    change.events[event]=true;change.n=change.n+1
    if event=="BAG_UPDATE_DELAYED" then change.bags=true
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then change.bags=true;change.capture=true;change.profile=true
    elseif event=="SKILL_LINES_CHANGED" then change.profile=true;change.capture=true
    elseif event=="access" or event=="item_ready" then change.force=true
    elseif event~="PLAYER_MONEY" then change.profile=true end
    if not checkQueued then redraw() end
    schedule()
end
local function startSaved()
    if not activeView() or view.running or job or report or checkQueued or waiting() or f.editing or not subject then return end
    local goal=goalFor(subject.skill)
    local profile=app.learningProfile()
    local sheet=profile and profile.pages[subject.skill]
    if sheet and sheet.status~="unready" and goal and goal>sheet.level and tonumber(f.target:GetText())==goal then
        if home then f.listen() end
        schedule("initial")
    end
end
local function selectSkill()
    reset();f.editing=nil
    subject=skills[index] and app.skillData.page(skills[index])
    local saved=subject and goalFor(subject.skill)
    f.target:SetText(tostring(saved or (subject and math.min(450,subject.level+10) or 1)))
    if saved and saved<=subject.level then f.message=reached(saved) end
    redraw()
    startSaved()
end
function V.captured()
    if not activeView() or f.editing or waiting() or view.running then return end
    local active=app.skillProfession and app.skillProfession(C_TradeSkillUI or {})
    if subject and (not active or active==subject.skill) and (job or report or checkQueued) then return end
    if not subject or active and active~=subject.skill then
        local p=app.learningProfile()
        skills=P.ids(p and p.pages or {})
        index=1;for i,k in ipairs(skills) do if k==active then index=i end end
        selectSkill()
    else startSaved() end
end
-- Cache work is tied to this view and a single current visit. A load event
-- can be synchronous. Arm before requesting and coalesce through schedule().
local requests={seen={},n=0}
local function warm(m,src)
    local v=src.access and src.access.visit
    if v and (v.kind~="vendor" or v.error) or not src.npcMiss or not m.best then return end
    if requests.visit~=v then requests={visit=v,seen={},n=0} end
    local function request(id)
        local p=m.prices[id]
        if not p or p.npcStatus~="item_cache_missing" or requests.seen[id] or requests.n>=12 then return end
        requests.n=requests.n+1
        requests.seen[id]="pending"
        if C_Item.RequestLoadItemDataByID then
            count("npcRequests")
            if not pcall(C_Item.RequestLoadItemDataByID,id) then
                requests.seen[id]="failed";count("npcRequestErrors")
            end
        end
    end
    for _,q in ipairs({m.best,m.alt}) do
        for _,id in ipairs(P.ids(q.remaining)) do request(id) end
        for _,id in ipairs(P.ids(q.lines)) do request(id) end
    end
end
local function brief(m,t)
    local j=app.skillSession
    if not j or not j.compact then return end
    local b=m.best or {}
    local first=b.segments and b.segments[1]
    local r=b.resale or {}
    local names={}
    local function val(n) return n~=nil and tostring(n) or "?" end
    local function add(id)
        local p=m.prices[id]
        if not p then return end
        local state=p.npcStatus=="accepted" and val(p.floor) or p.npcStatus or "?"
        local item=b.lines[id]
        local q=item and item.quote
        local output=r.rows and r.rows[id]
        names[id]=state..":"..val(p.bags)..":"..val(item and item.buy)..":"..val(output and output.free)
        if q and q.vendorPacks>0 then
            names[id]=names[id]..":pack="..q.vendorPacks.."x"..p.vendor.packQuantity.."+"..q.vendorRemainder
        end
    end
    for id in pairs(r.rows or {}) do add(id) end
    for id in pairs(b.lines or {}) do add(id) end
    local w={}
    for i,id in ipairs(P.ids(names)) do
        if i>6 then w[i]="...";break end
        w[i]=id..":"..names[id]
    end
    local visit=inputs.access and inputs.access.visit
    local vendor=visit and visit.kind=="vendor" and visit.npc or "-"
    m.vendorSignature=vendor.."/"..table.concat(w,",")
    local key=table.concat({m.skill,m.start,m.goal,m.mode,m.trigger:sub(1,80),"model="..scenario,
        "next="..m.plan.action,"why="..m.plan.reason,"now="..m.plan.immediate,"need="..m.plan.missing,
        "pricing="..val(m.plan.pricing),"limit="..val(m.limited),"route="..val(first and first.recipe),"crafts="..val(b.crafts),"wallet="..val(m.money),
        "cash="..val(not b.unpriced and b.cash or nil),"capital="..val(b.capital),
        "gross5="..val(not b.unknown and b.ticks or nil),"npc="..m.vendorSignature,
        "floorOnly="..val(b.lowerBound),"npcPlan="..val(r.npcProceeds),"netCost="..val(r.cost),"open="..val(r.unknown),
        "spentLikely="..val(m.actual and m.actual.plausible),"move="..val(m.plan.move and m.plan.move.status),
        "status="..(m.reason or (m.complete and "complete" or "partial"))},"|")
    j.compact(m,t,key,#w>6 or m.trigger=="access" or m.trigger=="item_ready" or not m.complete)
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
    line("trigger",m.trigger,tab,page,m.at)
    local d=m.plan
    line("advisor",d.schema,d.version,d.action,d.reason,d.recipe,d.immediate,d.missing,d.item,d.amount,d.due,d.shortCash,
        "source",d.pricing,d.visit and d.visit.npc,"through",d.through,"limit",m.limited,"ms",d.ms)
    if d.npcDifference then line("npc_compare",d.npcOwned,d.cash,b.resale.npcProceeds,d.npcSpare,d.npcDifference) end
    if m.materialRoute then line("gross_candidate",m.materialRoute.ticks,m.materialRoute.net,m.materialRoute.capital,m.materialRoute.target) end
    saleLog(m,line)
    local o=m.policy
    if o then
        line("policy",m.mode,o.grade,o.source,o.scope,o.status,"assumed+1",o.assumption,"modelOnly",o.grade=="C",
            o.n,o.lo,o.hi,o.method,o.build,o.proof,"budget",o.expansions,m.totalExpansions,o.states,o.hits,o.discarded,o.sweeps,o.cut,o.error,o.ms)
        if o.status=="model" then
            line("expect","first",o.first,"unlock",o.unlock,"immediate",o.immediate,"actions",o.actions,"value",o.value,
                "cash",o.cash,"fee",o.training,"template",o.template,"rank",o.rank,"objective",o.cost,"alt",o.alternative,o.other,
                "walletLower",o.withinWallet,"tail",o.tail,o.residual,"selected",choices[choice])
            line("offer_tie",o.competitor,o.priceTie,o.strict,"minObserved",o.minimumCash,"bagCoverage",o.fromBags)
            for i,s in ipairs(o.routes) do line("branch",s.level,s.id,s.fail,s.retry,s.cash,s.fee) end
            for _,k in ipairs(choices) do
                local a=o.plans[k]
                if a then line("joint",k,a.at,a.covered,a.cash,a.short,a.fee) end
            end
            for i,id in ipairs(P.ids(o.expected)) do
                if i<=20 then
                    local a=o.plans[choices[choice]]
                    local p=m.prices[id]
                    local free=p.bags-p.reserved
                    line("balance",id,"prefix",o.expected[id],o.expectedUnits[id],free,"buffer",a and a.need[id],a and a.units[id],
                        "meanLeft",not o.tail and free+o.expectedUnits[id]-o.expected[id])
                end
            end
        elseif m.illustration then
            local h=m.illustration
            line("illustration","unlimited_materials",h.id,h.actions,h.q[80],h.q[90],h.q[95])
        end
        for _,k in ipairs(P.ids(o.reject)) do line("excluded",k,o.reject[k]) end
    end
    if m.sensitivity then line("threshold_fixed",m.sensitivity.a,m.sensitivity.b,m.sensitivity.p) end
    if m.actual then
        local x=m.actual
        line("actual",x.start,m.start,x.goal,x.planned,x.actions,x.gain,x.resolved,x.aggregate,x.gap,m.changed,x.prev,
            m.priorCash,x.cash,m.trigger,d.move and d.move.status or "no_evidence")
        local r=d.move or {}
        line("project",1,x.created,x.wallet,d.walletDelta,"plausible",x.plausible,"open",x.open,"rotated",x.rotated,
            "rest",d.cash,"capital",d.capital,"initial",x.initial,"product",x.product,"mixed",x.mixed,"produced",x.units)
        line("last_move",r.at,r.status,r.reason,r.item,r.units,r.delta,r.npc,r.pack,r.price,"no_receipt")
        for _,id in ipairs(P.ids(x.used)) do line("consumed",id,x.used[id],m.prices[id] and m.prices[id].bags) end
    end
    if b then
        reserveLog(m,line)
        line("materials",d.capacity,d.immediate,b.crafts,"cache",m.hits or 0)
        for _,id in ipairs(P.ids(b.lines)) do
            local l=b.lines[id]
            line("reserve",id,l.free,l.total,l.buy,l.reserve,l.retry)
        end
    end
    local evidence=0
    for _,r in ipairs(m.page.rows) do
        if r.conflict then
            evidence=evidence+1
            if evidence<=8 then
                line("color_evidence",r.id,r.output,r.referenceOutput,r.rawBand,r.verified,m.page.at,
                    r.effective,r.effectiveColor,r.proof,r.learned,r.gap,r.difficulty,r.currentColor,"no_projection")
            end
            line("color_conflict",r.id,r.name,m.skill,m.start,m.cap,m.page.modifier,r.currentColor,r.catalogColor,
                r.difficulty,r.canSkillUp,r.points,r.required,r.yellow,r.green,r.gray,r.learned,r.proof,r.blocked,r.restriction,
                r.rangeSource,r.clientRequired,m.page.source,r.materialsFromClient,"current_only")
        end
    end
    if evidence>8 then line("color_evidence_skipped",evidence-8) end
    local f=m.forecast
    if f then
        local h=f.first or f.sample or {}
        line("forecast",f.status,f.at,h.source,h.n,h.k,h.p,h.lo,h.hi,f.minimum,f.mean,f.ms,"ms",f.cut,f.value,f.bestValue,f.expectedCash,f.cashTail)
        for id,v in pairs(f.spare or {}) do line("expected_spare",id,v) end
        for _,k in ipairs(choices) do
            local v=f.purchases and f.purchases[k]
            if v then
                line("reserve",k,f.q[k],v.once,v.cash,v.short,f.conservative)
                for id,l in pairs(v.lines) do line("reserve_item",k,id,f.items[id],l.need,l.buy,l.units,l.left) end
            end
        end
    end
    if m.stages then
        local r=m.reference
        line("reference",r~=nil,r and r.target,r and r.capital,r and not r.unknown and r.ticks,r and r.target==m.target,
            r and b and r.target==b.target and r.capital and b.capital and b.cash-r.cash)
        line("strategy",m.bounded and "adaptive" or "enumeration",#m.ordered,m.maxChoices,b and b.unlockCount,
            m.seedWork,m.searchWork,m.first,m.firstTime and m.firstTime*1000,m.compared,m.merged,m.discarded,m.comparisons)
        for i,s in ipairs(m.stages) do
            if i<=12 or i==#m.stages then
                line("stage",s.at,s.incoming,s.recipes,s.offers,s.generated,s.merged,s.kept,s.work,s.quota,s.trim or 0,s.attempts,s.unlocks)
            end
        end
        if #m.stages>13 then line("stages omitted",#m.stages-13) end
    end
    line("coverage",m.best and m.best.target or m.start,m.goal,m.complete,m.optimal,m.hasGap)
    for _,id in ipairs(P.ids(m.open or {})) do
        if m.sources[id] or m.gaps[id] then line("blocked",id,m.open[id]) end
    end
    line("blocks",t.blocks,t.elapsed*1000,t.peak*1000,"ms",#m.scan,#m.missing)
    line("search",m.schema,m.generation,m.complete,m.optimal,m.hasGap,t.p95 and t.p95*1000,"ms p95")
    line("distribution",t.p50*1000,t.p95*1000,t.peak*1000,"ms",m.expansions,1600)
    for _,r in ipairs(m.rankEvents) do line("rank",r.at,r.to,r.spell,r.cost,r.reason,r.location) end
    for _,id in ipairs(P.ids(m.paper or {})) do
        local h=m.paper[id]
        line("template",id,m.rows[id].scroll,h.bind,h.bags,h.held,h.key,h.price,h.reason,m.gaps[id])
    end
    for _,id in ipairs(P.ids(m.rejected)) do line("excluded",id,m.rejected[id]) end
    for _,k in ipairs(P.ids(m.cuts)) do line("cut",k,m.cuts[k]) end
    for _,k in ipairs({"baseline","newRoute","affordable"}) do
        local a=m[k]
        if a then
            line(k,a.target,not a.unknown and a.material5 or "?",a.once5,not a.unknown and a.ticks or "?","fifths",a.acquisition,a.learning,a.capital,a.funds)
            for _,e in ipairs(a.events) do line("learn",k,e.at,e.learn.id,e.learn.template,e.learn.kind,e.learn.cost,e.learn.fee,e.learn.location,e.learn.proof,e.learn.at) end
        end
    end
    for _,lim in ipairs(m.limits) do line("threshold",lim.id,lim.source,lim.price,lim.total5,lim.delta5,"fifths",lim.strict,lim.competitor5,lim.bid,lim.budget,lim.samePath,lim.estimated,lim.other and lim.other.location) end
    if b then
        line("payment",b.cash,b.unpriced,b.missingUnits,b.unknown,b.estimated and "estimate" or "observed_or_bags")
        line("cost",not b.unknown and b.ticks or "?", "fifths",not b.unpriced and b.cash or "?",b.funds,b.crafts)
        for _,s in ipairs(b.segments) do line("step",s.from,s.to,s.recipe,s.crafts) end
        for _,s in ipairs(b.extras) do line("make",s.id,s.crafts,s.at) end
        for _,id in ipairs(P.ids(b.lines)) do
            local a,p=b.lines[id],m.prices[id]
            local q=a.quote or {}
            if p.history then
                local h=p.history
                line("prior_only",id,h.visit.npc,h.visit.at,h.item.state,h.item.pack,h.item.cost)
            end
            if p.vendorState then line("vendor",id,p.vendorState,p.vendor and p.vendor.packCopper,p.vendor and p.vendor.packQuantity,q.vendorQuantity,q.vendorRemainder) end
            line("item",id,p.key,p.source,p.at,a.total,p.bags,p.reserved,a.owned,a.self,a.buy,q.auctionCopper,q.vendorPacks,q.vendorCopper,q.vendorRemainder,a.reason)
        end
    end
    for i=1,math.min(29,#m.missing) do line("gap",m.missing[i].id,m.missing[i].reason) end
    log(table.concat(out,"\n"))
    brief(m,t)
end
calculate=function(trigger)
    if type(trigger)~="string" then trigger="manual" end
    f.editing=nil;f.reopened=nil;f.holdHome=nil
    if waiting() then count("heldPlans");redraw();return end
    if job then reset();f.holdHome=true;f.message=L("Abgebrochen","Cancelled");redraw();return end
    reset()
    if view.running then f.holdHome=true;count("refused");log("Skill | scan_active");f.message=L("Scan zuerst abschließen.","Finish scan first.");redraw();return end
    local goal=tonumber(f.target:GetText())
    if trigger=="initial" and (not subject or goalFor(subject.skill)~=goal) then redraw();return end
    if trigger=="manual" then app.captureLearning("skill") end
    local profile=app.learningProfile()
    local sheet=profile and profile.pages[skills[index]]
    if not ownWindow() or not sheet or sheet.status=="unready" then
        f.holdHome=true;count("refused");audit("errors","plan_rejected | profile | "..trigger)
        f.message=L("Eigenen Beruf öffnen und erfassen.","Open and capture your profession.");redraw();return
    end
    subject=skills[index] and app.skillData.page(skills[index])
    if subject and goal and goal<=subject.level and goal==goalFor(subject.skill) then
        overview=nil;f.message=reached(goal)
        if ledger and ledger.skill==subject.skill and ledger.goal==goal and Q.matches(ledger) then
            Q.stop("goal");ledger.finished=GetServerTime()
            if ledger.gap or ledger.start+ledger.gain~=subject.level then ledger.gap=true end
            f.message=f.message..L(" · geplant "," · planned ")..ledger.planned..L(", beobachtet ",", observed ")..ledger.actions..
                (ledger.gap and L(" (lückenhaft)"," (partial)") or "")
            audit("actions","plan_end "..ledger.start.." "..subject.level.." "..ledger.actions.." "..ledger.gain.." "..tostring(ledger.gap))
        end
        audit("actions","goal_reached "..goal);redraw();return
    end
    if not subject or not goal or goal%1~=0 or goal<=subject.level or goal>450 then
        count("refused");log("Skill | invalid_target_or_profile")
        f.message=subject and subject.level>=subject.maximum and subject.nextRank or L("Beruf öffnen und höheres Ziel bis 450 angeben.","Open profession and enter a higher target up to 450.")
        redraw();return
    end
    if trigger=="manual" and app.skillAttempts then
        if not goalFor(subject.skill,goal) then
            f.message=L("Ziel nicht gespeichert. Testdaten prüfen.","Goal not saved. Check test data.")
            audit("errors","goal_storage");redraw();return
        end
        audit("actions","confirmed_goal "..subject.skill.." "..goal)
    end
    stamp=app.learningProfile().pages[subject.skill]
    learned=stamp.values
    local token=generation
    local src=P.inputs(subject.skill,held)
    if scenario>0 and app.skillPolicy then src.policy=app.skillPolicy.scenario(scenario) end
    local skill,distance,key=subject.skill,goal-subject.level,modes[mode]
    src.block=function(dt,operation)
        if app.skillSession and app.skillSession.block then app.skillSession.block(dt,token,skill,distance,trigger,key,operation) end
    end
    local t=P.job(subject,goal,key,src)
    job=t;inputs=src
    count("started")
    if trigger~="manual" then count("replans") end
    audit("actions","calculate "..token.." | "..trigger.." | "..GetServerTime())
    local function tick()
        if job~=t then return end
        timer=nil
        if dirty then t.resume=tick;return end
        if view.running then V.invalidate("scan");return end
        local done=t.step(GetTimePreciseSec)
        if generation~=token or job~=t then return end
        if dirty then t.resume=tick;return end
        if not done then timer=C_Timer.NewTimer(0,tick);return end
        job=nil
        local own=app.learningProfile()
        count("blocks",t.blocks);count("activeUs",math.floor(t.elapsed*1e6+.5))
        if t.error or src.bagsChanged() or not ownWindow() or not own or not sameProfile(stamp,own.pages[subject.skill]) then
            f.holdHome=true;count("failed");overview=nil
            f.message=L("Stand geändert oder Suchgrenze erreicht. Neu berechnen.","Data changed or search limit reached. Recalculate.")
            audit("errors","plan_discarded | "..token.." | "..trigger.." | "..(t.error or "changed"))
            log(("Skill | failed | %s | %d blocks | %.3f ms | %.3f peak"):format(t.error or "changed",t.blocks,t.elapsed*1000,t.peak*1000))
        else
            count("completed")
            if trigger~="manual" then count("replanUs",math.floor(t.elapsed*1e6+.5)) end
            count("expansions",t.result.expansions or 0)
            report=t.result;report.generation=token;overview=nil
            report.trigger=trigger
            report.savedGoal=goalFor(report.skill)
            local d=report.plan
            d.version=token
            local render=GetTimePreciseSec()
            d.headline=headline(report)
            report.npcChecks,report.npcMiss=src.npcChecks or 0,src.npcMiss or 0
            track(report)
            report.display=describe(report)
            record(report,t)
            count('displayLogUs',math.floor((GetTimePreciseSec()-render)*1e6+.5))
            warm(report,src)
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
    local conflicts={LOOT_OPENED=true,MAIL_SHOW=true,TRADE_SHOW=true,BANKFRAME_OPENED=true,
        MERCHANT_CLOSED=true,MAIL_SUCCESS=true,TRADE_ACCEPT_UPDATE=true,PLAYERBANKSLOTS_CHANGED=true}
    local events={"ITEM_DATA_LOAD_RESULT","BAG_UPDATE_DELAYED","PLAYER_MONEY","SKILL_LINES_CHANGED","UNIT_SPELLCAST_SUCCEEDED","PLAYER_LEVEL_UP","PLAYER_ENTERING_WORLD"}
    for k in pairs(conflicts) do events[#events+1]=k end
    function f.listen() for _,k in ipairs(events) do pcall(f.RegisterEvent,f,k) end end
    function f.release()
        if home then return end
        for _,k in ipairs(events) do pcall(f.UnregisterEvent,f,k) end
        Q.stop("hidden")
        -- Keep a read-only link for the home view, never a second search.
        local candidate=not dirty and not job and report
        f.editing=nil
        if candidate then overview=candidate;report=nil else reset() end
    end
    f:SetScript("OnHide",f.release)
    f:SetScript("OnShow",f.listen)
    f:SetScript("OnEvent",function(_,event,unit,cast,spell)
        if conflicts[event] then Q.interrupt(event);return end
        if event=="ITEM_DATA_LOAD_RESULT" then
            if requests.seen[unit]~="pending" or requests.visit~=app.skillAccess.visit then return end
            requests.seen[unit]="handled"
            if cast==true and not view.running and inputs and inputs.access and inputs.access.visit==requests.visit then
                count("npcLoaded");V.invalidate("item_ready")
            end
            return
        end
        if app.skillSession then app.skillSession.event(event) end
        if event=="UNIT_SPELLCAST_SUCCEEDED" and (unit~="player" or not learned or not learned[spell]) then count("irrelevant");return end
        V.invalidate(event)
    end)
    f.prof=button(f,18,37,206,"",function() index=index<#skills and index+1 or 1;selectSkill() end)
    text(f,235,41,47,20,L("Ziel","Goal"))
    f.target=field(288,38,53,3)
    f.target:SetScript("OnTextChanged",function(_,user)
        if not user then return end
        -- On reopening, an unsaved draft must not turn a cache hit
        -- into an implicit request. Explicit calculation saves the goal.
        local again=job or report and not f.reopened or f.editing
        reset();f.editing=true;redraw()
        if again then schedule("target") end
    end)
    f.mode=button(f,353,37,211,"",function()
        local again=job or report or checkQueued or f.editing
        reset();mode=mode%#modes+1
        local db=CraftDejaForeverAHPhaseFiveTests
        if type(db)=="table" then db.levelPreference=modes[mode] end
        if again then schedule("mode") else startSaved() end
        redraw()
    end)
    f.go=button(f,575,37,193,"",calculate)
    f.next=text(f,20,74,750,36,"","GameFontNormal")
    f.info=text(f,20,110,750,52)
    f.tabs={}
    for i,label in ipairs(tabs) do f.tabs[i]=button(f,18+(i-1)*150,161,144,label,function()tab=i;page=selectedPages[i==3 and f.sources and 6 or i] or 1;redraw()end) end
    f.measure=f.CreateFontString and f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    if f.measure and f.measure.GetStringHeight then f.measure:SetWidth(744);f.measure:Hide() end
    f.hits={}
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
        if id and id>0 and n and n~=(held[id] or 0) then
            local again=job or report or checkQueued
            reset();held[id]=n
            if again then schedule("reserved") end
            f.message=name(id).." x "..n..L(" reserviert."," reserved.")
            redraw()
        end
    end)
    text(f,20,470,307,40,L("+1 nur angenommen. Berechnen speichert das Ziel. AH-Frische offen.",
        "+1 assumed. Calculate saves target. AH freshness unverified."))
    f.source=button(f,335,485,210,"",function()
        if job or dirty or not report then return end
        f.sources=tab~=3 or not f.sources
        tab=3;page=selectedPages[f.sources and 6 or 3] or 1
        redraw()
    end)
    f.result=text(f,20,513,520,35,"")
    f.model=button(f,555,518,210,L("Was wäre wenn? Aus","What if: off"),function()
        if job or dirty or waiting() or view.running or f.editing then return end
        scenario=scenario==0 and .5 or scenario==.5 and .75 or 0
        f.model:SetText(scenario==0 and L("Was wäre wenn? Aus","What if: off") or L("Szenario +1: ","What if +1: ")..(scenario*100).."%")
        if report then
            f.sources=nil;tab=3;page=1
            calculate("model")
        else redraw() end
    end)
    local function caption() return L("Modell: ","Model: ")..planName() end
    f.reserve=button(f,555,485,210,caption(),function()
        choice=choice%#choices+1
        if tab==3 then f.sources=nil;page=1 end
        f.reserve:SetText(caption())
        if report and not dirty and not job then report.display=describe(report) end
        audit("actions","reserve "..choices[choice])
        if report and not dirty and not job then
            reserveLog(report,function(...)
                local t={}
                for i=1,select("#",...) do t[i]=tostring(select(i,...)) end
                audit("actions",table.concat(t," | "))
            end)
        end
        redraw()
    end)
    button(f,18,555,195,L("Zur Übersicht","Overview"),function()
        if used() or view.running then f:Hide() end
        app.home()
    end)
    button(f,224,555,247,L("Offenen Beruf erfassen","Capture open profession"),function()app.captureLearning("manual");V.show()end)
    f.scan=button(f,482,555,285,"",function()
        if waiting() or dirty or not report or used() or job or view.running or #report.scan==0 then return end
        local ok,state=pcall(app.guideReadiness)
        if not ok or state~="ready" then
            f.next:SetText(L("AH-Bereitschaft auf der Übersicht prüfen. Kein Auftrag gestartet.","Check AH status on Overview. No order started."));return
        end
        if not V.current() or report.generation~=generation or GetServerTime()-report.at>600 then
            f.next:SetText(L("Plan zu alt, bitte neu berechnen.","Plan expired. Recalculate."));return
        end
        P.pending=report
        f:Hide();command("skillscan");P.pending=nil;app.home()
    end)
end
local resumePlan=false
function V.craftState(started,rec)
    overview=nil
    if not started and rec then accountSeries(rec) end
    if not activeView() then resumePlan=false;return end
    if started then
        Q.stop("craft")
        resumePlan=not not (resumePlan or job or report or checkQueued)
        reset();redraw()
        return
    end
    local resume=resumePlan
    resumePlan=false
    if resume and rec.gain and not view.running then
        f.message=L("Bestand wird aktualisiert …","Updating inventory …")
        local token={}
        checkQueued=token
        C_Timer.After(.24,function()
            if token~=checkQueued then return end
            checkQueued=nil
            if waiting() or not activeView() or view.running then return end
            local profile,reason=(app.refreshCraftProfile or app.captureLearning)("series")
            local sheet=profile and profile.pages[rec.prof]
            if reason=="open_profession" or not sheet or sheet.level~=rec.after then
                f.message=L("Beruf erneut erfassen.","Capture profession again.");redraw();return
            end
            audit("actions","after series "..rec.id)
            calculate("craft_stable")
        end)
        redraw();return true
    elseif resume then
        f.message=L("Bestand ungeklärt. Prüfen und neu berechnen.","Inventory unresolved. Check and recalculate.")
    end
    redraw()
end
function V.trialRecorded(t)
    if not report or dirty or job or not f or not activeView() then return end
    local m=report
    if m.skill~=t.prof or m.start~=t.before or t.after~=t.before or not m.forecast then return end
    local s=m.best.segments[1]
    if s.recipe~=t.recipe then return end
    local h=app.skillAttempts.lookup(m,m.rows[t.recipe],m.start,t.color)
    if h and not h.dist then
        m.forecast.first=h
        m.forecast.status="insufficient"
        m.display=describe(m)
        redraw()
    end
end
function V.bind(w,cmd,busy,logger) V.log=logger;view,command,used,log=w,cmd,busy,logger end
function V.setDefault(key)
    for i,k in ipairs(modes) do
        if key==k then if i~=mode then overview=nil end;mode=i;return end
    end
    mode=1
end
-- One controller, two surfaces. A hidden panel only keeps its event
-- subscriptions while home is actively displaying the shared plan.
local function enter(asHome)
    if not f then build() end
    if asHome and f.holdHome then return end
    if not asHome then f.holdHome=nil end
    local profile=app.learningProfile()
    local current=app.skillProfession and app.skillProfession(C_TradeSkillUI or {})
    if current and not view.running and not waiting() and not (profile and profile.pages[current]) then
        profile=app.captureLearning("skill-entry")
    end
    local opening=not asHome and not f:IsShown()
    if opening then f:Show() end
    if f.editing or checkQueued or job then return end
    local previous=report or overview
    if previous and previous.goal==tonumber(f.target:GetText()) and V.current() then
        report,overview=previous,nil
        if previous.actual and not previous.actual.temporary then Q.attach(previous) end
        if opening then f.reopened=true end
        count("reusedPlans");redraw();return
    end
    skills=P.ids(profile and profile.pages or {})
    index=1
    for i,k in ipairs(skills) do if k==(current or subject and subject.skill) then index=i end end
    if asHome and ((current and skills[index]~=current) or (not current and #skills~=1)) then
        if not f:IsShown() then reset();subject=nil end
        return
    end
    selectSkill()
end
function V.enterHome()
    if f and f:IsShown() then
        -- Transfer a running plan without cancelling and restarting it.
        home=not f.holdHome and not f.editing
        f:Hide()
    end
    home=true
    enter(true)
    if report or job or checkQueued then f.listen() end
end
function V.leaveHome()
    home=nil
    if f and not f:IsShown() then f.release() end
end
function V.show() enter(false) end
