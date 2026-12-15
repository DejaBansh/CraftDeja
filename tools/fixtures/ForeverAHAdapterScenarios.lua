-- SPDX-License-Identifier: MIT
return function(app,newAdapter,base,traces)
    local cases={}
    local function case(name,fn)cases[#cases+1]={name,fn}end
    local SEND="SendSearchQuery"
    local SENT="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT"
    local KEY="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
    local RESPONSE="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"
    local BROWSE="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED"
    local UPDATED="COMMODITY_SEARCH_RESULTS_UPDATED"
    local RECEIVED="COMMODITY_SEARCH_RESULTS_RECEIVED"
    local READY="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
    local VIEW="FOREVER_DETAIL_VIEW"
    local IDs={2840,2770,2589}

    local function setup(options)
        options=options or {}
        local c=base(options.count or 40)
        c.now,c.session,c.owner,c.frame=0,"ui-5","test-owner",0
        c.keys[2770].itemLevel,c.keys[2589].itemLevel=10,5
        local port={offline=true,state=c,clock=c,observer=c.env.observer,transport=options.endpoint or {},
            api=c.env.api,listen=c.env.listen,wall=c.env.wall,timer=c.env.timer}
        c.port,c.api=port,port.api
        local lastRead,maxRead=0,0
        port.timer=function(delay,job)
            return c.env.timer(delay,function()
                local before=lastRead
                job()
                maxRead=math.max(maxRead,lastRead-before)
            end)
        end
        local get=port.api.GetCommoditySearchResultInfo
        port.api.GetCommoditySearchResultInfo=function(...)
            lastRead=lastRead+1
            return get(...)
        end
        c.maxRead=function()return maxRead end
        c.api.HasFullBidResults=function()return c.bids end
        c.api.MakeItemKey=function(id)return app.nativeAHKeySnapshot(c.keys[id])end
        c.api.GetItemKeyInfo=function(key)
            if c.metaReady then
                return {itemID=key.itemID,battlePetSpeciesID=key.battlePetSpeciesID,
                    itemName="Fixture commodity",quality=1,iconFileID=133216,isPet=false,isCommodity=true,isEquipment=false}
            end
        end
        c.api.GetCommoditySearchResultsQuantity=function(id)
            local rows=c.data[id]
            if not rows then return 0 end
            return (#rows==40 and 7162 or #rows*2)
        end
        local function data(id)
            if c.data[id] then return end
            local rows={}
            for i=1,options.count or 40 do
                local quantity=(not options.count) and (i==40 and 181 or 179) or 2
                rows[i]={itemID=id,auctionID=id*1000+i,quantity=quantity,unitPrice=100+i,
                    numOwnerItems=0,containsOwnerItem=false,containsAccountItem=false,totalNumberOfOwners=1,owners={}}
            end
            c.data[id]=rows
        end
        local function deliver(name,arg,k,tag)
            if name==VIEW then c.detailKey=app.nativeAHKeySnapshot(arg) end
            if name==UPDATED then data(k.itemID) end
            if name==READY and not options.notReady and not traces[options.order or "b19"].readyGetterAt then
                c.ready=true
            end
            c.emit(name,arg,nil,tag)
        end
        port.send=function(k,tag)
            assert(c.event and c.outbound and c.env.observer.handler)
            local id=k.itemID
            c.sends[#c.sends+1]={id=id,at=c.now,tag=tag}
            local index=#c.sends
            local order=options.order or "b19"
            local trace=traces[order].trace
            local offset=options.delay and options.delay(index) or 0
            c.ready=false
            local deliveryTag=options.tagged and tag or nil
            if not options.sentAfter and not options.delayedSent then c.emit(SENT,nil,nil,deliveryTag) end
            local parameter=options.copiedHook and app.nativeAHKeySnapshot(k) or k
            c.outbound(SEND,parameter,deliveryTag)
            if options.delayedSent then c.env.timer(.025,function()c.emit(SENT,nil,nil,deliveryTag)end)
            elseif options.sentAfter then c.emit(SENT,nil,nil,deliveryTag) end
            if options.onSend then options.onSend(c,k,tag) end

            local function enqueue(at,name,kind)
                c.env.timer(at+offset,function()
                    c.frame=math.floor(at*1000+.5)
                    local arg=kind=="key" and app.nativeAHKeySnapshot(k) or kind=="id" and id or nil
                    local observed=deliveryTag
                    if options.onTrace then
                        local skip,nextTag=options.onTrace(c,k,tag,name,arg)
                        if skip then return end
                        observed=nextTag or observed
                    end
                    deliver(name,arg,k,observed)
                end)
            end
            for i=3,#trace do
                local line=trace[i]
                if not (options.permute and (line[2]==KEY or line[2]==RESPONSE or line[2]==BROWSE
                    or line[2]==RECEIVED or line[2]==UPDATED or line[2]==READY)) then
                    enqueue(line[1],line[2],line[3])
                end
            end
            local readyGetterAt=traces[order].readyGetterAt
            if readyGetterAt and not options.notReady then
                c.env.timer(readyGetterAt+offset,function()c.ready=true end)
            end
            if options.permute then
                enqueue(.083,UPDATED,"id");enqueue(.083,RESPONSE);enqueue(.083,KEY,"key")
                enqueue(.390,READY);enqueue(.391,RECEIVED);enqueue(.450,UPDATED,"id")
            elseif order=="b16" and not options.prefixOnly then
                -- The b.16 archive ends at BROWSE_UPDATED. This continuation is synthetic.
                enqueue(.379,RECEIVED);enqueue(.380,UPDATED,"id");enqueue(.700,READY)
            end
            return options.sendReturn
        end
        c.newQueue=function()c.queue=newAdapter(app,port);return c.queue end
        return c
    end
    local function start(c,ids)
        assert(c.newQueue().start(ids or {2840}))
        return c
    end
    local function check(c,state,sends,complete)
        c.advance(90)
        local r=assert(c.queue.result())
        assert(r.state==state,tostring(r.state).." vs "..state)
        assert(r.sends==sends and #c.sends==sends and r.completed==complete)
        assert(c.more==0 and not c.event and not c.outbound and not c.metadata and not c.env.observer.handler)
        assert(r.cleanupStatus=="complete")
        local oldReads=c.reads[2840] or 0
        c.advance(3600)
        if c.oldEvent then c.oldEvent(READY,nil,nil,"stale");c.oldOutbound(SEND,{}, "stale") end
        assert(#c.sends==sends and c.queue.status()==state and (c.reads[2840] or 0)==oldReads)
        for _,h in ipairs(c.timers) do assert(h.fired or h.cancelled) end
        return r
    end

    for _,order in ipairs({"b16","b19"}) do
        for _,after in ipairs({false,true}) do
            case(order.." live order, SENT after hook="..tostring(after),function()
                local c=start(setup({order=order,sentAfter=after}))
                local r=check(c,"done",1,1)
                local i=r.items[1]
                assert(i.dispatch.detailSeen and i.dispatch.passiveBrowse and i.report.requestKey=="2840/10/0/0")
                assert(i.report.count==40 and i.report.quantity==7162 and c.reads[2840]==80)
                assert(i.report.attribution=="unverified" and i.report.freshness=="unverified")
                if order=="b19" then
                    assert(i.report.signalAt<i.report.detailAt and i.report.detailAt<i.dispatch.viewAt)
                    assert(#i.attempt.compatibleUpdates==2)
                else assert(i.dispatch.viewAt<i.report.signalAt) end
            end)
        end
    end
    case("b.16 original prefix cannot authorize prices",function()
        local c=start(setup({order="b16",prefixOnly=true}))
        local r=check(c,"timeout",1,0)
        assert(r.items[1].dispatch.passiveBrowse and not c.reads[2840])
    end)
    case("synthetic UPDATED before RESPONSE and key, receipt later",function()
        local c=start(setup({permute=true}))
        local r=check(c,"done",1,1)
        assert(#r.items[1].attempt.compatibleUpdates==2)
    end)
    case("serial request tags and per-item full keys",function()
        local c=start(setup(),IDs)
        local r=check(c,"done",3,3)
        for i,id in ipairs(IDs) do
            assert(r.items[i].id==id and c.sends[i].tag==r.items[i].attemptID)
            if i>1 then assert(c.sends[i].tag~=c.sends[i-1].tag and c.sends[i].at>c.sends[i-1].at+4) end
        end
    end)
    case("400 ms quiet and 650 ms first-pair bound the observed two-update case",function()
        local c=start(setup())
        c.advance(2.732)
        assert(not c.reads[2840])
        check(c,"done",1,1)
    end)
    case("no key or UI may be inferred from Ready, response or matching ItemID",function()
        local c=start(setup({onTrace=function(_,_,_,name)return name==KEY or name==VIEW or name==BROWSE end}))
        check(c,"timeout",1,0)
        assert(not c.reads[2840])
    end)
    case("full rows alone do not prove UI context",function()
        local c=start(setup({onTrace=function(_,_,_,name)return name==VIEW end}))
        check(c,"unverified_transition",1,0)
    end)
    case("temporary partial cache stays diagnostic until another matching update",function()
        local c=start(setup({onTrace=function(o,k,tag,name)
            if name==KEY then o.partial=true end
            if name==READY then
                o.env.timer(.45,function()o.partial=false;o.emit(UPDATED,k.itemID,nil,tag)end)
            end
        end}))
        check(c,"done",1,1)
        assert(c.reads[2840]==80)
    end)
    for _,signal in ipairs({"RequestMoreBrowseResults","RequestMoreCommoditySearchResults","RequestMoreItemSearchResults",
        "SendBrowseQuery","SendSearchQuery","StartCommoditiesPurchase","PlaceBid","PostCommodity","CancelAuction","QueryBids"}) do
        for _,before in ipairs({true,false}) do
            case("foreign outbound "..signal.." before="..tostring(before),function()
                local c=setup({onTrace=function(o,k,_,name)
                    if not before and name==KEY then o.foreign(signal,app.nativeAHKeySnapshot(k)) end
                end})
                start(c)
                if before then c.foreign(signal,c.keys[2840]) end
                check(c,"foreign",before and 0 or 1,0)
            end)
        end
    end
    for _,signal in ipairs({"AUCTION_HOUSE_CLOSED","PLAYER_ENTERING_WORLD","BIDS_UPDATED","COMMODITY_PURCHASE_SUCCEEDED",
        "AUCTION_HOUSE_BROWSE_RESULTS_ADDED","AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED"}) do
        case("foreign event "..signal,function()
            local c=start(setup({onTrace=function(o,_,_,name)if name==KEY then o.emit(signal) end end}))
            check(c,"foreign",1,0)
        end)
    end
    for _,mode in ipairs({"frame","duplicate","payload","no response","no key","wrong key","wrong itemID","stale generation"}) do
        case("conflicting transport evidence "..mode,function()
            local c=start(setup({onTrace=function(o,k,tag,name,arg)
                if mode=="frame" and name==BROWSE then o.frame=o.frame+1 end
                if mode=="duplicate" and name==BROWSE then o.emit(BROWSE,nil,nil,tag) end
                if mode=="payload" and name==BROWSE then o.emit(BROWSE,k,nil,tag);return true end
                if mode=="no response" and name==RESPONSE then return true end
                if mode=="no key" and name==KEY then o.emit(KEY,nil,nil,tag);return true end
                if mode=="wrong key" and name==KEY then arg.itemSuffix=1 end
                if mode=="wrong itemID" and name==UPDATED then o.emit(UPDATED,2770,nil,tag);return true end
                if mode=="stale generation" and name==KEY then return false,"old-attempt" end
            end}))
            check(c,"foreign",1,0)
        end)
    end
    for _,field in ipairs({"owner","session","visit","clock","state"}) do
        case("changes to bound "..field.." abort during a row getter",function()
            local c=start(setup())
            c.onRead=function()
                if field=="clock" or field=="state" then c.port[field]={now=c.now}
                else c[field]="foreign context" end
            end
            check(c,"interrupted",1,0)
            assert(c.reads[2840]==1)
        end)
    end
    case("late previous generation cannot attach to second item",function()
        local c=start(setup({onTrace=function(o,k,_,name)
            if k.itemID==2770 and name==KEY then return false,o.sends[1].tag end
        end}),IDs)
        check(c,"foreign",2,1)
    end)
    case("post-hook identity alone cannot be forged by a copied argument",function()
        check(start(setup({copiedHook=true})),"foreign",1,0)
    end)
    case("send false cannot create a follow-up",function()
        check(start(setup({sendReturn=false}),IDs),"api_error",1,0)
    end)
    for _,mode in ipairs({"wrong id","not commodity","wrong type","warm cache","no bids","not ready"}) do
        case("preflight "..mode,function()
            local c=setup()
            if mode=="wrong id" then c.api.GetItemKeyInfo=function()return {itemID=2770,isCommodity=true}end
            elseif mode=="not commodity" then c.api.GetItemKeyInfo=function()return {itemID=2840,isCommodity=false}end
            elseif mode=="wrong type" then c.api.GetItemKeyInfo=function()return {itemID=2840,isCommodity=1}end
            elseif mode=="warm cache" then c.data[2840]={{}}
            elseif mode=="no bids" then c.api.HasFullBidResults=function()return false end
            else c.api.IsThrottledMessageSystemReady=function()return false end end
            c.newQueue().start({2840})
            check(c,({["warm cache"]="warm",["no bids"]="busy",["not ready"]="not_ready"})[mode] or "unavailable",0,0)
        end)
    end
    for _,mode in ipairs({"duplicate","price","quantity","ownership","change","partial","no ready","no bids","no search flag"}) do
        case("result guard "..mode,function()
            local c=setup({notReady=mode=="no ready",onTrace=function(o,_,_,name)
                if name==KEY and mode=="partial" then o.partial=true end
            end})
            if mode=="no bids" then c.api.HasFullBidResults=function()return c.queue.status()~="finalizing" end end
            if mode=="no search flag" then c.api.HasSearchResults=function()return false end end
            c.onRead=function(_,index,row)
                if mode=="duplicate" and index==2 then row.auctionID=row.auctionID-1
                elseif mode=="price" then row.unitPrice=0
                elseif mode=="quantity" then row.quantity=-1
                elseif mode=="ownership" then row.numOwnerItems=row.quantity+1
                elseif mode=="change" and c.reads[2840]>40 then row.unitPrice=row.unitPrice+1 end
            end
            start(c)
            local expected=({["partial"]="unstable",["no ready"]="unstable",["no bids"]="busy",
                ["no search flag"]="changed",change="changed"})[mode] or "invalid"
            check(c,expected,1,0)
        end)
    end

    for _,edge in ipairs({-.001,0,.001}) do
        case("metadata absolute boundary "..edge,function()
            local c=setup()
            local f=c.api.GetItemKeyInfo
            local first=true
            c.port.sampleTime=function()return 0 end
            c.api.GetItemKeyInfo=function(k)
                if first then first=false;c.now=2+edge end
                return f(k)
            end
            c.newQueue().start({2840})
            check(c,edge<0 and "done" or "metadata_unavailable",edge<0 and 1 or 0,edge<0 and 1 or 0)
        end)
        case("stability boundary after last getter "..edge,function()
            local c=setup()
            local qty=c.api.GetCommoditySearchResultsQuantity
            c.api.GetCommoditySearchResultsQuantity=function(id)
                if c.queue.status()=="finalizing" then c.now=2+.083+3+edge end
                return qty(id)
            end
            start(c)
            check(c,edge<0 and "done" or "unstable",1,edge<0 and 1 or 0)
        end)
        case("item boundary after last getter "..edge,function()
            local c=setup({delay=function()return 17 end})
            local qty=c.api.GetCommoditySearchResultsQuantity
            c.api.GetCommoditySearchResultsQuantity=function(id)
                if c.queue.status()=="finalizing" then c.now=20+edge end
                return qty(id)
            end
            start(c)
            check(c,edge<0 and "done" or "timeout",1,edge<0 and 1 or 0)
        end)
        case("queue boundary after third item getter "..edge,function()
            local c=setup({delay=function(i)return i==3 and 16.8 or 0 end})
            local timer=c.env.timer
            c.env.timer=function(delay,f)
                local h=timer(delay,f)
                if c.queue.status()=="transition" and #c.sends==2 then h.time=50.25 end
                return h
            end
            local qty=c.api.GetCommoditySearchResultsQuantity
            c.api.GetCommoditySearchResultsQuantity=function(id)
                if id==2589 and c.queue.status()=="finalizing" then c.now=70+edge end
                return qty(id)
            end
            start(c,IDs)
            local r=check(c,edge<0 and "done" or "timeout",3,edge<0 and 3 or 2)
            if edge>=0 then assert(r.log[#r.log].signal=="queue")end
        end)
    end
    case("no further row getters after simulated time crosses the deadline",function()
        local c=setup()
        c.onRead=function()c.now=20 end
        start(c)
        check(c,"timeout",1,0)
        assert(c.reads[2840]==1)
    end)
    case("no release after getter changes view without an event",function()
        local c=setup()
        local qty=c.api.GetCommoditySearchResultsQuantity
        c.api.GetCommoditySearchResultsQuantity=function(id)
            if c.queue.status()=="finalizing" then c.detailKey=c.keys[2770] end
            return qty(id)
        end
        check(start(c),"interrupted",1,0)
    end)
    case("2 s quiet, bounded two-pass work and no polling after success",function()
        local c=start(setup({count=128}),IDs)
        c.advance(1.999)
        assert(#c.sends==0)
        check(c,"done",3,3)
        for _,id in ipairs(IDs) do assert(c.reads[id]==256) end
        assert(c.maxRead()<=40)
    end)
    case("observer alive during detach watches MORE before commit",function()
        local c=setup()
        local listen=c.port.listen
        c.port.listen=function(enable,...)
            local ack=listen(enable,...)
            if not enable then c.foreign("RequestMoreCommoditySearchResults",2840) end
            return ack
        end
        check(start(c),"foreign",1,0)
    end)
    case("SENT can follow the post-hook in a later simulator callback",function()
        check(start(setup({delayedSent=true})),"done",1,1)
    end)
    for _,signal in ipairs({SENT,RESPONSE,RECEIVED,READY}) do
        case("unexpected payload on unkeyed "..signal,function()
            local c=setup({onSend=function(o,k,tag)if signal==SENT then o.emit(SENT,k,nil,tag) end end,
                onTrace=function(o,k,tag,name)
                    if signal==name then o.emit(name,k,nil,tag);return true end
                end})
            check(start(c),"foreign",1,0)
        end)
    end
    for _,mode in ipairs({"missing","regressing","non-finite","wrong binding"}) do
        case("clock "..mode.." before send",function()
            local c=setup()
            if mode=="missing" then
                c.port.clock=nil
                assert(not pcall(c.newQueue))
                assert(#c.timers==0 and #c.sends==0 and not c.event)
                return
            end
            if mode=="wrong binding" then
                start(c)
                c.port.clock={now=c.now}
                check(c,"interrupted",0,0)
                return
            end
            c.port.sampleTime=function()
                if c.now>=2 then return mode=="regressing" and -1 or math.huge end
                return c.now
            end
            check(start(c),"api_error",0,0)
        end)
    end
    case("authoritative clock can be supplied separately from transport state",function()
        local c=setup()
        local clock={now=0}
        c.port.clock=clock
        local samples=0
        c.port.sampleTime=function()
            samples=samples+1
            return clock.now
        end
        local advance=c.advance
        local timer=c.env.timer
        c.env.timer=function(delay,job)
            return timer(delay,function()clock.now=c.now;job()end)
        end
        c.advance=function(dt)advance(dt);clock.now=c.now end
        check(start(c),"done",1,1)
        assert(samples>0)
    end)
    case("deadline after dispatch cannot authorize a result or follow-up",function()
        local c=start(setup({onSend=function(o)o.now=20 end}),IDs)
        check(c,"timeout",1,0)
        assert(not c.reads[2840])
    end)
    case("failed physical detach quarantines the shared transport",function()
        local endpoint={}
        local c=setup({endpoint=endpoint})
        local listen=c.port.listen
        c.port.listen=function(enable,...)
            if enable then return listen(true,...) end
            return false
        end
        start(c)
        c.advance(90)
        local r=c.queue.result()
        assert(r.state=="api_error" and r.cleanupStatus=="failed" and r.completed==0 and r.sends==1)
        assert(c.event and not c.env.observer.handler)
        c.oldEvent(KEY,c.keys[2840])
        local other=setup({endpoint=endpoint})
        local ok,reason=other.newQueue().start({2840})
        assert(not ok and reason=="busy" and not other.event and #other.sends==0)
    end)
    case("registration failure and late callbacks cannot send",function()
        local c=setup()
        local listen=c.port.listen
        c.port.listen=function(enable,...)
            listen(enable,...)
            if enable then return false end
        end
        assert(not c.newQueue().start({2840}))
        check(c,"unavailable",0,0)
    end)
    case("deadline wins when an expensive row getter throws",function()
        local c=setup()
        c.onRead=function()c.now=20;error("test getter failure")end
        start(c)
        check(c,"timeout",1,0)
        assert(c.reads[2840]==1)
    end)
    case("deadline wins when simulated send throws after advancing time",function()
        local c=start(setup({onSend=function(o)o.now=20;error("test send exception")end}),IDs)
        check(c,"timeout",1,0)
        assert(not c.reads[2840])
    end)
    case("b.19 Ready notification precedes the independently positive getter",function()
        local c=start(setup())
        c.advance(2.400)
        assert(not c.ready and not c.reads[2840])
        c.advance(.063)
        assert(c.ready and not c.reads[2840])
        check(c,"done",1,1)
    end)
    case("untagged and locally tagged simulator deliveries share the same checks",function()
        local c=start(setup({tagged=true}),IDs)
        check(c,"done",3,3)
    end)
    for _,field in ipairs({"session","owner","visit","state","clock","observer","transport"}) do
        for _,valid in ipairs({false,true}) do
            case("F701 changed start binding "..field.." valid replacement="..tostring(valid),function()
                local c=setup()
                local q=c.newQueue()
                if field=="state" or field=="clock" or field=="observer" or field=="transport" then
                    c.port[field]=valid and {} or nil
                else c[field]=valid and "other-token" or nil end
                local ok,reason=q.start(IDs)
                assert(not ok and reason=="interrupted")
                local r=check(c,"interrupted",0,0)
                assert(#c.timers==0 and r.log[#r.log].signal=="start binding")
            end)
        end
    end
    for _,mode in ipairs({"wrong species","missing species","typed species","missing pet flag","contradictory pet flag",
        "missing item ID","missing display field","optional links nil","optional links given","optional link wrong type"}) do
        case("F702 metadata contract "..mode,function()
            local c=setup()
            local getter=c.api.GetItemKeyInfo
            c.api.GetItemKeyInfo=function(key)
                local info=getter(key)
                if mode=="wrong species" then info.battlePetSpeciesID=123
                elseif mode=="missing species" then info.battlePetSpeciesID=nil
                elseif mode=="typed species" then info.battlePetSpeciesID="0"
                elseif mode=="missing pet flag" then info.isPet=nil
                elseif mode=="contradictory pet flag" then info.isPet=true
                elseif mode=="missing item ID" then info.itemID=nil
                elseif mode=="missing display field" then info.iconFileID=nil
                elseif mode=="optional links given" then info.battlePetLink="optional";info.appearanceLink="optional"
                elseif mode=="optional link wrong type" then info.appearanceLink=7 end
                return info
            end
            c.newQueue().start({2840})
            local accepted=mode=="optional links nil" or mode=="optional links given"
            check(c,accepted and "done" or "unavailable",accepted and 1 or 0,accepted and 1 or 0)
        end)
    end
    for _,name in ipairs({"MakeItemKey","GetItemKeyInfo"}) do
        for _,limit in ipairs({2,20,70}) do
            for _,edge in ipairs({-.001,0,.001}) do
                case(("F703 %s throws at %d offset %g"):format(name,limit,edge),function()
                    local c=setup()
                    c.api[name]=function()c.now=limit+edge;error("offline metadata getter failure")end
                    c.newQueue().start({2840})
                    local expected=limit+edge>=20 and "timeout"
                        or limit+edge>=2 and "metadata_unavailable" or "api_error"
                    local r=check(c,expected,0,0)
                    local signal=limit+edge>=70 and "queue" or limit+edge>=20 and "item"
                        or limit+edge>=2 and "metadata" or name
                    assert(r.log[#r.log].signal==signal)
                    assert(r.getterFailure.check==name and r.getterFailure.error:find("offline metadata getter failure",1,true))
                end)
            end
        end
    end
    for _,edge in ipairs({-.001,0,.001}) do
        case("F703 cache getter throws near stability boundary "..edge,function()
            local c=setup()
            c.onRead=function()c.now=2+.083+3+edge;error("offline row failure")end
            local r=check(start(c),edge<0 and "api_error" or "unstable",1,0)
            assert(c.reads[2840]==1 and r.getterFailure.check=="GetCommoditySearchResultInfo")
            assert(r.getterFailure.error:find("offline row failure",1,true))
        end)
    end
    for _,event in ipairs({KEY,UPDATED,VIEW,"COMMODITY_SEARCH_RESULTS_ADDED","ITEM_SEARCH_RESULTS_ADDED"}) do
        case("F704 reject extra auction ID for "..event,function()
            local accept=event=="COMMODITY_SEARCH_RESULTS_ADDED" or event=="ITEM_SEARCH_RESULTS_ADDED"
            local c=setup({onTrace=function(o,k,tag,name,arg)
                if event=="COMMODITY_SEARCH_RESULTS_ADDED" and name==UPDATED then
                    o.emit(event,k.itemID,12345,tag);return true
                elseif event=="ITEM_SEARCH_RESULTS_ADDED" and name==KEY then
                    o.emit(event,arg,12345,tag);return true
                elseif not accept and name==event then
                    if event==VIEW then o.detailKey=app.nativeAHKeySnapshot(k) end
                    o.emit(event,arg,12345,tag);return true
                end
            end})
            local r=check(start(c),"foreign",1,0)
            assert(r.log[#r.log].signal==event)
        end)
    end
    for _,auctionID in ipairs({false,12345,"12345"}) do
        case("F704 optional ItemSearchResultsUpdated ID "..tostring(auctionID),function()
            local c=setup({onTrace=function(o,_,tag,name,arg)
                if name==KEY then o.emit("ITEM_SEARCH_RESULTS_UPDATED",arg,auctionID or nil,tag) end
            end})
            check(start(c),type(auctionID)=="string" and "foreign" or "done",1,type(auctionID)=="string" and 0 or 1)
        end)
    end
    case("F704 item update cannot replace the commodity signal",function()
        local c=setup({onTrace=function(o,k,tag,name)
            if name==UPDATED then o.emit("ITEM_SEARCH_RESULTS_UPDATED",k,12345,tag);return true end
        end})
        check(start(c),"timeout",1,0)
        assert(not c.reads[2840])
    end)
    case("F704 reject undeclared arguments after simulator generation",function()
        local c=setup({onTrace=function(o,_,tag,name,arg)
            if name==KEY then o.emit(name,arg,nil,tag,12345);return true end
        end})
        check(start(c),"foreign",1,0)
    end)
    case("F704 reject extra metadata arguments on the metadata inlet",function()
        local c=setup()
        c.metaReady=false
        start(c)
        c.metadata(2840,12345)
        check(c,"foreign",0,0)
    end)
    local itemAdded="ITEM_SEARCH_RESULTS_ADDED"
    local itemUpdated="ITEM_SEARCH_RESULTS_UPDATED"
    local commodityAdded="COMMODITY_SEARCH_RESULTS_ADDED"
    for _,phase in ipairs({"before full key","second read pass"}) do
        for _,detachAllowed in ipairs({true,false}) do
            case("F705 ADDED "..phase..", physical detach="..tostring(detachAllowed),function()
                local endpoint={}
                local observed=false
                local function emitAdded(c,key)
                    if observed then return end
                    observed=true
                    c.emit(itemAdded,key)
                    assert(c.queue.status()=="foreign")
                end
                local c=setup({endpoint=endpoint,onTrace=function(o,k,_,name)
                    if phase=="before full key" and name==KEY then emitAdded(o,k) end
                end})
                if phase=="second read pass" then
                    c.onRead=function(id)
                        if id==2840 and c.reads[id]==41 then emitAdded(c,c.keys[id]) end
                    end
                end
                local detachCount=0
                local listen=c.port.listen
                c.port.listen=function(enable,...)
                    if not enable then
                        detachCount=detachCount+1
                        if not detachAllowed then return false end
                    end
                    return listen(enable,...)
                end
                start(c,IDs)
                c.advance(90)
                local r=assert(c.queue.result())
                assert(observed and r.state=="foreign" and r.log[#r.log].signal==itemAdded)
                assert(r.terminal and r.completed==0 and r.remaining==3 and r.items[1].state=="invalid")
                assert(not r.items[1].report and not r.items[2] and #c.sends==1 and r.sends==1 and c.more==0)
                assert(detachCount==(detachAllowed and 1 or 2) and not c.env.observer.handler)
                assert(r.cleanupStatus==(detachAllowed and "complete" or "failed"))
                assert((c.event==nil)==detachAllowed)
                assert(#r.cleanupErrors==(detachAllowed and 0 or 1))
                if not detachAllowed then assert(r.cleanupErrors[1]=="listener") end
                local reads=phase=="second read pass" and 41 or nil
                local stale=assert(c.oldEvent or c.event)
                stale(KEY,c.keys[2840]);stale(READY);stale(itemAdded,c.keys[2840])
                c.advance(3600)
                assert(c.reads[2840]==reads and not c.reads[2770] and not c.reads[2589] and #c.sends==1)
                for _,h in ipairs(c.timers) do assert(h.fired or h.cancelled) end
                local contender=setup({endpoint=endpoint})
                local started,reason=contender.newQueue().start({2840})
                assert(not started and reason=="busy" and not contender.event and #contender.sends==0)
            end)
        end
    end
    for _,mismatch in ipairs({"key","generation","before dispatch"}) do
        case("F705 UPDATED with incompatible "..mismatch,function()
            local c=setup({onTrace=function(o,k,_,name)
                if name~=KEY or mismatch=="before dispatch" then return end
                if mismatch=="key" then
                    local other=app.nativeAHKeySnapshot(k)
                    other.itemLevel=other.itemLevel+1
                    o.emit(itemUpdated,other,12345)
                else
                    o.emit(itemUpdated,k,12345,"stale-generation")
                end
            end})
            start(c)
            if mismatch=="before dispatch" then c.emit(itemUpdated,c.keys[2840],12345) end
            check(c,"foreign",mismatch=="before dispatch" and 0 or 1,0)
        end)
    end
    case("F705 commodity ADDED is separate from the single-auction cache",function()
        local c=setup({onTrace=function(o,k,_,name)
            if name==KEY then o.emit(commodityAdded,k.itemID) end
        end})
        check(start(c),"done",1,1)
    end)
    return cases,setup
end