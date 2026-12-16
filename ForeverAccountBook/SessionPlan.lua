-- Personal time budgets. Only preferences persist. Routes and tracked goals are read-only.
local _,ns=...
local S={};ns.SessionPlan=S
local C,Q,N,J,G,P=ns.Circuits,ns.Guide,ns.Nav,ns.Journey,ns.Gear,ns.Planner
local goals={"Balanced","Leveling","Gear","Reputation","Dungeons","Attunements","Completion","Gold"}
local budgets={15,30,45,60,90,120}
local icons={134269,132337,132637,134332,133739,134344,134376,133784}
local edits=setmetatable({},{__mode="k"})
local function state(c)
    local a=edits[c]
    if not a then a={skip={},order={},undo={}};edits[c]=a end
    return a
end
local function go(m) return function() ns.Navigate(117,m) end end
local function one(list,value,default)
    for _,v in ipairs(list) do if v==value then return v end end
    return default
end
local function settings(c)
    local a=c and type(c.sessionPlan)=="table" and c.sessionPlan or {}
    return {goal=one(goals,a.goal,"Balanced"),minutes=one(budgets,a.minutes,60),
        leads=a.leads~=false,groups=a.groups==true,gather=a.gather==true,localOnly=a.localOnly==true}
end
local function copy(t)
    local out={}
    for k,v in pairs(t) do out[k]=v end
    return out
end
function S.preferences(c)
    local a=state(c)
    return copy(a.skip),copy(a.order)
end
local function remember(a)
    local stack=a.undo
    stack[#stack+1]={skip=copy(a.skip),order=copy(a.order),selected=a.selected}
    if #stack>20 then table.remove(stack,1) end
end
function S.undo(c)
    local a=state(c)
    local old=table.remove(a.undo)
    if old then a.skip,a.order,a.selected=old.skip,old.order,old.selected end
    go(1)()
end
local function change(c,key,value)
    local a=settings(c)
    local view=state(c)
    if key=="goal" and value~=a.goal and #view.order>0 then
        remember(view)
        view.order={}
    end
    view.selected=nil
    a[key]=value;c.sessionPlan=a
    go(1)()
end
local function edit(c,s,v,how)
    local a=state(c)
    remember(a)
    if how=="exclude" then a.skip[v.key]=v.title;a.selected=nil
    elseif how=="restore" then a.skip[v.key]=nil
    elseif how=="reset" then a.skip={};a.order={};a.selected=nil
    else
        local order={}
        for _,x in ipairs(s.steps) do if x.key~=v.key then order[#order+1]=x.key end end
        table.insert(order,how,v.key)
        a.order=order
    end
    go(1)()
end
local function group(q)
    return q.kind=="dungeon" or q.kind=="raid" or q.kind=="elite" or q.kind=="pvp" or q.kind=="group"
end
local function gain(r)
    return r and r.verdict=="Upgrade" and (r.gain or 0)>0 and r.gain or 0
end
local function classify(s,ctx,v)
    local q,c=v.q,ctx.c
    local live=ctx.live[q.id]
    local access=ctx.steps[q.id]
    local delta=(q.level or 0)-(c.level or 0)
    local fit=delta>=-5 and delta<=3 and (q.level or 0)>0
    local left=c.xpMax and c.xp and c.xpMax-c.xp or 0
    local xp,money=q.xp or 0,q.money or 0
    local rep=q.reputation or ""
    local progress,total=0,0
    for _,line in ipairs(live and live.objectives or {}) do
        total=total+1
        if line:sub(1,3)=="[+]" then progress=progress+1 end
    end
    v.work=v.turn and 2 or not live and 3 or group(q) and 25 or math.max(5,12-2*progress)
    local why=v.turn and "Ready to turn in" or live and "In log" or v.sourceName
    if progress>0 and not v.turn then why=progress.."/"..total.." objectives done" end
    local score=(v.turn and 95 or live and 38 or 0)+(v.tracked and 25 or 0)+(fit and 9 or 0)+progress*5
    local goal=s.goal
    if v.gain>0 then
        score=score+18+math.min(v.gain,20)
        if goal=="Gear" then
            score=score+220
            why=string.format("%s+%.1f pts",v.future and "Later " or "",v.gain)
        end
    end
    if goal=="Leveling" and fit then
        score=score+160+math.min(50,xp/100)
        why=xp>0 and xp.." base XP" or "Near your level"
        if left>0 and xp>=left and v.turn then score=score+25;why=left.." XP to level" end
    elseif goal=="Reputation" and rep:find(" +",1,true) then
        local match=s.faction and (", "..rep):find(", "..s.faction.." +",1,true)
        score=score+(match and 320 or 165)
        why=(match and s.faction or "Rep gain")..(rep:find(" -",1,true) and " • loss too" or "")
    elseif goal=="Dungeons" and (q.kind=="dungeon" or v.dungeon) then
        score=score+205;why=q.kind=="dungeon" and "Dungeon quest" or "Dungeon prerequisite"
    elseif goal=="Attunements" and (v.access or access and access.group.item) then
        score=score+205;why=v.access or access.group.name
    elseif goal=="Completion" then
        if v.turn then score=score+200
        elseif v.live then score=score+70
        elseif q.next or v.target then score=score+40;why="Chain progress" end
    elseif goal=="Gold" and money>0 then
        score=score+165+math.min(90,math.sqrt(money));why=J.money(money).." base"
    end
    if money<0 then score=score-30;why=why.." • payment" end
    v.why,v.score=why,score
end
local function candidates(c,s)
    local ctx=C.context(c,true)
    local pool,seen,by,batch={},{},{},{}
    local function offer(id,source,optional)
        if type(id)~="number" or id<=0 or id~=math.floor(id) or seen[id] then return end
        seen[id]=true
        local q=Q.quest(ctx,id)
        if optional and (not q.observed or q.repeatable or q.event) then return end
        local step,reason=C.resolve(ctx,q,{},batch)
        if not step then
            if not optional and reason~="Turned in" then s.wait[#s.wait+1]={q=q,reason=reason} end
            return
        end
        local m=step.p.map
        local k=step.q.id
        local blocked
        if not s.allowGroup and not step.turn and (group(step.q) or group(q) and not step.live) then blocked="Group lead"
        elseif (s.localOnly or optional) and (not s.origin or m~=s.origin.map) then blocked="Outside current map" end
        if blocked then
            if not optional then s.wait[#s.wait+1]={q=q,reason=blocked} end
            return
        end
        local v=by[k]
        if not v then
            v=step;v.p=N.copy(step.p);by[k]=v;pool[#pool+1]=v
            v.key="q"..k;v.title=step.title or step.q.name;v.sourceName=source
            v.reward=ctx.best[k];v.gain=gain(v.reward)
        end
        if not optional and source~="Log" then v.tracked=true end
        if k~=id then
            v.target=v.target or q
            if q.kind=="dungeon" then v.dungeon=true end
            local link=ctx.steps[id]
            if link and link.group.item then v.access=link.group.name end
            local future=ctx.best[id]
            if gain(future)>v.gain then v.future=q;v.gain=future.gain;v.reward=future;v.target=q end
        end
    end
    offer(c.guideWatch,"Compass")
    for _,id in ipairs(c.routeQuests or {}) do offer(id,"My route") end
    for _,id in ipairs(c.questStars or {}) do offer(id,"Tracker") end
    for _,id in ipairs(c.pathPins or {}) do offer(id,"Saved path") end
    for _,g in ipairs(c.goals or {}) do
        if g.kind=="quest" then offer(g.id,"Quest goal")
        elseif g.kind=="item" and ns.CatalogByID then
            local item=ns.CatalogByID(g.id)
            local held=G.inventory(c).quantities[g.id]
            if item and (not held or held.gear+held.bags+held.bank<(g.qty or 1)) then offer(item.questID,"Item goal") end
        end
    end
    for _,a in ipairs(c.active or {}) do offer(a.id,"Log") end
    if s.goal=="Attunements" then
        for _,g in ipairs(ns.Chains(c)) do
            if g.item and not G.inventory(c).quantities[g.item] then
                for _,step in ipairs(g.steps) do
                    if not ctx.done[step[1]] then offer(step[1],g.name);break end
                end
            end
        end
    end
    if s.leads and s.origin then
        -- Reuse Guide's cached, level-filtered shortlist. Never scan the atlas for every stop.
        local picks=Q.picks(Q.context(c),2)
        for i=1,math.min(#picks,64) do offer(picks[i].questKey,"Local lead",true) end
    end
    for _,v in ipairs(pool) do classify(s,ctx,v) end
    if s.gather and not s.gatherPaused and s.origin and ns.GatherRoutes then
        local seenPoint={}
        for _,p in ipairs(ns.GatherRoutes.nearby(c,s.origin.map) or {}) do
            if N.copy(p) and p.map==s.origin.map and (p.x~=0 or p.y~=0) then
                local key=string.format("g%s.%d.%.2f.%.2f",p.routeID or "",p.map,p.x,p.y)
                if not seenPoint[key] then
                    seenPoint[key]=true
                    pool[#pool+1]={key=key,p=N.copy(p),title=p.label or p.profession or "Patrol",stage="Patrol",
                        work=5,why=p.profession or "Gathering",patrol=p.routeID,source="Patrol area",score=s.goal=="Gold" and 82 or 12}
                end
            end
        end
    end
    return pool
end
-- A single local projection per candidate is enough. No cross-map distance or path claims.
local function visit(from,v)
    if not from then return 3,"Unknown origin" end
    if from.p.map~=v.p.map then return 8,"Map change reserve" end
    if not from.measured or not v.measured then return 3,"Travel reserve" end
    local d=math.sqrt((from.x-v.x)^2+(from.y-v.y)^2)
    return math.ceil(d/300),nil,d
end
local function order(s,pool,a)
    local basis,manual={},{}
    local at
    if s.origin then
        basis[s.origin.map]=s.origin;at={p=s.origin,x=0,y=0,measured=true}
    end
    for i,k in ipairs(a.order) do manual[k]=i end
    for _,v in ipairs(pool) do
        local p=v.p
        basis[p.map]=basis[p.map] or p
        v.x,v.y,v.measured=N.vector(basis[p.map],p)
        if manual[v.key] then v.score=10000-100*manual[v.key];v.manual=true end
    end
    local patrols=0
    for _=1,12 do
        local best,rank
        for _,v in ipairs(pool) do
            if not v.index and not a.skip[v.key] and (v.q or patrols<2) then
                local travel,route,yards=visit(at,v)
                local cost=v.work+travel
                local score=v.score-(v.manual and 0 or 7*(yards and yards/300 or travel))
                if s.used+cost<=s.minutes and (not best or score>rank or (score==rank and v.key<best.key)) then
                    best,rank=v,score
                    v.cost,v.route,v.yards=cost,route,yards
                end
            end
        end
        if not best then break end
        if best.yards then best.route=string.format("%.0f yd direct",best.yards) end
        s.used=s.used+best.cost;s.count=s.count+1
        if not best.q then patrols=patrols+1 end
        best.index=s.count;best.eta=s.used
        s.steps[s.count]=best;at=best
        if best.key==a.selected then s.selection=best end
    end
    if not a.selected then s.selection=s.steps[1] end
end
function S.snapshot(c,opts)
    local s=settings(c)
    -- Let the level coach reserve time for other activities without changing
    -- saved session settings or the order of manually pinned quests.
    if opts then
        s.minutes=opts.minutes;s.goal=opts.goal;s.groups=opts.groups
        s.gather=false;s.localOnly=opts.localOnly
    end
    s.steps={};s.wait={};s.exclusions={};s.used=0;s.count=0;s.excluded=0
    if not c then return s end
    local a=state(c)
    for key,title in pairs(a.skip) do s.exclusions[#s.exclusions+1]={key=key,title=title} end
    table.sort(s.exclusions,function(x,y) return x.key<y.key end)
    s.excluded=#s.exclusions;s.canUndo=#a.undo>0;s.custom=#a.order>0
    s.allowGroup=s.groups or s.goal=="Dungeons" or s.goal=="Attunements"
    s.free=J.free(c)
    s.gatherPaused=s.gather and s.free~=nil and s.free<=0
    s.repair=c.durability and c.durability<=.25
    s.warning=s.gatherPaused and "Bags full • Gathering paused" or s.free and s.free<=0 and "Bags full"
        or s.repair and "Check repairs" or s.free and s.free<=3 and "Low bag space"
    if c==J.player() and (not ns.MapPins or ns.MapPins.outdoors()) then s.origin=N.here() end
    if s.goal=="Reputation" and ns.Renown then
        local _,name=ns.Renown.selected(c);s.faction=name
    elseif s.goal=="Gear" then
        local profile,automatic=G.upgradeProfile(c)
        if profile then s.profile=(automatic and "" or "Plan • ")..profile.name end
    end
    order(s,candidates(c,s),a)
    return s
end
S.summary=S.snapshot
function S.describe(c,s)
    s=s or S.snapshot(c)
    return s.goal.."   •   "..s.count.." stops","~"..s.used.." / "..s.minutes.." min   •   "..s.excluded.." excluded",s.used/s.minutes
end
local function picker(c,list,current,key,title,menu,entry)
    return function()
        local choices={}
        for i,value in ipairs(list) do
            local label=key=="minutes" and value.." minutes" or value
            choices[i]=entry(label,function() change(c,key,value) end,key=="minutes" and 134376 or icons[i],value==current)
        end
        menu(title,choices)
    end
end
function S.toolbar(c,t,m,tile,action,menu,entry)
    local s=S.snapshot(c)
    local mode=picker(c,goals,s.goal,"goal","Plan for",menu,entry)
    local time=picker(c,budgets,s.minutes,"minutes","Time available",menu,entry)
    tile(1,"GOAL",s.goal,s.faction or s.profile or "Change focus",134269,mode,"6ee0c6")
    tile(2,"TIME BUDGET",s.minutes.." min","~"..s.used.." min planned",134376,time,"f0c989")
    tile(3,"PLAN",s.count.." stops",s.warning or (s.custom and "Custom order" or "View route"),134332,go(1),"91cafe")
    tile(4,"EXCLUDED",s.excluded.." hidden",#s.wait>0 and #s.wait.." need review" or "Review or restore",134400,go(4),"d8b2ff")
    local v=s.selection
    if m==2 and v then
        action("Edit",function()
            local choices={}
            local function add(label,how)
                choices[#choices+1]=entry(label,function() edit(c,s,v,how) end,134332)
            end
            if v.index>1 then add("Move first",1);add("Move earlier",v.index-1) end
            if v.index<s.count then add("Move later",v.index+1) end
            add("Exclude this stop","exclude")
            if s.canUndo then choices[#choices+1]=entry("Undo",function() S.undo(c) end,134400) end
            menu(v.title,choices)
        end)
    elseif s.canUndo then action("Undo",function() S.undo(c) end) end
    return {owner=c,tab=t,data=s}
end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134269}
end
local function planRow(c,s,v)
    local id=v.q and v.q.id
    local note=v.why.."   •   "..v.route
    if v.gain and v.gain>0 and s.goal~="Gear" then note=note..string.format("   •   %s+%.1f",v.future and "Later " or "",v.gain) end
    local r=row(v.index.."   "..v.title,note,v.stage,"~"..v.cost.." min",function(mouse)
        if mouse=="RightButton" then edit(c,s,v,"exclude")
        elseif G.read(IsShiftKeyDown) then edit(c,s,v,1)
        else state(c).selected=v.key;go(2)() end
    end,v.reward and v.reward.icon or v.turn and 134376 or not id and 134183 or 134332)
    r.questKey=id;r.progress=v.eta/s.minutes
    r.extra=N.format(v.p).."\n"..v.source.."   •   ~"..v.eta.." min into plan\nClick to inspect. Shift-click to go first. Right-click to exclude."
    if id then r.extra=r.extra.."\nCtrl-click to preview on the World Map." end
    if v.gain and v.gain>0 then r.verdict=v.future and "Future" or "Upgrade" end
    return r
end
local function navigate(c,v,follow)
    if c~=J.player() or not ns.MapPins.outdoors() then P.message="Choose Current outdoors after combat.";return end
    local x,y=v.p.x,v.p.y
    for _,current in ipairs(S.snapshot(c).steps) do
        local p=current.p
        if current.key==v.key and current.stage==v.stage and p.map==v.p.map and math.abs(p.x-x)<.05 and math.abs(p.y-y)<.05 then
            if follow then
                local ok,why=N.set(c,{map=p.map,x=p.x,y=p.y,label=v.stage.." • "..v.title},v.q and v.q.id)
                if not ok then P.message=why end
            elseif v.q then ns.QuestMap.showQuest(c,v.q.id)
            else ns.QuestMap.showPoint(c,p,v.title) end
            return
        end
    end
    P.message="The stop changed. Review the new plan."
end
-- A reported flight point is a reminder only. No travel inference, route or time adjustment.
local function public(v) return not (issecretvalue and issecretvalue(v)) end
local function text(v)
    if not public(v) or type(v)~="string" or #v>120 or not v:find("%S") or v:find("[|%c]") then return end
    return v
end
local function knownFlight(map)
    local api=C_TaxiMap
    if type(api)~="table" or type(api.GetTaxiNodesForMap)~="function" then return end
    local nodes=api.GetTaxiNodesForMap(map)
    if not public(nodes) or type(nodes)~="table" then return end
    for i=1,64 do
        local node=nodes[i]
        if public(node) then
            if node==nil then break end
            if type(node)=="table" and public(node.isUndiscovered) and node.isUndiscovered==false then
                local name=text(node.name)
                if name then return name end
            end
        end
    end
end
local function travelNotes(c,s,v,list)
    if c~=J.player() or not ns.MapPins or not ns.MapPins.outdoors() then return end
    local map=v.p.map
    local flight=G.read(knownFlight,map)
    local bind=text(G.read(GetBindLocation))
    if flight then
        list[#list+1]=row("Known flight point • "..flight,"Check current connections and fare at a flight master.",
            "Destination","Map",function() ns.QuestMap.show(c,map) end,132199)
    end
    local marked
    for _,p in ipairs(type(c.fieldSpots)=="table" and c.fieldSpots or {}) do
        if type(p)=="table" and p.kind=="Flight" and (p.map==map or s.origin and p.map==s.origin.map) then
            local copy=N.copy(p)
            if copy and (copy.x~=0 or copy.y~=0) then
                marked=marked or copy
                if copy.map==map then marked=copy;break end
            end
        end
    end
    if marked then
        local r=row("My flight note",marked.label.." • "..N.format(marked),"Saved mark","Map",
            function() ns.QuestMap.showPoint(c,marked,marked.label) end,134269)
        r.extra="Personal note only. Check that this character has learned the point."
        list[#list+1]=r
    end
    if bind then
        list[#list+1]=row("Hearth • "..bind,"Check your hearthstone and cooldown before planning a return.","Bind","Bags",
            function() ns.Navigate(3,1) end,134414)
    end
end
local function inspect(c,s,v)
    local q=v.q
    local out={
        row(v.title,v.why.."   •   "..v.route.."   •   "..v.source,v.stage,"~"..v.cost.." min",go(1)),
        row("World Map",N.format(v.p),"Preview","Open",function() navigate(c,v,false) end),
        row("Follow this stop","Replaces your compass destination only.","Compass","Follow",function() navigate(c,v,true) end),
    }
    out[1].extra=s.goal.."   •   "..(v.sourceName or v.stage).."\n~"..v.work.." min here + "..(v.cost-v.work).." min travel allowance."
    out[1].progress=v.eta/s.minutes
    if q then
        if v.target then
            out[#out+1]=row("Prerequisite for "..v.target.name,"Inspect the later step and other requirements.","Chain","Path",
                function() ns.QuestPaths.open(c,v.target.id) end,134344)
        end
        if v.reward then
            local r=v.reward
            out[#out+1]=row((v.future and "Later • " or "")..r.name,r.delta or r.note or "Compare with equipped gear.",
                G.labels[r.slot] or "Gear",r.gain and string.format("%+.1f pts",r.gain) or "Compare",
                function() ns.Insights.open(c,r) end,r.icon)
        end
        local rewards={}
        if q.xp and q.xp>0 then rewards[#rewards+1]=q.xp.." base XP" end
        if q.money and q.money~=0 then rewards[#rewards+1]=(q.money<0 and "Costs " or "")..J.money(q.money) end
        if q.reputation then rewards[#rewards+1]=q.reputation end
        local r=row("Rewards and choices",#rewards>0 and table.concat(rewards,"   •   ") or "Check the live quest panel.",
            "Reference","Review",function() Q.open(c,q.id,3) end,133784)
        r.extra=r.note;out[#out+1]=r
        out[#out+1]=row("Guide and objectives","Verify level, prerequisites and available branches.","Quest","Open",function() Q.open(c,q.id) end,134332)
    else
        local route=v.patrol and ns.Farming.route(v.patrol)
        local r=row("Gathering patrol","Search near this point. Node spawns and prices are unknown.",v.why,
            route and "Review" or "~5 min",route and function() ns.GatherRoutes.review(c,v.patrol) end or go(1),134183)
        if route then r.extra=route.title.."\n"..route.loop.."\n"..route.risk end
        out[#out+1]=r
    end
    travelNotes(c,s,v,out)
    if v.index>1 then out[#out+1]=row("Move earlier","Swap with the preceding stop.","Order","Up",function() edit(c,s,v,v.index-1) end) end
    if v.index<s.count then out[#out+1]=row("Move later","Swap with the following stop.","Order","Down",function() edit(c,s,v,v.index+1) end) end
    out[#out+1]=row("Exclude this stop","Restore it from Excluded or use Undo.","Plan","Exclude",function() edit(c,s,v,"exclude") end)
    return out
end
local options={
    {"leads","Local quest leads","Include near-level pickups. Check availability at the giver."},
    {"localOnly","Current map only","Requires your character's outdoor position."},
    {"groups","Group leads","Dungeons and Attunements always include group leads."},
    {"gather","Gathering detours","Up to two patrol areas for your professions on the current map."}
}
function S.rows(c,m,s)
    if not c then return {},"","Choose a character." end
    s=s or S.snapshot(c)
    local list={}
    if m==2 then
        if s.selection then list=inspect(c,s,s.selection) end
        return list,"Use Edit to move or hide. Confirm rewards on the live quest panel.","No current selection. Pick a stop from Plan."
    elseif m==3 then
        for _,v in ipairs(options) do
            local key=v[1]
            list[#list+1]=row(v[2],v[3],"Include",s[key] and "On" or "Off",function() change(c,key,not s[key]) end)
        end
        list[#list+1]=row("Bag space",s.gatherPaused and "Patrols paused until you free a slot." or "Leave space for quest items and loot.",
            "Last scan",s.free and math.max(0,s.free).." free" or "Unknown",function() ns.Navigate(100,1) end,133633)
        local condition=c.durability and math.floor(c.durability*100).."%" or "Unknown"
        local tip=s.repair and "Repair before leaving. Check food and reagents." or "Review food, drinks, reagents and repair needs."
        local prep=row("Repairs and supplies",tip,"Lowest gear",condition,function() ns.Navigate(114,1) end,134063)
        prep.extra="Click for your shopping list."..(c.repair and " Last repair quote • "..J.money(c.repair) or "")
        list[#list+1]=prep
        list[#list+1]=row("Reset order and exclusions","Keeps your routes, goals and compass intact.","Session","Reset",function() edit(c,s,nil,"reset") end)
        if s.goal=="Reputation" then
            list[#list+1]=row("Reputation focus",s.faction or "Review faction goals.","Standings","Choose",function() ns.Navigate(66,1) end)
        end
        return list,"Click GOAL or TIME BUDGET above. Reordering and exclusions last until reload."
    elseif m==4 then
        for _,v in ipairs(s.exclusions) do
            list[#list+1]=row(v.title,"Restore to the eligible pool if it still fits.","Hidden","Restore",function() edit(c,s,v,"restore") end)
        end
        for _,v in ipairs(s.wait) do
            list[#list+1]=row(v.q.name,v.reason,"Needs review","Guide",function() Q.open(c,v.q.id) end)
        end
        return list,"Hidden stops and quest checks. Settings and remaining time still apply.","Nothing excluded or waiting for review."
    end
    for _,v in ipairs(s.steps) do list[#list+1]=planRow(c,s,v) end
    local hint=s.origin and "Click to inspect. Shift-click first, right-click exclude. Times are estimates." or "Position unknown. Estimates use travel reserves. Review each map before leaving."
    if s.warning then hint=s.warning..". Open Options for bags and supplies. Click a stop to inspect." end
    return list,hint,s.gatherPaused and "Free a bag slot to resume gathering. Check Options." or "No eligible stops fit. Check Excluded, allow local leads or increase the budget."
end
