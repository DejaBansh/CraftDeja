-- SPDX-License-Identifier: MIT
-- Shared Forever port for the offline coordinator and the isolated Phase 2 candidate.
local getters={
    "MakeItemKey","GetItemKeyInfo","HasFullBidResults","IsThrottledMessageSystemReady",
    "HasSearchResults","GetNumCommoditySearchResults","HasFullCommoditySearchResults",
    "GetCommoditySearchResultsQuantity","GetCommoditySearchResultInfo",
}
local function plain(value)
    return type(value)=="table" and getmetatable(value)==nil
end
local function token(value)
    return (type(value)=="string" and #value>0 and #value<=128)
        or (type(value)=="number" and value>=1 and value<=9007199254740991 and value==math.floor(value))
end

return function(app,newQueue,port)
    assert(plain(port),"expected a plain Forever port")
    local phase2=port.phase2==true and port.offline==nil
    local phase3=port.phase3==true and port.offline==nil
    assert(port.offline==true or (phase2~=phase3 and type(port.readNativeTime)=="function"
        and type(port.verifyNativeContext)=="function"),
        "expected the offline port or a bounded native port")
    local state,clock=port.state,port.clock
    assert(plain(state) and plain(clock),"expected plain simulator state and clock")
    assert(token(state.session) and token(state.owner) and token(state.visit),"missing session, owner or AH visit")
    assert(plain(port.api) and plain(port.observer) and type(port.transport)=="table","missing offline port bindings")
    assert(type(port.listen)=="function" and type(port.timer)=="function"
        and type(port.wall)=="function" and type(port.send)=="function","missing offline transport function")
    local api={}
    for _,name in ipairs(getters) do
        assert(type(rawget(port.api,name))=="function",name.." missing")
        api[name]=port.api[name]
    end
    if port.itemKeys then
        for _,name in ipairs({"GetNumItemSearchResults","HasFullItemSearchResults","GetItemSearchResultsQuantity","GetItemSearchResultInfo"}) do
            assert(type(port.api[name])=="function",name.." missing")
            api[name]=port.api[name]
        end
    end
    local env={
        forever=port,phase2=phase2,phase3=phase3,scope={session=state.session,owner=state.owner,visit=state.visit},
        sendState=state,transport=port.transport,observer=port.observer,
        api=api,timer=port.timer,listen=port.listen,wall=port.wall,
        send=port.send,now=port.sampleTime or function()return rawget(clock,"now")end,
        context=function()return rawget(state,"visit")end,
        preflight=function()if rawget(state,"store")~=true then return "unavailable" end end,
        blocked=function(_,beforeSend)
            if rawget(state,"open")~=true or rawget(state,"purchase") or rawget(state,"combat")
                or (beforeSend and rawget(state,"bids")~=true) then return "busy" end
        end,
        makeKey=function(id)return api.MakeItemKey(id,0,0,0)end,
        isCommodity=function(key)
            local id,pet=rawget(key,"itemID"),rawget(key,"battlePetSpeciesID")
            local identity=app.nativeAHValidateKey(key,id)
            local info=api.GetItemKeyInfo(key)
            if info==nil then return end
            -- 71346 ItemKeyInfo contains ID, species and pet flag; level and suffix
            -- are available in ItemKey, not in this response.
            if not plain(info) or app.nativeAHValidateKey(key,id)~=identity
                or info.itemID~=id or info.battlePetSpeciesID~=pet or info.isPet~=(pet~=0)
                or type(info.isCommodity)~="boolean" or type(info.isEquipment)~="boolean"
                or type(info.itemName)~="string" or type(info.quality)~="number" or type(info.iconFileID)~="number"
                or (info.battlePetLink~=nil and type(info.battlePetLink)~="string")
                or (info.appearanceLink~=nil and type(info.appearanceLink)~="string") then
                if port.itemKeys and port.itemKeys[id] then return nil end
                return false
            end
            return info.isCommodity and pet==0
        end,
    }
    return newQueue(app,env)
end