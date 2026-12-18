-- SPDX-License-Identifier: MIT
local _,app=...
local W=app.watch
local function L(a,b)if GetLocale and GetLocale()=="deDE" then return a end;return b end
app.L=L
local messages={
    overview_missing_or_stale={"Übersicht fehlt oder älter als 15 Minuten","Overview missing or older than 15 minutes"},
    multi_price_unknown={"Kaufmenge je ID offen","Purchase units unknown"},
    request_only={"Nur Anfrage vorhanden, Gegenstandsdaten fehlen","Request only, item data missing"},
    not_listed={"In dieser Berufsliste nicht gefunden","Not in this profession list"},
    missing_price={"Preis fehlt","Missing price"},missing_key={"Gegenstand nicht zugeordnet","Missing item key"},
    no_listing={"Kein Angebot in der Übersicht","No listing in overview"},
    missing_info={"Gegenstandsdaten fehlen","Missing item data"},info_missing={"Daten fehlen","Missing data"},
    filter={"Durch Filter ausgeblendet","Filtered out"},above_limit={"Über persönlicher Preisgrenze","Above price limit"},
    ambiguous={"Mehrdeutige Variante","Ambiguous variant"},variant={"Variante nicht bestätigt","Variant unconfirmed"},
    foreign={"Andere AH-Aktivität","Other AH activity"},timeout={"Zeit abgelaufen","Time expired"},
    limit={"Ergebnisgrenze erreicht","Result limit reached"},stale={"Preis veraltet","Stale price"},
    done={"Abgeschlossen","Finished"},partial={"Teilergebnis","Partial result"},complete={"vollständig","complete"},
    replica_read={"Übersicht gelesen","Overview read"},replicate_cooldown={"Vollscan noch gesperrt","Full scan cooldown"},
    stopped={"Angehalten","Stopped"},cached={"Gespeicherte Daten","Cached data"},
    saved={"Detail gespeichert","Detail saved"},archive={"Archiv","Archive"},planned={"Eingeplant","Planned"},
    no_watch_targets={"Keine passenden Favoriten","No eligible favorites"},invalid_filter={"Filter prüfen","Check filters"},
    catalog_complete={"Vollständig erfasst","Fully recorded"},no_confirmed={"Rezept nicht bestätigt","Recipe unconfirmed"},
    filtered_or_absent={"Gefiltert oder nicht gelistet","Filtered or missing"},unready={"Lädt","Loading"},
    open_profession={"Eigenen Beruf öffnen","Open your profession"},failed={"Fehlgeschlagen","Failed"},
    incomplete={"Ergebnis unvollständig","Incomplete result"},no_external={"Kein Fremdangebot","No external offer"}
}
function app.reason(code)
    local pair=messages[code]
    if pair then return L(pair[1],pair[2]) end
    return L("Nicht bestätigt · Details im Bericht","Unconfirmed · see report")
end
local function text(parent,x,y,w,h,body,style)
    local t=parent:CreateFontString(nil,"OVERLAY",style or "GameFontHighlight")
    t:SetPoint("TOPLEFT",x,-y);t:SetSize(w,h);t:SetJustifyH("LEFT");t:SetJustifyV("TOP")
    t:SetText(body or "")
    -- Long localized text wraps normally. The complete string remains
    -- available even when native font scaling clips the final line.
    if GameTooltip and t.GetText and t.IsTruncated and y~=4 and w>=500 then
        local hit=CreateFrame("Frame",nil,parent)
        hit:SetAllPoints(t);hit:EnableMouse(true)
        if parent.hits then parent.hits[t]=hit end
        hit:SetScript("OnEnter",function()
            if t:IsTruncated() then
                GameTooltip:SetOwner(hit,"ANCHOR_RIGHT")
                GameTooltip:SetText(t:GetText() or "",1,1,1,true)
                GameTooltip:Show()
            end
        end)
        hit:SetScript("OnLeave",function()
            if GameTooltip:IsOwned(hit) then GameTooltip:Hide() end
        end)
    end
    return t
end
local function button(f,x,y,w,name,fn)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,25);b:SetText(name);b:SetScript("OnClick",fn)
    return b
end
-- Positions are normalized top-left offsets in UIParent units, shared by
-- the guide and skill tabs. Never reanchor or move a Blizzard frame.
local function clamp(x,limit) return math.max(0,math.min(x,limit)) end
local function unit(x) return type(x)=="number" and x>=0 and x<=1 end
function app.panelLayout(w,h,width,height,pos,left,right)
    local scale=math.min(1,width/(w+28),height/(h+32))
    local manual=type(pos)=="table" and pos.schema==1 and unit(pos.x) and unit(pos.y)
    local side=not manual and left and right and math.max(left,width-right)-12
    if side and side>0 then scale=math.min(scale,math.max(.65,side/w)) end
    local xMax,yMax=width-w*scale,height-h*scale
    local x,y=xMax/2,yMax/2
    if manual then x,y=pos.x*xMax,pos.y*yMax
    elseif side then
        x=left>width-right and 0 or xMax
        if side<w*scale then y=0 end
    end
    return scale,clamp(x,xMax),clamp(y,yMax)
end
local function dragBar(f,w,h)
    local bar=CreateFrame("Frame",nil,f)
    bar:SetPoint("TOPLEFT",0,0);bar:SetSize(w-36,23)
    bar:EnableMouse(true);bar:RegisterForDrag("LeftButton")
    local moving
    local function relayout()
        if moving then return end
        local db=CraftDejaForeverAHPhaseFiveTests
        local p=ProfessionsFrame or TradeSkillFrame
        local left,right
        if p and p.IsShown and p:IsShown() and p.GetLeft and p:GetLeft() and p:GetRight() then
            local factor=p:GetEffectiveScale()/UIParent:GetEffectiveScale()
            left,right=p:GetLeft()*factor,p:GetRight()*factor
        end
        local scale,x,y=app.panelLayout(w,h,UIParent:GetWidth(),UIParent:GetHeight(),db and db.guidePosition,left,right)
        f:SetScale(scale)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x/scale,-y/scale)
    end
    local function start() moving=true;f:StartMoving() end
    local function stop()
        if not moving then return end
        moving=nil;f:StopMovingOrSizing()
        local db=CraftDejaForeverAHPhaseFiveTests
        local s,width,height=f:GetScale(),UIParent:GetWidth(),UIParent:GetHeight()
        if db and f:GetLeft() and f:GetTop() then
            db.guidePosition={schema=1,x=clamp(f:GetLeft()*s/math.max(1,width-w*s),1),
                y=clamp((height-f:GetTop()*s)/math.max(1,height-h*s),1)}
        end
        relayout()
    end
    f:SetScript("OnDragStart",start);f:SetScript("OnDragStop",stop)
    bar:SetScript("OnDragStart",start);bar:SetScript("OnDragStop",stop)
    bar:SetScript("OnMouseUp",function(_,key)
        if key=="RightButton" and not moving and CraftDejaForeverAHPhaseFiveTests then
            CraftDejaForeverAHPhaseFiveTests.guidePosition=nil
            relayout()
        end
    end)
    bar:SetScript("OnShow",function()
        bar:RegisterEvent("UI_SCALE_CHANGED");bar:RegisterEvent("DISPLAY_SIZE_CHANGED")
        relayout()
    end)
    bar:SetScript("OnHide",function() stop();bar:UnregisterAllEvents() end)
    bar:SetScript("OnEvent",relayout)
    bar:SetScript("OnEnter",function()
        if not GameTooltip or moving then return end
        GameTooltip:SetOwner(bar,"ANCHOR_TOP")
        GameTooltip:SetText(L("Ziehen zum Verschieben · Rechtsklick zum Zurücksetzen","Drag to move · Right-click to reset"))
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave",function() if GameTooltip and GameTooltip:IsOwned(bar) then GameTooltip:Hide() end end)
end
local function panel(w,h,title,fixed)
    local f=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
    f:Hide();f:SetPoint("CENTER");f:SetSize(w,h);f:SetFrameStrata("DIALOG")
    f:SetScale(math.min(1,UIParent:GetWidth()/(w+28),UIParent:GetHeight()/(h+32)))
    f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
    text(f,15,4,w-130,19,title,"GameFontNormal")
    if f.GetScale and f.ClearAllPoints and not fixed then
        dragBar(f,w,h)
    end
    return f
end
app.widgets={text=text,button=button,panel=panel}
local blockers={
    closed={"AH öffnen und leere Kaufen-Ansicht wählen.","Open the AH and select an empty Buy tab."},
    tab={"Im Auktionshaus auf Kaufen wechseln.","Select the Buy tab at the auction house."},
    favorites={"Blizzard-Favoriten verlassen und leere Kaufen-Ansicht wählen.","Leave Blizzard favorites and select an empty Buy tab."},
    browse={"Suche leeren. Bei alten Treffern das AH erneut öffnen.","Clear the search. Reopen the AH if results remain."},
    dialog={"Kauf- oder Bestätigungsfenster schließen.","Close the purchase or confirmation dialog."},
    combat={"Das Kampfende abwarten.","Wait until combat ends."},
    bids={"Gebotsdaten werden geladen. Bitte warten.","Waiting for bid results."},
    throttle={"Das AH drosselt Anfragen. Bitte warten.","Waiting for the auction house throttle to clear."},
    loading={"AH-Daten noch nicht lesbar. Bitte warten.","Auction house data not ready. Please wait."}
}
local readinessEvents={"BIDS_UPDATED","BID_ADDED","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
    "AUCTION_HOUSE_BROWSE_RESULTS_ADDED","AUCTION_HOUSE_BROWSE_FAILURE","AUCTION_HOUSE_FAVORITES_UPDATED",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY","AUCTION_HOUSE_THROTTLED_MESSAGE_SENT",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED","AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}
local retryDelays={.25,.5,1,2,4}
function app.enableGuide(view,command,status,save)
    local f,paint,timer,visible,diagnose,pending
    local refreshes,actions,extra=0,0,0
    local retry,observing=0,false
    local hooked={}
    local function listen(on)
        if on==observing then return end
        observing=on
        for _,event in ipairs(readinessEvents) do
            if on then f:RegisterEvent(event) else f:UnregisterEvent(event) end
        end
    end
    local function cancel()
        if timer then timer:Cancel();timer=nil end
    end
    local function schedule(delay)
        local alarm
        alarm=C_Timer.NewTimer(delay,function()
            if alarm~=timer or not visible then return end
            timer=nil;paint()
        end)
        timer=alarm
    end
    local function refreshSoon()
        if not visible or not observing or view.running then return end
        retry=0
        if f.awaiting then return end
        cancel()
        f.awaiting=true
        schedule(.10)
    end
    -- EditBox text and tab changes can occur without a browse-result event.
    -- Native HookScript has no unhook. Bind once per widget and stay inert when hidden.
    local function observeControls()
        local ah=AuctionHouseFrame
        if not ah then return end
        local function bind(widget,edit)
            if not widget or not widget.HookScript or hooked[widget] then return end
            hooked[widget]=true
            widget:HookScript(edit and "OnTextChanged" or "OnShow",refreshSoon)
            if not edit then widget:HookScript("OnHide",refreshSoon) end
        end
        bind(ah.SearchBar and ah.SearchBar.SearchBox,true)
        bind(ah.BrowseResultsFrame)
        bind(ah.BuyDialog)
    end
    local function hide()
        visible=false;cancel()
        if f then f:Hide() end
    end
    local function open(sub)
        if sub=="view" or sub=="watch" or sub=="profile" then hide() end
        local sent=status().sends
        command(sub)
        if not view.running and (sub=="view" or sub=="watch" or sub=="profile") then
            extra=extra+math.max(0,status().sends-sent)
            actions=actions+1
            if actions<=30 then save(("UI | %s | %d | %d | +%d"):format(sub,sent,status().sends,extra)) end
        end
        if visible then paint() end
    end
    local function start(sub)
        local s=status()
        if s.used or not s.ready or view.running then paint();return end
        open(sub)
    end
    local welcome,seen
    local function preference()
        local db=CraftDejaForeverAHPhaseFiveTests
        return type(db)=="table" and db.levelPreference
    end
    local function setup()
        if view.running then return end
        hide()
        if not welcome then
            welcome=panel(560,530,L("CraftDeja   /   Meine Spielweise","CraftDeja   /   My preferences"),true)
            text(welcome,22,44,515,36,L("Was ist dir beim Skillen wichtig?","What matters most when leveling?"),"GameFontNormalLarge")
            local function choice(y,key,label,help)
                button(welcome,22,y,516,label,function()
                    if view.running then return end
                    CraftDejaForeverAHPhaseFiveTests=CraftDejaForeverAHPhaseFiveTests or {}
                    CraftDejaForeverAHPhaseFiveTests.levelPreference=key
                    app.skillView.setDefault(key)
                    welcome:Hide()
                    app.home()
                end)
                if help then text(welcome,26,y+29,508,38,help) end
            end
            choice(80,"value",L("Günstig skillen (empfohlen)","Keep costs low (recommended)"),
                L("Auch Kräuter aus deiner Tasche zählen mit. Du könntest sie verkaufen.","Herbs in your bags count too. You could sell them."))
            choice(148,"cash",L("So wenig wie möglich dazukaufen","Spend less gold now"),
                L("Nutze zuerst, was du schon hast. So bleibt mehr Gold übrig.","Use what you already have to keep more gold in your pocket."))
            choice(216,"reliable",L("Lieber sicherer vorankommen","Prefer steady progress"),
                L("Rezepte mit besseren Chancen haben Vorrang. Das kann mehr kosten.","Favor recipes more likely to raise your skill. This can cost more."))
            choice(284,"few",L("Mit möglichst wenigen Herstellungen","Fewest crafts"),
                L("Erreiche dein Ziel mit möglichst wenigen Aktionen.","Reach the target with fewer actions."))
            choice(352,"profit",L("Möglichst gewinnbringend skillen","Level for profit"),
                L("Zählt belegbare Verkaufserlöse. Der Weg kann länger dauern.","Counts supported proceeds. The route may take longer."))
            choice(420,"value",L("Überspringen und Empfehlung nutzen","Skip and use recommended settings"))
            text(welcome,24,462,510,52,L("Später ändern? In der Übersicht auf „Meine Spielweise“ klicken. Öffne deinen Beruf und wähle „Beruf skillen“.","Change this later under My preferences in Overview. Open your profession and choose Level profession."))
        end
        welcome:Show()
    end
    local function build()
        f=panel(710,490,"CraftDeja   /   "..L("Übersicht","Overview").."    "..view.version)
        f:SetScript("OnHide",function()
            visible=false;cancel();listen(false)
            if app.skillView and app.skillView.leaveHome then app.skillView.leaveHome() end
            f:UnregisterEvent("BAG_UPDATE_DELAYED");f:UnregisterEvent("PLAYER_MONEY")
        end)
        f:SetScript("OnEvent",function(_,event)
            if event=="BAG_UPDATE_DELAYED" or event=="PLAYER_MONEY" then
                if app.refreshSkillHome then app.refreshSkillHome() end
            else refreshSoon() end
        end)
        f.info=text(f,20,43,670,57)
        f.next=text(f,20,109,669,50,nil,"GameFontNormal")
        f.book=text(f,20,162,664,65)
        f.progress=text(f,20,230,668,45,nil,"GameFontNormal")
        f.full=button(f,18,280,245,L("Marktübersicht aktualisieren","Refresh market overview"),function()start("replicate 15")end)
        f.skill=button(f,270,280,206,L("Beruf & Rezept wählen","Profession & recipe"),function()open("profile")end)
        button(f,483,280,208,L("Favoriten & Gruppen","Favorites & groups"),function()open("watch")end)
        f.personal=button(f,18,312,245,L("Persönlichen Scan starten","Start personal scan"),function()start("personal")end)
        f.check=button(f,270,312,206,L("Favoriten prüfen","Check favorites"),function()start("watchscan")end)
        button(f,483,312,208,L("Markt & Verlauf","Market & trends"),function()hide();W.show(4)end)
        f.stop=button(f,18,344,245,L("Scan abbrechen","Stop scan"),function()if view.running then open("stop") end end)
        button(f,270,344,206,L("Ergebnisse anzeigen","Results"),function()open("view")end)
        button(f,483,344,100,L("Status","Refresh"),function()retry=0;paint()end)
        button(f,588,344,103,L("Diagnose","Diagnostics"),function()diagnose=not diagnose;paint()end)
        button(f,477,379,214,L("Meine Spielweise","My preferences"),setup)
        f.level=button(f,18,379,450,L("BERUF SKILLEN","LEVEL PROFESSION"),function()
            if not view.running then app.skillView.show();hide() end
        end)
        f.foot=text(f,20,417,666,60,nil,"GameFontHighlightSmall")
    end
    paint=function()
        cancel()
        if not visible then return end
        f.awaiting=false
        local s=status()
        listen(not not (s.open and not s.used and not view.running))
        if observing then observeControls() end
        f.level:SetEnabled(not view.running)
        local now=GetServerTime()
        local scope,_,_,o=view.context()
        local valid=o and scope and o.scope==scope and o.build==select(2,GetBuildInfo()) and type(o.at)=="number"
        local age=valid and now-o.at
        local fresh=age and age>=0 and age<=900
        local t=W.store()
        local g=t and t.groups[t.active]
        local p=app.learningProfile()
        local last=(CraftDejaForeverAHPhaseFiveTests or {}).lastReplicate
        local left=type(last)=="number" and math.max(0,901-(now-last)) or 0
        local ready=not s.used and not view.running and s.ready
        f.full:SetEnabled(ready and left==0)
        f.personal:SetEnabled(not not (ready and fresh and p and p.yes>0 and not p.invalidPick))
        f.check:SetEnabled(not not (ready and fresh and t and next(t.stars)))
        f.stop:SetEnabled(not not view.running);f.skill:SetEnabled(not s.used)
        local state=s.block=="passive" and L("nur Ansicht","view only") or s.ready and L("bereit","ready") or s.open and L("geöffnet","open") or L("geschlossen","closed")
        f.info:SetText("AH  "..state.."    /    "..(scope or L("Markt offen","Market unknown")).."\n"..
            L("Übersicht   ","Overview   ")..(age and date("%d.%m. %H:%M",o.at).." · "..age.." s" or "-")..
            (fresh and L(" · aktuell"," · current") or L(" · bitte erneuern"," · refresh needed")).."\n"..
            L("Lokale Vollscan-Sperre ","Local full scan cooldown ")..left..L(" s · Andere Clients unbekannt"," s · Other clients unknown"))
        local advice
        if view.running then advice=L("Bitte warten. Keine weiteren AH-Aktionen.","Wait. Avoid other AH actions.")
        elseif s.used then advice=view.saved and L("WoW regulär beenden und neu starten. Dann eigenen Beruf öffnen.","Exit WoW and restart. Then open your profession.")
            or L("Ergebnis und Rückbau prüfen. Kein weiterer Scan in dieser Sitzung.","Review results and cleanup. No more scans this session.")
        elseif s.block=="passive" then advice=L("Passive Prüfung. AH-Abfragen sind für diesen Build gesperrt.","Passive check. AH queries are disabled for this build.")
        elseif not s.open then advice=L("AH öffnen und leere Kaufen-Ansicht wählen.","Open the AH and select an empty Buy tab.")
        elseif not s.ready then
            local why=blockers[s.block] or blockers.loading
            advice=L(why[1],why[2])
        elseif not fresh then advice=L("Nach mindestens 15 Minuten seit letztem Vollscan Übersicht aktualisieren.","Refresh overview at least 15 minutes after the last full scan.")
        elseif not p or p.yes==0 then advice=L("Eigenen Beruf öffnen oder nur Favoriten prüfen.","Open your profession or check favorites only.")
        else advice=L("Rezept wählen oder alle erlernten Rezepte persönlich prüfen.","Choose a recipe or check all learned recipes.") end
        local skill=not view.running and not s.used and not (s.open and not s.ready) and app.skillView and app.skillView.homeText and app.skillView.homeText()
        f.next:SetText(skill or advice)
        local pick=p and p.byID[p.pick]
        f.book:SetText((p and p.yes..L(" erlernt · "," learned · ")..p.unknown..L(" offen"," unknown") or W.prior() or L("Beruf noch nicht erfasst","Profession not captured"))..
            "\n"..L("Rezept   ","Recipe   ")..(pick and pick.name or L("keine Priorität","no priority")).."\n"..
            L("Gruppe   ","Group   ")..(g and g.name or L("Alle Gruppen","All groups")))
        local progress=s.progress or {}
        local statusText=view.running and L("Scan läuft","Scanning") or view.state and app.reason(view.state) or L("Kein Scan aktiv","Idle")
        local count=s.total and (s.read.." / "..s.total.." · "..s.verified..L(" geprüft"," verified"))
            or (s.sends.." / "..(s.detail or 29)..L(" gesendet · "," sent · ")..(progress.completed or 0)..L(" fertig · "," done · ")..
                math.max(0,29-s.sends)..L(" von 29 ungenutzt"," of 29 unused"))
        f.progress:SetText(statusText..(view.cleanup and L("   Rückbau ","   Cleanup ")..app.reason(view.cleanup) or "").."\n"..count)
        f.foot:SetText(diagnose and (tostring(view.state or "-").." / "..tostring(view.cleanup or "-").." · UI "..refreshes.." · +"..extra.." AH · "..(app.timeline.error or "v2"))
            or L("Nur Testdaten. Ein manueller Lauf je Sitzung. Nur dieses Testaddon laden.\nBeruf wird beim Öffnen gelesen. Beruf & Rezept wählen liest bei Bedarf erneut.",
                "Diagnostic prices. One manual run per session. Load only this test addon.\nOpen your profession to capture it. Use Profession & recipe to read again."))
        -- One wake-up at time boundaries, at most five probes per wait episode.
        if view.running then schedule(.5)
        elseif observing then
            local delay=left>0 and left or nil
            if fresh then delay=math.min(delay or 901,901-age) end
            if not s.ready and s.block~="passive" and retry<#retryDelays then
                retry=retry+1
                delay=math.min(delay or 901,retryDelays[retry])
            end
            if delay then schedule(delay) end
        end
    end
    function app.home()
        if view.frame then view.frame:Hide() end
        if W.hide then W.hide() end
        if not f then build() end
        if welcome then welcome:Hide() end
        if not seen and not view.running then
            seen=true
            local key=preference()
            if not key then setup();return end
            app.skillView.setDefault(key)
        end
        retry=0;visible=false
        if not view.running and app.skillView and app.skillView.enterHome and not status().used then app.skillView.enterHome() end
        visible=true;f:Show()
        f:RegisterEvent("BAG_UPDATE_DELAYED");f:RegisterEvent("PLAYER_MONEY")
        paint()
    end
    -- Invalidate a visible home summary at most once per input burst.
    local checkHome
    function app.refreshSkillHome()
        if not visible or checkHome or view.running then return end
        checkHome=true
        C_Timer.After(.12,function()
            checkHome=nil
            if visible and not view.running then paint() end
        end)
    end
    local function update()
        if visible then paint() end
        if W.refresh then W.refresh() end
        refreshes=refreshes+1
    end
    function app.notify()
        update()
        save(("UI | Aktualisierungen %d | Navigation %d | zusätzliche Sendungen %d"):format(refreshes,actions,extra))
    end
    local frame=CreateFrame("Frame")
    local active,dirty,epoch=false,false,0
    function app.refreshCraftProfile(reason)
        if view.running or (not reason and not (dirty and active)) then return end
        local stamp=epoch
        dirty=false
        return app.captureLearning(reason or "event",function()return stamp==epoch end)
    end
    for _,event in ipairs({"TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_CLOSE","TRADE_SKILL_DATA_SOURCE_CHANGING",
        "TRADE_SKILL_DATA_SOURCE_CHANGED","NEW_RECIPE_LEARNED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","ADDON_LOADED"}) do
        frame:RegisterEvent(event)
    end
    frame:SetScript("OnEvent",function(_,event,arg)
        if event=="ADDON_LOADED" and arg~="Blizzard_AuctionHouseUI" then return end
        if event:find("TRADE_SKILL",1,true) or event=="NEW_RECIPE_LEARNED" then
            if app.skillSession then app.skillSession.event(event) end
            if app.skillView and app.skillView.invalidate then app.skillView.invalidate(event) end
            if event=="TRADE_SKILL_CLOSE" or event=="TRADE_SKILL_DATA_SOURCE_CHANGING" then
                epoch=epoch+1;active=false;dirty=false
                return
            end
            active=true;dirty=true
        else retry=0;W.invalidate() end
        if pending then return end
        pending=true
        C_Timer.After(.12,function()
            pending=false
            if dirty and active and not view.running and not (app.skillAttempts and app.skillAttempts.busy()) then
                local stamp=epoch
                dirty=false
                local p,reason=app.captureLearning("event",function()return epoch==stamp end)
                if p and (reason=="catalog_complete" or reason=="partial") and app.skillView and app.skillView.captured then app.skillView.captured() end
                if visible==false and p and view.picking and view.frame and view.frame:IsShown() and not status().used then
                    view:profile(p,reason,view.preview)
                end
            end
            update()
        end)
    end)
    if Minimap then
        local b=button(Minimap,0,0,50,"CDJ",app.home)
        b:ClearAllPoints();b:SetPoint("TOPRIGHT",Minimap,"BOTTOMRIGHT",0,-2)
    end
end
