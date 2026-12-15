-- Offline only. Compare the last Phase 5.6 pair of each original TXT with the unpacked candidate.
local app={}
for _,file in ipairs({"Economy","VendorReagents","ProfitTest"}) do
    assert(loadfile(arg[1].."/"..file..".lua"))("Replay",app)
end
local all,targets=app.profitPlan(app.hybridOptions("hybrid all"),nil,true)
local missing,why={},{}
for _,id in ipairs(app.catalogueIDs()) do missing[id]=true end
for _,id in ipairs(targets) do assert(missing[id]);missing[id]=nil end
for _,list in pairs(app.testCatalog) do
    for spell,r in pairs(list) do
        for id in pairs(r.ingredients) do
            if missing[id] then why[id]=app.referenceOutputs[spell] and "self" or "unmapped" end
        end
    end
end
why[3371]="vendor"
local counts={}
for id in pairs(missing) do
    local cause=assert(why[id]);counts[cause]=(counts[cause] or 0)+1
    print("extra",id,cause)
end
print("delta",counts.vendor,counts.self or 0,counts.unmapped)
assert(counts.vendor==1 and counts.unmapped==51)
assert(#targets==2382 and #app.catalogueIDs()==2434)
local function minsum(rows)
    local low,q=nil,0
    for p,n in pairs(rows) do low=math.min(low or p,p);q=q+n end
    return low,q
end
local function replay(path)
    local data,keys,details,current,other,raw,miss,failed,stamp
    for line in io.lines(path) do
        if line:find("^START ") then current=nil end
        if line:find("^Replicate | nur Vergleich") then data,keys,details,other,raw,miss,failed={},{},{},{},{},0,0 end
        if data then
            local k,id,bad,tail=line:match("^K|((%d+)/%d+/0/0)|(%d+)(.*)")
            if k then
                local t={}
                for p,q in tail:gmatch("|(%d+)=(%d+)") do t[tonumber(p)]=tonumber(q) end
                data[k]={id=tonumber(id),bad=tonumber(bad),tiers=t}
                keys[tonumber(id)]=k
            end
            local i,p,q=line:match("^R | (%d+) | (%d+) | (%d+)")
            if i then other[i]=other[i] or {};other[i][tonumber(p)]=tonumber(q) end
            local key,item,n=line:match("^Vergleich ((%d+)/%d+/0/0) | Stufen %d+ | Stück %d+ | unklar (%d+)")
            if key then
                keys[tonumber(item)]=key
                data[key]={id=tonumber(item),bad=tonumber(n),tiers=other[item] or {}}
            end
            local x,y,z=line:match("^G1 Los | (%d+) | (%d+) | (%d+) | Info=false | LinkID=false")
            if x then
                miss=miss+1
                if z%y==0 and tonumber(z)>0 then
                    raw[x]=raw[x] or {};raw[x][z/y]=(raw[x][z/y] or 0)+y
                else failed=failed+1 end
            end
            stamp=tonumber(line:match("^Marktübersicht gespeichert .* | (%d+)")) or stamp
            local dk,at=line:match("^(%d+/%d+/0/0) | Neu | (%d+)")
            if dk then current={rows={},at=tonumber(at)};details[dk]=current end
            local pr,qty=line:match("^%d+ | (%d+) | (%d+) | %d+ | %a+")
            if pr and current then current.rows[tonumber(pr)]=(current.rows[tonumber(pr)] or 0)+qty end
        end
    end
    local n,empty,partial,checked,same,exact,less,more=0,0,0,0,0,0,0,0
    for key,v in pairs(data) do
        n=n+1
        if v.bad>0 then partial=partial+1 end
        if not next(v.tiers) then empty=empty+1 end
        local d=details[key]
        if d then
            checked=checked+1
            local p,q=minsum(v.tiers)
            local u,w=minsum(d.rows)
            if p==u then same=same+1 end
            if q<w then less=less+1 elseif q>w then more=more+1 end
            local equal=true
            for price,count in pairs(v.tiers) do if d.rows[price]~=count then equal=false end end
            if equal and w==q then exact=exact+1 end
            assert(d.at>=stamp)
            print("detail",key,d.at-stamp,p,u,q,w,v.bad)
        end
    end
    local snap={scope="Forever/3/Normal/Horde",at=stamp,source="replicate",items=data}
    local plan,ids,stats=app.shortlist(all,snap.scope,snap,keys,stamp+200,{inspect=function()end})
    print("report",path,"IDs",n,"partial",partial,"empty",empty,"rawUnknown",miss,"invalid",failed)
    print("comparison",checked,"equalMin",same,"equalTiers",exact,"less",less,"more",more,"missing",stats.missing,"hits",stats.positive,"targets",#ids)
    local first=path:find("043824")
    assert(same==(first and 6 or 14) and less==29 and exact==0)
    assert(stats.positive==(first and 104 or 97) and miss==(first and 274 or 160) and failed==0)
    -- Only the legacy sample exports raw lots, so project hints for these keys only.
    for id,tiers in pairs(raw) do
        local k=keys[tonumber(id)]
        if k then data[k].hints=tiers end
    end
    local expanded,checks,withHints=app.shortlist(all,snap.scope,snap,keys,stamp+200,{inspect=function()end})
    assert(expanded and #checks<=29 and withHints.missing==stats.missing)
    print("sampleHints",withHints.positive,#checks)
    assert(n==(first and 525 or 529) and stats.missing==(first and 1802 or 1813) and checked==29 and #ids<=29)
end
for j=2,#arg do replay(arg[j]) end
