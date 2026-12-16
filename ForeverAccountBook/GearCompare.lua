-- Resolve selections against current scoring, retaining only compact references across logins.
local _,ns=...
local G,I,P,J=ns.Gear,ns.Insights,ns.Planner,ns.Journey
local B={views=setmetatable({},{__mode="k"})}
ns.GearCompare=B
local function ref(r)
    if not r then return end
    return {id=r.id,source=r.source,questID=r.questID,link=r.link,name=r.name,slot=r.slot,level=r.level}
end
function B.view(c)
    local v=B.views[c]
    if v then return v end
    if ns.checking then return {slot=1} end
    local slot=I.pref(c,"slot")
    if not G.labels[slot] then
        local best
        for _,item in pairs(I.best(c)) do
            if not best or item.gain>best.gain or item.gain==best.gain and item.slot<best.slot then best=item end
        end
        slot=best and best.slot or 1
    end
    v={slot=slot}
    B.views[c]=v
    return v
end
function B.slot(c,n)
    if not G.labels[n] then return end
    B.views[c]={slot=n,include=B.view(c).include}
    ns.Navigate(89,2)
end
local function exact(a,b)
    return a and b and a.id==b.id and a.source==b.source and a.questID==b.questID and a.link==b.link
end
local function same(a,b)
    return a and b and a.id==b.id and (a.link==b.link or not a.link or not b.link or a.link=="item:"..a.id or b.link=="item:"..b.id)
end
function B.pick(c,item,side)
    if not item or not G.labels[item.slot] then return end
    local v=B.view(c)
    if v.slot~=item.slot then v[1]=nil;v[2]=nil;v.slot=item.slot end
    if item.level and item.level>(c.level or 0) then v.include=true end
    local other=3-side
    if same(item,v[other]) then v[other]=nil end
    v[side]=ref(item)
    ns.Navigate(89,v[other] and 1 or other+1)
end
-- A quest reward's equipment requirement can be much lower than its acquisition level.
function B.questAccess(c,r)
    if r.source=="Quest" and r.questID and ns.Guide then
        local ctx=ns.Guide.context(c)
        local q=ns.Guide.quest(ctx,r.questID)
        local gate=ns.Guide.state(ctx,q)
        local e=ns.QuestEligibility and ns.QuestEligibility.resolve(ctx,r.questID)
        if e and not ctx.live[r.questID] and (not e.eligible or e.id~=r.questID) and e.status~="done" then
            gate=(e.id~=r.questID and "Earlier   •   "..e.q.name or "Check access").."   •   "..e.reason
        end
        if not ctx.live[r.questID] and not ctx.done[r.questID] then
            if (q.min or 0)>0 and (c.level or 0)>=q.min then gate="Min "..q.min.."   •   "..gate
            elseif (q.min or 0)<=0 and (q.level or 0)<=0 and
                (e and e.status=="unknown" or gate=="Verify quest" or gate=="Check giver" or gate=="Check log") then
                gate="Check access   •   Quest level unknown"
            end
        end
        return gate,q.name,ctx.live[r.questID]~=nil
    end
end
function B.source(c,r)
    local gate,name=B.questAccess(c,r)
    if gate then return "Quest   •   "..gate.."   •   "..(name or r.note) end
    return (r.level and r.level>1 and "Lv "..r.level.."   •   " or "")..r.source.."   •   "..r.note
end
local function better(a,b)
    local x,y=a.score or -1e10,b.score or -1e10
    if x~=y then return x>y end
    if a.id~=b.id then return a.id<b.id end
    if a.source~=b.source then return a.source<b.source end
    return (a.questID or 0)<(b.questID or 0)
end
local function options(c,v)
    local current=I.candidates(c,v.slot)
    local future=v.include and (c.level or 60)<60
    local a=B.cache
    if a and a.c==c and a.current==current and a.slot==v.slot and a.future==future then return a.list end
    local list={}
    for _,r in ipairs(current) do list[#list+1]=r end
    if future then
        for _,r in ipairs(ns.UpgradeRows(c,5,v.slot,nil,60)) do list[#list+1]=r end
    end
    table.sort(list,better)
    B.cache={c=c,current=current,slot=v.slot,future=future,list=list}
    return list
end
local function resolve(list,selection,other)
    for _,r in ipairs(list) do
        if selection then
            if exact(r,selection) or not selection.source and same(r,selection) then return r end
        elseif not same(r,other) and r.score then return r end
    end
end
function B.pair(c)
    local v=B.view(c)
    local list=options(c,v)
    local a=resolve(list,v[1],v[2])
    local b=resolve(list,v[2],a)
    return a,b
end
function B.delta(a,b)
    if not a or not b then return "Choose two items for the same slot" end
    if not a.score or not b.score then return "Incomplete item stats   •   Inspect both tooltips" end
    if (a.slot==16 or a.slot==17) and (a.twoHand~=b.twoHand or not a.gain or not b.gain) then
        return "Review both hands before replacing a weapon"
    end
    local diff=b.score-a.score
    if math.abs(diff)<.005 then return "Same weighted score" end
    return string.format("%s leads by %.2f weighted points",diff>0 and "Right" or "Left",math.abs(diff))
end
function B.save(c)
    local a,b=B.pair(c)
    if not a or not b then P.message="Choose both items before saving.";ns.Changed();return end
    local pairs=c.savedPairs or {}
    for _,p in ipairs(pairs) do
        if p.slot==a.slot and exact(a,p[1]) and exact(b,p[2]) then P.message="This pair is already saved.";ns.Changed();return end
    end
    if #pairs>=24 then P.message="Remove a saved pair first. The limit is 24.";ns.Changed();return end
    table.insert(pairs,1,{ref(a),ref(b),slot=a.slot,at=J.clock()});c.savedPairs=pairs
    P.message="Saved comparison   •   "..G.labels[a.slot];ns.Changed()
end
local function saved(c)
    local rows={}
    for i,p in ipairs(c.savedPairs or {}) do
        rows[#rows+1]={name=p[1].name.."  /  "..p[2].name,note=date("%d %b %H:%M",p.at).."   •   Recheck with current weights",
            keywords=p[1].id.." "..p[2].id,kind=G.labels[p.slot],icon=G.icon(p[1].id),value="Compare",action=function(mouse)
                if mouse=="RightButton" then
                    ns.Explore.menu("Remove saved comparison?",{{name="Keep pair",fn=function() end},
                        {name="Remove pair",fn=function() if c.savedPairs[i]==p then table.remove(c.savedPairs,i) end end}})
                else
                    B.views[c]={slot=p.slot,ref(p[1]),ref(p[2]),include=(p[1].level or 0)>(c.level or 0) or (p[2].level or 0)>(c.level or 0)}
                    ns.Navigate(89,1)
                end
            end}
    end
    return rows,"Click to recalculate. Right-click to remove a pair.","Choose two items and click Save."
end
function B.rows(c,m)
    if m==4 then return saved(c) end
    local v=B.view(c)
    local out={}
    if m==1 then
        local a,b=B.pair(c)
        if a and b and a.comparisonStats and b.comparisonStats then
            for _,key in ipairs(ns.WeightKeys) do
                local x,y=a.comparisonStats[key] or 0,b.comparisonStats[key] or 0
                if x~=0 or y~=0 then
                    out[#out+1]={name=ns.StatLabel(key),keywords=key,left=x,right=y,delta=y-x}
                end
            end
            table.sort(out,function(x,y)
                if (x.delta==0)~=(y.delta==0) then return y.delta==0 end
                return x.name<y.name
            end)
        end
        return out,"Stats run left to right. Estimates exclude procs and set effects.",
            (v[1] and not a or v[2] and not b) and "Source unavailable. Choose a replacement or include future levels." or "Choose two items with known stats."
    end
    local side=m-1
    for _,r in ipairs(options(c,v)) do
        local chosen=exact(v[side],r)
        local note=B.source(c,r)
        out[#out+1]={id=r.id,name=r.name,note=note,link=r.link,extra=r.extra,quality=r.quality,icon=r.icon or G.icon(r.id),raw=r,
            kind=chosen and "Selected" or G.labels[v.slot],value=r.score and string.format("%.2f pts",r.score) or "Unscored",
            action=function(mouse) if mouse=="RightButton" then ns.ItemMenu(c,r) else B.pick(c,r,side) end end}
    end
    return out,"Choose "..(side==1 and "left" or "right").."  •  "..G.labels[v.slot].."   /   "..#out.." sources. Right-click for item actions.",
        "Choose another slot or enable future levels."
end
