-- SPDX-License-Identifier: MIT
-- Run the DE/EN 78/150 replay with the real Guide panel instead of the
-- no-op fixture widgets. Check geometry, not the game's actual font rasterizer.
local f=assert(io.open(arg[0]:gsub("VerifyLayout514D.lua","Verify514B1.lua"),"rb"))
local fixture=f:read("*a");f:close()
local start=assert(fixture:find("CreateFrame=widget",1,true))
local finish=assert(fixture:find("local function later",start,true))
local panel=[=[
local width,height=tonumber(arg[5]),tonumber(arg[6])
UIParent={GetWidth=function() return width end,GetHeight=function()return height end}
local labels={}
local function element(kind)
    local b=widget()
    b.kind=kind
    b.EnableMouse,b.RegisterForDrag,b.StartMoving,b.StopMovingOrSizing=noop,noop,noop,noop
    function b:SetPoint(loc,x,y) if loc=="TOPLEFT" then self.x=x;self.y=-y end end
    function b:SetSize(w,h) self.w=w;self.h=h end
    function b:SetScale(v) self.scale=v end
    function b:SetText(t)
        self.text=tostring(t)
        if self.w and self.text~="" then
            local raw=self.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            local txt=raw:gsub("\n","\\n")
            local key=table.concat({self.kind,self.x,self.y,self.w,self.h,txt},"\t")
            if not labels[key] then print("BOX\t"..key);labels[key]=true end
        end
    end
    function b:SetScript(k,fn)
        assert(k~="OnUpdate")
        if k=="OnClick" then buttons[self.x.."/"..self.y]=fn end
        self.scripts[k]=fn
    end
    return b
end
function CreateFrame(kind)
    local b=element(kind)
    if kind=="Frame" then
        panel=b
        function b:CreateFontString()return element("Text")end
        function b:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide() end end
    end
    return b
end
C_Item.GetItemNameByID=function(id)
    return id==3371 and (de and "Leere Phiole" or "Empty Vial") or nil
end
]=]
local checks=[=[
local function geometry()
    assert(panel.scale<=1 and panel.w*panel.scale<=width and panel.h*panel.scale<=height)
    local visible=0
    for _,obj in ipairs(frames) do
        if obj.x then
            assert(obj.x>=0 and obj.y>=0 and obj.x+obj.w<=panel.w and obj.y+obj.h<=panel.h)
            visible=visible+1
        end
    end
    assert(visible>=20 and #panel.rows==6)
    for i=2,6 do assert(panel.rows[i-1].y+panel.rows[i-1].h<=panel.rows[i].y) end
    for i=1,#panel.tabs do
        click(tabX(i),161)
        local pages=tonumber(panel.num.text:match("(%d+)$"))
        assert(pages and pages<200)
        for k=1,pages do click(20,435) end
        for k=1,pages do tab(i,k);click(151,435) end
    end
    print("GEOMETRY",locale,width,height,panel.scale,visible)
end
]=]
if arg[4]=="long" then
    checks=checks.."\napp.recipeNames[7183]=string.rep('Alchimie-Test-',11)..'Elixier'\n"
end
local code=fixture:sub(1,start-1)..panel..fixture:sub(finish)
code=code:gsub("        local counts=J.counts",function()return checks.."\n        local counts=J.counts"end,1)
code=code:gsub('        local initial=counts.completed','        geometry()\n        local initial=counts.completed',1)
code=code:gsub('        expect%("policy | value | C"%)','        expect("policy | value | C")\n        geometry()',1)
for _,size in ipairs({{640,480},{1024,768},{1920,1080}}) do
    CraftDejaForeverAHPhaseFiveTests=nil -- fresh synthetic player per screen size
    arg[2],arg[4],arg[5],arg[6]="-","phaseD",size[1],size[2]
    assert(loadstring(code))()
end
