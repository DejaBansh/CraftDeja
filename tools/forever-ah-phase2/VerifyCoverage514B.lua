-- SPDX-License-Identifier: MIT
-- Offline only. Compare the 5.14A data projection with existing source references.
local a={}
local function load(k)assert(loadfile("src/Data/"..k..".lua"))("audit",a) end
for _,k in ipairs({"Catalog","FactionAccess","ForeverRecipeSources","RecipeSourceCorrections","TrainerRecipeMembers","TrainerLocations","ForeverTrainers","VendorLocations","OneForAllSources"}) do load(k) end
local offers,counts,scrolls={}, {},{}
for npc,t in pairs(a.foreverTrainers) do
    for id,o in pairs(t.offers or {}) do
        if o.spellId==id then
            local x=offers[id] or {fees={}}
            if o.level and o.level>0 then x.level=true end
            if next(t.positions or {}) then x.place=true end
            for _,fee in pairs(o.costs or {}) do x.fees[fee]=true end
            offers[id]=x
        end
    end
end
local keys={}
for skill,list in pairs(a.catalog) do
    keys[#keys+1]=skill
    for id,r in pairs(list) do
        counts[id]=(counts[id] or 0)+1
        if r.scroll then scrolls[r.scroll]=(scrolls[r.scroll] or 0)+1 end
    end
end
table.sort(keys)
local fields={"unique","source","trainer","merchant","map","scroll","feeOld","levelOld","spec","rank","rep","binding","purchase","feeNow","ambiguous","missingSource","feeSpread"}
local all={n=0}
print("skill;n;"..table.concat(fields,";"))
local function show(id,x)
    local out={id,x.n}
    for _,k in ipairs(fields) do
        local n=x[k] or 0
        out[#out+1]=("%d (%.1f%%)"):format(n,100*n/x.n)
    end
    print(table.concat(out,";"))
end
for _,skill in ipairs(keys) do
    local x={n=0}
    for id,r in pairs(a.catalog[skill]) do
        local data=a.accessData[id] or {}
        local o=offers[id]
        local t={unique=counts[id]==1,scroll=r.scroll,spec=id==10003 or id==10007 or id==10011 or id==10015,
            ambiguous=counts[id]>1 or r.scroll and scrolls[r.scroll]>1,
            trainer=o or a.trainerRecipeMembers[id] or a.foreverTeacherLists[id],map=o and o.place,levelOld=o and o.level,
            feeOld=o and next(o.fees)}
        if t.feeOld then t.feeSpread=next(o.fees,t.feeOld) end
        for _,list in ipairs({data.routes or {},a.ofaRecipeSources[id] or {}}) do
            for _,v in ipairs(list) do
                if v.id and v.id>0 and (v.kind=="vendor" or v.kind=="trainer") then
                    t[v.kind=="vendor" and "merchant" or "trainer"]=true
                    if v.map and v.x and v.y then t.map=true end
                end
            end
        end
        for _,v in ipairs(a.vendorLocations[r.scroll] or {}) do
            if v.npc then t.merchant=true;if v.map and v.x and v.y then t.map=true end end
        end
        for _,kind in ipairs(data.categories or r.sources or {}) do if kind~="unknown" then t.source=true end end
        t.source=t.source or t.trainer or t.merchant
        t.missingSource=not t.source
        for _,k in ipairs(fields) do if t[k] then x[k]=(x[k] or 0)+1;all[k]=(all[k] or 0)+1 end end
        x.n=x.n+1;all.n=all.n+1
    end
    show(skill,x)
end
show("all",all)
