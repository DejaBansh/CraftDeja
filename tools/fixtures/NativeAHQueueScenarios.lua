-- SPDX-License-Identifier: MIT
-- Shared deterministic replay for Lua 5.1 and Windows WoWLua's isolated bundle test.
local IDs={2840,2770,2589}
local META="ITEM_KEY_ITEM_INFO_RECEIVED"
local SENT="AUCTION_HOUSE_THROTTLED_MESSAGE_SENT"
local RESPONSE="AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED"
local RECEIPT="COMMODITY_SEARCH_RESULTS_RECEIVED"
local KEY="AUCTION_HOUSE_NEW_RESULTS_RECEIVED"
local UPDATED="COMMODITY_SEARCH_RESULTS_UPDATED"
local ADDED="COMMODITY_SEARCH_RESULTS_ADDED"
local READY="AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local function itemKey(id,level)
    return {itemID=id,itemLevel=level or (id==2840 and 10 or 1),itemSuffix=0,battlePetSpeciesID=0}
end

local function fixture(app,queueFactory,liveRows,options)
    options=options or {}
    local c={now=96951.398,ready=true,visit=1,timers={},sends={},reads={},data={},more=0,
        metaReady=true,open=true,bids=true,store=true,keys={}}
    for _,id in ipairs(IDs) do c.keys[id]=itemKey(id) end
    function c.setLevel(level)c.keys[2840]=itemKey(2840,level)end
    local env={transport=options.endpoint or {},sendState=c,observer={}}
    c.env=env
    local observer=env.observer
    function env.now()if c.throwClock then error("clock") end;return c.now end
    function env.wall()return 1796492909+math.floor(c.now-96951.398) end
    function env.context()return c.visit end
    function env.blocked(_,before)
        if c.guard then c.guard() end
        if not c.open or c.purchase or c.combat or (before and not c.bids) then return "busy" end
    end
    function env.preflight()if not c.store then return "unavailable" end end
    function env.listen(on,event,outbound,metadata)
        if not on then
            c.event,c.outbound,c.metadata=nil,nil,nil
            if c.throwUnregister then error("unsubscribe") end
        else
            c.event,c.outbound,c.metadata=event,outbound,metadata
            c.oldEvent,c.oldOutbound,c.oldMetadata=event,outbound,metadata
            if c.duringListen then c.duringListen() end
            return c.listenOK~=false
        end
    end
    function c.emit(event,...)
        local ingress=rawget(observer,"handler")
        local handler=c.event or (ingress and ingress.event)
        if handler then handler(event,...) end
    end
    function c.foreign(name,key)
        local ingress=rawget(observer,"handler")
        local handler=c.outbound or (ingress and ingress.outbound)
        if handler then handler(name,key) end
    end
    local timerSerial=0
    function env.timer(delay,callback)
        if c.throwTimer then error("timer") end
        timerSerial=timerSerial+1
        local timer={time=c.now+delay,seq=timerSerial,callback=callback}
        function timer:Cancel()self.cancelled=true;if c.throwCancel then error("cancel") end end
        c.timers[#c.timers+1]=timer
        if c.syncTimer then callback() end
        return timer
    end
    function c.advance(delta)
        local target=c.now+delta
        local executed=0
        while true do
            local best
            for _,timer in ipairs(c.timers) do
                if not timer.cancelled and not timer.fired and timer.time<=target and
                    (not best or timer.time<best.time or (timer.time==best.time and timer.seq<best.seq)) then best=timer end
            end
            if not best then break end
            c.now=math.max(c.now,best.time)
            best.fired=true
            best.callback()
            executed=executed+1;assert(executed<1000,"unbounded timers")
        end
        c.now=math.max(c.now,target)
    end
    function env.makeKey(id)
        if c.badKey==id then return itemKey(65199) end
        return app.nativeAHKeySnapshot(c.keys[id])
    end
    function env.isCommodity(k)
        if c.metaArgument then c.metaArgument(k) end
        if not c.metaReady then return nil end
        return true
    end
    local function rowsFor(id)
        if options.live and id==2840 then return liveRows end
        local rows={}
        for i=1,options.count or 46 do
            rows[i]={itemID=id,auctionID=id*1000+i,quantity=2,unitPrice=100+i,
                numOwnerItems=0,containsOwnerItem=false,containsAccountItem=false,totalNumberOfOwners=1,owners={}}
        end
        return rows
    end
    local api={}
    env.api=api
    api.IsThrottledMessageSystemReady=function()return c.ready end
    api.HasSearchResults=function(k)return c.data[k.itemID]~=nil end
    api.HasFullCommoditySearchResults=function(id)return c.data[id]~=nil and not c.partial end
    api.GetNumCommoditySearchResults=function(id)return c.data[id] and #c.data[id] or 0 end
    api.GetCommoditySearchResultsQuantity=function(id)
        local data=c.data[id]
        return data and data==liveRows and 7825 or data and #data*2 or 0
    end
    api.GetCommoditySearchResultInfo=function(id,index)
        local row=c.data[id][index]
        c.reads[id]=(c.reads[id] or 0)+1
        if c.onRead then row=c.onRead(id,index,row) or row end
        return row
    end
    function env.send(k)
        local id=k.itemID
        c.sends[#c.sends+1]={id=id,at=c.now}
        c.emit(SENT)
        if c.sendFailure==id then error("native send failed") end
        if c.mutateSend then k.itemID=65199 end
        c.foreign("SendSearchQuery",k)
        if options.manual or options.timeout==id then return end
        c.ready=false
        local lag=options.live and 0.258 or 0.134
        env.timer(lag,function()
            c.data[id]=rowsFor(id)
            c.emit(KEY,itemKey(id))
            if not options.noResponse then c.emit(RESPONSE) end
            c.emit(RECEIPT)
            c.emit(UPDATED,id)
            c.ready=true
            c.emit(READY)
        end)
        if not options.live then
            env.timer(lag+0.371,function()c.emit(UPDATED,id) end)
        end
    end
    c.queue=queueFactory(app,env)
    return c
end

return function(app,queueFactory,liveRows)
    local cases={}
    local function case(name,fn)cases[#cases+1]={name,fn} end
    local function setup(opts)return fixture(app,queueFactory,liveRows,opts) end
    local function endState(c,code,sends)
        local r=assert(c.queue.result())
        assert(r.state==code,r.state.." vs "..code)
        assert(r.sends==sends and #c.sends==sends and c.more==0)
        assert(not c.event and not c.outbound and not c.metadata and not c.env.observer.handler)
        assert(r.cleanupStatus=="complete" or r.cleanupStatus=="failed")
        for _,t in ipairs(c.timers) do t.callback() end
        if c.oldEvent then c.oldEvent(READY) end
        if c.oldMetadata then c.oldMetadata(2840) end
        assert(not c.queue.start(IDs) and #c.sends==sends and c.queue.status()==code)
        return r
    end

    case("real Alpha.10 49 tiers and three sequential validations",function()
        local c=setup({live=true});assert(c.queue.start(IDs));c.advance(30)
        local r=endState(c,"done",3)
        assert(#r.items==3 and r.items[1].report.quantity==7825 and #r.items[1].report.sample==49)
        assert(c.reads[2840]==98 and c.reads[2770]==92 and c.reads[2589]==92)
        for i,id in ipairs(IDs) do
            assert(r.items[i].id==id and r.items[i].report.itemID==id and r.items[i].attemptID==r.id.."/"..i)
            assert(r.items[i].report.attribution=="unverified" and r.items[i].report.freshness=="unverified")
            if i>1 then assert(c.sends[i].at-c.sends[i-1].at>4) end
        end
        r.items[1].report.sample[1].quantity=999
        assert(c.queue.result().items[1].report.sample[1].quantity==50)
    end)
    case("Alpha.7 timing with two compatible commodity updates",function()
        local c=setup();assert(c.queue.start(IDs));c.advance(30)
        local r=endState(c,"done",3)
        for _,item in ipairs(r.items) do
            assert(item.attempt.cacheUpdates==2 and #item.attempt.compatibleUpdates==2 and item.attempt.localReads==1)
        end
    end)
    for index,id in ipairs(IDs) do
        case("terminal timeout at item "..index,function()
            local c=setup({timeout=id});assert(c.queue.start(IDs));c.advance(75)
            local r=endState(c,"timeout",index)
            assert(#r.items==index and not r.items[index].report)
        end)
    end
    case("delayed metadata, wrong signal ignored and no extra send",function()
        local c=setup({live=true});c.metaReady=false;c.setLevel(0)
        assert(c.queue.start({2840}));assert(c.queue.status()=="metadata" and #c.sends==0)
        c.metadata(2770);c.advance(0.5);assert(c.queue.status()=="metadata")
        c.metaReady=true;c.setLevel(10);c.metadata(2840);c.metadata(2840);c.advance(10)
        endState(c,"done",1)
    end)
    case("missing metadata stalls only to the limit",function()
        local c=setup();c.metaReady=false;assert(c.queue.start(IDs));c.advance(2.01)
        endState(c,"metadata_unavailable",0)
    end)
    case("same metadata signal cannot cause repeated reads",function()
        local c=setup();local metadata=c.env.isCommodity;local n=0
        c.env.isCommodity=function(k)n=n+1;return metadata(k)end
        c.metaReady=false;assert(c.queue.start(IDs))
        for _=1,500 do c.metadata(2840) end
        assert(n==2);c.advance(3);endState(c,"metadata_unavailable",0)
    end)
    case("warm first cache and warm second cache are separate refusals",function()
        local c=setup();c.data[2840]={};assert(not c.queue.start(IDs));endState(c,"warm",0)
        c=setup();c.data[2770]={};assert(c.queue.start(IDs));c.advance(15)
        local r=endState(c,"warm",1)
        assert(r.items[1].report.itemID==2840 and not r.items[2].report)
    end)
    case("malformed ItemKey or changed normalized key before send",function()
        local c=setup();c.badKey=2840;assert(not c.queue.start(IDs));endState(c,"invalid",0)
        c=setup();assert(c.queue.start(IDs));c.setLevel(11);c.advance(4);endState(c,"unavailable",0)
    end)
    case("empty transport proof cannot authorize the next send",function()
        local c=setup({live=true,noResponse=true});assert(c.queue.start(IDs));c.advance(10)
        local r=endState(c,"foreign",1)
        assert(not r.items[1].report and r.log[#r.log].signal==RECEIPT)
    end)
    for _,early in ipairs({RESPONSE,RECEIPT,UPDATED}) do
        case("out-of-order result cluster: "..early,function()
            local c=setup({manual=true});assert(c.queue.start(IDs));c.advance(2.1)
            if early~=RESPONSE then c.emit(KEY,itemKey(2840)) end
            c.emit(early,early==UPDATED and 2840 or nil)
            local r=endState(c,"foreign",1)
            assert(not r.items[1].report and r.log[#r.log].signal==early)
        end)
    end
    case("persistent not ready blocks transition despite old events",function()
        local c=setup({live=true});assert(c.queue.start(IDs));c.advance(3.1)
        assert(c.queue.status()=="transition")
        c.ready=false;c.emit(READY);c.advance(4);endState(c,"not_ready",1)
    end)
    for index=1,2 do
        for _,kind in ipairs({KEY,UPDATED,RECEIPT}) do
            case("late "..kind.." from previous item "..index,function()
                local c=setup({live=true,timeout=IDs[index+1]})
                assert(c.queue.start(IDs))
                -- Finish each stable child and wait its full inter-item quiet interval.
                c.advance(index==1 and 7.5 or 12.5)
                assert(#c.sends==index+1)
                if kind==KEY then c.emit(kind,itemKey(IDs[index]))
                elseif kind==UPDATED then c.emit(kind,IDs[index])
                else c.emit(kind) end
                local r=endState(c,"foreign",index+1)
                assert(not r.items[index+1].report and r.items[index].report.itemID==IDs[index])
            end)
        end
    end
    for _,state in ipairs({"preparing","metadata","quiet","sending","observing","stabilizing","reading","transition"}) do
        case("foreign original during "..state,function()
            local c=setup({live=true,manual=state=="observing"})
            local sends=(state=="preparing" or state=="metadata" or state=="quiet") and 0 or 1
            if state=="preparing" then c.duringListen=function()c.foreign("QueryOwnedAuctions")end end
            if state=="metadata" then c.metaReady=false end
            if state=="sending" then
                local send=c.env.send
                c.env.send=function(k)send(k);c.foreign("QueryOwnedAuctions")end
            end
            if state=="reading" then c.onRead=function()c.foreign("RequestMoreCommoditySearchResults")end end
            c.queue.start(IDs)
            if state=="quiet" or state=="metadata" then assert(c.queue.status()==state);c.foreign("QueryBids")
            elseif state=="observing" or state=="stabilizing" or state=="transition" then
                local offsets={observing=2.1,stabilizing=2.4,transition=3.1}
                c.advance(offsets[state]);assert(c.queue.status()==state)
                c.foreign(state=="transition" and "RequestMoreBrowseResults" or "StartCommoditiesPurchase")
            else c.advance(4) end
            endState(c,"foreign",sends)
        end)
    end
    for _,event in ipairs({"AUCTION_HOUSE_CLOSED","PLAYER_REGEN_DISABLED","AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED","BIDS_UPDATED"}) do
        case("terminal conflict "..event,function()
            local c=setup({manual=true});assert(c.queue.start(IDs));c.advance(2.1);c.emit(event)
            endState(c,"foreign",1)
        end)
    end
    for _,activity in ipairs({"outbound","result"}) do
        case("reentrant foreign activity during diagnostic completion: "..activity,function()
            local c=setup({live=true})
            local wall=c.env.wall
            c.env.wall=function()
                if c.queue.progress().childState=="done" then
                    if activity=="outbound" then c.foreign("RequestMoreCommoditySearchResults",2840)
                    else c.emit(UPDATED,2840) end
                end
                return wall()
            end
            assert(c.queue.start(IDs));c.advance(16)
            local r=endState(c,"foreign",1)
            assert(not r.items[1].report)
        end)
    end
    case("malformed stored report or changed cache cannot advance",function()
        local c=setup({live=true});assert(c.queue.start(IDs));c.store=false;c.advance(4);endState(c,"unavailable",0)
        c=setup({live=true});assert(c.queue.start(IDs));c.advance(2.4);c.store=false;c.advance(2);endState(c,"api_error",1)
        c=setup()
        c.onRead=function(_,index,row)
            if c.reads[2840]==47 and index==1 then row.unitPrice=row.unitPrice+1 end
            return row
        end
        assert(c.queue.start(IDs));c.advance(10);endState(c,"changed",1)
    end)
    case("send exception or argument mutation consumes only one simulated attempt",function()
        local c=setup();c.sendFailure=2770;assert(c.queue.start(IDs));c.advance(20);endState(c,"api_error",2)
        c=setup();c.mutateSend=true;assert(c.queue.start(IDs));c.advance(10);endState(c,"identity_mismatch",1)
    end)
    case("duplicate starts and excessive, sparse or duplicate targets rejected",function()
        local c=setup();assert(not c.queue.start({2840,2770,2589,1}));assert(not c.queue.start({2840,2840}))
        assert(not c.queue.start({[1]=2840,[3]=2589}));assert(not c.queue.start({{id=2840},2770}))
        assert(c.queue.start(IDs));assert(not c.queue.start({1}));c.advance(30);endState(c,"done",3)
    end)
    case("manual stop and a dropped timer cannot reactivate",function()
        local c=setup();assert(c.queue.start(IDs));c.advance(3.2);c.queue.stop()
        endState(c,"stopped",1)
    end)
    case("visit switch or pending bid before next item",function()
        for _,visit in ipairs({true,false}) do
            local c=setup({live=true});assert(c.queue.start(IDs));c.advance(3.1)
            if visit then c.visit=2 else c.bids=false end
            c.advance(4);endState(c,visit and "interrupted" or "busy",1)
        end
    end)
    case("deadline precedes late clock callbacks and all following sends",function()
        local c=setup({manual=true});assert(c.queue.start(IDs));c.now=c.now+70
        c.emit(READY);endState(c,"timeout",0)
    end)
    case("event storm capped and no continuation",function()
        local c=setup({manual=true});assert(c.queue.start(IDs));c.advance(2.1)
        c.emit(KEY,itemKey(2840));c.emit(RESPONSE);c.emit(RECEIPT)
        for _=1,10000 do c.emit(ADDED,2840) end
        local r=endState(c,"unstable",1)
        assert(r.items[1].attempt.cacheUpdates==9 and #r.items[1].attempt.compatibleUpdates==8 and not c.reads[2840])
    end)
    case("timer failures, listener rejection and synchronous timer creation",function()
        local c=setup();c.throwTimer=true;assert(not c.queue.start(IDs));endState(c,"api_error",0)
        c=setup();c.listenOK=false;assert(not c.queue.start(IDs));endState(c,"unavailable",0)
        c=setup();c.syncTimer=true;assert(not c.queue.start(IDs));endState(c,"api_error",0)
    end)
    case("reentrant clock cannot start twice and teardown faults stay terminal",function()
        local c=setup()
        local now=c.env.now
        c.env.now=function()assert(not c.queue.start({1}));return now()end
        assert(c.queue.start(IDs));c.throwCancel=true;c.throwUnregister=true
        c.queue.stop()
        local r=endState(c,"stopped",0);assert(#r.cleanupErrors>=2)
    end)

    local initialCallbacks={
        "listen","now","context","timer","wall","blocked","preflight","makeKey","isCommodity",
        "IsThrottledMessageSystemReady","HasSearchResults","GetNumCommoditySearchResults",
        "GetCommoditySearchResultsQuantity","HasFullCommoditySearchResults",
    }
    for _,field in ipairs(initialCallbacks) do
        case("Q111 stop during initial "..field,function()
            local c=setup()
            local target=c.env[field] and c.env or c.env.api
            local old=assert(target[field])
            target[field]=function(...)
                if field~="listen" or (...)==true then
                    assert(c.queue.status()~="idle")
                    assert(not c.queue.start(IDs))
                    c.queue.stop();c.queue.stop()
                end
                return old(...)
            end
            assert(not c.queue.start(IDs));c.advance(80)
            local r=endState(c,"stopped",0)
            assert(r.id and r.items[1].start.sent==false and r.reservations==0)
            assert(r.items[1].dispatch.phase=="planned")
        end)
    end
    case("Q111 foreign original during the first clock callback",function()
        local c=setup()
        local now=c.env.now
        c.env.now=function()
            c.env.now=now
            assert(c.outbound and c.event)
            c.foreign("QueryOwnedAuctions")
            return now()
        end
        assert(not c.queue.start(IDs));c.advance(80)
        local r=endState(c,"foreign",0)
        assert(r.log[#r.log].signal=="QueryOwnedAuctions")
    end)
    for _,getter in ipairs({"makeKey","isCommodity","wall"}) do
        for _,excess in ipairs({0,0.25}) do
            case(("Q112 %s consumes its absolute budget at +%.2f"):format(getter,excess),function()
                local c=setup()
                local get=c.env[getter]
                local limit=getter=="wall" and 20 or 2
                c.env[getter]=function(...)
                    c.env[getter]=get
                    c.now=c.now+limit+excess
                    return get(...)
                end
                assert(not c.queue.start(IDs))
                local r=endState(c,getter=="wall" and "timeout" or "metadata_unavailable",0)
                assert(r.items[1].start.sent==false and r.reservations==0)
            end)
        end
    end
    local function atAuthorization(c,index,action)
        local now=c.env.now
        c.env.now=function(phase)
            if phase=="authorizeSend" and #c.sends==index-1 then
                action(c)
            end
            return now()
        end
    end
    local gates={
        {"item deadline","timeout",1,function(c)c.now=96951.398+20 end},
        {"queue deadline","timeout",3,function(c)c.now=96951.398+70 end},
        {"clock backwards","api_error",1,function(c)c.now=c.now-1 end},
        {"clock non-finite","api_error",1,function(c)c.env.now=function()return math.huge end;c.now=math.huge end},
        {"clock exception","api_error",1,function()error("clock callback failed")end},
        {"storage damaged","unavailable",1,function(c)c.store=false end},
        {"context changed","interrupted",1,function(c)c.visit=2 end},
        {"Ready lost","not_ready",1,function(c)c.ready=false end},
        {"bids pending","busy",1,function(c)c.bids=false end},
        {"purchase pending","busy",1,function(c)c.purchase={} end},
        {"battle started","busy",1,function(c)c.combat=true end},
        {"AH closed","busy",1,function(c)c.open=false end},
        {"cache warmed","warm",1,function(c)c.data[2840]={} end},
        {"key changed","unavailable",1,function(c)c.setLevel(11)end},
        {"metadata invalidated","unavailable",1,function(c)c.metaReady=false end},
        {"manual stop","stopped",1,function(c)c.queue.stop();c.queue.stop() end},
        {"reentrant Ready","api_error",1,function(c)c.emit(READY) end},
        {"foreign Blizzard MORE","foreign",2,function(c)c.foreign("RequestMoreCommoditySearchResults",2840) end},
    }
    for _,spec in ipairs(gates) do
        case("Q113 final gate: "..spec[1],function()
            local c=setup({live=true});local index=spec[3]
            atAuthorization(c,index,spec[4]);assert(c.queue.start(IDs));c.advance(75)
            local r=endState(c,spec[2],index-1)
            local item=r.items[index]
            assert(r.reservations==index-1 and item.start.sent==false and item.dispatch.phase=="planned")
            assert(not item.report and (not item.attempt or not item.attempt.sent))
            for i=1,index-1 do
                local previous=r.items[i]
                assert(previous.report.itemID==IDs[i] and previous.dispatch.reportValidated)
            end
        end)
    end
    case("Q113 stop inside the send, after its entry and matching observation",function()
        local c=setup({manual=true})
        local send=c.env.send
        c.env.send=function(k)send(k);c.queue.stop()end
        assert(c.queue.start(IDs));c.advance(75)
        local r=endState(c,"stopped",1)
        local item=r.items[1]
        assert(r.reservations==1 and item.dispatch.entered and item.dispatch.observedKey=="2840/10/0/0")
        assert(item.dispatch.returned==true and item.attempt.sent.code=="sent" and not item.report)
    end)
    for _,throws in ipairs({false,true}) do
        case("Q113 entered without native observation, throws="..tostring(throws),function()
            local c=setup()
            c.env.send=function()if throws then error("injected send error")end end
            assert(c.queue.start(IDs));c.advance(75)
            local r=c.queue.result();local item=r.items[1]
            assert(r.state==(throws and "api_error" or "identity_mismatch") and r.reservations==1 and r.sends==1)
            assert(item.dispatch.phase==(throws and "failed" or "unconfirmed") and item.dispatch.entered)
            assert(item.dispatch.returned==not throws and item.dispatch.observedKey==nil and not item.report)
            assert(item.attempt.sent.code=="sent" and #c.sends==0 and not c.event)
        end)
    end
    case("Q113 post-entry deadline does not erase the actual call",function()
        local c=setup({manual=true})
        local send=c.env.send
        c.env.send=function(k)send(k);c.now=c.now+21 end
        assert(c.queue.start(IDs));c.advance(75)
        local r=endState(c,"timeout",1);local item=r.items[1]
        assert(item.dispatch.entered and item.dispatch.returned and item.attempt.sent.code=="sent" and not item.report)
    end)
    case("Q111 stop in the next item's preparation preserves its predecessor",function()
        local c=setup({live=true})
        local wall=c.env.wall
        c.env.wall=function()
            if #c.sends==1 and c.queue.status()=="preparing" then c.queue.stop() end
            return wall()
        end
        assert(c.queue.start(IDs));c.advance(75)
        local r=endState(c,"stopped",1)
        assert(r.items[1].report.itemID==2840 and r.items[2].id==2770 and r.items[2].start.sent==false)
    end)
    case("shared offline transport cannot overlap or reopen after an uncertain send",function()
        local endpoint={}
        local a,b,c=setup({manual=true,endpoint=endpoint}),setup({endpoint=endpoint}),setup({endpoint=endpoint})
        local send=a.env.send
        a.env.send=function(k)
            assert(not b.queue.start({2770}))
            send(k)
        end
        assert(a.queue.start({2840}));a.advance(3)
        endState(b,"busy",0)
        a.queue.stop();endState(a,"stopped",1)
        assert(not c.queue.start({2589}));endState(c,"busy",0)
    end)
    case("shared offline transport releases a proven complete run",function()
        local endpoint={}
        local a,b=setup({live=true,endpoint=endpoint}),setup({live=true,endpoint=endpoint})
        assert(a.queue.start({2840}));a.advance(8);endState(a,"done",1)
        assert(b.queue.start({2770}));b.advance(8);endState(b,"done",1)
    end)

    case("malformed external data cannot enter terminal diagnostics",function()
        local circular={}
        circular[1]=circular
        local c=setup()
        c.env.preflight=function()return circular,circular end
        assert(not c.queue.start(IDs));endState(c,"api_error",0)
        c=setup();assert(c.queue.start(IDs));c.emit(circular)
        endState(c,"foreign",0)
        c=setup();c.visit=circular;assert(not c.queue.start(IDs));endState(c,"interrupted",0)
    end)
    case("observed non-target identity is recorded without becoming a result",function()
        local c=setup();c.mutateSend=true;assert(c.queue.start(IDs));c.advance(75)
        local r=endState(c,"identity_mismatch",1)
        local d=r.items[1].dispatch
        assert(d.observed and d.observedKey=="65199/10/0/0" and d.phase=="unconfirmed" and not r.items[1].report)
    end)

    local function verifyArchive(c,r,completed)
        local p=c.queue.progress()
        assert(p.terminal and p.state==r.state and p.queueID==r.id and r.terminal)
        assert(r.completed==completed and p.completed==completed and p.total==r.total
            and p.remaining==r.total-completed and r.remaining==p.remaining)
        for i,item in ipairs(r.items) do
            local proof=item.completion
            assert(item.queueID==r.id and item.position==i and item.id==IDs[i])
            assert(item.attemptID==r.id.."/"..i and item.start.attemptID==item.attemptID)
            if i<=completed then
                assert(item.state=="valid" and proof.decision=="accepted"
                    and proof.childEndedAt==item.attempt.ended.at and proof.childEndedAt<=proof.at
                    and proof.at<proof.itemDeadline and proof.at<proof.queueDeadline)
                assert(item.report.itemID==item.id and item.report.attemptID==item.attemptID
                    and item.dispatch.reportValidated and item.dispatch.at==item.attempt.sent.at)
            else
                assert(item.state=="invalid" and proof.decision=="rejected" and proof.at==nil and not item.report
                    and not item.dispatch.reportValidated)
            end
        end
        assert((r.state=="done")== (completed==r.total))
        assert((r.at~=nil)==(r.state=="done"))
    end
    for _,scenario in ipairs({{18,1,"item"},{75,1,"queue"},{75,2,"queue"}}) do
        case("Q121 Astra stale return +"..scenario[1].." with "..scenario[2].." selected",function()
            local c=setup({live=true})
            local now,n=c.env.now,0
            c.env.now=function(...)
                local sampled=now(...)
                if c.queue.progress().childState=="done" then
                    n=n+1
                    if n==2 then c.now=c.now+scenario[1] end
                end
                return sampled
            end
            local selection=scenario[2]==1 and {2840} or {2840,2770}
            local started=c.now
            assert(c.queue.start(selection));c.advance(10)
            assert(n==2 and math.abs(c.now-started-(2.908+scenario[1]))<0.002)
            local r=endState(c,"timeout",1)
            assert(r.log[#r.log].signal==scenario[3] and r.items[1].attempt.ended.code=="done")
            verifyArchive(c,r,0)
        end)
    end
    for index=1,3 do
        for _,offset in ipairs({-0.001,0,0.001}) do
            case(("Q121 item %d finishes at deadline %+0.3f"):format(index,offset),function()
                local c=setup({live=true})
                local started
                local wall,now,timer=c.env.wall,c.env.now,c.env.timer
                -- Delay the first pair for the selected item. At its 20-s boundary the
                -- independent 3-s stability window must still be open.
                c.env.timer=function(delay,callback)
                    if c.queue.status()=="sending" and #c.sends==index and delay==0.258 then delay=17 end
                    return timer(delay,callback)
                end
                c.env.wall=function()
                    local p=c.queue.progress()
                    if p.itemID==IDs[index] and not started then started=c.now end
                    return wall()
                end
                c.env.now=function(phase)
                    local sample=now()
                    if phase=="completeItem" and #c.sends==index then c.now=started+20+offset end
                    return sample
                end
                assert(c.queue.start(IDs));c.advance(80)
                local good=offset<0
                local r=endState(c,good and "done" or "timeout",good and 3 or index)
                verifyArchive(c,r,good and 3 or index-1)
            end)
        end
    end
    for index=1,3 do
        for _,fault in ipairs({"stop","foreign","exception","backward","NaN","invalid-clock-port","storage","visit"}) do
            case(("completion of item %d: %s"):format(index,fault),function()
                local c=setup({live=true})
                local now,hit=c.env.now,false
                c.env.now=function(phase)
                    if phase=="completeItem" and #c.sends==index then
                        hit=true
                        local p=c.queue.progress()
                        assert(p.state=="finalizing" and p.childState=="done" and p.completed==index-1)
                        assert(not c.queue.result() and p.itemID==IDs[index])
                        if fault=="stop" then c.queue.stop()
                        elseif fault=="foreign" then c.foreign("RequestMoreCommoditySearchResults",2840)
                        elseif fault=="exception" then error("injected final clock exception")
                        elseif fault=="backward" then return c.now-1
                        elseif fault=="NaN" then c.now=0/0;return now()
                        elseif fault=="invalid-clock-port" then c.env.sendState=false
                        elseif fault=="storage" then c.store=false
                        else c.visit=2 end
                    end
                    return now()
                end
                assert(c.queue.start(IDs));c.advance(80)
                local reason=({stop="stopped",foreign="foreign",storage="unavailable",visit="interrupted"})[fault] or "api_error"
                assert(hit)
                verifyArchive(c,endState(c,reason,index),index-1)
            end)
        end
    end
    for _,fault in ipairs({"elapsed","stop","throw","foreign"}) do
        case("final unsubscribe before archival: "..fault,function()
            local c=setup()
            local listen,hit=c.env.listen,false
            c.env.listen=function(on,...)
                if not on and not hit and c.queue.status()=="finalizing" then
                    hit=true
                    local p=c.queue.progress()
                    assert(p.completed==2 and p.remaining==1 and not p.terminal and not c.queue.result())
                    if fault=="elapsed" then c.now=c.now+80
                    elseif fault=="stop" then c.queue.stop()
                    elseif fault=="throw" then listen(false);error("unsubscribe fault")
                    else c.foreign("RequestMoreCommoditySearchResults",2840) end
                end
                return listen(on,...)
            end
            assert(c.queue.start(IDs));c.advance(80)
            assert(hit)
            local reason=({elapsed="timeout",stop="stopped",throw="api_error",foreign="foreign"})[fault]
            verifyArchive(c,endState(c,reason,3),2)
        end)
    end
    for _,fault in ipairs({"elapsed","stop","foreign","throw"}) do
        case("item timer retirement before intermediate archival: "..fault,function()
            local c=setup()
            local timer,hit=c.env.timer,false
            c.env.timer=function(delay,cb)
                local t=timer(delay,cb)
                local cancel=t.Cancel
                t.Cancel=function(self)
                    cancel(self)
                    if not hit and c.queue.status()=="finalizing" then
                        hit=true
                        if fault=="elapsed" then c.now=c.now+21
                        elseif fault=="stop" then c.queue.stop()
                        elseif fault=="foreign" then c.foreign("RequestMoreCommoditySearchResults",2840)
                        else error("cancel fault") end
                    end
                end
                return t
            end
            assert(c.queue.start(IDs));c.advance(80)
            assert(hit)
            local reason=({elapsed="timeout",stop="stopped",throw="api_error",foreign="foreign"})[fault]
            verifyArchive(c,endState(c,reason,1),0)
        end)
    end
    for _,source in ipairs({"blocked","preflight"}) do
        for _,reason in ipairs({"done","transition","typo",42}) do
            case("Q122 invalid "..source.." outcome "..tostring(reason),function()
                local c=setup();c.env[source]=function()return reason end
                local accepted,r=c.queue.start(IDs)
                assert(not accepted and r=="api_error")
                verifyArchive(c,endState(c,"api_error",0),0)
            end)
        end
    end
    case("Q123 public status throughout a successful three-item run",function()
        local c=setup()
        local wall,seen=c.env.wall,{}
        c.env.wall=function()
            local p=c.queue.progress()
            if p.childState=="done" then
                local i=#c.sends
                assert(p.state=="finalizing" and not p.terminal and not c.queue.result())
                assert(p.completed==i-1 and p.remaining==4-i and p.itemID==IDs[i])
                assert(p.itemState=="active" or p.itemState=="finalizing")
                seen[i]=true
            end
            return wall()
        end
        assert(c.queue.start(IDs));c.advance(30)
        assert(seen[1] and seen[2] and seen[3])
        local result=endState(c,"done",3)
        verifyArchive(c,result,3)
        result.items[1].completion.at=-1
        assert(c.queue.result().items[1].completion.at>=0)
    end)
    for _,part in ipairs({"validator delays","validator aborts","attempt ID corrupted","report item corrupted"}) do
        case("archival isolation: "..part,function()
            local c=setup()
            local validate=app.nativeAHValidateActiveReport
            app.nativeAHValidateActiveReport=function(s,a,r,id)
                if part=="validator delays" then c.now=c.now+75
                elseif part=="validator aborts" then c.queue.stop()
                elseif part=="attempt ID corrupted" then a.attemptID="stale"
                else r.itemID=2770 end
                return validate(s,a,r,id)
            end
            local ok,err=pcall(function()
                assert(c.queue.start(IDs));c.advance(80)
                local reason=({["validator delays"]="timeout",["validator aborts"]="stopped"})[part] or "invalid"
                verifyArchive(c,endState(c,reason,1),0)
            end)
            app.nativeAHValidateActiveReport=validate
            assert(ok,err)
        end)
    end
    case("failed transition scheduling preserves a previously committed archive",function()
        local c=setup()
        local timer=c.env.timer
        c.env.timer=function(delay,cb)
            if c.queue.status()=="transition" then
                local p=c.queue.progress()
                assert(p.completed==1 and p.remaining==2 and p.terminal==false)
                error("transition timer unavailable")
            end
            return timer(delay,cb)
        end
        assert(c.queue.start(IDs));c.advance(80)
        verifyArchive(c,endState(c,"api_error",1),1)
    end)

    local function noMetadataReport(c,reason,index,signal)
        local r=endState(c,reason,index-1)
        local failed=r.items[index]
        assert(r.completed==index-1 and r.reservations==index-1 and failed.id==IDs[index])
        assert(failed.state=="invalid" and not failed.report and not failed.start.sent)
        assert(failed.completion.decision=="rejected" and not failed.completion.at)
        if signal then assert(r.log[#r.log].signal==signal) end
        for i=1,index-1 do
            local prior=r.items[i]
            assert(prior.state=="valid" and prior.report.itemID==IDs[i])
            assert(prior.attemptID==r.id.."/"..i and prior.completion.at<prior.completion.itemDeadline)
            assert(prior.completion.at<prior.completion.queueDeadline and prior.dispatch.reportValidated)
        end
    end
    for index=1,3 do
        for _,offset in ipairs({-0.001,0,0.001}) do
            for _,stale in ipairs({false,true}) do
                case(("Q131 item %d, metadata deadline %+0.3f, stale=%s"):format(index,offset,tostring(stale)),function()
                    local c=setup({live=true})
                    local get,clock=c.env.isCommodity,c.env.now
                    local sample,hit
                    c.env.isCommodity=function(k)
                        if not hit and c.queue.progress().itemID==IDs[index] then
                            hit=true
                            if stale then sample=c.now end
                            c.now=c.now+2+offset
                        end
                        return get(k)
                    end
                    c.env.now=function(...)
                        if sample then local cached=sample;sample=nil;return cached end
                        return clock(...)
                    end
                    c.queue.start(IDs);c.advance(70)
                    assert(hit and not sample)
                    if offset<0 then endState(c,"done",3)
                    else noMetadataReport(c,"metadata_unavailable",index,"metadata") end
                end)
            end
        end
    end
    for _,delay in ipairs({1.999,2,2.25}) do
        for _,getter in ipairs({"makeKey","clock"}) do
            case(("Q131 delayed %s returns at %.3f"):format(getter,delay),function()
                local c=setup()
                local make,clock=c.env.makeKey,c.env.now
                local waiting,hit
                c.env.makeKey=function(id)
                    if not hit then
                        if getter=="makeKey" then hit=true;c.now=c.now+delay
                        else waiting=true end
                    end
                    return make(id)
                end
                c.env.now=function(...)
                    local sample=clock(...)
                    if waiting and not hit then hit=true;c.now=c.now+delay end
                    return sample
                end
                c.queue.start(IDs);c.advance(70)
                assert(hit)
                if delay<2 then endState(c,"done",3)
                else noMetadataReport(c,"metadata_unavailable",1,"metadata") end
            end)
        end
    end
    for _,fault in ipairs({"stop","foreign","missing","false","wrong-flag","wrong-key"}) do
        case("Q131 second item during metadata: "..fault,function()
            local c=setup({live=true})
            local get,make=c.env.isCommodity,c.env.makeKey
            local hit
            c.env.makeKey=function(id)
                if id==2770 and fault=="wrong-key" then hit=true;return itemKey(65199) end
                return make(id)
            end
            c.env.isCommodity=function(k)
                if k.itemID==2770 then
                    hit=true
                    if fault=="stop" then c.queue.stop()
                    elseif fault=="foreign" then c.foreign("QueryOwnedAuctions")
                    elseif fault=="missing" then return nil
                    elseif fault=="false" then return false
                    elseif fault=="wrong-flag" then return "true" end
                end
                return get(k)
            end
            assert(c.queue.start(IDs));c.advance(70);assert(hit)
            local reason=({stop="stopped",foreign="foreign",missing="metadata_unavailable",["wrong-key"]="invalid"})[fault] or "unavailable"
            noMetadataReport(c,reason,2)
        end)
    end
    for _,time in ipairs({1.999,2,2.025}) do
        case(("metadata retry notification enters at %.3f"):format(time),function()
            local c=setup({live=true});c.metaReady=false
            local start=c.now
            assert(c.queue.start(IDs) and c.queue.status()=="metadata")
            c.now=start+time;c.metaReady=true;c.metadata(2840)
            c.advance(70)
            if time<2 then endState(c,"done",3)
            else noMetadataReport(c,"metadata_unavailable",1,"metadata") end
        end)
    end
    case("metadata timer cancellation can consume the remaining deadline",function()
        local c=setup({live=true});c.metaReady=false
        local timer=c.env.timer
        c.env.timer=function(delay,cb)
            local t=timer(delay,cb)
            local cancel=t.Cancel
            t.Cancel=function(self)
                cancel(self)
                if c.queue.status()=="metadata" and delay==2 then c.now=c.now+2 end
            end
            return t
        end
        assert(c.queue.start(IDs))
        c.advance(0.5);c.metaReady=true;c.metadata(2840)
        noMetadataReport(c,"metadata_unavailable",1,"metadata")
    end)
    case("metadata and item deadlines crossed with a stale sample",function()
        local c=setup()
        local get,clock=c.env.isCommodity,c.env.now
        local sample
        c.env.isCommodity=function(k)
            sample=c.now;c.now=c.now+20
            return get(k)
        end
        c.env.now=function(...)
            if sample then local cached=sample;sample=nil;return cached end
            return clock(...)
        end
        assert(not c.queue.start(IDs))
        noMetadataReport(c,"timeout",1,"item")
    end)
    case("queue deadline has priority when metadata, item and run expire together",function()
        local c=setup({live=true})
        local make,clock,timer=c.env.makeKey,c.env.now,c.env.timer
        local start=c.now
        c.env.timer=function(delay,cb)
            local t=timer(delay,cb)
            if c.queue.status()=="transition" and #c.sends==2 then t.time=start+50 end
            return t
        end
        local sample
        c.env.makeKey=function(id)
            if id==2589 then sample=c.now;c.now=start+70 end
            return make(id)
        end
        c.env.now=function(...)
            if sample then local cached=sample;sample=nil;return cached end
            return clock(...)
        end
        assert(c.queue.start(IDs));c.advance(80)
        noMetadataReport(c,"timeout",3,"queue")
    end)
    for _,target in ipairs({"quiet","transition","metadata"}) do
        case("time audit rejects an early "..target.." timer",function()
            local c=setup({live=true})
            if target=="metadata" then c.metaReady=false end
            assert(c.queue.start(IDs))
            if target=="transition" then c.advance(3.1) end
            assert(c.queue.status()==target)
            local soon
            for _,t in ipairs(c.timers) do
                if not t.cancelled and not t.fired and (not soon or t.time<soon.time) then soon=t end
            end
            assert(soon and c.now<soon.time)
            soon.callback()
            local sends=target=="transition" and 1 or 0
            local r=endState(c,"api_error",sends)
            assert(r.completed==sends and r.log[#r.log].signal=="early "..target.." timer")
        end)
    end
    case("time audit stale sampled clock cannot authorize an expired reservation",function()
        local c=setup()
        local clock=c.env.now
        c.env.now=function(phase)
            local sample=clock()
            if phase=="authorizeSend" then c.now=c.now+20 end
            return sample
        end
        assert(c.queue.start(IDs));c.advance(70)
        noMetadataReport(c,"timeout",1,"item")
    end)
    case("time audit stale sampled clock cannot extend stabilization",function()
        local c=setup()
        local clock=c.env.now
        local stale
        c.onRead=function(_,index)
            if index==1 and not stale then stale=c.now;c.now=c.now+3.1 end
        end
        c.env.now=function(...)
            if stale then local saved=stale;stale=nil;return saved end
            return clock(...)
        end
        assert(c.queue.start(IDs));c.advance(70)
        local r=endState(c,"unstable",1)
        assert(r.completed==0 and not r.items[1].report)
    end)
    case("time audit refuses a sample ahead of the authoritative clock",function()
        local c=setup()
        local clock=c.env.now
        c.env.now=function()return clock()+0.001 end
        assert(not c.queue.start(IDs))
        noMetadataReport(c,"api_error",1,"clock disagreement")
    end)

    local function expectFinal(c,reason,index,accepted)
        local r=endState(c,reason,accepted and 3 or index)
        verifyArchive(c,r,accepted and 3 or index-1)
        for i=1,r.completed do
            local item=r.items[i]
            assert(item.completion.generation==item.attempt.cacheUpdates)
            assert(item.completion.childCommittedAt<=item.completion.at)
            assert(item.completion.stabilityDeadline==item.attempt.reportCommit.stabilityUntil)
            assert(item.completion.at<item.completion.stabilityDeadline)
        end
        local function reads()
            local total=0
            for _,count in pairs(c.reads) do total=total+count end
            return total
        end
        local sends,rows=#c.sends,reads()
        c.advance(3600)
        assert(#c.sends==sends and reads()==rows and not c.event)
        for _,timer in ipairs(c.timers) do assert(timer.fired or timer.cancelled) end
        return r
    end
    local function watchPair(c,index)
        local pair
        local emit=c.emit
        c.emit=function(e,key,...)
            if e==UPDATED and key==IDs[index] and not pair then pair=c.now end
            return emit(e,key,...)
        end
        return function()return pair end
    end
    local function stageInjection(c,index,when,action)
        local function reading()
            return #c.sends==index and c.queue.progress().childState=="reading"
                and c.reads[IDs[index]]==(index==1 and 98 or 92)
        end
        local ran
        local function once()
            if ran then return end
            ran=true;action()
        end
        if when=="Ready" then
            local getter=c.env.api.IsThrottledMessageSystemReady
            c.env.api.IsThrottledMessageSystemReady=function(...)
                if reading() then once() end
                return getter(...)
            end
        elseif when=="Speicher" then
            local getter=c.env.preflight
            c.env.preflight=function(...)
                if reading() then once() end
                return getter(...)
            end
        elseif when=="Bericht" then
            local getter=c.env.wall
            c.env.wall=function(...)
                if reading() then once() end
                return getter(...)
            end
        elseif when=="Bereinigung" then
            local timer=c.env.timer
            c.env.timer=function(delay,cb)
                local t=timer(delay,cb)
                local cancel=t.Cancel
                t.Cancel=function(self)
                    if #c.sends==index and c.queue.progress().childState=="done" then once() end
                    return cancel(self)
                end
                return t
            end
        else
            local validate=app.nativeAHValidateActiveReport
            app.nativeAHValidateActiveReport=function(s,a,r,id)
                if #c.sends==index then once() end
                return validate(s,a,r,id)
            end
            return function()app.nativeAHValidateActiveReport=validate;return ran end
        end
        return function()return ran end
    end
    for index=1,3 do
        for _,phase in ipairs({"Ready","Speicher","Bericht","Archiv","Bereinigung"}) do
            for _,edge in ipairs({2.999,3,3.001}) do
                case(("Q141 item %d, %s at %.3f"):format(index,phase,edge),function()
                    local c=setup({live=true})
                    local pair=watchPair(c,index)
                    local restore=stageInjection(c,index,phase,function()c.now=assert(pair())+edge end)
                    local ok,err=pcall(function()assert(c.queue.start(IDs));c.advance(80)end)
                    local ran=restore()
                    assert(ok,err);assert(ran)
                    expectFinal(c,edge<3 and "done" or "unstable",index,edge<3)
                end)
            end
        end
    end
    for index=1,3 do
        for _,fault in ipairs({"stop","foreign","wrong key","storage","visit","generation stable","generation late"}) do
            case(("Q141 staging item %d: %s"):format(index,fault),function()
                local c=setup({live=true});local pair=watchPair(c,index)
                local restore=stageInjection(c,index,"Speicher",function()
                    if fault=="stop" then c.queue.stop()
                    elseif fault=="foreign" then c.foreign("RequestMoreItemSearchResults",2840)
                    elseif fault=="wrong key" then c.emit(KEY,itemKey(65199))
                    elseif fault=="storage" then c.store=false
                    elseif fault=="visit" then c.visit=2
                    else
                        if fault=="generation late" then c.now=pair()+2.8 end
                        c.emit(UPDATED,IDs[index])
                    end
                end)
                assert(c.queue.start(IDs));c.advance(80);assert(restore())
                local reason=({stop="stopped",foreign="foreign",["wrong key"]="foreign",storage="api_error",
                    visit="api_error",["generation stable"]="done",["generation late"]="unstable"})[fault]
                local r=expectFinal(c,reason,index,reason=="done")
                if reason=="done" then
                    assert(r.items[index].completion.generation==2 and r.items[index].attempt.localReads==2)
                end
            end)
        end
    end
    for _,fault in ipairs({"clock crosses stability","clock changes storage binding","clock reenters with a new generation"}) do
        case("Q141 final child clock: "..fault,function()
            local c=setup({live=true});local pair=watchPair(c,1)
            local stage=stageInjection(c,1,"Speicher",function()end)
            local clock,preflight=c.env.now,c.env.preflight
            local active,reads=false,0
            c.env.preflight=function(...)
                local why=preflight(...)
                if stage() and #c.sends==1 and not active then active=true end
                return why
            end
            c.env.now=function(...)
                if active then
                    reads=reads+1
                    if reads==2 then
                        if fault=="clock crosses stability" then c.now=pair()+3
                        elseif fault=="clock changes storage binding" then c.store=false
                        else c.emit(UPDATED,2840) end
                    end
                end
                return clock(...)
            end
            assert(c.queue.start(IDs));c.advance(80)
            assert(reads>=2)
            expectFinal(c,fault=="clock crosses stability" and "unstable" or "api_error",1,false)
        end)
    end
    case("Q141 revocation and attempted transport ownership transfer during staging",function()
        local endpoint={}
        local c,rival=setup({live=true,endpoint=endpoint}),setup({endpoint=endpoint})
        local restore=stageInjection(c,2,"Speicher",function()
            c.queue.stop()
            assert(not rival.queue.start({2589}) and rival.queue.status()=="busy")
        end)
        assert(c.queue.start(IDs));c.advance(80);assert(restore())
        expectFinal(c,"stopped",2,false)
        endState(rival,"busy",0)
    end)
    for _,fault in ipairs({"stale attempt","wrong item","wrong generation","invalid storage preparation"}) do
        case("Q141 archive integrity: "..fault,function()
            local c=setup({live=true})
            local validate,newProbe=app.nativeAHValidateActiveReport,app.newNativeAHProbe
            if fault=="invalid storage preparation" then
                app.newNativeAHProbe=function(env,id)
                    if id==2770 then env.stageActiveReport=function()return {},false end end
                    return newProbe(env,id)
                end
            else
                app.nativeAHValidateActiveReport=function(s,a,r,id)
                    local ok=validate(s,a,r,id)
                    if id==2770 then
                        if fault=="stale attempt" then r.attemptID="previous"
                        elseif fault=="wrong item" then r.requestKey="2840/10/0/0"
                        else a.reportCommit.generation=a.reportCommit.generation+1 end
                    end
                    return ok
                end
            end
            local ok,err=pcall(function()assert(c.queue.start(IDs));c.advance(80)end)
            app.nativeAHValidateActiveReport,app.newNativeAHProbe=validate,newProbe
            assert(ok,err)
            expectFinal(c,fault=="invalid storage preparation" and "api_error" or "invalid",2,false)
        end)
    end
    for _,offset in ipairs({-0.001,0,0.001}) do
        case(("Q141 run deadline %+0.3f with item and stability still open"):format(offset),function()
            local c=setup({live=true})
            local timer=c.env.timer
            local start=c.now
            c.env.timer=function(delay,cb)
                local t=timer(delay,cb)
                if c.queue.status()=="transition" and #c.sends==2 then t.time=start+52 end
                if c.queue.status()=="sending" and #c.sends==3 and delay==0.258 then t.time=start+69 end
                return t
            end
            local restore=stageInjection(c,3,"Speicher",function()c.now=start+70+offset end)
            assert(c.queue.start(IDs));c.advance(85);assert(restore())
            local r=expectFinal(c,offset<0 and "done" or "timeout",3,offset<0)
            if offset>=0 then assert(r.log[#r.log].signal=="queue")end
        end)
    end
    case("Q141 simultaneous stability, item and run deadlines choose the run timeout",function()
        local c=setup({live=true})
        local timer=c.env.timer
        local start=c.now
        c.env.timer=function(delay,cb)
            local t=timer(delay,cb)
            if c.queue.status()=="transition" and #c.sends==2 then t.time=start+50 end
            if c.queue.status()=="sending" and #c.sends==3 and delay==0.258 then t.time=start+67 end
            return t
        end
        local restore=stageInjection(c,3,"Speicher",function()c.now=start+70 end)
        assert(c.queue.start(IDs));c.advance(85);assert(restore())
        local r=expectFinal(c,"timeout",3,false);assert(r.log[#r.log].signal=="queue")
    end)

    case("Q141 archive callback cannot later mutate a committed report",function()
        local c=setup({live=true})
        local validate=app.nativeAHValidateActiveReport
        local captured
        app.nativeAHValidateActiveReport=function(s,a,r,id)
            if id==2840 then captured=r end
            return validate(s,a,r,id)
        end
        local ok,err=pcall(function()
            assert(c.queue.start(IDs));c.advance(3.2)
            assert(captured and c.queue.status()=="transition")
            captured.sample[1].quantity=999
            c.advance(80)
        end)
        app.nativeAHValidateActiveReport=validate
        assert(ok,err)
        local r=expectFinal(c,"done",3,true)
        assert(r.items[1].report.sample[1].quantity==50)
    end)
    local function eventInFinalizer(c,index,kind)
        local id=IDs[index]
        if kind=="stop" then c.queue.stop()
        elseif kind=="close" then c.emit("AUCTION_HOUSE_CLOSED")
        elseif kind=="MORE" then c.foreign("RequestMoreCommoditySearchResults",id)
        else
            local rows=c.data[id]
            local old=rows[1]
            local row={}
            for key,value in pairs(old) do row[key]=value end
            if kind=="price" then row.unitPrice=row.unitPrice+17 else row.quantity=row.quantity+1 end
            rows[1]=row
            c.emit(UPDATED,id)
            rows[1]=old
        end
    end
    for total=1,3 do
        for _,phase in ipairs({"before detach","after detach","archive"}) do
            for _,kind in ipairs({"MORE","price","quantity","stop","close"}) do
                case(("Q151 last of %d, %s: %s"):format(total,phase,kind),function()
                    local c=setup({live=true})
                    local listen,validate=c.env.listen,app.nativeAHValidateActiveReport
                    local hit
                    local function inject()
                        if hit then return end
                        hit=true
                        local p=c.queue.progress()
                        assert(p.state=="finalizing" and p.completed==total-1 and not c.queue.result())
                        assert(c.env.observer.handler)
                        if phase=="after detach" then assert(not c.event and not c.outbound) end
                        eventInFinalizer(c,total,kind)
                    end
                    if phase=="archive" then
                        app.nativeAHValidateActiveReport=function(s,a,r,id)
                            if id==IDs[total] then inject() end
                            return validate(s,a,r,id)
                        end
                    else
                        c.env.listen=function(on,...)
                            if not on and phase=="before detach" then inject() end
                            local result=listen(on,...)
                            if not on and phase=="after detach" then inject() end
                            return result
                        end
                    end
                    local ok,err=pcall(function()
                        assert(c.queue.start({unpack(IDs,1,total)}));c.advance(80)
                    end)
                    app.nativeAHValidateActiveReport=validate
                    assert(ok,err);assert(hit)
                    local r=expectFinal(c,kind=="stop" and "stopped" or "foreign",total,false)
                    assert(r.total==total and r.completed==total-1 and r.cleanupStatus=="complete")
                end)
            end
        end
    end
    for index=1,2 do
        for _,kind in ipairs({"MORE","price","quantity","stop","close"}) do
            case(("Q151 intermediate archive at item %d: %s"):format(index,kind),function()
                local c=setup({live=true})
                local validate=app.nativeAHValidateActiveReport
                local restore=stageInjection(c,index,"Archiv",function()
                    assert(c.event and c.env.observer.handler)
                    eventInFinalizer(c,index,kind)
                end)
                local ok,err=pcall(function()assert(c.queue.start(IDs));c.advance(80)end)
                local ran=restore()
                assert(ok,err);assert(ran and app.nativeAHValidateActiveReport==validate)
                expectFinal(c,kind=="stop" and "stopped" or "foreign",index,false)
            end)
        end
    end
    for count=1,3 do
        for _,fail in ipairs({false,true}) do
            case(("Q151 post-decision cleanup at %d, failure=%s"):format(count,tostring(fail)),function()
                local endpoint={}
                local c=setup({live=true,endpoint=endpoint})
                local rival=setup({live=true,endpoint=endpoint})
                local timer,hit=c.env.timer,false
                c.env.timer=function(delay,cb)
                    local t=timer(delay,cb)
                    local cancel=t.Cancel
                    t.Cancel=function(self)
                        if delay==70 and not hit then
                            hit=true
                            local p=c.queue.progress()
                            local r=c.queue.result()
                            assert(p.state=="done" and p.terminal and p.cleanupStatus=="pending")
                            assert(r.completed==count and r.items[count].report and not c.event)
                            c.foreign("RequestMoreCommoditySearchResults",IDs[count])
                            c.emit(UPDATED,IDs[count])
                            c.emit("AUCTION_HOUSE_CLOSED")
                            c.oldMetadata(IDs[count])
                            c.queue.stop()
                            assert(not c.queue.start(IDs))
                            assert(not rival.queue.start({2840}) and rival.queue.status()=="busy")
                            assert(c.queue.result().items[count].report.sample[1].price==r.items[count].report.sample[1].price)
                            if fail then error("timer cancellation failed once") end
                        end
                        return cancel(self)
                    end
                    return t
                end
                assert(c.queue.start({unpack(IDs,1,count)}));c.advance(80)
                assert(hit)
                local r=endState(c,"done",count)
                verifyArchive(c,r,count)
                assert(r.tail.events==2 and r.tail.outbound==1 and r.tail.metadata==1)
                assert(r.cleanupStatus==(fail and "failed" or "complete"))
                assert(#r.cleanupErrors==(fail and 1 or 0))
                assert(c.queue.progress().cleanupStatus==r.cleanupStatus)
                for _,t in ipairs(c.timers) do assert(t.cancelled or t.fired) end
            end)
        end
    end
    for _,phase in ipairs({"before physical detach","after physical detach","false return"}) do
        case("Q151 recorded listener failure: "..phase,function()
            local c=setup({live=true})
            local listen,attempts=c.env.listen,0
            c.env.listen=function(on,...)
                if on then return listen(on,...) end
                attempts=attempts+1
                if attempts==1 and phase=="before physical detach" then error("listener not removed") end
                local result=listen(on,...)
                if attempts==1 and phase=="after physical detach" then error("listener removed with error") end
                if attempts==1 and phase=="false return" then return false end
                return result
            end
            assert(c.queue.start({2840,2770}));c.advance(80)
            local r=expectFinal(c,"api_error",2,false)
            assert(r.cleanupStatus=="failed" and r.cleanupErrors[1]=="listener" and attempts==2)
        end)
    end
    for _,position in ipairs({1,2}) do
        for _,fail in ipairs({false,true}) do
            case(("Q151 delayed transition timer at %d, failure=%s"):format(position,tostring(fail)),function()
                local c=setup()
                local timer=c.env.timer
                local hit,retired=false,false
                c.env.timer=function(delay,callback)
                    local created=timer(delay,callback)
                    if c.queue.status()=="transition" and #c.sends==position then
                        hit=true
                        local stop=created.Cancel
                        function created:Cancel()
                            if fail and not retired then retired=true;error("first cancel failed") end
                            stop(self)
                        end
                        c.queue.stop()
                        assert(c.queue.progress().cleanupStatus=="pending" and c.env.observer.handler)
                        c.foreign("RequestMoreCommoditySearchResults",2840)
                    end
                    return created
                end
                assert(c.queue.start(IDs));c.advance(30)
                local r=endState(c,"stopped",position)
                assert(hit and r.completed==position and r.tail.outbound==1)
                assert(r.cleanupStatus==(fail and "failed" or "complete"))
                assert(not fail or r.cleanupErrors[1]=="transition")
                for _,v in ipairs(c.timers) do assert(v.fired or v.cancelled) end
            end)
        end
    end
    case("Q151 observer replacement prevents archival",function()
        local c=setup({live=true})
        local original=c.env.observer
        local restore=stageInjection(c,2,"Archiv",function()c.env.observer={}end)
        local ok,err=pcall(function()assert(c.queue.start(IDs));c.advance(80)end)
        local ran=restore()
        assert(ok,err);assert(ran)
        assert(not original.handler)
        local r=expectFinal(c,"api_error",2,false)
        assert(r.log[#r.log].signal=="observation lost")
    end)
    case("Q151 repeated child completion cannot reopen terminal work",function()
        local c=setup({live=true})
        local ctor=app.newNativeAHProbe
        local callbacks={}
        app.newNativeAHProbe=function(env,id)
            local notify=env.notify
            env.notify=function(entry)
                if entry.code=="done" then callbacks[#callbacks+1]=function()notify(entry)end end
                return notify(entry)
            end
            return ctor(env,id)
        end
        local ok,err=pcall(function()
            assert(c.queue.start(IDs));c.advance(80)
            assert(#callbacks==3)
            for _,replay in ipairs(callbacks) do replay() end
        end)
        app.newNativeAHProbe=ctor
        assert(ok,err)
        expectFinal(c,"done",3,true)
    end)
    for _,what in ipairs({"at pair","pair before send","before final update quiet","future commit","bad update time",
        "wrong update generation","missing update","wrong update signal","inverted wall time","unknown proof format",
        "missing current proof","valid alpha15 proof"}) do
        case("Q152 historical proof: "..what,function()
            local c=setup()
            assert(c.queue.start({2840}));c.advance(20)
            local i=endState(c,"done",1).items[1]
            local a,r=i.attempt,i.report
            local p=a.reportCommit
            assert(p.generation==2 and app.nativeAHValidateActiveReport(i.start,a,r,i.id))
            if what=="at pair" then p.at=p.pairAt
            elseif what=="pair before send" then p.pairAt=a.sent.at-0.1;p.stabilityUntil=p.pairAt+3
            elseif what=="before final update quiet" then p.at=p.pairAt+0.650
            elseif what=="future commit" then p.at=a.ended.at+0.01
            elseif what=="bad update time" then a.compatibleUpdates[1].at=a.sent.at-0.01
            elseif what=="wrong update generation" then a.compatibleUpdates[2].generation=1
            elseif what=="missing update" then a.compatibleUpdates[1]=nil
            elseif what=="wrong update signal" then a.compatibleUpdates[1].signal=KEY
            elseif what=="inverted wall time" then r.publishedAt=r.readEndedAt-1
            elseif what=="unknown proof format" then r.commitProofVersion=65535
            elseif what=="missing current proof" then a.reportCommit=nil
            else r.commitProofVersion=nil end
            assert(app.nativeAHValidateActiveReport(i.start,a,r,i.id)==(what=="valid alpha15 proof"))
        end)
    end

    local function contender(endpoint,canStart)
        local peer=setup({endpoint=endpoint})
        local started,why=peer.queue.start({2840})
        if canStart then
            assert(started)
            peer.queue.stop()
            assert(peer.queue.result().cleanupStatus=="complete")
        else
            assert(not started and why=="busy" and not peer.event and #peer.timers==0)
        end
        assert(#peer.sends==0 and peer.more==0)
        return peer
    end
    local function countTimers(c)
        local n=0
        for _,timer in ipairs(c.timers) do
            if not timer.cancelled and not timer.fired then n=n+1 end
        end
        return n
    end
    local function removal(mode,cancel)
        if mode=="before" then error("before physical retirement") end
        if mode=="false" then return false end
        if mode=="wrong type" then return "unconfirmed" end
        cancel()
        if mode=="after" then error("after physical retirement") end
        if mode=="true" then return true end
    end
    for _,target in ipairs({"child quiet","parent item","parent run","metadata"}) do
        for _,mode in ipairs({"nil","true","before","after","false","wrong type"}) do
            case("Q161 timer "..target.." result "..mode,function()
                local endpoint={}
                local c=setup({endpoint=endpoint})
                c.metaReady=target~="metadata"
                assert(c.queue.start(IDs))
                local index=({["child quiet"]=4,["parent item"]=2,["parent run"]=1,metadata=3})[target]
                local handle=assert(c.timers[index])
                local original=handle.Cancel
                local calls=0
                function handle:Cancel()
                    calls=calls+1
                    return removal(mode,function()original(self)end)
                end
                c.queue.stop()
                c.queue.stop()
                local r=assert(c.queue.result())
                local ok=mode=="nil" or mode=="true"
                assert(r.state=="stopped" and r.cleanupStatus==(ok and "complete" or "failed"))
                assert(#r.cleanupErrors==(ok and 0 or 1))
                if target=="child quiet" and not ok then
                    assert(#r.childCleanupErrors==1 and #r.items[1].attempt.cleanupErrors==1)
                end
                assert(calls==((ok or target=="child quiet") and 1 or 2))
                assert(countTimers(c)==((ok or mode=="after") and 0 or 1))
                contender(endpoint,ok)
                c.advance(3600)
                c.oldEvent(READY)
                assert(c.queue.result().cleanupStatus==r.cleanupStatus and not c.event and countTimers(c)==0 and #c.sends==0)
                if not ok then contender(endpoint,false) end
            end)
        end
    end
    for _,mode in ipairs({"nil","true","before","after","false","wrong type"}) do
        for _,partial in ipairs({"active","partial registration"}) do
            case("Q161 parent listener "..partial.." result "..mode,function()
                local endpoint={}
                local c=setup({endpoint=endpoint})
                local listen=c.env.listen
                local calls=0
                c.env.listen=function(enable,...)
                    if enable then
                        local ok=listen(true,...)
                        if partial~="active" then error("partially registered") end
                        return ok
                    end
                    calls=calls+1
                    return removal(mode,function()listen(false)end)
                end
                local started=c.queue.start(IDs)
                if started then c.queue.stop() end
                local ok=mode=="nil" or mode=="true"
                local r=assert(c.queue.result())
                assert(r.state==(started and "stopped" or "api_error"))
                assert(r.cleanupStatus==(ok and "complete" or "failed") and #r.cleanupErrors==(ok and 0 or 1))
                assert(calls==(ok and 1 or 2) and countTimers(c)==0)
                assert((c.event==nil)==(ok or mode=="after"))
                assert(not c.env.observer.handler)
                contender(endpoint,ok)
                c.oldOutbound("SendSearchQuery",itemKey(2840))
                c.advance(3600)
                assert(#c.sends==0 and c.more==0)
            end)
        end
    end
    for _,mode in ipairs({"nil","true","before","after","false","wrong type"}) do
        case("Q161 child borrowed listener result "..mode,function()
            local endpoint={}
            local c=setup({endpoint=endpoint})
            local factory=app.newNativeAHProbe
            local calls=0
            app.newNativeAHProbe=function(env,...)
                local listen=env.listen
                env.listen=function(enable,...)
                    if enable then return listen(true,...) end
                    calls=calls+1
                    return removal(mode,function()listen(false)end)
                end
                return factory(env,...)
            end
            local ok,err=pcall(c.queue.start,IDs)
            app.newNativeAHProbe=factory
            assert(ok and err)
            c.queue.stop()
            local confirmed=mode=="nil" or mode=="true"
            local r=assert(c.queue.result())
            assert(r.cleanupStatus==(confirmed and "complete" or "failed"))
            assert(#r.childCleanupErrors==(confirmed and 0 or 1))
            assert(calls==1 and not c.event and countTimers(c)==0 and #c.sends==0)
            contender(endpoint,confirmed)
        end)
    end
    for _,target in ipairs({1,2}) do
        for _,mode in ipairs({"nil","before","after"}) do
            case(("Q161 reentrant parent cancellation after item %d, %s"):format(target,mode),function()
                local endpoint={}
                local c=setup({endpoint=endpoint})
                local timer=c.env.timer
                local hit=false
                c.env.timer=function(delay,callback)
                    local handle=timer(delay,callback)
                    local cancel=handle.Cancel
                    function handle:Cancel()
                        if not hit and delay==20 and c.queue.status()=="finalizing" and #c.sends==target then
                            hit=true
                            c.queue.stop()
                            c.queue.stop()
                            assert(c.queue.result().cleanupStatus=="pending")
                            contender(endpoint,false)
                            return removal(mode,function()cancel(self)end)
                        end
                        cancel(self)
                    end
                    return handle
                end
                assert(c.queue.start(IDs));c.advance(3600)
                local r=assert(c.queue.result())
                assert(hit and r.state=="stopped" and r.completed==target-1 and #c.sends==target)
                assert(r.cleanupStatus==(mode=="nil" and "complete" or "failed"))
                assert(countTimers(c)==0 and c.more==0 and not c.event)
                contender(endpoint,false) -- A sent, interrupted run retains its independent transport quarantine.
            end)
        end
    end
    for count=1,3 do
        for _,outcome in ipairs({"done","timeout","stopped"}) do
            case(("Q161 combined cleanup at %d, %s"):format(count,outcome),function()
                local endpoint={}
                local ids={}
                for i=1,count do ids[i]=IDs[i] end
                local c=setup({endpoint=endpoint, timeout=outcome=="timeout" and ids[count] or nil})
                local listen=c.env.listen
                local timer=c.env.timer
                local last=IDs[count]
                if outcome~="done" then
                    c.env.listen=function(on,...)
                        if on then return listen(true,...) end
                        listen(false)
                        error("parent listener after removal")
                    end
                end
                c.env.timer=function(delay,callback)
                    local handle=timer(delay,callback)
                    local stop=handle.Cancel
                    local isRun=delay==70
                    local isLastChildDeadline=delay==20 and c.queue.status()=="preparing"
                    function handle:Cancel()
                        if isRun then
                            assert(c.queue.progress().cleanupStatus=="pending")
                            contender(endpoint,false)
                        end
                        stop(self)
                        if isRun or (isLastChildDeadline and outcome~="done" and #c.sends==count) then
                            error("timer failure after removal")
                        end
                    end
                    return handle
                end
                assert(c.queue.start(ids))
                if outcome=="stopped" then
                    while #c.sends<count do c.advance(.05);assert(c.now<97020) end
                    assert(c.sends[count].id==last);c.queue.stop()
                else c.advance(90) end
                local r=assert(c.queue.result())
                assert(r.state==outcome and #c.sends==count and c.more==0)
                assert(r.cleanupStatus=="failed" and r.completed==(outcome=="done" and count or count-1))
                assert(#r.cleanupErrors>=(outcome=="done" and 1 or 2))
                if outcome~="done" then assert(#r.childCleanupErrors>=1) end
                assert(not c.event)
                contender(endpoint,false)
                c.advance(3600)
                assert(countTimers(c)==0 and #c.sends==count)
            end)
        end
    end
    for _,mode in ipairs({"nil","false","throws"}) do
        case("Q161 failed partial child timer creation "..mode,function()
            local endpoint={}
            local c=setup({endpoint=endpoint})
            local timer=c.env.timer
            c.env.timer=function(delay,callback)
                local handle=timer(delay,callback)
                if delay~=2 then return handle end
                if mode=="throws" then error("registered without handle") end
                if mode=="false" then return false end
            end
            assert(not c.queue.start(IDs))
            local r=c.queue.result()
            assert(r.state=="api_error" and r.cleanupStatus=="failed" and #r.cleanupErrors==1)
            assert(countTimers(c)==1)
            contender(endpoint,false)
            c.advance(3600)
            assert(#c.sends==0 and countTimers(c)==0)
        end)
    end
    case("Q161 failed metadata cancellation cannot authorize a child send",function()
        local endpoint={}
        local c=setup({endpoint=endpoint})
        c.metaReady=false
        assert(c.queue.start(IDs))
        c.timers[3].Cancel=function()return false end
        c.metaReady=true
        c.metadata(2840)
        local r=assert(c.queue.result())
        assert(r.state=="api_error" and r.cleanupStatus=="failed" and r.cleanupErrors[1]=="metadata")
        assert(r.completed==0 and #c.sends==0 and countTimers(c)==1)
        contender(endpoint,false)
        c.advance(3600)
        assert(countTimers(c)==0 and #c.sends==0)
    end)
    case("Q161 stale handles cannot affect a later confirmed owner",function()
        local endpoint={}
        local first=setup({endpoint=endpoint})
        assert(first.queue.start(IDs));first.queue.stop()
        local second=setup({endpoint=endpoint})
        assert(second.queue.start({2840}))
        for _,timer in ipairs(first.timers) do timer.callback() end
        first.oldEvent("BIDS_UPDATED")
        first.oldOutbound("SendSearchQuery",itemKey(2840))
        first.oldMetadata(2840)
        assert(second.queue.status()=="quiet" and #first.sends==0)
        second.advance(3600)
        local r=assert(second.queue.result())
        assert(r.state=="done" and r.cleanupStatus=="complete" and #second.sends==1 and countTimers(second)==0)
        contender(endpoint,true)
    end)
    case("Q161 repeated failed acquisitions remain inert and collectible",function()
        local weak=setmetatable({},{__mode="k"})
        local total=100
        for _=1,total do
            local endpoint={}
            weak[endpoint]=true
            local c=setup({endpoint=endpoint})
            assert(c.queue.start(IDs))
            c.timers[4].Cancel=function()error("permanent failure")end
            c.queue.stop()
            assert(countTimers(c)==1 and c.queue.result().cleanupStatus=="failed")
            contender(endpoint,false)
            c.advance(3600)
            assert(countTimers(c)==0 and #c.sends==0 and not c.event)
        end
        collectgarbage("collect");collectgarbage("collect")
        assert(next(weak)==nil)
    end)
    for _,mode in ipairs({"exact","earlier","fraction earlier","wrong key","wrong event type","wrong signal","after pair","reentry"}) do
        case("Q162 retained key timestamp "..mode,function()
            local c=setup({live=true})
            local factory=app.newNativeAHProbe
            if mode=="reentry" then
                app.newNativeAHProbe=function(env,...)
                    local notify=env.notify
                    env.notify=function(entry)
                        notify(entry)
                        if entry.signal==KEY then c.now=c.now+.001;c.emit(READY) end
                    end
                    return factory(env,...)
                end
            end
            local ok,started=pcall(c.queue.start,{2840})
            app.newNativeAHProbe=factory
            assert(ok and started);c.advance(30)
            local i=assert(c.queue.result()).items[1]
            local event
            for _,e in ipairs(i.attempt.events) do if e.signal==KEY then event=e end end
            assert(event)
            if mode=="exact" then assert(event.at==i.report.signalAt)
            elseif mode=="earlier" then i.report.signalAt=i.attempt.sent.at
            elseif mode=="fraction earlier" then i.report.signalAt=event.at-.0001
            elseif mode=="wrong key" then event.identity="2770/1/0/0"
            elseif mode=="wrong event type" then event.code="reading"
            elseif mode=="wrong signal" then event.signal=UPDATED
            elseif mode=="after pair" then i.report.signalAt=i.attempt.reportCommit.pairAt+.001
            else assert(i.report.signalAt>event.at) end
            assert(app.nativeAHValidateActiveReport(i.start,i.attempt,i.report,i.id)==(mode=="exact" or mode=="reentry"))
        end)
    end
    local function metadataRegistration(total,position,phase,mode)
        local endpoint={}
        local ids={}
        for i=1,total do ids[i]=IDs[i] end
        local c=setup({endpoint=endpoint})
        local itemID=ids[position]
        local ready,started=false,false
        local handle,created,cancelled,ticks=nil,0,0,0
        local first=c.now
        local create,commodity=c.env.timer,c.env.isCommodity
        c.env.isCommodity=function(key)
            if key.itemID==itemID and not ready then
                if phase=="getter" then ready=true;c.metadata(itemID) end
                return nil
            end
            return commodity(key)
        end
        local function signal()
            ready=true
            local metadata=c.metadata
            metadata(itemID)
            metadata(itemID)
        end
        local function disrupt()
            if mode=="stop" then c.queue.stop();c.queue.stop()
            elseif mode=="foreign" then c.foreign("RequestMoreCommoditySearchResults",itemID)
            elseif mode=="metadata deadline" then c.now=c.now+2;signal()
            elseif mode=="item deadline" then c.now=c.now+20;signal()
            elseif mode=="queue deadline" then c.now=first+70;signal() end
        end
        local abort=mode=="stop" or mode=="foreign" or mode:find("deadline",1,true)
        c.env.timer=function(delay,callback)
            if c.queue.status()~="metadata" or started then return create(delay,callback) end
            started=true
            if phase=="before physical" then signal() end
            if phase=="stop before physical" then c.queue.stop() end
            if mode=="throws before physical" then error("no handle") end
            handle=create(delay,function()ticks=ticks+1;callback()end)
            created=created+1
            local cancel=handle.Cancel
            function handle:Cancel()
                cancelled=cancelled+1
                if mode=="refused" then return false end
                if mode=="unconfirmed" then return "wrong result" end
                if mode=="stop in Cancel" then
                    c.queue.stop();c.queue.stop();c.oldMetadata(itemID)
                    assert(c.queue.result().cleanupStatus=="pending")
                    contender(endpoint,false)
                end
                cancel(self)
                if mode=="throws after remove" then error("removed without acknowledgment") end
            end
            if phase=="after physical" then signal() end
            if phase~="after handle" then disrupt() end
            if not c.queue.result() then
                local p=c.queue.progress()
                assert(p.state=="metadata" and p.childState==nil and #c.sends==position-1)
            else
                assert(c.queue.result().cleanupStatus=="pending")
            end
            contender(endpoint,false)
            if mode=="nil handle" then return nil end
            if mode=="invalid handle" then return {} end
            if mode=="throws after physical" then error("physically installed") end
            return handle
        end
        c.queue.start(ids)
        if phase~="getter" then
            while not started and not c.queue.result() do assert(c.now<first+25);c.advance(.05) end
            assert(started)
        end
        if phase=="after handle" then signal() end
        c.advance(90)
        local r=assert(c.queue.result())
        local failed=mode=="refused" or mode=="unconfirmed" or mode:find("throws",1,true) or mode:find("handle",1,true)
        local stopped=mode=="stop" or mode=="stop in Cancel" or phase=="stop before physical"
        local expected=failed and "api_error" or stopped and "stopped" or mode=="foreign" and "foreign"
            or mode=="metadata deadline" and "metadata_unavailable" or abort and "timeout" or "done"
        local successful=expected=="done"
        assert(r.state==expected,r.state.." vs "..tostring(expected))
        assert(r.cleanupStatus==(failed and "failed" or "complete"))
        assert(#r.cleanupErrors==(failed and 1 or 0))
        assert(r.completed==(successful and total or position-1) and #c.sends==r.completed and c.more==0)
        for i=1,r.completed do assert(r.items[i].report.itemID==ids[i]) end
        if phase=="getter" or mode=="throws before physical" then
            assert(created==0 and cancelled==0 and ticks==0)
        else
            local unreturned=mode=="nil handle" or mode=="invalid handle" or mode=="throws after physical"
            local retried=mode=="refused" or mode=="unconfirmed" or mode=="throws after remove"
            assert(created==1 and cancelled==(unreturned and 0 or retried and 2 or 1))
            assert(ticks==((unreturned or mode=="refused" or mode=="unconfirmed") and 1 or 0))
        end
        assert(countTimers(c)==0 and not c.event and not c.env.observer.handler)
        if handle then handle.callback() end
        c.oldMetadata(itemID);c.oldEvent(READY);c.advance(3600)
        assert(#c.sends==r.completed and c.queue.status()==expected)
        contender(endpoint,not failed and (successful or position==1))
    end
    for total=1,3 do
        for position=1,total do
            for _,phase in ipairs({"getter","before physical","after physical","after handle"}) do
                case(("Q171 metadata %d/%d %s accepted"):format(position,total,phase),function()
                    metadataRegistration(total,position,phase,"accepted")
                end)
            end
            for _,phase in ipairs({"after physical","after handle"}) do
                for _,mode in ipairs({"refused","unconfirmed","throws after remove","stop in Cancel"}) do
                    case(("Q171 metadata %d/%d %s %s"):format(position,total,phase,mode),function()
                        metadataRegistration(total,position,phase,mode)
                    end)
                end
            end
        end
    end
    for position=1,3 do
        for _,mode in ipairs({"stop","foreign","metadata deadline","item deadline","queue deadline",
            "nil handle","invalid handle","throws before physical","throws after physical"}) do
            case(("Q171 metadata at position %d interrupted by %s"):format(position,mode),function()
                metadataRegistration(3,position,"after physical",mode)
            end)
        end
        case("Q171 stop before physical metadata registration at position "..position,function()
            metadataRegistration(3,position,"stop before physical","stop")
        end)
    end
    for _,target in ipairs({"run","item","child deadline","child quiet","transition"}) do
        for _,before in ipairs({true,false}) do
            case(("Q171 stop during %s registration, before physical=%s"):format(target,tostring(before)),function()
                local endpoint={}
                local c=setup({endpoint=endpoint})
                local create=c.env.timer
                local registered,retired,ticks,n=0,0,0,0
                c.env.timer=function(delay,callback)
                    n=n+1
                    local match=({run=1,item=2,["child deadline"]=3,["child quiet"]=4})[target]==n
                        or (target=="transition" and c.queue.status()=="transition")
                    if not match then return create(delay,callback) end
                    local function stopInside()
                        c.queue.stop()
                        assert(c.queue.result().cleanupStatus=="pending")
                        contender(endpoint,false)
                    end
                    if before then stopInside() end
                    local h=create(delay,function()ticks=ticks+1;callback()end)
                    registered=registered+1
                    local cancel=h.Cancel
                    function h:Cancel()
                        retired=retired+1
                        assert(c.queue.result().cleanupStatus=="pending")
                        return cancel(self)
                    end
                    if not before then stopInside() end
                    return h
                end
                c.queue.start(IDs);c.advance(3600)
                local r=assert(c.queue.result())
                assert(r.state=="stopped" and r.cleanupStatus=="complete" and #r.cleanupErrors==0)
                assert(registered==1 and retired==1 and ticks==0 and countTimers(c)==0 and not c.event)
                assert(r.completed==(target=="transition" and 1 or 0) and #c.sends==r.completed and c.more==0)
                contender(endpoint,r.completed==0)
            end)
        end
    end
    for _,scope in ipairs({"parent","child"}) do
        for _,before in ipairs({true,false}) do
            case(("Q171 stop during %s listener registration, before binding=%s"):format(scope,tostring(before)),function()
                local endpoint={}
                local c=setup({endpoint=endpoint})
                local original=c.env.listen
                local installed,cancels=0,0
                local function intercept(fn,on,...)
                    if not on then return fn(on,...) end
                    if before then c.queue.stop() end
                    local reply=fn(on,...)
                    if not before then c.queue.stop() end
                    assert(c.queue.result().cleanupStatus=="pending")
                    contender(endpoint,false)
                    return reply
                end
                c.env.listen=function(on,...)
                    if on then installed=installed+1 else cancels=cancels+1 end
                    if scope=="child" then return original(on,...) end
                    return intercept(original,on,...)
                end
                local factory=app.newNativeAHProbe
                if scope=="child" then
                    app.newNativeAHProbe=function(env,...)
                        local logical=env.listen
                        env.listen=function(on,...)return intercept(logical,on,...)end
                        return factory(env,...)
                    end
                end
                local ok=pcall(c.queue.start,IDs)
                app.newNativeAHProbe=factory
                assert(ok)
                local r=assert(c.queue.result())
                assert(r.state=="stopped" and r.cleanupStatus=="complete" and #r.cleanupErrors==0)
                assert(installed==1 and cancels==1 and not c.event and not c.env.observer.handler)
                assert(countTimers(c)==0 and #c.sends==0)
                contender(endpoint,true)
            end)
        end
    end
    case("Q171 loss of event ingress before send locks the endpoint",function()
        local endpoint={}
        local c=setup({endpoint=endpoint})
        assert(c.queue.start(IDs))
        c.env.observer.handler=nil
        c.advance(90)
        local r=assert(c.queue.result())
        assert(r.state=="api_error" and r.cleanupStatus=="failed" and r.cleanupErrors[1]=="observer binding")
        assert(#c.sends==0 and countTimers(c)==0 and not c.event)
        contender(endpoint,false)
    end)
    for _,omitted in ipairs({0,1,2}) do
        case("Q172 absent key with early omission "..omitted,function()
            local c=setup({live=true})
            local send=c.env.send
            c.env.send=function(k)
                send(k)
                for _=1,(omitted>0 and omitted+8 or 0) do c.emit(META,k.itemID) end
            end
            assert(c.queue.start({2840}));c.advance(30)
            local i=assert(c.queue.result()).items[1]
            local a=i.attempt
            assert(a.omitted==omitted and a.sent.sequence==2)
            assert(app.nativeAHValidateActiveReport(i.start,a,i.report,i.id))
            local key
            for _,event in ipairs(a.events) do if event.signal==KEY then key=event end end
            assert(key and key.sequence>a.sent.sequence)
            key.signal=META
            assert(not app.nativeAHValidateActiveReport(i.start,a,i.report,i.id))
        end)
    end
    case("Q172 genuinely displaced post-send key remains valid",function()
        local c=setup({live=true})
        local emit=c.emit
        c.emit=function(event,...)
            emit(event,...)
            if event==KEY then for _=1,35 do emit(META,2840) end end
        end
        assert(c.queue.start({2840}));c.advance(30)
        local i=c.queue.result().items[1]
        assert(i.attempt.omitted>i.attempt.sent.sequence)
        for _,event in ipairs(i.attempt.events) do assert(event.signal~=KEY) end
        assert(app.nativeAHValidateActiveReport(i.start,i.attempt,i.report,i.id))
    end)
    return cases,function(n,live)
        return setup({count=n,live=live})
    end
end
