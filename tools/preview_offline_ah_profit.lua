-- SPDX-License-Identifier: MIT
-- From the project root: lua tools/preview_offline_ah_profit.lua 171 2 deDE
local profession, crafts, locale, page = tonumber(arg[1] or "171"), tonumber(arg[2] or "2"),
    arg[3] or "deDE", tonumber(arg[4] or "1")
assert(profession and crafts and crafts >= 1 and crafts % 1 == 0 and page and page >= 1 and page % 1 == 0,
    "usage: professionID crafts deDE|enUS [page] [partial]")
local scenario = assert(loadfile("tools/fixtures/OfflineAHProfitScenario.lua"))()
local render, renderOrder = assert(loadfile("tools/OfflineAHProfitView.lua"))()
local partial, options = false,{}
local index = 5
while arg[index] do
    if arg[index]=="partial" then partial=true
    elseif arg[index]=="--fee-unknown" then options.feeUnknown=true
    elseif arg[index]=="--order" and arg[index+1] and not options.selection then
        index=index+1
        local selection, text = {},arg[index]
        assert(text~="" and not text:find(",,",1,true) and text:sub(1,1)~="," and text:sub(-1)~=",","expected recipeID=crafts[,recipeID=crafts]")
        for entry in text:gmatch("[^,]+") do
            local id, amount = entry:match("^([1-9]%d*)=([1-9]%d*)$")
            assert(id,"expected recipeID=crafts")
            selection[#selection+1] = {recipeID=tonumber(id),crafts=tonumber(amount)}
        end
        options.selection=selection
    else error("unknown or incomplete argument: "..arg[index]) end
    index=index+1
end
local session=assert(scenario(profession,crafts,partial,nil,options))
local names=locale=="deDE" and session.names.de or session.names.en
if session.order then print(renderOrder(session.order,locale,names))
else print(render(session.summary,locale,names,page)) end
