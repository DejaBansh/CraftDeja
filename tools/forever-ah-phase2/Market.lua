-- SPDX-License-Identifier: MIT
local _, addon = ...
local rules={normal="Normal",pvp="PvP",rp="RP",["rp-pvp"]="RP-PvP",hardcore="Hardcore"}
local houses={horde="Horde",alliance="Alliance",neutral="Blackwater",blackwater="Blackwater"}
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok then return value end
end

local function detectRuleset()
    local enum=Enum and Enum.GameRule
    local active=C_GameRules and C_GameRules.IsGameRuleActive
    local function flag(name)
        if enum and type(enum[name])=="number" then return read(active,enum[name]) end
    end
    local hc,rp,pvp=flag("HardcoreRuleset"),flag("RPRuleset"),flag("PvPRuleset")
    local hardcore=read(C_GameRules and C_GameRules.IsHardcoreActive)
    if type(hc)=="boolean" and type(hardcore)=="boolean" and hc~=hardcore then return nil,"ruleset_conflict" end
    if type(hc)~="boolean" then hc=hardcore end
    local detected
    if hc==true then detected="Hardcore"
    elseif hc==false and type(rp)=="boolean" and type(pvp)=="boolean" then
        if rp then detected=pvp and "RP-PvP" or "RP"
        else detected=pvp and "PvP" or "Normal" end
    end
    return detected,nil,{Hardcore=hc,RP=rp,PvP=pvp}
end

-- A capability is not a data migration. Only compare records with their own build.
local clients={
    ["71346"]={market=true,transport=true},
    ["71427"]={market=true,transport=true,vendor=true,trainer=true,value=true,attempt=true},
    ["71542"]={market=true,vendor=true,trainer=true,value=true,attempt=true},
}
function addon.clientBuild(feature,source)
    if type(GetBuildInfo)~="function" then return nil end
    local ok,version,b,_,ui=pcall(GetBuildInfo)
    if not ok or version~="1.60.1" or ui~=16001 then return nil end
    -- Older market checks accepted numeric builds. No coercion of other strings.
    if (feature=="market" or feature=="transport") and (b==71346 or b==71427) then b=tostring(b) end
    local allowed=clients[b]
    if not allowed or not allowed[feature] or source~=nil and source~=b then return end
    if WOW_PROJECT_ID~=nil and WOW_PROJECT_ID~=18 or WOW_PROJECT_CAMELOT~=nil and WOW_PROJECT_CAMELOT~=18 then return end
    if b=="71542" and (WOW_PROJECT_ID~=18 or WOW_PROJECT_CAMELOT~=18) then return end
    return b
end

local function environment()
    if not addon.clientBuild("market") then return nil,"unsupported_client" end
    local region=read(GetCurrentRegion)
    if type(region)~="number" or region<=0 or region%1~=0 then return nil,"region_unknown" end
    local faction=read(UnitFactionGroup,"player")
    if faction~="Alliance" and faction~="Horde" then return nil,"faction_unknown" end
    local player=read(UnitGUID,"player")
    if type(player)~="string" or not player:find("%S") then return nil,"player_unknown" end
    local rule,reason,flags=detectRuleset()
    if reason then return nil,reason end
    for _,getter in pairs({GetRealmName,GetNormalizedRealmName}) do
        local realm=read(getter)
        local hint=type(realm)=="string" and rules[realm:lower()]
        if hint and rule and hint~=rule then return nil,"ruleset_conflict" end
        rule=rule or hint
    end
    local open=AuctionHouseFrame and AuctionHouseFrame:IsShown()
    local location,house
    if open then
        local npc=read(UnitGUID,"npc")
        local entry=type(npc)=="string" and npc:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
        if entry then
            location="npc:"..entry
            local side=read(UnitFactionGroup,"npc")
            if side=="Alliance" or side=="Horde" then house=side end
        else
            local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
            if type(map)=="number" and map>0 then location="map:"..map end
        end
    end
    local prefix="Forever/"..region.."/"
    return {prefix=prefix,profile=prefix..player.."/"..faction,faction=faction,
        rule=rule,flags=flags,open=open,location=location,house=house}
end

-- Store preferences per character. Only region, ruleset and auction house partition prices.
function addon.resolveMarket(root,selection,requireOpen)
    local env,reason=environment()
    if not env then return nil,reason end
    if requireOpen and not env.open then return nil,"house_closed" end
    if root.markets~=nil and type(root.markets)~="table" then return nil,"invalid_preferences" end
    local profile=root.markets and root.markets[env.profile]
    if profile~=nil and type(profile)~="table" then return nil,"invalid_preferences" end
    profile=profile or {}
    local rule,house=env.rule,env.house
    if selection then
        local mode,side=selection:lower():match("^(%S+) +(%S+)$")
        local requested,place=rules[mode],houses[side]
        if not requested or not place then return nil,"market_usage" end
        if (rule and requested~=rule) or (house and place~=house) then return nil,"market_conflict" end
        rule,house=requested,place
    else
        if rule and profile.rule and profile.rule~=rule then return nil,"ruleset_conflict" end
        rule=rule or profile.rule
        local saved=env.open and env.location and profile[env.location]
        if house and saved and house~=saved then return nil,"market_conflict" end
        house=house or saved or (not env.open and profile.last)
    end
    if type(rule)~="string" or rules[rule:lower()]~=rule then return nil,"ruleset_unknown" end
    local function contradicts(flag,expected)
        return type(flag)=="boolean" and flag~=expected
    end
    if contradicts(env.flags.Hardcore,rule=="Hardcore") or
        (rule~="Hardcore" and (contradicts(env.flags.RP,rule=="RP" or rule=="RP-PvP")
        or contradicts(env.flags.PvP,rule=="PvP" or rule=="RP-PvP"))) then return nil,"ruleset_conflict" end
    if type(house)~="string" or houses[house:lower()]~=house then return nil,"house_unknown" end
    if house~="Blackwater" and house~=env.faction then return nil,"market_conflict" end
    if selection or requireOpen then
        if env.open and not env.location and not env.house then return nil,"location_unknown" end
        root.markets=root.markets or {}
        if rule~=profile.rule then profile={rule=rule} end
        if env.location then profile[env.location]=house end
        profile.last=house
        root.markets[env.profile]=profile
    end
    return env.prefix..rule.."/"..house,nil,env.profile
end