-- SPDX-License-Identifier: MIT
-- Real entry point, synthetic frames. Stop before unrelated overview paint.
for _,locale in ipairs({"deDE","enUS"}) do
    for i,expected in ipairs({"value","cash","reliable","few","profit","value","profit"}) do
        local actions,selection={},nil
        local app={watch={},skillView={setDefault=function(k)selection=k end}}
        function GetLocale()return locale end
        function CreateFrame()
            local obj={}
            function obj:CreateFontString()return CreateFrame()end
            function obj:SetPoint(_,x,y) self.x=x;self.y=y and -y end
            function obj:SetScript(key,fn) if key=="OnClick" and self.x==22 then actions[self.y]=fn end end
            return setmetatable(obj,{__index=function()return function()end end})
        end
        UIParent={GetWidth=function()return 640 end,GetHeight=function()return 480 end}
        CraftDejaForeverAHPhaseFiveTests={levelPreference=i==7 and "profit" or nil}
        assert(loadfile(arg[1].."/Guide.lua"))("Model",app)
        app.enableGuide({version="Model"},function()error("send")end,function()error("PAINT")end,function()end)
        if i<7 then
            app.home()
            app.home=function()end
            assert(actions[80+(i-1)*68])()
        else
            local ok,err=pcall(app.home)
            assert((ok or err:find("PAINT")) and not actions[80],err)
        end
        assert(selection==expected and CraftDejaForeverAHPhaseFiveTests.levelPreference==expected)
    end
    print("Guide PASS all modes + skip + no repeated welcome",locale)
end
