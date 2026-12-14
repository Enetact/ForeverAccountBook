-- Player-controlled outdoor planning. Coordinates are taken from existing guides and saved scans.
local _,ns=...
local J,Q,N,G,P=ns.Journey,ns.Guide,ns.Nav,ns.Gear,ns.Planner
local A={};ns.ActivityMap=A
local layers={
    {"Quest log","quest","6ee0c6",134332},{"Gear rewards","reward","f0c989",132637},
    {"Dungeon entrances","entrance","d8b2ff",133739},{"Farm landmarks","farm","ffad86",133785},
    {"Trail stops","trail","91cafe",134269},{"Quest circuit","circuit","6ee0c6",134400},
    {"Saved places","places","91cafe",134344},{"Gathering","gather","a4df93",134708},
    {"Compass","compass","f0c989",134269}
}
A.layers=layers
local by={}
for _,l in ipairs(layers) do by[l[2]]=l end
local function selected(c) return by[c.activityFilter] end
local function enabled(c,key) return not (c.activityMuted and c.activityMuted[key]) end
function A.filter(c,key)
    c.activityFilter=by[key] and key or nil
    if c.activityFilter and c.activityMuted then c.activityMuted[key]=nil end
    ns.Navigate(112,1)
end
function A.here(c)
    c.activityMap=nil
    ns.Navigate(112,1)
end
function A.zone(c,map)
    c.activityMap=map
    ns.Navigate(112,1)
end
local function recorded(c,maps)
    local ctx=Q.context(c,c.gear~=nil)
    local linked,batch={},{}
    local function quest(id,gear)
        local q=Q.quest(ctx,id)
        local p,step,actual=Q.destination(ctx,q,batch)
        local a=N.copy(p)
        if not a or (a.x==0 and a.y==0) then return end
        local live=ctx.live[id]
        local name=live and live.title or q.name
        local hit=c.gear and ctx.best[id]
        local gain=hit and hit.verdict=="Upgrade" and (hit.gain or 0)>0
        if gear and not gain then return end
        local key=gear and "reward" or "quest"
        local s=step
        if actual and actual.id~=id then s=s.."   •   "..actual.name end
        if gain then s=s.."   •   "..hit.name..string.format(" +%.1f pts",hit.gain) end
        a.label=name;a.link=id;a.key=key;a.detail=s
        a.ready=live and live.done;a.gain=gain and hit.gain or nil
        local t=maps[a.map] or {};t[#t+1]=a;maps[a.map]=t
        linked[id]={key=key,reward=gain}
    end
    for _,v in ipairs(c.active or {}) do quest(v.id,false) end
    if c.gear then
        local n=0
        for _,v in ipairs(Q.picks(ctx,3)) do
            if n>=60 then break end
            if (v.verdict=="Upgrade" or v.verdict=="Future") and not linked[v.questKey] then
                quest(v.questKey,true)
                if linked[v.questKey] then n=n+1 end
            end
        end
    end
    return linked
end
local function data(c)
    local maps,available=ns.MapPins.catalog(c,c.activityAll==true)
    local here=available and c==J.player() and N.here() or nil
    local linked=recorded(c,maps)
    local zones,counts,choices={}, {}, {}
    local filter=selected(c)
    local best
    for map,points in pairs(maps) do
        local group={map=map,points={},gains=0,ready=0}
        for _,p in ipairs(points) do
            local k=p.key or p.layer.key
            local copy=k=="circuit" and linked[p.link.questKey]
            local dupe=copy and not filter and (enabled(c,copy.key) or copy.reward and enabled(c,"reward"))
            local hit=p.gain and enabled(c,"reward") and (not filter or filter[2]=="reward")
            counts[k]=(counts[k] or 0)+1
            if p.gain and k=="quest" then counts.reward=(counts.reward or 0)+1 end
            if not dupe then
                if (enabled(c,k) or hit) and (not filter or filter[2]==k or hit) then
                    p.key=hit and (filter or not enabled(c,k)) and "reward" or k
                    group.points[#group.points+1]=p
                    if p.gain then group.gains=group.gains+1 end
                    if p.ready then group.ready=group.ready+1 end
                end
            end
        end
        local n=#group.points
        if n>0 then
            choices[map]=group
            zones[#zones+1]=group
            if not best or n>#best.points or n==#best.points and map<best.map then best=group end
        end
    end
    local map=c.activityMap or here and here.map or c.fabPoint and c.fabPoint.map or best and best.map
    local g=choices[map] or {map=map,points={},gains=0,ready=0}
    return {owner=c,zones=zones,map=map,title=map and N.zone(map) or "Choose a zone",here=here,counts=counts,
        group=g,count=#g.points,gains=g.gains,ready=g.ready,filter=filter and filter[1] or "All visible",available=available}
end
function A.summary(c) return data(c) end
local function location(c,p)
    local k=p.key
    local l=by[k]
    local pt=N.copy(p)
    local extra=p.detail or p.layer and p.layer.hint or l[1]
    if k=="entrance" and ns.DungeonPrep then extra="Outdoor approach. Right-click for the readiness checklist." end
    local r={name=p.label or l[1],kind=l[1],value=string.format("%.1f, %.1f",pt.x,pt.y),icon=l[4],loc=pt,tint=l[3],
        note=l[1].."   •   "..string.format("%.1f, %.1f",pt.x,pt.y),key=k,score=p.ready and 4 or p.gain and 3 or k=="quest" and 2 or k=="compass" and 1 or 0}
    r.extra=extra.."\nClick for directions. Right-click for details. Shift-click to add a trail stop. Ctrl-click for World Map."
    r.action=function(mouse)
        if ns.QuestMap and ns.QuestMap.modified(mouse) then
            if k=="quest" or k=="reward" then ns.QuestMap.showQuest(c,p.link)
            else ns.QuestMap.showPoint(c,pt) end
        elseif mouse=="RightButton" then
            if k=="quest" or k=="reward" then ns.QuestPaths.open(c,p.link)
            elseif k=="entrance" then ns.DungeonPrep.open(c,p.link)
            elseif k=="farm" then ns.Farming.review(c,p.link)
            elseif k=="trail" then ns.Navigate(106,1)
            elseif k=="circuit" then ns.Navigate(87,2)
            elseif k=="gather" then ns.Navigate(57,2)
            else ns.Navigate(41,k=="places" and 2 or 1) end
        elseif G.read(IsShiftKeyDown) then ns.Trails.add(c,pt)
        elseif c~=J.player() then P.message="Choose Current for directions. Right-click to review the location."
        elseif not ns.MapPins.outdoors() then P.message="Directions are available outdoors after combat."
        elseif k=="quest" or k=="reward" then Q.follow(c,p.link)
        elseif k=="trail" then
            local a=ns.Trails.points(c)[p.link]
            if a and a.map==pt.map and a.x==pt.x and a.y==pt.y and a.label==pt.label then ns.Trails.follow(c,p.link)
            else P.message="Trail changed. Select the stop again." end
        elseif k=="circuit" and p.link.action then p.link.action("LeftButton")
        else
            local ok,msg=N.set(c,pt)
            if not ok then P.message=msg else ns.MapPins.refresh() end
        end
    end
    return r
end
function A.rows(c,m,query,s)
    if not s or s.owner~=c then s=data(c) end
    local out={}
    if m==4 then
        for _,l in ipairs(layers) do
            local k=l[2]
            out[#out+1]={name=l[1],icon=l[4],note="Dashboard only   •   "..(s.counts[k] or 0).." references across zones",
                kind="Layer",value=enabled(c,k) and "Visible" or "Hidden",action=function()
                    c.activityMuted=c.activityMuted or {}
                    c.activityMuted[k]=enabled(c,k) or nil
                    if c.activityFilter==k then c.activityFilter=nil end
                end}
        end
        return out,"Choose layers for All visible. Native World Map settings stay separate."
    end
    if m==3 then
        for _,v in ipairs(s.zones) do
            local map=v.map
            out[#out+1]={name=N.zone(map),kind="#"..map,icon=134269,value=#v.points.." points",
                note=v.gains.." reward leads   •   "..v.ready.." ready to turn in"..(map==s.map and "   •   Selected" or ""),
                action=function() A.zone(c,map) end}
        end
        table.sort(out,function(a,b) if a.name~=b.name then return a.name<b.name end;return a.kind<b.kind end)
        return out,"Choose a zone to preview the locations matching your layers.","No visible points. Check Layers."
    end
    local text=(query or ""):lower():match("^%s*(.-)%s*$")
    for _,p in ipairs(s.group.points) do
        local r=location(c,p)
        if text=="" or (r.name.." "..r.note.." "..r.extra):lower():find(text,1,true) then
            if s.here and s.here.map==s.map then
                local x,y,measured=N.vector(s.here,p)
                if measured then
                    r.distance=math.sqrt(x*x+y*y)
                    r.note=r.note.."   •   "..math.floor(r.distance+.5).." yd"
                end
            end
            local dist=r.distance and math.floor(r.distance+.5).." yd" or r.value
            local label=p.ready and "Turn in" or p.gain and string.format("+%.1f pts",p.gain) or r.kind
            r.brief=label.."   •   "..dist
            if m==2 then r.note=p.detail or r.note end
            out[#out+1]=r
        end
    end
    table.sort(out,function(a,b)
        if not c.activityNear and a.score~=b.score then return a.score>b.score end
        if a.distance~=b.distance then return (a.distance or math.huge)<(b.distance or math.huge) end
        if a.name~=b.name then return a.name<b.name end
        if a.value~=b.value then return a.value<b.value end
        return a.key<b.key
    end)
    out.mapID=s.map;out.here=s.here
    return out,"Ctrl-click for World Map. Right-click to inspect. Shift-click to add a trail stop.",
        text~="" and "No matches here." or "No matching locations here. Try Zones or Layers."
end
