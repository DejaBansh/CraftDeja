-- SPDX-License-Identifier: MIT
local _,app=...
local words={de={workshop='Werkstattpult',ws_route='Route',ws_materials='Materialien',ws_settings='Einstellungen',ws_advanced='Auftrag & Angebote',ws_details='Details aufklappen',ws_less='Details einklappen',ws_next='JETZT ZU TUN',ws_selected='Ausgewählter Schritt',ws_missing='Offener Bedarf',ws_no_route='Öffne deinen Beruf und plane eine Levelroute.',ws_progress='Skill %d / %d',ws_cost='Kostenübersicht',ws_wait='Aktuelle Verarbeitung abwarten.',ws_guide='Kompakten Guide öffnen',ws_segment='Skill %d bis %d · %d Herstellungen',ws_source='Rezeptdetails und Quelle zeigen',ws_no_materials='Keine Materialliste verfügbar. Beruf oder Auftrag öffnen.',ws_no_price='Preis unbekannt',ws_estimate='Geschätzte Kosten · vor dem Kauf prüfen',ws_ready='Aktion bereit',ws_later='Rezeptwechsel',ws_bank='Bank',ws_qty='Taschen %s · Bedarf %s · Fehlen %s',ws_order='Bestehenden Auftrag fortsetzen',ws_price='Menge und Preis vor Kauf bestätigen.'},en={workshop='Workshop console',ws_route='Route',ws_materials='Materials',ws_settings='Settings',ws_advanced='Order & offers',ws_details='Expand details',ws_less='Collapse details',ws_next='DO THIS NEXT',ws_selected='Selected step',ws_missing='Outstanding supplies',ws_no_route='Open your profession and plan a leveling route.',ws_progress='Skill %d / %d',ws_cost='Cost overview',ws_wait='Wait for the current operation.',ws_guide='Open compact guide',ws_segment='Skill %d to %d · %d crafts',ws_source='Show recipe details and source',ws_no_materials='No material list available. Open a profession or order.',ws_no_price='Price unknown',ws_estimate='Estimated costs · check before buying',ws_ready='Action ready',ws_later='Recipe transitions',ws_bank='Bank',ws_qty='Bags %s · Required %s · Missing %s',ws_order='Continue current order',ws_price='Confirm quantity and price before buying.'}}
for lang,t in pairs(words)do for k,v in pairs(t)do app.words[lang][k]=v end end
local actions={de={ws_bank_visit='Bankbedarf anzeigen',ws_alt='Twink-Auftrag vorbereiten',ws_guild='Gildenauftrag abstimmen',ws_return='Auftragscharakter anzeigen',ws_replan='Route prüfen',ws_action_updated='Die nächste Aktion wurde aktualisiert. Bitte prüfe den neuen Button.'},en={ws_bank_visit='Show bank requirements',ws_alt='Prepare alt order',ws_guild='Review guild order',ws_return='Show order character',ws_replan='Review route',ws_action_updated='The next action changed. Please check the updated button.'}}
for lang,t in pairs(actions)do for k,v in pairs(t)do app.words[lang][k]=v end end
local function point(w,x,y)w:ClearAllPoints();w:SetPoint('TOPLEFT',x,-y)end
-- Nine slices preserve rounded corners instead of stretching rivets with a card.
function app.workshopCard(f,asset,width,height,border,pixels,layer)
    if f.workshopSlices then return end
    f.workshopSlices={}
    width,height=width or 2048,height or 1024
    local size=border or 22;local p=pixels or 112
    -- Equal source-pixel corner dimensions are essential: .12 of a 2048x1024
    -- image is a 2:1 rectangle and used to squash each rivet into a square.
    local xs={0,p/width,1-p/width,1};local ys={0,p/height,1-p/height,1}
    local center
    for row=1,3 do for col=1,3 do
        local t=f:CreateTexture(nil,layer or 'BACKGROUND',nil,-6);t:SetTexture(app.uiPath(asset or 'GuideBrassFrame'));t:SetTexCoord(xs[col],xs[col+1],ys[row],ys[row+1])
        if row==2 and col==2 then center=t end
        local left=col==1 and 0 or size;local right=col==3 and 0 or size
        local top=row==1 and 0 or size;local bottom=row==3 and 0 or size
        if col==1 then t:SetPoint(row==3 and 'BOTTOMLEFT'or 'TOPLEFT',0,row==3 and 0 or -top);t:SetWidth(size)
        elseif col==3 then t:SetPoint(row==3 and 'BOTTOMRIGHT'or 'TOPRIGHT',0,row==3 and 0 or -top);t:SetWidth(size)
        else t:SetPoint(row==3 and 'BOTTOMLEFT'or 'TOPLEFT',left,row==3 and 0 or -top);t:SetPoint(row==3 and 'BOTTOMRIGHT'or 'TOPRIGHT',-right,row==3 and 0 or -top)end
        if row==2 then t:SetPoint(col==3 and 'BOTTOMRIGHT'or 'BOTTOMLEFT',col==3 and 0 or left,bottom)else t:SetHeight(size)end
        f.workshopSlices[#f.workshopSlices+1]=t
    end end
    local function crop()
        local w,h=math.max(1,f:GetWidth()-2*size),math.max(1,f:GetHeight()-2*size)
        local u0,u1,v0,v1=xs[2],xs[3],ys[2],ys[3]
        local source=(width-2*p)/(height-2*p);local target=w/h
        if target>source then local span=(v1-v0)*source/target;v0=.5-span/2;v1=.5+span/2
        else local span=(u1-u0)*target/source;u0=.5-span/2;u1=.5+span/2 end
        center:SetTexCoord(u0,u1,v0,v1)
    end
    f:HookScript('OnSizeChanged',crop);crop()
end
function app.workshopFit(f,w,h,desired)
    -- Keep physical text size stable across the game's UI Scale setting.
    local parentScale=app.try(UIParent.GetEffectiveScale,UIParent)or 1
    local saved=app.options.windowScales and f.scaleKey and app.options.windowScales[f.scaleKey]
    local wanted=saved or (desired or app.options.scale or .8)/.8*.9/parentScale
    local scale=math.min(wanted,(UIParent:GetWidth()-32)/w,(UIParent:GetHeight()-32)/h)
    f:SetScale(math.max(.35,scale))
end
local theme=app.applyProfessionTheme
app.applyProfessionTheme=function(f,profession)
    theme(f,profession)
    f:SetBackdrop(nil);if f.themeHeader then f.themeHeader:Hide()end
    if not f.unifiedHosted then
        local guide=f:GetName()=='CraftDejaNextStep'
        local asset='GuideBrassFrame'
        app.workshopCard(f,asset)
        if guide and f.guideFrameAsset~=asset then
            for _,slice in ipairs(f.workshopSlices) do slice:SetTexture(app.uiPath(asset)) end
            f.guideFrameAsset=asset
        end
        if not guide or app.unifiedView then
            if not f.brassHeader then
                f.brassHeader=f:CreateTexture(nil,'BACKGROUND',nil,2)
                f.brassHeader:SetTexture(app.uiPath('GuideBrassHeader'))
                f.brassHeader:SetPoint('TOPLEFT',8,-6);f.brassHeader:SetPoint('TOPRIGHT',-8,-6)
                f.brassHeader:SetHeight(44)
            end
            f.brassHeader:Show()
        elseif f.brassHeader then f.brassHeader:Hide()end
    elseif f.brassHeader then
        f.brassHeader:Hide()
    end
    if f.workshopSlices then for _,t in ipairs(f.workshopSlices)do t:SetShown(not f.unifiedHosted)end end
end
local style=app.styleButton
local leather={
    Normal={.245,.176,.126,1}, Pushed={.15,.10,.07,1},
    Highlight={.68,.54,.36,.26}, Disabled={.18,.15,.13,1},
}
local function guideControl(b)
    local frame=b:GetParent()
    if not frame then return false end
    local name=frame:GetName()
    return name=='CraftDejaNextStep' or name=='CraftDejaGuideOptions' or name=='CraftDejaOptions' or name=='CraftDejaFlowLog' or frame.unifiedHosted
end
local function dressControl(b,compact)
    for state,color in pairs(leather) do
        local texture=b['Get'..state..'Texture'](b)
        if texture then texture:SetColorTexture(unpack(color));texture:SetAlpha(1) end
    end
    if b.label then b.label:SetTextColor(.949,.922,.867) end
    if b.icon and not b.itemIcon then
        if b.iconOnly then
            if b.role=='gear' or b.role=='close' then
                b.icon:SetTexture(app.uiPath(b.role=='gear' and 'MeisterpultGear' or 'MeisterpultClose'))
                b.icon:SetSize(19,19)
            end
            b.icon:SetVertexColor(.83,.71,.50)
        elseif compact then
            b.icon:Hide()
            b.label:ClearAllPoints();b.label:SetPoint('CENTER')
        end
    end
end
app.styleButton=function(b,role,iconOnly)
    style(b,role,iconOnly)
    for _,kind in ipairs({'Normal','Pushed','Highlight','Disabled'})do
        app.try(b['Set'..kind..'Texture'],b,'Interface\\Buttons\\WHITE8X8')
        local t=app.try(b['Get'..kind..'Texture'],b)
        if t then
            t:SetAlpha(1)
            t:SetColorTexture(unpack(leather[kind]))
        end
    end
    if b.label then b.label:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',b:GetWidth()<170 and 11 or 12,'')end
    if b.icon then b.icon:SetDesaturated(true);b.icon:SetVertexColor(.83,.71,.50)end
    dressControl(b,guideControl(b))
end
local create=app.createButton
app.createButton=function(...)
    local b=create(...);local set=b.SetText
    b.SetText=function(self,text)set(self,text);app.styleButton(self,self.role,self.iconOnly)end
    app.styleButton(b,b.role,b.iconOnly);return b
end
local cta=app.styleCTAButton
function app.workshopTint(b)
    local ready=b:IsEnabled()and b.workshopReadyState~=false
    local c=not b:IsEnabled() and {.56,.49,.42,1}
            or not ready and {.75,.65,.55,1}
            or b.workshopPointer=='pressed' and {.76,.72,.67,1}
            or b.workshopPointer=='hover' and {1,1,1,1}
            or {.88,.85,.81,1}
    if b.label then
        b.label:SetTextColor(unpack(not b:IsEnabled() and {.81,.75,.68} or {1,.94,.83}))
    end
    for _,t in ipairs(b.workshopSlices or {})do t:SetDesaturated(not ready);t:SetVertexColor(unpack(c))end
end
app.styleCTAButton=function(b,primary)
    cta(b,primary)
    if not primary then
        dressControl(b,guideControl(b))
        if b.ctaBorder then b.ctaBorder:Hide() end
    end
    if b.workshopSlices then for _,t in ipairs(b.workshopSlices)do t:SetShown(primary==true)end end
    if primary then
        for _,kind in ipairs({'Normal','Pushed','Highlight','Disabled'})do b['Set'..kind..'Texture'](b,'Interface\\Buttons\\WHITE8X8');b['Get'..kind..'Texture'](b):SetAlpha(0)end
        b.meisterpultAction=b:GetParent()==app.nextStepWindow
        app.workshopCard(b,'GuideBrassAction',2048,512,12,112,'ARTWORK')
        if b.meisterpultAction and b.label then b.label:SetTextColor(242/255,235/255,221/255) end
        if not b.workshopStateHooks then
            b.workshopStateHooks=true
            b:HookScript('OnEnter',function()b.workshopPointer='hover';app.workshopTint(b)end)
            b:HookScript('OnLeave',function()b.workshopPointer=nil;app.workshopTint(b)end)
            b:HookScript('OnMouseDown',function()b.workshopPointer='pressed';app.workshopTint(b)end)
            b:HookScript('OnMouseUp',function()b.workshopPointer='hover';app.workshopTint(b)end)
        end
        app.workshopTint(b)
        b:SetHeight(b.meisterpultAction and 52 or 60)
        if b.label then b.label:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',15,b.meisterpultAction and '' or 'OUTLINE');b.label:SetWidth(b:GetWidth()-38);b.label:SetHeight(42);b.label:SetWordWrap(true)end
        if b.ctaBorder then b.ctaBorder:Hide()end
    end
end
local function readyAnimation(b,sprite)
    if not b.workshopGlow then
        local t=b:CreateTexture(nil,'ARTWORK',nil,-3);b.workshopGlow=t
        t:SetPoint('TOPLEFT',3,-3);t:SetPoint('BOTTOMRIGHT',-3,3);t:SetBlendMode('ADD');t:Hide()
        local g=t:CreateAnimationGroup();b.readyAnimation=g
        local flip=sprite and app.try(g.CreateAnimation,g,'FlipBook')
        if flip and flip.SetFlipBookRows then
            t:SetTexture(app.uiPath('GuideBrassSweep'));t:SetTexCoord(0,.25,0,.25)
            flip:SetFlipBookRows(4);flip:SetFlipBookColumns(4);flip:SetFlipBookFrames(12)
            flip:SetFlipBookFrameWidth(0);flip:SetFlipBookFrameHeight(0)
            flip:SetDuration(.552);flip:SetOrder(1);b.workshopSprite=flip
        else
            if flip then app.try(flip.SetDuration,flip,0)end
            t:SetColorTexture(.76,.65,.45,.22)
            local up=g:CreateAnimation('Alpha');up:SetFromAlpha(0);up:SetToAlpha(.38);up:SetDuration(.16);up:SetOrder(1)
            local down=g:CreateAnimation('Alpha');down:SetFromAlpha(.38);down:SetToAlpha(0);down:SetDuration(.39);down:SetOrder(2)
        end
        g:SetScript('OnFinished',function()t:Hide()end)
        b:HookScript('OnHide',function()g:Stop();t:Hide();b.workshopPointer=nil end)
    end
end
local function playSweep(w)
    w.readyAnimation:Stop()
    if w.workshopSprite then w.workshopGlow:SetTexCoord(0,.25,0,.25)end
    w.workshopGlow:Show();w.readyAnimation:Play();w.workshopPulses=(w.workshopPulses or 0)+1
end
function app.workshopReady(b,ready,key)
    readyAnimation(b,b.meisterpultAction or b.recipeTravelAction)
    local changed=ready and (not b.workshopReadyState or b.workshopActionKey~=key)
    b.workshopReadyState=ready;b.workshopActionKey=key
    app.workshopTint(b)
    if not ready then b.readyAnimation:Stop();b.workshopGlow:Hide()
    elseif changed and b:IsVisible()then playSweep(b)end
end
function app.workshopAlertEntrance(f)
    readyAnimation(f,true)
    if not f.entranceAnimation then
        local group=f:CreateAnimationGroup();f.entranceAnimation=group
        local alpha=group:CreateAnimation('Alpha');alpha:SetFromAlpha(.45);alpha:SetToAlpha(1);alpha:SetDuration(.18);alpha:SetOrder(1)
        local scale=app.try(group.CreateAnimation,group,'Scale')
        if scale and scale.SetScaleFrom and scale.SetScaleTo then
            scale:SetScaleFrom(.94,.94);scale:SetScaleTo(1,1);scale:SetOrigin('CENTER',0,0)
            scale:SetDuration(.18);scale:SetOrder(1)
        end
        f:HookScript('OnHide',function()group:Stop()end)
    end
    f.entranceAnimation:Stop();f.entranceAnimation:Play()
    playSweep(f)
end
local waiting={scan=true,loading=true,craft_queue=true,ah_scan=true,ah_wait=true,ah_load=true,cooldown=true,rod_wait=true,route_pending=true,route_wait=true}
local actionIcons={ah='coin',ah_buy='coin',ah_confirm='coin',ah_load='coin',ah_wait='coin',
    mail='bag',craft='hammer',craft_native='hammer',craft_queue='hammer',station='map',vendor='merchant',
    vendor_wait='merchant',stock_vendor='merchant',rank='book',done='check'}
app.words.de.ws_required_level='Charakterstufe %d nötig'
app.words.en.ws_required_level='Character level %d required'
app.words.de.ws_rank_locked='Rang noch gesperrt'
app.words.en.ws_rank_locked='Rank still locked'
function app.workshopActionReady(f)
    if not f or not f.task or not f.primaryCTA or not f.primaryCTA:IsEnabled()or waiting[f.task.kind]then return false end
    if f.task.kind=='tool'or f.task.kind=='station'or f.task.levelBlocked or f.task.key=='route_no_prices'or f.task.kind=='review'and app.problem=='no_prices'then return false end
    if (f.task.kind=='route_bank'or f.task.kind=='route_bank_withdraw')and app.character.bankTransfer then
        local s=app.character.bankTransfer
        if s.pending or s.status and s.status~='ready'and s.status~='done'then return false end
    end
    return true
end
function app.workshopActionIdentity(f)
    if not f or not f.task or not f.primaryCTA then return 'none'end
    local offer=f.task.offer or f.vendorOffer or f.vendorQuote or {}
    local p=f.plan or {}
    return table.concat({f.task.key,f.primaryCTA:GetText(),tostring(p.recipe and p.recipe.id),tostring(p.crafts),tostring(offer.quantity or offer.count),tostring(offer.cost),tostring(offer.price)},':')
end
function app.paintWorkshopGuide(f)
    if not f then return end
    if f.surface then f.surface:SetColorTexture(52/255,39/255,31/255,.86)end
    if not f.workshopStatus then
        f.workshopStatus=app.createLabel(f,13,20,-190,380);f.workshopStatus:SetTextColor(242/255,235/255,221/255)
        f.workshopExtra=app.createLabel(f,12,20,-260,380,{.85,.79,.69})
        f.outputName:SetTextColor(.95,.92,.87);f.outputCount:SetTextColor(.83,.75,.63)
        f.workshopToggle=app.createButton(f,20,0,183,'',function()f.workshopExpanded=not f.workshopExpanded;app.paintWorkshopGuide(f)end)
        f.workshopToggle.fixedRole=true;app.styleButton(f.workshopToggle,'info',false)
        f.consoleHeader=f:CreateTexture(nil,'BACKGROUND',nil,2)
        f.consoleHeader:SetTexture(app.uiPath('GuideBrassHeader'))
        f.consoleHeader:SetSize(404,48);point(f.consoleHeader,8,6)
        f.consoleContext=app.createLabel(f,11,20,-63,380,{.85,.69,.47})
        f.consoleContext:SetHeight(15)
        f.consoleRule=f:CreateTexture(nil,'BACKGROUND',nil,2)
        f.consoleRule:SetSize(380,1);f.consoleRule:SetColorTexture(.56,.40,.25,.82)
        f.consoleDetailsRule=f:CreateTexture(nil,'BACKGROUND',nil,2)
        f.consoleDetailsRule:SetSize(380,1);f.consoleDetailsRule:SetColorTexture(.56,.40,.25,.67)
    end
    if app.unifiedView then
        f.workshopStatus:Hide();f.workshopExtra:Hide();f.workshopToggle:Hide()
        f.consoleHeader:Hide();f.consoleContext:Hide();f.consoleRule:Hide();f.consoleDetailsRule:Hide()
        if f.routeSkip then f.routeSkip:Hide()end;if f.bankLater then f.bankLater:Hide()end
        return
    end
    f:SetWidth(420)
    if f.headerChrome then f.headerChrome.title:SetWidth(240);f.headerChrome.title:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',18,'');f.headerChrome.logo:SetSize(30,30);f.headerChrome.logo:ClearAllPoints();f.headerChrome.logo:SetPoint('TOPLEFT',17,-13)end
    f.consoleHeader:Show()
    f.body:SetWidth(380);f.body:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',20,'')
    f.body:SetJustifyH('LEFT');f.body:SetTextColor(1,.93,.80)
    local b=f.primaryCTA;if not b then return end
    local kind=f.task.kind
    local profile=app.active and app.active.profile
    local y=64
    if profile and profile.id and profile.skill and profile.cap then
        f.consoleContext:SetText(app.professionName(profile.id)..' · '..app.caption('skill',profile.skill,profile.cap))
        f.consoleContext:Show();y=y+19
    else f.consoleContext:Hide()end
    if kind=='route_bank'or kind=='route_bank_withdraw'then if not app.inventoryState.bankOpen then b:SetText(app.caption('ws_bank_visit'))end
    elseif kind=='route_supply_alt'then b:SetText(app.caption('ws_alt'))
    elseif kind=='route_supply_guild'then b:SetText(app.caption('ws_guild'))
    elseif kind=='route_owner'then b:SetText(app.caption('ws_return'))
    elseif kind=='route_profession'then b:SetText(app.caption('cta_open'))
    elseif kind=='route_review'then b:SetText(app.caption('ws_replan'))end
    if f.task and (f.task.kind=='route_bank'or f.task.kind=='route_bank_withdraw')then f.body:SetText(b:GetText())end
    if f.task.levelBlocked and f.task.requiredLevel then
        f.body:SetText(app.caption('ws_required_level',f.task.requiredLevel))
        b:SetText(app.caption('ws_rank_locked'));b:Disable()
    end
    f.body:SetHeight(math.max(29,f.body:GetStringHeight()+5));point(f.body,20,y)
    y=y+f.body:GetHeight()+4
    local ahOffer=f.task.offer
    if ahOffer and ahOffer.id and kind~='ah_wait' then
        f.output.icon:SetTexture(app.itemIcon(ahOffer.id))
        f.outputName:SetText(app.itemName(ahOffer.id))
        f.output:Show();f.outputName:Show();f.outputCount:Hide()
    end
    if f.output:IsShown()then
        f.output:SetSize(32,32)
        point(f.output,20,y);point(f.outputName,62,y);f.outputName:SetWidth(338)
        f.outputName:SetHeight(math.max(32,f.outputName:GetStringHeight()+4))
        if f.outputCount:IsShown()then
            point(f.outputCount,62,y+f.outputName:GetHeight());f.outputCount:SetWidth(338)
            f.outputCount:SetHeight(math.max(15,f.outputCount:GetStringHeight()+4))
            y=y+f.outputCount:GetHeight()
        end
        y=y+f.outputName:GetHeight()+9
    end
    point(f.consoleRule,20,y);f.consoleRule:Show()
    b:SetWidth(380);point(b,20,y+8);app.styleCTAButton(b,true)
    if b.icon then
        b.icon:SetTexture(app.uiPath('Icon_'..(actionIcons[kind] or b.role or 'info')))
        b.icon:SetSize(17,17);b.icon:ClearAllPoints();b.icon:SetPoint('LEFT',15,0)
        b.icon:SetVertexColor(.95,.78,.53);b.icon:SetAlpha(b:IsEnabled()and 1 or .55);b.icon:Show()
        b.label:ClearAllPoints();b.label:SetPoint('CENTER',8,0);b.label:SetWidth(326)
    end
    local status={}
    local plan=f.sectionPlan
    local offer=kind=='vendor' and f.task.atVendor and not app.isPoison() and f.vendorOffer
    if plan and not (offer and offer.id==f.task.id)then
        local reason=app.caption(plan.sectionReason,plan.target)
        if plan.estimated and kind~='craft' and kind~='craft_native' and kind~='craft_queue'then
            local estimate=plan.crafts>(plan.expectedCrafts or plan.crafts) and 'section_reserve'or 'section_estimated'
            reason=reason..' · '..app.caption(estimate)
        end
        status[#status+1]=reason
    end
    local stock=app.guideStockPosition(f.plan,f.task)
    if stock then status[#status+1]=app.caption('stock_counts',app.itemName(stock.id),stock.bags,stock.goal,stock.missing)end
    if offer and offer.id==f.task.id then
        table.insert(status,1,'× '..offer.quantity)
    else
        offer=nil
        if f.task.body and f.task.body~='' then status[#status+1]=f.task.body end
    end
    if app.actionNotice and app.actionNotice~=''then status[#status+1]=app.actionNotice end
    if not b:IsEnabled()and #status==0 then status[1]=app.caption('ws_wait')end
    local statusTop=y+8+b:GetHeight()+12
    if f.task and f.task.requirement then
        f.requirementName:SetWidth(380);f.requirementName:SetHeight(22);f.requirementName:SetText(f.task.requirement.name or '?');point(f.requirementName,20,statusTop);f.requirementName:Show();statusTop=statusTop+24
    else f.requirementName:Hide()end
    local full=table.concat(status,'\n');local visible=full
    if offer then
        if not f.vendorItemHint then
            local hint=CreateFrame('Frame',nil,f);f.vendorItemHint=hint
            hint:SetSize(22,22);hint:EnableMouse(true)
            hint.icon=hint:CreateTexture(nil,'ARTWORK');hint.icon:SetAllPoints()
            hint:SetScript('OnEnter',function(self)app.showTip(self,self.itemName)end)
            hint:SetScript('OnLeave',app.hideTip)
            hint:SetScript('OnHide',function(self)
                if GameTooltip and GameTooltip:IsOwned(self) then app.hideTip() end
            end)
        end
        local hint=f.vendorItemHint
        hint.itemName=offer.name or app.itemName(offer.id)
        hint.icon:SetTexture(app.itemIcon(offer.id));point(hint,20,statusTop);hint:Show()
        if GameTooltip and GameTooltip:IsOwned(hint) then app.showTip(hint,hint.itemName) end
    elseif f.vendorItemHint then f.vendorItemHint:Hide() end
    f.workshopStatus:SetWidth(offer and 350 or 380);f.workshopStatus:SetWordWrap(true);f.workshopStatus:SetText(visible)
    local _,breaks=visible:gsub('\n','')
    local height=math.min(112,math.max(offer and 26 or 32,16*(breaks+1)+8,f.workshopStatus:GetStringHeight()+8));f.workshopStatus:SetHeight(height);point(f.workshopStatus,offer and 50 or 20,statusTop+(offer and 3 or 0));f.workshopStatus:Show()
    f.workshopStatus:SetTextColor(unpack(f.task.levelBlocked and {1,.74,.50} or {.93,.87,.78}))
    f.workshopStatus:SetMaxLines(6);f.workshopStatus:EnableMouse(true);f.workshopStatus:SetScript('OnEnter',function(self)app.showTip(self,f.body:GetText(),{full})end);f.workshopStatus:SetScript('OnLeave',app.hideTip)
    f.ctaInfo:Show();f.notice:Hide()
    y=statusTop+height+6
    f.consoleDetailsRule:SetShown(f.workshopExpanded==true)
    if f.workshopExpanded then point(f.consoleDetailsRule,20,y);y=y+9 end
    if f.orderBar then f.orderBar:SetShown(f.workshopExpanded and f.plan~=nil);if f.orderBar:IsShown()then point(f.orderBar,48,y);y=y+f.orderBar:GetHeight()+12 end end
    if f.workshopExpanded then
        local lines={};for _,v in ipairs(f.ctaDetails or {})do if v and v~=''and v~=f.task.body then lines[#lines+1]=v end end
        if plan and plan.nextSectionRecipe then table.insert(lines,1,app.caption('section_recipe',app.recipeName(plan.nextSectionRecipe)))end
        f.workshopExtra:SetText(table.concat(lines,'\n'));f.workshopExtra:SetWidth(380);f.workshopExtra:SetHeight(math.min(140,f.workshopExtra:GetStringHeight()+6));f.workshopExtra:SetMaxLines(9);point(f.workshopExtra,20,y);f.workshopExtra:Show();y=y+f.workshopExtra:GetHeight()+12
    else f.workshopExtra:Hide()end
    if f.routeSkip then
        local show=f.workshopExpanded and f.task.supply and f.task.supply.source=='guild'
        f.routeSkip:SetShown(show==true)
        if show then point(f.routeSkip,20,y);f.routeSkip:SetWidth(380);f.routeSkip.label:SetWidth(340);y=y+32 end
    end
    if f.bankLater then
        local show=f.workshopExpanded and f.task.kind=='route_bank'
        f.bankLater:SetShown(show)
        if show then point(f.bankLater,20,y);f.bankLater:SetWidth(380);f.bankLater.label:SetWidth(340);y=y+32 end
    end
    if f.secondaryCTA then point(f.secondaryCTA,20,y);f.secondaryCTA:SetWidth(183);f.secondaryCTA.label:SetWidth(143);app.styleCTAButton(f.secondaryCTA,false);y=y+32 end
    if app.paintProcurementControls then y=app.paintProcurementControls(f,y) end
    point(f.workshopToggle,20,y);f.workshopToggle:SetWidth(380);f.workshopToggle.label:SetWidth(340)
    f.workshopToggle:SetText(app.caption(f.workshopExpanded and 'ws_less'or 'ws_details'));f.workshopToggle:Show()
    f.workshopToggle:GetNormalTexture():SetColorTexture(.19,.13,.095,1)
    f.workshopToggle:GetPushedTexture():SetColorTexture(.13,.09,.07,1)
    f.workshopToggle:GetHighlightTexture():SetColorTexture(.71,.58,.40,.22)
    f.workshopToggle.label:SetTextColor(242/255,235/255,221/255)
    f:SetHeight(y+42);app.workshopFit(f,420,f:GetHeight(),app.options.windowScales and app.options.windowScales.CraftDejaNextStep or app.options.scale)
    if f.surface then
        f.surface:ClearAllPoints();f.surface:SetPoint('TOPLEFT',12,-48);f.surface:SetPoint('BOTTOMRIGHT',-12,12)
        f.surface:SetColorTexture(36/255,24/255,18/255,.22)
    end
    app.workshopReady(b,app.workshopActionReady(f),app.workshopActionIdentity(f))
end
local render=app.renderNextStep
app.renderNextStep=function(...)
    render(...);app.paintWorkshopGuide(app.nextStepWindow)
    if app.renderWorkshopDashboard then app.renderWorkshopDashboard()end
end
