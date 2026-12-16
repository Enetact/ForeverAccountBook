-- Quest library, individual quest cards, zone progress and a character-specific route.
local _,ns=...
local Q,N,P,G,I,J=ns.Guide,ns.Nav,ns.Planner,ns.Gear,ns.Insights,ns.Journey
local row,qrow=Q.row,Q.qrow
Q.sections={
    {"Quest guide",134269,{"For you","Near me","Gear quests","Access"}},
    {"Quest library",133741,{"All quests","In log","Turned in","By zone"}},
    {"Quest details",134331,{"Overview","Chain","Rewards","Directions"}},
    {"Navigation",134269,{"Direction","Places","New pin","Options"}},
    {"Gold farms",133784,{"For you","All farms","Route","Markets"}},
    {"Farm log",134939,{"Session","Loot","History","Rankings"}},
    {"People",132333,{"Friends","Party","Recent","Favorites"}},
    {"Group finder",132485,{"Finder","Listings","Group plan","Privacy"}},
    {"Zone planner",134269,{"Level now","Next five","All zones","Progress"}},
    {"My route",132620,{"Queue","Next stop","Goals","Finished"}},
    {"Zone map",134269,{"Nearby","Gear quests","My route","Places"}},
    {"Route builder",132620,{"Balanced","Gear quests","In log","Turn-ins"}}
}
for i,d in ipairs(Q.sections) do P.groups[37+i]=d[3] end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function searchKey(q)
    return table.concat({q.id,q.name,q.zone or "",q.starter or "",q.finisher or "",q.kind or "",q.faction or "",q.class or ""}," "):lower()
end
-- Reuse an ID-only result list and materialize only the eight visible quest rows.
local search={}
local function library(ctx,mode,needle)
    local c=ctx.c
    local zone=mode==4 and Q.zones[c] or nil
    if mode==4 and not zone then return Q.zonesView(ctx,3) end
    needle=needle or ""
    local key=mode.."/"..(zone or "").."/"..needle
    if ctx.library and ctx.library.key==key then return ctx.library.rows,ctx.library.info,ctx.library.empty end
    local list={}
    local function add(id)
        local q=Q.quest(ctx,id)
        if zone and q.zone~=zone then return end
        if needle~="" then
            if not search[id] and ns.QuestIndex[id] then search[id]=searchKey(q) end
            local a=ctx.live[id]
            if not (search[id] or searchKey(q)):find(needle,1,true) and
                not (a and a.title and a.title:lower():find(needle,1,true)) then return end
        end
        list[#list+1]={bookQuest=id}
    end
    if mode==2 then for _,v in ipairs(c.active or {}) do add(v.id) end
    elseif mode==3 then for _,id in ipairs(c.completed or {}) do add(id) end
    else
        for _,id in ipairs(ns.QuestIDs) do add(id) end
        for id in pairs(ctx.live) do if not ns.QuestIndex[id] then add(id) end end
    end
    local info=(zone and zone.."   •   " or "")..#list..(#list==1 and " quest" or " quests").."   •   Click for details. Right-click to plan a route."
    local empty="No matches. Search by title, ID, giver or zone."
    ctx.library={key=key,rows=list,info=info,empty=empty}
    return list,info,empty
end
function Q.materialize(c,id)
    local ctx=Q.context(c)
    return qrow(ctx,Q.quest(ctx,id))
end
local function routeLink(c,id)
    for _,v in ipairs(c.routeQuests or {}) do if id==v then return true end end
end
local function locationRow(ctx,q,p,title,note)
    local valid=p and p.map
    local function preview(character)
        return ns.QuestEligibility and not ns.QuestEligibility.canFollowAt(character,q.id,p)
    end
    local r=row(title,note or (valid and Q.location(p) or "No mapped position"),valid and (p.legacy and "Classic hint" or p.source or "Reference") or "Quest",
        valid and (preview(ctx.c) and "Preview" or "Directions") or "Check log",valid and function(mouse)
            if preview(ctx.c) or (ns.QuestMap and ns.QuestMap.modified(mouse)) then
                if ns.QuestMap then ns.QuestMap.showPoint(ctx.c,p,title) else P.message="Preview only" end
                return
            end
            if ns.QuestEligibility then Q.follow(ctx.c,q.id);return end
            local ok,err=N.set(ctx.c,{map=p.map,x=p.x,y=p.y,label=(p.legacy and "Classic hint  •  " or "")..(p.label or title)})
            if not ok then P.message=err end
        end or nil,valid and 134269 or 134400)
    if valid then r.extra=Q.location(p).."\nCtrl-click for World Map. Recorded positions are approximate. Check floors and access." end
    return r
end
local function followRow(ctx,q)
    local p,s,actual=Q.destination(ctx,q)
    local e=ns.QuestEligibility and ns.QuestEligibility.resolve(ctx,q.id)
    if e and not e.eligible and ctx.c.guideWatch~=q.id then
        local lead=p and p.map and e.status=="lead"
        local note=(e.id~=q.id and (e.q.name.."  •  ") or "")..e.reason
        return row(lead and "Preview giver" or "Check before traveling",note,e.step,lead and "Map" or "Review",function()
            if lead and ns.QuestMap then ns.QuestMap.showQuest(ctx.c,q.id) else Q.open(ctx.c,q.id,2) end
        end,lead and 134269 or 134332)
    end
    local name="Directions  •  "..s
    local note=actual and actual.id~=q.id and (actual.name.."  •  ") or ""
    local can=p and p.map
    if can then note=note..Q.location(p)
    elseif actual and actual.startItem then note=note..(actual.starter or G.title({id=actual.startItem})).."  •  Check item #"..actual.startItem
    else note=note.."Review the chain or enter coordinates." end
    local watching=ctx.c.guideWatch==q.id
    return row(watching and "Stop following this quest" or name,note,
        can and (p.legacy and "Classic hint" or p.source or "Guide") or "Locations",watching and "Stop" or can and "Follow" or actual and actual.startItem and actual.id==q.id and "Track item" or "Review",
        function()
            if watching then N.clear(ctx.c)
            elseif can then Q.follow(ctx.c,q.id)
            elseif actual and actual.startItem then
                if actual.id==q.id then Q.pinItem(ctx.c,actual.startItem) else Q.open(ctx.c,actual.id) end
            else Q.open(ctx.c,q.id,s=="Check branches" and 2 or 4) end
        end,134269)
end
local function chain(ctx,q)
    local list={}
    local step=ctx.steps[q.id]
    if step then
        local g=step.group
        for i,v in ipairs(g.steps) do
            local a=Q.quest(ctx,v[1])
            local r=qrow(ctx,a,v[2],i.." / "..#g.steps)
            if a.id==q.id then r.name=">  "..r.name end
            list[#list+1]=r
        end
        return list,g.name.."  •  Recorded order. Some objectives may be done together."
    end
    local seen={}
    local function nearby(v,parents)
        local ids=parents and v.parents or (not parents and v.children)
        if ids and #ids>0 then return ids end
        local k
        if parents then k=v.prev else k=v.next end
        return k and k>0 and {k} or {}
    end
    local function visit(a,depth,up)
        if depth>48 or seen[a.id] or #list>=160 then return end
        seen[a.id]=true
        local neighbors=nearby(a,up)
        if up then for _,k in ipairs(neighbors) do visit(Q.quest(ctx,k),depth+1,true) end end
        local kind=depth==0 and "Selected" or up and "Earlier" or "Later"
        local r=qrow(ctx,a,"#"..a.id.."  •  "..(a.zone or "Unassigned").."  •  "..Q.lv(a),kind)
        if depth==0 then r.name=">  "..r.name end
        list[#list+1]=r
        if not up then for _,k in ipairs(neighbors) do visit(Q.quest(ctx,k),depth+1,false) end end
    end
    visit(q,0,true)
    for _,id in ipairs(nearby(q,false)) do visit(Q.quest(ctx,id),1,false) end
    return list,#list==1 and "No linked stages in this record. Other requirements can apply." or "Known links only. Branches can be alternatives. Select a step to inspect it."
end
local function rewards(ctx,q)
    local list,seen,choice={},{},{}
    for _,id in ipairs(q.choices or {}) do choice[id]=true end
    local function add(id)
        if seen[id] then return end
        seen[id]=true
        local r=ctx.byQuest[q.id] and ctx.byQuest[q.id][id]
        local meta=ns.CatalogByID and ns.CatalogByID(id)
        local v=r or {id=id,name=meta and meta.name or G.title({id=id}),source="Quest",questID=q.id}
        local title=v.name
        local b=row(title,r and ((G.labels[r.slot] or "Gear").."  •  "..(r.delta or r.note or "Compare")) or ("Item #"..id.."  •  Check eligibility. Click to track."),
            choice[id] and "Choice" or "Reward",r and (r.gain and G.formatGain(r.gain).." pts" or "Compare") or "Track",
            function(mouse)
                if mouse=="RightButton" then ns.ItemMenu(ctx.c,v)
                elseif r then I.open(ctx.c,r)
                else Q.pinItem(ctx.c,id) end
            end,v.icon or G.icon(id))
        b.id=id;b.link="item:"..id;b.raw=v;b.verdict=r and r.verdict;b.extra=r and r.extra
        list[#list+1]=b
    end
    for _,id in ipairs(q.rewards or {}) do add(id) end
    for _,id in ipairs(q.choices or {}) do add(id) end
    for id in pairs(ctx.byQuest[q.id] or {}) do add(id) end
    if q.xp and q.xp>0 then list[#list+1]=row("Reference XP","Actual XP depends on level and server rules.","Experience",q.xp) end
    if q.money and q.money~=0 then list[#list+1]=row(q.money<0 and "Required payment" or "Reference money","Check the live reward panel.","Wallet",J.money(q.money),nil,133784) end
    if q.currency then list[#list+1]=row("Currency",q.currency,"Wallet","Review",go(4),133785) end
    if q.spellID then
        local spell=G.read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,q.spellID)
        list[#list+1]=row("Spell reward",spell or "Check the live quest details.","Spell ID",q.spellID,nil,136243)
    end
    if q.reputation then list[#list+1]=row("Reputation",q.reputation,"Standings","Review",go(7)) end
    return list,"Check the live reward panel. Choose one item when alternatives are offered.","No confirmed reward data for this quest."
end
function Q.pinItem(c,id)
    local ok,err=ns.AddGoal(c,tostring(id))
    P.message=ok and "Item tracked in My goals" or err
end
local function details(ctx,mode)
    local c=ctx.c
    local id=Q.selected[c] or c.guideWatch or (c.active and c.active[1] and c.active[1].id)
    if not id then return {row("Find a quest","Choose a recommendation or search the full library.","Guide","Open",go(38))},"No selected quest." end
    local q=Q.quest(ctx,id)
    if mode==2 then return chain(ctx,q) end
    if mode==3 then return rewards(ctx,q) end
    local a=ctx.live[id]
    local info=Q.lv(q).."  •  "..q.name.."  •  #"..id
    local list={}
    if mode==4 then
        local live=c==J.player() and a and N.questPoint(id,q.name)
        if live then live.source="Client";list[#list+1]=locationRow(ctx,q,live,"Live next waypoint") end
        if q.start or q.starter then list[#list+1]=locationRow(ctx,q,q.start,"Pick up  •  "..(q.starter or q.name)) end
        for _,v in ipairs(q.objectives or {}) do
            if v.map then list[#list+1]=locationRow(ctx,q,v,"Objective  •  "..(v.name or q.name)) end
        end
        if q.finish or q.finisher then list[#list+1]=locationRow(ctx,q,q.finish,"Turn in  •  "..(q.finisher or q.name)) end
        list[#list+1]=row("Custom destination","Type a coordinate pair for this map or add a map ID.","Compass","New pin",go(41,3),134269)
        return list,"Follow the current step or preview other reference points on the World Map."
    end
    local desc={q.zone or "Unassigned",q.kind or "Quest"}
    for _,s in ipairs({"faction","class","race","repReq"}) do if q[s] then desc[#desc+1]=q[s] end end
    if (q.min or 0)>0 then desc[#desc+1]="Min "..q.min end
    if q.event then desc[#desc+1]="Event" end
    if q.observed==false then desc[#desc+1]="Reference only" end
    if q.repeatable then desc[#desc+1]="Repeatable" end
    list[1]=row(a and a.title or q.name,table.concat(desc,"  •  "),"#"..id,Q.state(ctx,q),go(40,2))
    list[2]=followRow(ctx,q)
    if ns.QuestMap then list[#list+1]=ns.QuestMap.row(c,id) end
    local earlier=Q.root(ctx,q)
    if earlier.id~=id then list[#list+1]=qrow(ctx,earlier,"Review this earlier quest before traveling.","Earlier") end
    local queued=routeLink(c,id)
    list[#list+1]=row(queued and "Remove from My route" or "Add to My route","Keep a personal sequence. Right-click to open your route.","Route",queued and "Remove" or "Add",function(mouse)
        if mouse=="RightButton" then ns.Navigate(47) else Q.queue(c,id) end
    end,132620)
    list[#list+1]=row("Track quest completion","Click to add a goal. Right-click to pin or unpin in Quest tracker.","Quest goal","Track",function(mouse)
        if mouse=="RightButton" then ns.QuestTracker.star(c,id) else Q.pin(c,id) end
    end,132272)
    if q.startItem and type(q.startItem)=="number" and q.startItem>0 then
        list[#list+1]=row("Starts from an item",G.title({id=q.startItem}),"Item #"..q.startItem,"Track",function() Q.pinItem(c,q.startItem) end,G.icon(q.startItem))
    elseif not a then
        list[#list+1]=locationRow(ctx,q,q.start,"Pick up  •  "..(q.starter or "Check the quest giver"))
    end
    local objectives=a and a.objectives or {}
    if #objectives>0 then
        for i,s in ipairs(objectives) do
            local o
            for j,v in ipairs(q.objectives or {}) do
                if (v.line or j)==i then o=v;break end
            end
            local ready=s:sub(1,3)=="[+]"
            local r=row(s:sub(5),"Live objective  •  "..(ready and "Complete" or "Review limits and directions."),"Step "..i,ready and "Done" or "Locations",go(40,4),ready and 132272 or 134400)
            r.progress=ready and 1 or nil
            if o and o.name then r.extra="Reference  •  "..o.name end
            list[#list+1]=r
        end
    elseif q.objectives and #q.objectives>0 then
        for _,o in ipairs(q.objectives) do
            local s=o.name or o.label or "Objective"
            if (o.count or 0)>1 then s=s.."  ×"..o.count end
            local b=locationRow(ctx,q,o,s)
            if not o.map then b.note="Recorded objective  •  Check the live quest text." end
            list[#list+1]=b
        end
    else
        list[#list+1]=row("Check the live quest log","No objective list recorded. Review known stages in Chain.","Reference","Chain",go(40,2))
    end
    list[#list+1]=locationRow(ctx,q,q.finish,"Turn in  •  "..(q.finisher or "Check the live quest"))
    list[#list+1]=row("Quest rewards","Compare gear or track a reward.","Character","Rewards",go(40,3),132637)
    if ns.QuestPaths then list[#list+1]=row("Inspect quest path","Earlier steps, branches and reward items.","Track","Path",function() ns.QuestPaths.open(c,q.id) end,134332) end
    if q.kind=="elite" or q.kind=="dungeon" or q.kind=="raid" then
        list[#list+1]=row("Find other players","Review your group or browse Blizzard's listings.","Group","Open",go(45),132485)
    end
    return list,info
end
local function groupZones(ctx)
    if ctx.regions then return ctx.regions end
    local regions={}
    local c=ctx.c
    for _,id in ipairs(ns.QuestIDs) do
        local q=ns.QuestIndex[id]
        if Q.allowed(c,q) then
            local z=q.zone or "Unassigned"
            local group=regions[z] or {name=z,total=0,done=0,active=0,now=0,soon=0}
            group.total=group.total+1
            local lv=q.level or 0
            if ctx.done[id] then group.done=group.done+1
            elseif ctx.live[id] then group.active=group.active+1
            elseif lv>0 and not q.event and not q.repeatable then
                local l=c.level or 0
                local min=q.min or 0
                if lv>=l-5 and lv<=l+3 and min<=l and (not q.max or q.max<1 or q.max>=l) then group.now=group.now+1
                elseif lv>l and lv<=l+5 and min<=l+5 then group.soon=group.soon+1 end
            end
            regions[z]=group
        end
    end
    ctx.regions=regions
    return regions
end
function Q.zonesView(ctx,mode)
    local list={}
    for z,v in pairs(groupZones(ctx)) do
        if mode==3 or mode==4 or mode==1 and v.now+v.active>0 or mode==2 and v.soon>0 then
            local b=row(z,v.now.." level matches   •   "..v.active.." in log   •   "..v.soon.." upcoming","Recorded",v.done.." / "..v.total,function()
                Q.zones[ctx.c]=z;ns.Navigate(39,4)
            end,134269)
            b.progress=v.done/v.total
            b.score=mode==1 and (v.now+v.active) or mode==2 and v.soon or mode==4 and b.progress or 0
            list[#list+1]=b
        end
    end
    table.sort(list,function(a,b) return a.score>b.score or (a.score==b.score and a.name<b.name) end)
    return list,"Zone counts are leads. A zone may include exclusive branches. Click to browse.","No zone matches. See All zones."
end
local function itinerary(ctx,mode)
    local c,list=ctx.c,{}
    if mode==3 then
        for _,v in ipairs(c.goals or {}) do
            if v.kind=="quest" then list[#list+1]=qrow(ctx,Q.quest(ctx,v.id)) end
        end
    else
        for i,id in ipairs(c.routeQuests or {}) do
            local q=Q.quest(ctx,id)
            local done=ctx.done[id] and not ctx.live[id]
            if mode==2 and not done then
                list[1]=qrow(ctx,q,"Select to review this stop. Right-click to remove.","Next stop")
                list[2]=followRow(ctx,q)
                list[3]=row("Move to the end","Keep this quest and try another stop first.","Queue","Skip",function()
                    table.insert(c.routeQuests,table.remove(c.routeQuests,i))
                end)
                break
            elseif mode==1 and not done or mode==4 and done then
                local b=qrow(ctx,q,nil,"Stop "..i)
                b.action=function(mouse)
                    if mouse=="RightButton" then Q.queue(c,id)
                    elseif IsShiftKeyDown and IsShiftKeyDown() then table.insert(c.routeQuests,1,table.remove(c.routeQuests,i))
                    else Q.open(c,id) end
                end
                b.extra="Click for steps. Shift-click to move to the front. Right-click to remove."
                list[#list+1]=b
            end
        end
    end
    local hint=mode==1 and "Shift-click to move a quest to the front. Right-click removes a stop." or "Turn-ins move from Queue to Finished. Quest goals remain separate."
    return list,hint,"Click Build to preview a local route. Right-click a quest in the guide to add it."
end
-- Suggest a short loop on one map. Preview is read-only. Only the Add button
-- appends stops, preserving the character's existing order and manual choices.
function Q.build(c,mode)
    local ctx=Q.context(c,true)
    local here=c==J.player() and N.here()
    if not here then
        return {row("Current position unavailable","Choose Current outside combat on a zone map. Saved routes still work.","Saved","My route",go(47),134269)},
            "A local route needs your character's current position."
    end
    local pool,seen={},{}
    for _,id in ipairs(c.routeQuests or {}) do seen[id]=true end
    local function offer(id)
        local goal=Q.quest(ctx,id)
        if ns.QuestEligibility and not ns.QuestEligibility.resolve(ctx,id).eligible then return end
        local q=Q.root(ctx,goal)
        local a=ctx.live[q.id]
        if seen[q.id] or not a and (not q.observed or q.event or q.repeatable or q.repReq or
            (q.min or 0)>(c.level or 0) or q.kind=="raid" or not Q.allowed(c,q)) then return end
        if mode==3 and not a or mode==4 and not (a and a.done) then return end
        local p,stage=Q.destination(ctx,q)
        if not p or not p.map or p.map~=here.map or p.legacy then return end
        local r=ctx.best[id]
        local gain=r and r.gain and r.gain>0 and r.gain or 0
        pool[#pool+1]={q=q,p=p,stage=stage,goal=goal,
            bonus=(a and (a.done and 420 or 200) or 0)+math.min(200,gain*5),gain=gain}
        seen[q.id]=true
    end
    if mode>=3 then
        for _,v in ipairs(c.active or {}) do offer(v.id) end
    else
        for _,r in ipairs(Q.picks(ctx,mode==2 and 3 or 1)) do offer(r.questKey) end
    end
    local at,plan,total,measured=here,{},0,true
    while #pool>0 and #plan<6 do
        local best,index
        for i,v in ipairs(pool) do
            local dx,dy,exact=N.vector(at,v.p)
            local length=math.sqrt(dx*dx+dy*dy)
            local cost=length*(exact and 1 or 30)-v.bonus
            if not best or cost<best then best,index=cost,i;v.length=length;v.exact=exact end
        end
        local v=table.remove(pool,index)
        plan[#plan+1]=v
        if v.exact then total=total+v.length else measured=false end
        at=v.p
    end
    if #plan==0 then
        return {row("No additional mapped stops here","Review the quest library or try another filter. Existing stops stay in My route.","Local","Quest guide",go(38))},
            "Skips unknown positions, Classic hints and existing stops."
    end
    local list={}
    list[1]=row("Add "..#plan.." stops to My route","Append this preview in order. Keep all existing stops.",
        measured and string.format("%.0f yd direct",total) or "Approximate", "Add route",function()
            local taken={}
            for _,id in ipairs(c.routeQuests or {}) do taken[id]=true end
            local ids={}
            for _,v in ipairs(plan) do if not taken[v.q.id] then ids[#ids+1]=v.q.id end end
            if #(c.routeQuests or {})+#ids>60 then P.message="Not enough space. Remove a stop from My route first.";return end
            c.routeQuests=c.routeQuests or {}
            for _,id in ipairs(ids) do c.routeQuests[#c.routeQuests+1]=id end
            ns.Navigate(47)
        end,132620)
    list[1].verdict="Upgrade"
    for i,v in ipairs(plan) do
        local more=v.q.id~=v.goal.id and (v.q.name==v.goal.name and ("  •  Chain to #"..v.goal.id) or ("  •  Leads to "..v.goal.name)) or v.gain>0 and string.format("  •  +%.1f gear",v.gain) or ""
        local note=string.format("%s  •  %.1f, %.1f",v.stage,v.p.x,v.p.y)..more
        local r=qrow(ctx,v.q,note,"Stop "..i,v.exact and (v.length<1 and "Same spot" or string.format("%.0f yd",v.length)) or "Details")
        list[i+1]=r
    end
    return list,"Short steps from your position. Check terrain and quest access. Click to inspect."
end
function Q.rows(c,t,m,query)
    if t==49 then return Q.build(c,m) end
    if t==41 then return N.rows(c,m) end
    if t==42 or t==43 then return ns.FarmRows(c,t,m) end
    if t==44 or t==45 then return ns.SocialRows(c,t,m) end
    local ctx=Q.context(c,t==38 and m~=4 or t==40 and m==3)
    if t==38 then return Q.picks(ctx,m) end
    if t==39 then return library(ctx,m,query) end
    if t==40 then return details(ctx,m) end
    if t==46 then return Q.zonesView(ctx,m) end
    if t==47 then return itinerary(ctx,m) end
end

-- Reuse the dashboard's four action cards. Limit calculations to the visible section.
local function toolbar(c,t,m,tile,action)
    local a,b,d="f0c989","91cafe","d8b2ff"
    local function card(i,k,v,n,art,target,mode)
        tile(i,k,v,n,art,go(target,mode),({[2]=a,[3]=b,[4]=d})[i])
    end
    if t==42 or t==43 then
        local running=ns.Farming.active(c)
        card(1,"GOLD FARMS",#ns.Farming.routes.." routes","Level and professions",133784,42)
        card(2,"TRIAL",running and "In progress" or "Start a trial",running and "Review wallet and bags" or "Choose a route first",134939,43)
        if t==42 then card(3,"GATHER ROUTES","Level or farm","Skill bands and max gold",134566,118,1)
        else card(3,"WALLET",J.money(c.money),"Balance and history",133785,22,4) end
        card(4,"YOUR RESULTS",#(c.farmLog or {}).." trials","Compare gold per hour",132272,43,4)
        action(t==42 and "Log" or "Farms",go(t==42 and 43 or 42))
        return
    end
    if t==44 or t==45 then
        local s=c.social or {}
        card(1,"PEOPLE","WoW friends","Friends and party",132333,44)
        card(2,"TEAMMATES",s.remember and "Recent groups" or "History off",s.remember and "Last 30 days" or "Enable in Privacy",132311,s.remember and 44 or 45,s.remember and 3 or 4)
        card(3,"YOUR GROUP","Role check","Plan a party",132341,45,3)
        card(4,"FIND A GROUP","Group finder","Browse and listings",132485,45,1)
        if t==44 then action("Privacy",go(45,4)) end
        return
    end
    local p=c.fabPoint
    if t==41 or t==48 then
        card(1,"COMPASS",p and p.label or "No destination",p and N.format(p) or "Choose a direction",134269,41)
        card(2,"PLACES",#(c.places or {}).." saved","Your private pins",132620,41,2)
        card(3,"CUSTOM PIN","Enter X and Y","Or include map ID",134400,41,3)
        card(4,"DISPLAY","Compass settings","Visibility and position",134063,41,4)
        if t==41 then action("Map",go(48)) elseif p then action("Stop",function() N.clear(c);ns.Changed() end) end
        return
    end
    local ctx=Q.context(c)
    local id=Q.selected[c] or c.guideWatch or (c.active and c.active[1] and c.active[1].id)
    if t==40 and id then
        local q=Q.quest(ctx,id)
        local used=ctx.steps[id]
        local n=q.steps or 0
        if used then n=#used.group.steps end
        local link=(n>1) and ("Step "..(used and used.index or q.step or "?").." of "..n) or "Check links"
        local pt,status=Q.destination(ctx,q)
        card(1,"QUEST   /   "..Q.lv(q),Q.state(ctx,q),q.zone or "Unknown zone",134331,40,1)
        card(2,"CHAIN",link,used and used.group.name or "Prerequisites and leads",134332,40,2)
        local rewards=#(q.rewards or {})
        card(3,"REWARDS",rewards..(rewards==1 and " item" or " items"),#(q.choices or {})>0 and "Choose one alternative" or "Items and reputation",132637,40,3)
        card(4,"DIRECTIONS",status,pt and (pt.legacy and "Classic hint" or N.format(pt)) or "Review known points",134269,40,4)
        action("Steps",go(82,2))
    else
        local count=0
        for _,k in ipairs(c.routeQuests or {}) do if ctx.live[k] or not ctx.done[k] then count=count+1 end end
        card(1,"LEVEL "..(c.level or "?").."   /   GUIDE",c.zone or "Nearby quests","Near me",134269,38,2)
        card(2,"LIBRARY",#ns.QuestIDs.." quests",#(c.active or {}).." active   •   Search all",133741,39)
        if count==0 and t~=49 then card(3,"MY ROUTE","Build a route","Preview local stops",132620,49)
        else card(3,"MY ROUTE",count.." remaining","Next stop",132620,47,count>0 and 2 or 1) end
        card(4,"COMPASS",p and p.label or "Navigation",p and N.format(p) or "Coordinates and places",134269,41)
        if t==39 then action("Zones",go(46))
        elseif t==47 then action("Build",go(49))
        elseif t==49 then action("Queue",go(47))
        elseif t==46 then action("All",go(39))
        else action("Map",go(48)) end
    end
end
Q.toolbar=toolbar
