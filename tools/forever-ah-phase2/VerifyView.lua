-- SPDX-License-Identifier: MIT
-- Exercise the shipped slash handler and frame scripts with a bounded UI double.
local function widget()
    local f={shown=true,scripts={},enabled=true}
    f.events={}
    function f:RegisterEvent(event)self.events[event]=true end
    function f:UnregisterAllEvents()self.events={} end
    function f:CreateFontString()return widget()end
    function f:SetText(text)self.text=text end
    function f:GetText()return self.text end
    function f:SetEnabled(v)self.enabled=v end
    function f:Show()self.shown=true end
    function f:Hide()self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function f:SetScript(k,v)assert(k~="OnUpdate");self.scripts[k]=v end
    function f:GetStringHeight()return 380 end
    function f:click()assert(self.enabled and self.shown);self.scripts.OnClick(self) end
    return setmetatable(f,{__index=function(_,k)
        if k:find("^Set") or k=="ClearFocus" or k=="EnableMouse" or k=="RegisterForDrag" then return function()end end
    end})
end
local function controller()
    for i=1,100 do
        local key,value=debug.getupvalue(SlashCmdList.CDJFOREVERPHFIVE,i)
        if key=="workshop" then return value end
    end
    error("missing view binding")
end
local function personalFlow(app,simulation,remember,check,destination)
    local oldUI,oldMoney,oldFrame=C_TradeSkillUI,GetMoney,ProfessionsFrame
    local money,held=0,{[2589]=1}
    local learned={[2963]=true,[23663]=true,[1306545]=true,[18451]=true,[1213540]=true,[2964]=false}
    local filtered={2963,2964,23663,1306545,18451,1213540,3839}
    local function no()return false end
    ProfessionsFrame={IsShown=function()return true end}
    C_TradeSkillUI={IsNPCCrafting=no,IsTradeSkillGuild=no,IsTradeSkillLinked=no,IsTradeSkillGuildMember=no,
        GetBaseProfessionInfo=function()return {professionID=197,sourceCounter=1,skillLevel=300} end,
        GetFilteredRecipeIDs=function()return filtered end,
        GetRecipeInfo=function(id)
            if learned[id]~=nil then return {recipeID=id,learned=learned[id],disabled=false,craftable=false} end
        end}
    -- Two modeled commodities complement the real 5.8 single products and inputs.
    for id,price in pairs({[2589]=10,[2996]=110}) do
        remember(id,{itemID=id,auctionID=1000000+id,unitPrice=price,quantity=20,numOwnerItems=0,
            containsOwnerItem=false,containsAccountItem=false,totalNumberOfOwners=1,owners={}})
    end
    local function session()
        local m,cmd=simulation(true)
        local create=CreateFrame
        GetMoney=function()return money end
        C_Item.GetItemCount=function(id)return held[id] end
        local function ui(command)
            CreateFrame=widget
            cmd(command)
            CreateFrame=create
            return controller().frame
        end
        return m,ui,cmd,controller()
    end
    check("5.9 unknown, foreign page, explicit false, unlisted, blocked target, no fallback sends",function()
        local m,ui,cmd=session()
        C_TradeSkillUI.IsTradeSkillLinked=function()return true end
        ui("profile")
        assert(not app.learningProfile() and not app.recipeKnowledge(2964))
        ui("personal")
        C_TradeSkillUI.IsTradeSkillLinked=no
        assert(app.recipeKnowledge(2964)==nil)
        ui("profile")
        local p=app.learningProfile()
        assert(p.yes==5 and p.no==1 and p.pages[197].status=="partial")
        assert(app.recipeKnowledge(2964)==false and app.recipeKnowledge(3839)==nil)
        ui("pick 2964")
        assert(not p.pick)
        local f=ui("pick 1213540")
        assert(f.picker.text.text:find("Produktzuordnung",1,true))
        ui("pick 18451")
        assert(f.picker.text.text:find("Kein Angebot",1,true),f.picker.text.text)
        cmd("personal")
        assert(m.sends==0 and m.register==0 and m.liveAlarms()==0)
        local history=CraftDejaForeverAHPhaseFiveTests
        assert(table.concat(history[#history],"\n"):find("missing_key 12662:no_listing",1,true))
        m.player="Player-2-x"
        assert(not app.learningProfile())
    end)
    check("5.9 actual tailoring catalogue, model knowledge, tight budget and target promotion",function()
        local m,ui,cmd=session()
        local function all()
            local ids={}
            for id in pairs(app.testCatalog[197]) do ids[#ids+1]=id end
            return ids
        end
        local get=C_TradeSkillUI.GetRecipeInfo
        C_TradeSkillUI.GetAllRecipeIDs=all
        C_TradeSkillUI.GetRecipeInfo=function(id)return {recipeID=id,learned=true}end
        ui("profile")
        local p=app.learningProfile()
        assert(p and p.pages[197].unknown==0 and p.yes>50)
        local overview=CraftDejaForeverAHPhaseFivePrices.overview
        local keys={}
        for k,r in pairs(overview.items) do keys[r.id]=k end
        local function selectPlan()
            local o=app.hybridOptions("hybrid learned")
            o.items,o.personal=true,true
            local plan=assert(app.profitPlan(o,nil,true))
            local chosen,ids,stats=app.shortlist(plan,overview.scope,overview,keys,GetServerTime())
            assert(chosen and stats.deferred>0 and stats.used<=29 and #ids==stats.used)
            local unique={}
            for _,id in ipairs(ids) do assert(not unique[id]);unique[id]=true end
            for _,e in ipairs(chosen.entries) do
                assert(unique[e.output])
                for id in pairs(e.ingredients) do assert(id==3371 or unique[id]) end
            end
            return chosen,stats
        end
        local _,before=selectPlan()
        local target
        for id,reason in pairs(before.reason) do
            if reason=="deferred_query_budget" and (not target or id<target) then target=id end
        end
        assert(target)
        ui("pick "..target)
        local chosen,stats=selectPlan()
        assert(chosen.entries[1].id==target and stats.shared>0 and m.sends==0)
        print("MODEL pressure, promoted spell, selected, new, shared, deferred",target,#chosen.entries,stats.used,stats.shared,stats.deferred)
        C_TradeSkillUI.GetAllRecipeIDs=nil
        C_TradeSkillUI.GetRecipeInfo=get
        m.player="Player-3-x"
        assert(not app.learningProfile())
    end)
    check("5.9 mixed targets, learned pin, buy vs value, filter evidence, blocked product, no UI sends",function()
        local m,ui,cmd,v=session()
        local f=ui("profile")
        assert(m.sends==0)
        local p=app.learningProfile()
        for _,b in ipairs(f.picker.rows) do if b.id==2963 then b:click() end end
        assert(p.pick==2963 and m.sends==0)
        ProfessionsFrame.IsShown=no
        cmd("personal")
        cmd(function()m.advance(180)end)
        local lines=CraftDejaForeverAHPhaseFiveTests[1]
        local raw=table.concat(lines,"\n")
        assert(m.sends==10 and m.liveAlarms()==0 and m.register==0 and v.state=="done" and v.cleanup=="complete",raw:sub(1,1750))
        assert(raw:find("Z|2963|2|C:2589/5/0/0,C:2996/10/0/0",1,true) and raw:find("multi_price_unknown"))
        ui("view")
        assert(v.selected.entry.id==2963 and v.snapshot.computed==2 and #v.snapshot.rows==3)
        local function changed(event)f.scripts.OnEvent(f,event)end
        local line=v.last.shopping.lines[2589]
        assert(line.held==1 and line.need==1 and line.cost==10 and v.last.order.cost==20 and v.last.order.net==85)
        assert(f.details.text:find("Fehlbetrag"))
        for _,label in ipairs({"Einkauf jetzt","Wiederbeschaffung","Verbrauchswert","Geschätzter Gewinn","Erlös geschätzt","Marge","ROI"}) do
            assert(f.details.text:find(label,1,true),label)
        end
        local oldTip,tip=GameTooltip
        GameTooltip={SetOwner=function()end,SetText=function(_,s)tip=s end,AddLine=function()end,Show=function()end}
        local first=f.rows[1]
        first.caption.IsTruncated=function()return true end
        first.scripts.OnEnter()
        assert(tip and tip==first.entry.entry.name)
        GameTooltip=oldTip
        f.expand:click();assert(f.details.text:find("Exakte Rechnung"))
        f.expand:click();assert(not f.details.text:find("Exakte Rechnung"))
        money=10;changed("PLAYER_MONEY")
        assert(v.last.gold==10 and not f.details.text:find("Fehlbetrag"))
        held[2589]=2;changed("BAG_UPDATE_DELAYED")
        assert(v.last.shopping.cost==0 and v.last.order.cost==20)
        held[2589]=nil;changed("BAG_UPDATE_DELAYED")
        assert(v.last.shopping.cost==nil and v.last.shopping.lines[2589].held==nil)
        held[2589]=0;changed("BAG_UPDATE_DELAYED")
        assert(v.last.shopping.cost==20)
        f.input:SetText("11");f.apply:click()
        assert(v.last.shopping.lines[2589].shortage==2 and not v.last.shopping.cost)
        f.filters[5]:click()
        assert(#v:read()==3 and m.sends==10 and m.liveAlarms()==0)
        f:Hide()
        local result=table.concat(lines,"\n")
        assert(result:find("Filterwahl | %d+ | 5 |") and result:find("Zukauf | 2589 | 2 | ? |",1,true))
        local file=assert(io.open(destination..".personal.lua","wb"))
        file:write('CraftDejaForeverAHPhaseFiveTests = { { "CDJ5|MODELL 5.9 · Lernprofil, Taschen, Zeit und 2589/2996 simuliert",\n')
        for _,line in ipairs(lines) do file:write(("%q,\n"):format(line)) end
        file:write("} }\n");file:close()
        print("MODEL 5.9 pin 2963, 10 unique sends, 2/3 computed, 20 value, 10/0/?/20 payment, 22/20/2 shortage, cleanup complete")
    end)
    C_TradeSkillUI,GetMoney,ProfessionsFrame=oldUI,oldMoney,oldFrame
end
return function(sim,cmd,text,app,mode,previews,simulation,remember,check,destination)
    if mode=="58" then return personalFlow(app,simulation,remember,check,destination) end
    local create=CreateFrame
    local sends=sim.sends
    local view=controller()
    CreateFrame=widget
    local rank,order=app.profit.rank,app.profit.order
    local calls=0
    app.profit.rank=function()error("unexpected reranking")end
    app.profit.order=function(...)calls=calls+1;return order(...)end
    local function run()
        if mode=="abort" then
            cmd("view")
            assert(not view.snapshot and view.frame.empty.text:find("Andere AH") and calls==0)
            return
        end
        if mode=="pre" then
            cmd("view")
            assert(view.frame.empty.text:find("hybrid items all") and not view.running and calls==0)
            view.frame:Hide()
            return
        end
        if mode=="partial" then
            cmd("view")
            assert(view.frame.context.text:find("Teilergebnis") and view.snapshot)
            view.frame.filters[4]:click()
            assert(view.frame.details.text:find("Ergebnisgrenze") and view.last.order.net==nil and view.last.order.cost==nil,
                view.frame.details.text)
            return
        end
        collectgarbage("collect")
        collectgarbage("stop")
        local start,heap=os.clock(),gcinfo()
        cmd("view")
        local f=view.frame
        local function details(s)assert(f.details.text:find(s,1,true),s.." in "..f.details.text) end
        if mode=="57" then
            local previous=arg[6]=="57"
            local counter=app.ownCalls
            assert(view.snapshot and #view.snapshot.rows==9 and view.snapshot.computed==8)
            local byID,changed={},0
            for _,r in ipairs(view.snapshot.rows) do byID[r.entry.id]=r end
            for _,v in ipairs(previews) do
                view.selected=assert(byID[tonumber(v[3])])
                view.page=1
                for i,r in ipairs(view.snapshot.rows) do if view.selected==r then view.page=math.ceil(i/6) end end
                view.count=tonumber(v[4])
                view:draw("quantity")
                local o=view.last.order
                local function same(value,s)assert((value==nil and "?" or tostring(value))==s,s.." vs "..tostring(value))end
                same(o.sales[1].outputQuantity,v[5]);same(o.cost,v[6]);same(o.gross,v[7])
                local delta=0
                if not previous and o.gross then
                    local fee=math.floor(o.sales[1].saleUnit/20)*o.sales[1].outputQuantity
                    same(o.fee,tostring(fee))
                    assert(tonumber(v[8])==math.floor(o.gross/20))
                    delta=tonumber(v[8])-fee
                    if delta~=0 then changed=changed+1 end
                else same(o.fee,v[8]) end
                same(o.net and o.net-delta,v[9])
                assert((o.sales[1].saleStatus or "-")==v[10] and (o.materialStatus or "-")==v[11])
                for id,line in pairs(o.purchaseLines) do
                    local input=assert(v.inputs[id])
                    same(line.quantity,input[3]);same(line.shortage,input[4])
                    same(line.quote and line.quote.cost,input[5])
                    assert(input[2]==view.snapshot.data[id].key and (line.reason or "-")==input[6])
                end
            end
            print("5.7 LIVE 56 previews + inputs; different fee vs aggregate",changed)
            if previous then f:Hide();return end
            assert(counter==29 and changed==45)
            local e=view.selected.entry
            assert(e.id==23663 and view.count==1 and view.last.order.net==1017876)
            details("Lernstatus offen");details("Geldvergleich offen")
            local oldSkills,oldMoney,oldCount=C_TradeSkillUI,GetMoney,C_Item.GetItemCount
            local held,cash={},0
            C_TradeSkillUI={GetRecipeInfo=function(id)
                if id==23663 then return {recipeID=id,learned=true,craftable=false,disabled=false} end
                if id==22797 then return {recipeID=id,learned=false} end
                return {recipeID=1,learned=true}
            end}
            C_Item.GetItemCount=function(id,a,b,c,d)
                assert(a==false and b==false and c==false and d==false)
                return held[id]
            end
            GetMoney=function()return cash end
            local function event(key)assert(f.events[key]);f.scripts.OnEvent(f,key)end
            f.filters[5]:click()
            assert(f.rows[1].entry==byID[23663] and not f.rows[2].entry)
            assert(byID[22797].entry.learned==nil and byID[26279].entry.learned==nil)
            details("nicht herstellbar")
            C_TradeSkillUI.IsTradeSkillLinked=function()return true end
            assert(app.recipeKnowledge(23663)==nil)
            C_TradeSkillUI.IsTradeSkillLinked=nil
            for id in pairs(e.ingredients) do held[id]=0 end
            event("BAG_UPDATE_DELAYED")
            assert(view.last.shopping.cost==2782124);details("Fehlbetrag")
            held[14342]=3
            event("BAG_UPDATE_DELAYED")
            assert(view.last.shopping.cost==2782124-3*484700 and view.last.order.cost==2782124)
            assert(view.last.order.net==1017876 and view.last.shopping.lines[14342].need==2)
            cash=view.last.shopping.cost
            local before=calls
            event("PLAYER_MONEY");details("Gedeckt");assert(calls==before)
            for id,n in pairs(e.ingredients)do held[id]=n end
            event("BAG_UPDATE_DELAYED")
            assert(view.last.shopping.cost==0 and view.last.order.net==1017876)
            f.input:SetText("10");f.apply:click()
            assert(view.last.order.fee==1999990 and view.last.order.net==10140569)
            assert(view.last.shopping.lines[14342].need==45)
            f.input:SetText("100");f.apply:click()
            local shop=view.last.shopping
            assert(not shop.cost and not view.last.order.cost and not view.last.order.net)
            assert(shop.lines[14342].shortage==221 and shop.lines[14342].covered==274)
            details("500 benötigt, 274 gedeckt, 226 fehlen")
            details("54 Herstellungen");details("nur 274 = 14077g 98s 37k")
            assert(not f.details.text:find("14342/55/0/0"))
            f.expand:click();details("14342/55/0/0")
            held[14342]=226;event("BAG_UPDATE_DELAYED")
            assert(view.last.shopping.cost and not view.last.order.net and not view.last.order.cost)
            held[14342]=nil;event("BAG_UPDATE_DELAYED")
            assert(not view.last.shopping.cost and view.last.shopping.lines[14342].need==nil)
            f.filters[4]:click();details("Kaufmenge je ID offen")
            assert(not view.last.order.net)
            f:Hide()
            assert(not next(f.events))
            cmd("view")
            assert(view.state=="done" and view.cleanup=="complete" and counter==app.ownCalls)
            local actions=table.concat(CraftDejaForeverAHPhaseFiveTests[1],"\n")
            for _,action in ipairs({"open","quantity","filter","details","BAG_UPDATE_DELAYED","PLAYER_MONEY"}) do
                assert(actions:find("Bedienung | %d+ | "..action.." | "..counter.." | "..counter.." | 0"))
            end
            f:Hide()
            C_TradeSkillUI,GetMoney,C_Item.GetItemCount=oldSkills,oldMoney,oldCount
            print("MODEL 5.8 character, bags 0/partial/all/unknown, cash, fee, shortage, mixed, filters, UI delta 0, detached")
            return
        end
        assert(view.snapshot and #view.snapshot.rows==11 and view.snapshot.computed==10,f.empty.text)
        assert(view.state=="done" and view.cleanup=="complete" and f.context.text:find("10 berechnet"))
        assert(f.header.text:find("71427") and f.header.text:find("Forever/3/Normal/Horde"))
        assert(view.selected.entry.output==279247 and view.last.order.net==1388574)
        details("Lernstatus offen");details("Taschenbestand offen");f.expand:click();details("279247/");details("146g 14s 26k")
        f:Hide();cmd("view")
        assert(f==view.frame and calls==1)
        f.plus:click()
        assert(view.last.order.purchaseLines[16204].quantity==24 and view.last.order.sales[1].outputQuantity==2)
        f.minus:click()
        assert(view.count==1 and view.last.order.net==1388574)
        f.filters[4]:click()
        details("Kaufmenge je ID offen")
        assert(view.selected.entry.output==21341 and not view.last.order.gross and view.last.order.cost==222108)
        f.input:SetText("3");f.apply:click()
        details("Kaufmenge je ID offen")
        assert(view.last.order.purchaseLines[14256].quantity==36 and not view.last.order.net)
        f.filters[3]:click()
        assert(view.selected.entry.id==24901 and view.last.order.net==-721)
        details("-0g 07s 21k")
        f.filters[2]:click()
        f.next:click()
        assert(view.page==2 and f.rows[3].entry and not f.rows[4].shown)
        f.prev:click()
        f.rows[6]:click()
        assert(view.selected.entry.id==22797)
        local one=view.last.order.cost
        f.input:SetText("10");f.input.scripts.OnEnterPressed(f.input)
        local many=view.last.order
        assert(many.cost>10*one and many.purchaseLines[12360].quantity==60)
        local sum,steps=0,0
        for _,line in pairs(many.purchaseLines) do
            for _,tier in ipairs(line.auctionTiers) do
                sum=sum+tier.quantity*tier.unitCopper
                steps=steps+1
            end
        end
        assert(sum==many.cost and steps>5)
        f.input:SetText("100");f.apply:click()
        local large=view.last.order
        assert(not large.cost and not large.net and large.stockShortage>0)
        details("fehlen")
        local n=calls
        f.input:SetText("0");f.apply:click()
        assert(view.count==100 and calls==n)
        f:Hide();cmd("view")
        assert(calls==n)
        local elapsed,kib=(os.clock()-start)*1000,gcinfo()-heap
        collectgarbage("restart")
        print(("MODEL view + interactions %.1f ms / %.1f KiB GC paused, calls=%d, reopen=0, rerank=0, 22797 cost 1x=%d 10x=%d tiers=%d 100x short=%d"):format(
            elapsed,kib,calls,one,many.cost,steps,large.stockShortage))
        sim.side="Alliance";cmd("view");assert(not f.body.shown and calls==n)
        sim.side="Horde";sim.build="71346";cmd("view");assert(not f.body.shown)
        sim.build="71427";sim.player="Player-3-111";cmd("view");assert(not f.body.shown)
        sim.player=nil
        sim.wallTime=sim.wallTime+601;cmd("view")
        f.filters[1]:click()
        details("veraltet")
        assert(view.last.order.cost==nil and view.last.order.net==nil)
        f:Hide()
    end
    local ok,err=xpcall(run,debug.traceback)
    collectgarbage("restart")
    CreateFrame=create
    app.profit.rank,app.profit.order=rank,order
    assert(ok,err)
    assert(sim.sends==sends and sim.register==0 and sim.liveAlarms()==0)
    print("ok view "..(mode or "original 11 / filter / tiers / expiry / binding").." sends unchanged="..sends)
end
