-- SPDX-License-Identifier: MIT
-- Geometry & event routing only. Does not emulate the native font rasterizer.
local dir=assert(arg[1])
local app={}
local function load(k) assert(loadfile(dir.."/"..k..".lua"))("Simulation",app) end
local width,height,scale=1920,1080,1
local frames={}
local function noop() end
local function new(kind)
    local f={scripts={},events={}}
    frames[#frames+1]=f
    function f:SetPoint(_,p,_,x,y) if type(p)=="table" then self.x=x;self.y=y end end
    function f:SetSize(w,h) self.width=w;self.height=h end
    function f:SetScale(s) self.scale=s end
    function f:GetScale()return self.scale end
    function f:CreateFontString()return new("text") end
    function f:SetScript(k,v)self.scripts[k]=v end
    function f:RegisterEvent(k)self.events[k]=true end
    function f:UnregisterAllEvents()self.events={}end
    function f:GetLeft()return self.x end
    function f:GetTop()return height/self.scale+self.y end
    function f:StartMoving() self.moving=true end
    function f:StopMovingOrSizing() self.moving=false end
    function f:RegisterForDrag(key)assert(key=="LeftButton") end
    function f:SetAllPoints(t)self.hit=t end
    return setmetatable(f,{__index=function(_,k)
        if k:match("^(%u)") then return noop end
    end})
end
UIParent={GetWidth=function()return width end,GetHeight=function()return height end,GetEffectiveScale=function()return scale end}
ProfessionsFrame={IsShown=function()return true end,GetLeft=function()return 100 end,GetRight=function()return 1000 end,
    GetEffectiveScale=UIParent.GetEffectiveScale}
CraftDejaForeverAHPhaseFiveTests={}
CreateFrame=new
GameTooltip=new("tooltip")
load("Guide")
if not app.panelLayout then
    local f=app.widgets.panel(790,606,"test")
    assert(frames[#frames].hit and not frames[#frames].scripts.OnDragStart)
    print("G: title has tooltip hit frame without a drag handler")
    return
end
load("SkillView")
for _,dims in ipairs({{1366,768},{1920,1080},{3440,1440}}) do
    for _,s in ipairs({.75,1,1.25,1.5}) do
        width,height,scale=dims[1]/s,dims[2]/s,s
        local db=CraftDejaForeverAHPhaseFiveTests
        db.guidePosition={schema=1,x=0/0,y=-4}
        local f=app.widgets.panel(790,606,"Beruf skillen")
        local bar=frames[#frames]
        assert(bar.width==754 and bar.height==23 and not bar.hit and not bar.scripts.OnClick)
        bar.scripts.OnShow()
        local x=f.x*f.scale
        if width>=1802 then assert(x>=1000) end
        assert(x>=0 and x+790*f.scale<=width+.01 and height+f.y*f.scale>=606*f.scale-.01)
        bar.scripts.OnDragStart()
        assert(f.moving)
        f.x,f.y=120,-60
        bar.scripts.OnDragStop()
        local p=db.guidePosition
        assert(p.x>0 and p.x<=1 and not f.moving and bar.events.UI_SCALE_CHANGED)
        local home=app.widgets.panel(710,490,"Overview")
        local top=frames[#frames]
        top.scripts.OnShow()
        assert(math.abs(home.x*home.scale-p.x*(width-710*home.scale))<.01)
        width,height=width*.65,height*.65
        top.scripts.OnEvent()
        assert(home.x>=0 and (home.x+710)*home.scale<=width+.01 and (-home.y+490)*home.scale<=height+.01)
        top.scripts.OnMouseUp(top,"RightButton")
        assert(not db.guidePosition)
        top.scripts.OnHide();assert(not next(top.events))
        local t=app.widgets.text(f,20,110,740,36,"extremely long label")
        assert(frames[#frames].hit==t)
        print("PASS",dims[1],dims[2],s,x,f.scale)
    end
end
for _,h in ipairs({15,22,32,63}) do
    local data={keep={}}
    for i=1,53 do
        data[i]=string.rep("ä",i%2==1 and 42 or 60)
        if i%2==1 then data.keep[i]=1 end
    end
    local pages=app.skillView.pages(data,function(v)return h+#v/4 end)
    local idx=0
    for _,page in ipairs(pages) do
        local endAt=0
        for _,v in ipairs(page) do
            idx=idx+1
            assert(v.index==idx and v.y>=endAt and v.y+v.h<=224)
            endAt=v.y+v.h
        end
        assert(idx==53 or idx%2==0)
    end
    assert(idx==#data)
end
print("PASS measured variable heights, group integrity, reset, resize, position, no click")
