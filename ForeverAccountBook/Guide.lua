-- Quest planning is local. A likely lead never establishes game eligibility.
local _,ns=...
local G,I,J,P,N=ns.Gear,ns.Insights,ns.Journey,ns.Planner,ns.Nav
local Q={selected={},zones={},revision=0}
ns.Guide=Q
local function text(v) return type(v)=="string" and v~="" and v or nil end
local function qname(id) local v=ns.QuestIndex[id];return v and v.name or "Quest #"..id end
local function norm(s) return (s or ""):lower():gsub("[^a-z]","") end
local function allowed(c,q)
    if q.faction and q.faction~=c.faction and (q.faction=="Horde" or q.faction=="Alliance") then return false end
    if c.class and (q.class and q.class~=c.class or q.classes and not q.classes[c.class]) then return false end
    local race=norm(c.raceToken or c.race)
    if race=="scourge" then race="undead" end
    if text(q.race) and race~="" and (c.raceToken or ns.CurrentLanguage()=="enUS") then
        local ok=false
        for r in q.race:gmatch("[^,]+") do
            local n=norm(r)
            if n==race or n=="all" or (n=="scourge" and race=="undead") then ok=true end
        end
        if not ok then return false end
    end
    return true
end
Q.allowed=allowed
local function known(ctx,id)
    local live=ctx.live[id]
    if live then return live.done and "Turn in" or "In log" end
    if ctx.done[id] then return "Turned in" end
end
local function quest(ctx,id)
    local q=ns.QuestIndex[id]
    if q then return q end
    local a=ctx.live[id]
    return {id=id,name=a and a.title or ctx.label[id] or qname(id),level=a and a.level or 0,min=0,zone="Unassigned"}
end
Q.quest=quest
local function prior(ctx,q)
    local step=ctx.steps[q.id]
    return step and step.before or q.prev or (q.parents and q.parents[1])
end
local function blocked(ctx,q)
    if q.parents and #q.parents>1 then
        -- Multiple incoming links can be faction, rank or story branches.
        -- Prefer the player's observed branch, never invent a required order.
        local open,eligible,missing=0,0,nil
        for _,id in ipairs(q.parents) do
            if id>0 and (not ns.QuestIndex[id] or allowed(ctx.c,ns.QuestIndex[id])) then
                if ctx.live[id] then return id end
                eligible=eligible+1
                if not ctx.done[id] then open=open+1;missing=id end
            end
        end
        if eligible==1 then return missing end
        return nil,open>0
    end
    local id=prior(ctx,q)
    if id and id>0 and not ctx.done[id] and (not ns.QuestIndex[id] or allowed(ctx.c,ns.QuestIndex[id])) then return id end
end
local function state(ctx,q)
    local s=known(ctx,q.id)
    if s then return s end
    if not allowed(ctx.c,q) then return "Other character" end
    local level=ctx.c.level or 0
    if (q.min or 0)>level then return "Needs "..q.min end
    if q.max and q.max>0 and q.max<level then return "Past level" end
    local earlier,branch=blocked(ctx,q)
    if branch then return "Check branches" end
    if earlier then return "Check chain" end
    if q.repReq then return "Check rep" end
    if q.event then return "Event" end
    if q.startItem then return "Starts on item" end
    if q.observed==false then return "Verify quest" end
    return ctx.c.completed and "Check giver" or "Check log"
end
Q.state=state
local function root(ctx,q)
    local seen={}
    for _=1,50 do
        local id=blocked(ctx,q)
        if not id or seen[id] or ctx.live[q.id] or ctx.done[q.id] then return q end
        seen[q.id]=true
        q=quest(ctx,id)
    end
    return q
end
Q.root=root
local function setOf(t)
    local r={}
    for _,k in ipairs(t or {}) do r[k]=true end
    return r
end
local function chainIndex(ctx)
    for _,g in ipairs(ns.Chains(ctx.c)) do
        for i,pair in ipairs(g.steps or {}) do
            local k=pair[1]
            if not ctx.steps[k] then
                ctx.steps[k]={group=g,index=i,before=i>1 and g.steps[i-1][1] or nil}
                ctx.label[k]=pair[2]
            end
        end
    end
end
function Q.context(c,gear)
    local ctx=Q.cache
    if not ctx or ctx.c~=c or ctx.level~=c.level or ctx.liveList~=c.active or ctx.finished~=c.completed or
        ctx.zone~=c.zone or ctx.faction~=c.faction or ctx.class~=c.class or ctx.race~=c.race or ctx.revision~=Q.revision then
        ctx={c=c,level=c.level,liveList=c.active,finished=c.completed,zone=c.zone,faction=c.faction,class=c.class,race=c.race,
            revision=Q.revision,live={},done=setOf(c.completed),steps={},label={},byQuest={},best={},views={}}
        for _,a in ipairs(c.active or {}) do ctx.live[a.id]=a end
        chainIndex(ctx)
        Q.cache=ctx
    end
    if gear then
        local all=I.candidates(c,nil,"Quest")
        if all~=ctx.gear then
            ctx.gear=all;ctx.byQuest={};ctx.best={};ctx.views={}
            for _,r in ipairs(all) do
                local id=r.questID
                if id then
                    local group=ctx.byQuest[id] or {}
                    group[r.id]=r;ctx.byQuest[id]=group
                    local a=ctx.best[id]
                    if not a or (r.gain or -1e9)>(a.gain or -1e9) then ctx.best[id]=r end
                end
            end
        end
    end
    return ctx
end
function Q.queue(c,id)
    c.routeQuests=c.routeQuests or {}
    for i,v in ipairs(c.routeQuests) do
        if v==id then table.remove(c.routeQuests,i);P.message="Removed from My route";return end
    end
    if #c.routeQuests>=60 then P.message="My route has 60 quests. Remove a stop first.";return end
    c.routeQuests[#c.routeQuests+1]=id;P.message="Added to My route  •  "..qname(id)
end
function Q.pin(c,id)
    local ok,err=ns.AddGoal(c,"quest:"..id)
    P.message=ok and "Tracking quest #"..id or err
end
function Q.open(c,id,mode)
    if not id then return end
    if c==J.player() and ns.SelectedCharacter and ns.SelectedCharacter()~=c then
        ns.VisitCharacter(ns.key,40,mode or 1)
        Q.selected[c]=id;ns.Changed()
    else
        local old=Q.selected[c]
        Q.selected[c]=id
        ns.Navigate(40,mode or 1)
        if ns.PrevQuest then ns.PrevQuest(old) end
    end
end
function Q.location(p)
    if not p or not p.map then return "No confirmed coordinates" end
    return N.format(p).."  •  "..(p.legacy and "Classic hint" or p.source or "Reference")
end
local function liveStep(ctx,q,batch)
    local a=ctx.live[q.id]
    if a and ctx.c==J.player() then
        local pt=N.questPoint(q.id,a.title,batch)
        if pt then pt.source="Live waypoint";return pt end
    end
end
local function objectiveDone(live,index)
    local t=live and live.objectives and live.objectives[index]
    return t and t:sub(1,3)=="[+]"
end
-- Do not point at a turn-in while objectives are still unfinished.
function Q.destination(ctx,q,batch)
    if ctx.done[q.id] and not ctx.live[q.id] then return nil,"Turned in" end
    local actual=root(ctx,q)
    local a=ctx.live[actual.id]
    local _,branch=blocked(ctx,actual)
    if not a and branch then return nil,"Check branches",actual end
    local p=liveStep(ctx,actual,batch)
    if p then return p,"Live waypoint",actual end
    if a then
        if a.done then return actual.finish,"Turn in",actual end
        for i,o in ipairs(actual.objectives or {}) do
            if o.map and not objectiveDone(a,o.line or i) then return o,"Objective",actual end
        end
        return nil,"Check live objectives",actual
    end
    if actual.startItem and not actual.start then return nil,"Find starting item",actual end
    return actual.start,actual==q and "Pick up" or "Earlier quest",actual
end
function Q.follow(c,id)
    local ctx=Q.context(c)
    local p,status,actual=Q.destination(ctx,quest(ctx,id))
    if c~=J.player() then P.message="Choose Current to navigate.";return end
    if not p or not p.map then P.message=status.."  •  No known position. Use Steps or enter coordinates.";return end
    local dest={map=p.map,x=p.x,y=p.y,label=(p.legacy and "Classic hint  •  " or "")..status.."  •  "..actual.name}
    local ok,err=N.set(c,dest,id)
    if not ok then P.message=err end
end
function Q.update(c)
    if c~=J.player() or not c.guideWatch then return end
    local ctx=Q.context(c)
    local id=c.guideWatch
    if ctx.done[id] and not ctx.live[id] then
        c.guideWatch=nil;c.fabPoint=nil
        J.notify("Quest","Turned in  •  "..qname(id)..". Choose your next stop in My route.","guide"..id)
        if N.refresh then N.refresh() end
        return
    end
    local p=Q.destination(ctx,quest(ctx,id))
    if p and p.map then
        local saved=P.message;Q.follow(c,id);P.message=saved
    elseif c.fabPoint then
        c.fabPoint=nil
        if N.refresh then N.refresh() end
    end
end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134400}
end
Q.row=row
local function lv(q)
    if (q.level or 0)>0 then return "Lv "..q.level end
    return (q.min or 0)>0 and "Min "..q.min or "Level ?"
end
Q.lv=lv
local function gearNote(r)
    if not r then return "" end
    return r.name..(r.gain and string.format("  %+.1f",r.gain) or "  •  Check stats")
end
local function qrow(ctx,q,note,kind,value)
    local s=state(ctx,q)
    local r=ctx.best[q.id]
    local where=text(q.zone) or "Unassigned"
    local v=row((ctx.live[q.id] and ctx.live[q.id].title or q.name),
        note or (where.."  •  "..(q.starter or q.kind or "Quest").."  •  #"..q.id),kind or lv(q),value or s,
        function(mouse)
            if mouse=="RightButton" then Q.queue(ctx.c,q.id)
            elseif IsShiftKeyDown and IsShiftKeyDown() then Q.follow(ctx.c,q.id)
            else Q.open(ctx.c,q.id) end
        end,r and (r.icon or G.icon(r.id)) or (s=="Turn in" and 132272 or ctx.steps[q.id] and 134332 or 134400))
    v.questKey=q.id
    v.keywords=table.concat({q.id,q.name,where,q.starter or "",q.finisher or "",q.kind or "",r and r.name or ""}," ")
    v.extra=where.."  •  #"..q.id.."  •  "..s..(r and "\n"..gearNote(r) or "").."\nClick for details. Right-click toggles My route. Shift-click for directions. Ctrl-click for World Map."
    v.verdict=(s=="Turn in" or s=="Turned in") and "Upgrade" or (s=="Check chain" and "Future" or nil)
    return v
end
Q.qrow=qrow
local function inRange(c,q)
    local l=c.level or 0
    return allowed(c,q) and (q.min or 0)<=l and (not q.max or q.max<=0 or l<=q.max)
end
local function rank(ctx,q,mode,here)
    local c=ctx.c
    local a=ctx.live[q.id]
    if not a and (ctx.done[q.id] or not inRange(c,q)) then return end
    local r=ctx.best[q.id]
    local upgrade=r and r.gain and r.gain>0 and r.verdict=="Upgrade"
    local l=c.level or 0
    local delta=(q.level or 0)-l
    if mode==3 and not upgrade then return end
    if not a and mode==3 and (delta>3 or (q.level or 0)==0 or q.event or not q.observed) then return end
    if not a and mode~=3 and (delta< -5 or delta>3 or q.event or q.repeatable or (q.level or 0)==0) then return end
    local loc=a and (a.done and q.finish or not a.done and (q.objectives or {})[1]) or nil
    if not a then loc=q.start end
    local localZone=here and loc and loc.map==here.map or (text(c.zone) and c.zone==q.zone)
    local step=ctx.steps[q.id]
    local access=step and step.group.item
    if mode==2 and not localZone then return end
    local missing,branch=blocked(ctx,q)
    if a then missing,branch=nil,nil end
    local score=(a and (a.done and 1200 or 270) or 0)+(localZone and 95 or 0)+(access and 60 or 0)+
        (upgrade and 85+math.min(100,r.gain) or 0)-math.abs(delta)*8-((missing or branch) and 130 or 0)
    if not a and (q.repReq or q.kind=="raid" or q.kind=="elite" or q.kind=="dungeon" or q.kind=="pvp") then score=score-60 end
    if not a and not q.start then score=score-18 end
    if not a and not q.observed then score=score-85 end
    if not a and q.start and q.start.legacy then score=score-35 end
    if loc and here and loc.map==here.map then
        score=score+math.max(0,25-math.sqrt((loc.x-here.x)^2+(loc.y-here.y)^2))
    end
    if mode==3 then score=r.gain-((missing or branch) and 30 or 0)-(q.kind=="dungeon" and 5 or 0) end
    local desc=branch and "Verify branch" or missing and ("Check #"..missing.." first") or a and a.done and (q.finisher or "Turn in") or
        a and ((a.objectives or {})[1] or "In your quest log") or q.starter or q.kind or "Quest"
    local note=(q.zone or "Unassigned").."  •  "..desc
    if upgrade then note=(mode==3 and r.name or gearNote(r)).."  •  "..note end
    local t=qrow(ctx,q,note,lv(q)..(localZone and "  •  Here" or (not a and not q.observed and "  •  Verify" or "")))
    t.score=score
    if mode==3 then t.value=string.format("+%.1f  •  %s",r.gain,t.value);t.verdict=(missing or branch) and "Future" or "Upgrade"
    elseif upgrade and not missing and not branch then t.verdict="Upgrade" end
    return t
end
local function ranked(ctx,mode)
    local here=ctx.c==J.player() and N.here()
    local key="pick"..mode.."."..(here and (here.map.."."..math.floor(here.x/5).."."..math.floor(here.y/5)) or "-")
    if ctx.views[key] then return ctx.views[key] end
    local list={}
    for _,id in ipairs(ns.QuestIDs) do
        local r=rank(ctx,ns.QuestIndex[id],mode,here)
        if r then list[#list+1]=r end
    end
    for id in pairs(ctx.live) do
        if not ns.QuestIndex[id] then
            local r=rank(ctx,quest(ctx,id),mode,here)
            if r then list[#list+1]=r end
        end
    end
    table.sort(list,function(a,b) return a.score>b.score or a.score==b.score and a.questKey<b.questKey end)
    if ctx.lastPick and ctx.lastPick[mode] then ctx.views[ctx.lastPick[mode]]=nil end
    ctx.lastPick=ctx.lastPick or {};ctx.lastPick[mode]=key;ctx.views[key]=list
    return list
end
function Q.picks(ctx,mode)
    if mode==4 then
        local list={}
        for _,g in ipairs(ns.Chains(ctx.c)) do
            if g.item then
                local n,id=0,nil
                for _,step in ipairs(g.steps) do
                    if ctx.done[step[1]] then n=n+1 elseif not id then id=step[1] end
                end
                local i=id or g.steps[#g.steps][1]
                local q=quest(ctx,i)
                local a=qrow(ctx,q,id and ("Next  •  "..q.name.."  •  "..state(ctx,q)) or "Turn-ins recorded. Check the item in your bags.",g.kind,n.." / "..#g.steps)
                a.name=g.name;a.progress=n/#g.steps
                a.action=function() Q.open(ctx.c,i,2) end
                list[#list+1]=a
            end
        end
        list[#list+1]=row("All keys and entry checks","Review required possessions and other entry conditions.","Character","Check",function() ns.Navigate(6) end,134344)
        return list,"Select a route to inspect every recorded step. Check the key before leaving."
    end
    local list=ranked(ctx,mode)
    local hint=mode==3 and "Estimated gear gains. Purple indicates an earlier step to check." or "Check unlocks before traveling. Right-click to add to My route."
    return list,hint,mode==2 and "No matching local leads. Check All quests, another zone or your live log." or "No matching leads. Review the full quest library."
end
