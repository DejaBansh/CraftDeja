-- SPDX-License-Identifier: MIT
-- Load every package file in TOC order in an empty Lua process.
local dir,build,locale=arg[1],arg[2],arg[3]
local id="CraftDejaForeverAHPhaseFive"
local app={}
local calls=0
local function deny() calls=calls+1;error("unexpected action") end
SlashCmdList={}
WOW_PROJECT_CAMELOT,WOW_PROJECT_ID=18,18
GetLocale=function()return locale end
GetBuildInfo=function()return "1.60.1",build,"",16001 end
GetServerTime=function()return 1000 end
GetTimePreciseSec=function()return 10 end
UnitGUID=function()return "fixture" end
UnitFactionGroup=function()return "Horde" end
GetCurrentRegion=function()return 3 end
date=os.date
C_Timer={After=deny,NewTimer=deny}
C_TradeSkillUI={CraftRecipe=deny}
C_AuctionHouse=setmetatable({},{__index=function()return deny end})
TakeInboxMoney,BuyMerchantItem,BuyTrainerService,UseItemByName=deny,deny,deny,deny
local frames={}
CreateFrame=function()
    local frame={events={}}
    frames[#frames+1]=frame
    function frame:SetScript(name,handler) assert(name~="OnUpdate");self[name]=handler end
    function frame:RegisterEvent(e) self.events[e]=true end
    function frame:UnregisterEvent(e)self.events[e]=nil end
    return frame
end
local seen=0
for line in io.lines(dir.."/"..id..".toc") do
    if line:match("%.lua$") then
        seen=seen+1
        assert(loadfile(dir.."/"..line))(id,app)
    end
end
assert(seen==26)
assert(type(SlashCmdList.CDJFOREVERPHFIVE)=="function")
if build=="71542" or build=="71543" then
    local output
    local keep=print
    print=function(msg) output=msg end
    for _,cmd in ipairs({"replicate 15","start","hybrid all","skillscan","personal","benchmark","sample","watchscan"}) do
        output=nil
        SlashCmdList.CDJFOREVERPHFIVE(cmd)
        assert(output and output:find(build=="71543" and (locale=="deDE" and "nicht unterstützt" or "Unsupported") or "passive",1,true),cmd)
    end
    print=keep
    if build=="71542" then assert(app.guideReadiness()=="passive" and not app.skillSales.frame) end
end
assert(calls==0)
print("PASS",build,locale,seen,#frames,calls)
