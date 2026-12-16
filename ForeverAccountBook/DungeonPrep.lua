-- Compare whole runs, then inspect the exact selected wing. All observations
-- belong to the selected character. Only deliberate clicks change the plan.
local _,ns=...
local G,Q,J,K=ns.Gear,ns.Guide,ns.Journey,ns.Pack
local E,B=ns.Expeditions,ns.Expeditions.prep
local D={};ns.DungeonPrep=D
local atlas=ns.LootData
local function go(t,m) return function() ns.Navigate(t,m) end end
local function stamp(n) return type(n)=="number" and date("%d %b %H:%M",n) or "No scan" end
local function lookup(v)
    local name=type(v)=="table" and v.name or v
    if type(name)~="string" then return end
    local d=B.lookup(name)
    if d then return d end
    local s=name:lower():match("^%s*(.-)%s*$")
    for _,x in ipairs(atlas) do if s==x.name:lower() then return x end end
end
local function levels(d)
    if not d.min then return "Check level" end
    return "Lv "..d.min..(d.max and d.max>d.min and "–"..d.max or "")
end
local function saved(c,d)
    return c.dungeonShortlist and c.dungeonShortlist[d.name]==true or false
end
function D.open(c,v,m)
    if not c then return end
    local d=lookup(v)
    if d then c.dungeonChoice=d.name end
    if ns.LevelRoute then ns.LevelRoute.invalidate("wing") end
    ns.Navigate(108,d and (m or 2) or 1)
end
local function lockout(c,d,now)
    local first
    for _,x in ipairs(c.lockouts or {}) do
        if type(x.reset)=="number" and x.reset>now and B.applicable(d,x.name) and
            (not first or x.reset<first.reset) then first=x end
    end
    return first
end
local function positive(v)
    return v and v.verdict=="Upgrade" and type(v.gain)=="number" and v.gain>0
end
local function build(c)
    local gear=B.equipment(c)
    if not c.gear then gear.scored={} end
    return {gear=gear,inv=G.inventory(c).quantities,ctx=Q.context(c,c.gear~=nil),
        now=J.clock(),here=B.match(B.active(c)) or B.lookup(c.zone)}
end
local function inspect(c,b,d)
    local rows,counts=B.quests(c,d)
    local s={d=d,dungeon=d,name=d.name,fit=B.hostile(c,d) and "Opposing city" or B.fit(c,d),
        saved=saved(c,d),here=d==b.here,quests=#rows,logged=c.active and counts.active+counts.turn,
        live=counts.active,turn=counts.turn,chain=counts.chain,links=rows,rewardGains=0,
        gains=0,picks=0,lock=lockout(c,d,b.now),gear=b.gear,drops={}}
    s.locked=s.lock~=nil
    for _,r in ipairs(rows) do
        local hit=c.gear and b.ctx.best[r.questKey]
        local q=Q.quest(b.ctx,r.questKey)
        r.outside=not b.ctx.live[r.questKey] and ((q.min or 0)>(c.level or 0) or
            q.max and q.max>0 and c.level and q.max<c.level)
        if not r.outside and r.value~="Turned in" and positive(hit) then
            s.rewardGains=s.rewardGains+1;r.upgrade=hit
        end
    end
    local seen={}
    for _,boss in ipairs(d.bosses) do
        for _,v in ipairs(boss.items) do
            local id=v.id
            if not seen[id] and B.reason(b.gear,id) and not b.inv[id] then
                seen[id]=true;s.picks=s.picks+1
                local hit=b.gear.scored[id]
                local gain=positive(hit) and hit.gain or nil
                if gain then
                    s.gains=s.gains+1
                    if not s.gain or gain>s.gain then s.gain=gain;s.top=v.name or G.title(v) end
                end
                s.drops[#s.drops+1]={item=v,boss=boss,gain=gain}
            end
        end
    end
    -- Keep the live instance and shortlist visible, then prefer in-range runs
    -- with active objectives, gear opportunities and nearby approaches.
    s.rank=(s.fit=="Level fit" and 700 or 0)
        -(s.fit=="Opposing city" and 800 or 0)-(s.locked and 900 or 0)
        +math.min(250,50*s.live)+(c.zone==d.zone and 45 or 0)+math.min(120,15*s.gains)
        +math.min(45,10*s.rewardGains)+math.min(15,s.picks)-math.abs((c.level or 0)-(d.min or 0))
    return s
end
local function cards(c,b)
    local list={}
    for _,d in ipairs(atlas) do list[#list+1]=inspect(c,b,d) end
    table.sort(list,function(x,y)
        if x.here~=y.here then return x.here end
        if x.saved~=y.saved then return x.saved end
        if x.rank~=y.rank then return x.rank>y.rank end
        return x.name<y.name
    end)
    return list
end
local function selection(c,b)
    local d=lookup(c.dungeonChoice) or b.here or B.selected(c)
    if b.directory then
        if d then
            for _,v in ipairs(b.directory) do if v.d==d then return v end end
        end
        return b.directory[1]
    end
    if d then return inspect(c,b,d) end
    return cards(c,b)[1]
end
function D.pin(c,v)
    if not c then return end
    local d=v and lookup(v)
    if not v then d=selection(c,build(c)).d end
    if not d then return end
    local t=c.dungeonShortlist or {}
    t[d.name]=not t[d.name] or nil
    c.dungeonShortlist=next(t) and t or nil
    if ns.LevelRoute then ns.LevelRoute.invalidate("wing") end
    ns.Planner.message=(t[d.name] and "Shortlisted   •   " or "Removed   •   ")..d.name
end
local function supplies(c,s)
    local i=s.d.raid and 2 or 1
    local pack=K.summary(c,i)
    s.list=i;s.pack=pack
    s.free=c.bags and J.free(c) or nil
    if not pack.unknown and pack.total>0 then s.short=pack.missing end
    local first
    for _,x in ipairs(c.access or {}) do
        if B.applicable(s.d,x.name) and x.status~="Attuned" and x.status~="Carried" and x.status~="No attune" then
            first=x;break
        end
    end
    s.first=s.locked and "Check saved instance" or s.fit=="Opposing city" and "Review approach"
        or s.fit=="Later" and "Review level range" or first and "Review "..(first.kind or "access")
        or s.free and s.free<=0 and "Make bag space" or c.durability and c.durability<=.25 and "Check repairs"
        or s.short and s.short>0 and "Pack supplies" or s.chain>0 and "Check prerequisites"
        or s.live>0 and "Review objectives" or "Confirm group plan"
    return s
end
local filters={"All","Level fit","Shortlist"}
function D.cycle(c)
    c.dungeonFilter=(c.dungeonFilter or 1)%#filters+1
end
function D.summary(c,m)
    if not c then return end
    -- The toolbar and the list use a single inspection in this render only.
    local b=build(c)
    b.owner=c;b.mode=m
    if m==1 then b.directory=cards(c,b) end
    b.pick=selection(c,b)
    local s={}
    for k,v in pairs(b.pick) do s[k]=v end
    supplies(c,s)
    s.filter=filters[c.dungeonFilter] or filters[1]
    s.total=#atlas;s.pinned=s.saved;s.saved=0
    for _,d in ipairs(atlas) do if saved(c,d) then s.saved=s.saved+1 end end
    if m then return s,b end
    return s
end
local function directory(c,b)
    local list={}
    for _,r in ipairs(b.directory or cards(c,b)) do
        if c.dungeonFilter==2 and r.fit=="Level fit" or c.dungeonFilter==3 and r.saved
            or c.dungeonFilter~=2 and c.dungeonFilter~=3 then list[#list+1]=r end
    end
    for _,r in ipairs(list) do
        local d=r.d
        r.kind=levels(d);r.value=r.fit;r.icon=d.raid and 134376 or 133739
        r.note=d.zone.."   •   "..(d.players or "?").." players   •   "..r.gains.." gains   •   "..
            (r.logged and r.logged.." logged" or "Log unknown")
        r.extra=r.name.."   •   "..r.kind.."   •   "..r.fit.."\n"..r.note..
            "\n"..r.picks.." picks absent from scans   •   "..r.rewardGains.." quest gains"..
            (r.top and "\nBest drop   •   "..r.top..string.format("   +%.1f pts",r.gain) or "")..
            (r.lock and "\nSaved   •   "..r.lock.name.."   •   "..stamp(r.lock.reset) or "")..
            (not c.gear and "\nScan equipment before comparing gains." or "")..
            "\nClick for checklist. Right-click to "..(r.saved and "remove from shortlist." or "shortlist.")
        r.keywords=(d.raid and "Raid" or "Dungeon").." "..(r.saved and "shortlist " or "")..(r.top or "")
        r.action=function(mouse)
            if mouse=="RightButton" then D.pin(c,d) else D.open(c,d) end
        end
        r.drops=nil;r.links=nil;r.gear=nil
    end
    return list,"Click a wing to prepare. Right-click to shortlist. Use the filter to compare saved runs.",
        c.dungeonFilter==3 and "No shortlist yet. Right-click a wing in All." or "No matching wings. Check All or refresh your level."
end
local function checklist(c,s)
    local d,list=s.d,{}
    local current=c==J.player()
    local function add(section,status,name,note,value,action,icon,extra)
        local r=Q.row(name,note,section,value,action,icon)
        r.status=status;r.section=section
        r.extra=name.."   •   "..value.."\n"..note..(extra and "\n"..extra or "")
        list[#list+1]=r
        return r
    end
    local function details() E.open(c,d) end
    local function map() ns.DungeonMap.open(c,d) end
    local p=B.entrances[d.zone] and d.x and d.y and {map=B.entrances[d.zone],x=d.x,y=d.y,label=d.name.." approach"}
    local function directions(mouse)
        if ns.QuestMap and ns.QuestMap.modified(mouse) and ns.DungeonMap and ns.DungeonMap.approach then
            if not ns.DungeonMap.approach(c,d) then ns.Planner.message="Choose Current outdoors after combat for the World Map." end
            return
        end
        if mouse=="RightButton" or not current or not p then map();return end
        local ok,msg=ns.Nav.set(c,p)
        if not ok then ns.Planner.message=msg end
    end
    add("Plan",s.fit=="Level fit" and "Info" or "Check","Dungeon prep",d.name.."   •   "..levels(d).."   •   "..(d.players or "?").." players",
        s.fit,details,133739,"Click for the full Dungeon prep view. Suggested levels do not establish entry.")
    add("Travel",s.fit=="Opposing city" and "Alert" or "Info","Entrance",
        d.zone..(p and string.format("   •   %.1f, %.1f",d.x,d.y) or "   •   Check map"),
        current and p and "Compass" or "Map",directions,134269,
        "Approximate approach. Ctrl-click for World Map. Right-click for the dungeon map. Confirm entrance and wing.")
    local l=s.lock
    local detail=l and l.name.."   •   "..stamp(l.reset) or "Last scan   •   "..stamp(c.lockoutAt)
    if l and l.total and l.total>0 and l.progress then detail=detail.."   •   "..l.progress.."/"..l.total end
    add("Entry",l and "Alert" or c.lockouts and "Check" or "Unknown","Saved instance",detail,
        l and J.duration(l.reset-J.clock()) or c.lockouts and "None seen" or "Unscanned",go(23,1),134376,
        "Check Raid Info before travelling. A shared instance name can apply to several wings. Limits may change.")
    local keys=0
    for _,v in ipairs(c.access or {}) do
        if B.applicable(d,v.name) then
            local status=(v.status=="Attuned" or v.status=="Carried") and "Ready" or v.status=="No attune" and "Info"
                or v.status=="Bank record" and "Alert" or v.status=="Unknown" and "Unknown" or "Check"
            local r=add("Access",status,v.kind,v.detail,v.status,go(6,1),134344,
                v.name.."   •   Check which doors and shortcuts your group intends to use.")
            r.progress=v.progress
            keys=keys+1
        end
    end
    if keys==0 then
        add("Access",c.access and "Check" or "Unknown","Access & keys","Confirm keys, summons and shortcuts for this route.",
            c.access and "Check route" or "Unscanned",go(6,1),134344)
    end
    local party=B.party(c,d)
    local n=current and G.read(GetNumGroupMembers)
    local size=type(n)=="number" and n>=0 and n<=40 and math.max(1,n) or nil
    local issue=size and (size>(d.players or 40) or d.players==5 and G.read(IsInRaid))
    local small=d.players==5
    add("Group",issue and "Alert" or not size and "Unknown" or "Check",
        small and "Party roles" or "Group roster",party.note,issue and "Check size" or party.value,
        current and (small and go(45,3) or go(44,2)) or details,132485,party.extra)
    if current and size and d.players and not issue then
        local open=math.max(0,d.players-size)
        add("Group","Info","Group size",size.." of "..d.players.." planned places   •   "..open.." open",
            small and "Find group" or "Roster",small and go(45,1) or go(44,2),132485,
            "The listed party size is a planning reference. Confirm roles manually.")
    end
    local free=s.free
    add("Bags",not free and "Unknown" or free<=0 and "Alert" or "Info","Bag space","Bags   •   "..stamp(c.bagAt),
        free and free.." free" or "Unscanned",go(100,1),133633,"Excludes empty key slots. Leave room for loot and quest items.")
    local hp=c.durability
    add("Gear",not hp and "Unknown" or hp<=.25 and "Alert" or "Info","Lowest durability",
        c.repair and "Last quote   •   "..J.money(c.repair).."   •   "..stamp(c.repairAt) or "Equipment   •   "..stamp(c.gearAt),
        hp and math.floor(hp*100).."%" or "Unknown",go(14,1),132637,"Inspect equipped items. Repair quotes can change.")
    local pack=s.pack
    local function packing() c.packIndex=s.list;ns.Navigate(70,1) end
    local missing={}
    if s.short and s.short>0 then
        local inv=G.inventory(c).quantities
        for _,item in ipairs(K.list(c,s.list)) do
            local q=inv[item.id] or {}
            local left=item.qty-(q.bags or 0)
            if left>0 then
                missing[#missing+1]=G.title(item).." ×"..left..(c.bank and "   •   Bank "..(q.bank or 0) or "")
            end
        end
    end
    local packed=pack.total>0 and s.short~=nil
    add("Supplies",pack.total==0 and "Check" or not packed and "Unknown" or s.short>0 and "Alert" or "Ready",
        K.names[s.list].." supplies",missing[1] or (packed and pack.ready.." of "..pack.total.." stocked in bags" or "Review food, potions and role supplies."),
        pack.total==0 and "Set list" or not packed and "Unscanned" or s.short>0 and s.short.." short" or "Packed",
        packing,134829,"Click to select this packing list. Bank items are separate from carried quantities."..
        (#missing>0 and "\n"..table.concat(missing,"\n",1,math.min(8,#missing)) or ""))
    add("Quests",not s.logged and "Unknown" or s.chain>0 and "Check" or "Info","Quest paths",
        s.logged and s.live.." active   •   "..s.turn.." turn-ins   •   "..s.chain.." earlier steps" or "Quest log unscanned",
        s.quests.." linked",function() D.open(c,d,3) end,134400,"Inspect quest requirements before leaving.")
    add("Gear",c.gear and "Info" or "Unknown","Boss loot",s.top or "Compare drops, tracked items and your gear plan.",
        c.gear and s.gains.." gains" or "Scan gear",function() D.open(c,d,4) end,133639)
    add("Visit","Info","Run companion","Preview boss progress, quest objectives and relevant loot.",
        "Preview",function() ns.RunCompanion.open(c,d) end,133739)
    return list,s.first.."   •   Recorded checks cannot guarantee entry."
end
local function quests(c,s)
    local ctx=Q.context(c)
    for _,r in ipairs(s.links) do
        local id,v=r.questKey,r.upgrade
        local inLibrary=ns.QuestIndex[id] or ctx.steps[id] or ctx.live[id]
        if ctx.steps[id] then r.note=ctx.steps[id].group.name.."   •   "..r.note end
        local earlier=r.action
        if v then
            r.verdict="Upgrade"
            r.note=v.name..string.format("   +%.1f pts   •   ",v.gain)..r.note
        end
        r.gain=v and v.gain
        r.icon=v and G.icon(v.id) or 134400
        r.rank=r.order==1 and 5 or r.order==2 and 4 or r.order==7 and -1 or r.outside and 0 or v and 3 or r.order==3 and 2 or 1
        r.extra=r.extra:gsub("\nClick for this quest.*","")..
            (inLibrary and "\nClick for Quest paths. Right-click for reward details." or "\nClick for quest details.")..
            (r.order==3 and " Shift-click for the earlier step." or "")
        r.action=function(mouse)
            if mouse=="RightButton" then Q.open(c,id,3)
            elseif r.order==3 and G.read(IsShiftKeyDown) then earlier(mouse)
            elseif inLibrary then ns.QuestPaths.open(c,id)
            else Q.open(c,id) end
        end
        if ns.DungeonMap and ns.DungeonMap.linkQuest then ns.DungeonMap.linkQuest(c,s.d,r) end
    end
    table.sort(s.links,function(x,y)
        if x.rank~=y.rank then return x.rank>y.rank end
        if x.gain~=y.gain then return (x.gain or 0)>(y.gain or 0) end
        return x.questKey<y.questKey
    end)
    return s.links,s.name.."   •   Click for a path. Right-click for rewards.","No linked quests for this character. Check the quest library."
end
local function loot(c,s)
    local d,list=s.d,{}
    table.sort(s.drops,function(x,y)
        if x.gain~=y.gain then return (x.gain or 0)>(y.gain or 0) end
        return x.item.id<y.item.id
    end)
    for _,v in ipairs(s.drops) do
        local r=B.itemRow(c,s.gear,v.item,v.boss.name,v.boss,d)
        r.gain=v.gain;r.icon=G.icon(r.id)
        list[#list+1]=r
    end
    list[#list+1]=Q.row("All boss drops",s.name.."   •   Include owned items and other roles.","Atlas","Browse",
        function() ns.Navigate(16,2,d) end,133639)
    return list,s.name.."   •   "..s.gains.." gains. One source per unseen pick. Right-click items to track."
end
function D.rows(c,m,context)
    if not c then return {},"","Choose a character." end
    local b=context and context.owner==c and context.mode==m and context or build(c)
    if not m or m==1 then return directory(c,b) end
    local s=b.pick or selection(c,b)
    if m==3 then return quests(c,s) end
    if m==4 then return loot(c,s) end
    return checklist(c,supplies(c,s))
end

-- Analyze uses the current log and the same wing links as Run now. Never
-- substitute a prerequisite, an offered quest or a pending hand-in for work
-- inside a dungeon. An atlas quest can be linked to several wings.
local function objectives(c,s,d)
    local list,seen={},{}
    for _,a in ipairs(d.quests or {}) do
        local id=a.id
        local live=s.ctx.live[id]
        if live and not seen[id] and not s.state.skip[id] and not s.exclusions["q"..id] and
            (not a.side or a.side=="Both" or a.side==c.faction) then
            local e=ns.QuestEligibility.resolve(s.ctx,id)
            if e.eligible and e.id==id and e.status=="objective" and Q.allowed(c,e.q) then
                list[#list+1]={id=id,title=live.title or e.q.name or a.name}
                seen[id]=true
            end
        end
    end
    return list
end
local function unavailable(c,s,d,n)
    if s.inside then return "Already inside • Check run objectives" end
    if s.state.visited==d.name then return "Visit finished • Check hand-ins" end
    if s.state.skip.visit then return "Skipped this visit" end
    if B.fit(c,d)~="Level fit" then return "Suggested "..levels(d) end
    local block=ns.LevelRoute.visitBlock(c,d)
    if block then return block end
    if type(n)~="number" or not d.players then return "Check party size" end
    if n~=d.players then return "Party "..n.."/"..d.players.." • Check group size" end
    for i=1,n-1 do
        local unit="party"..i
        if G.read(UnitIsConnected,unit)==false then return "Party member offline" end
        local level=G.read(UnitLevel,unit)
        if type(level)=="number" and level>0 and level<d.min then return "Party below suggested level" end
    end
end
local function compare(v,s,minutes)
    v.recommend=false
    local pace=v.xp and math.floor(v.xp*60/minutes)
    local total=s.totalXP or s.xp
    local outside=total>0 and s.cost>0 and math.floor(total*60/s.cost)
    v.rate=pace
    if v.block then v.reason=v.block
    elseif #s.steps==0 and v.held>0 then
        v.recommend=true
        v.reason=v.held.." in log • No outdoor stops fit"
    elseif s.cap then v.reason="At level cap • Finish outdoor steps first"
    elseif s.levelAt and (not s.progression or s.ctx.level==59) then v.reason="Outdoor route reaches next level"
    elseif not pace then v.reason="Need 3 matching clears to compare XP"
    elseif #s.steps>0 and (not outside or s.known<s.rewards) then v.reason="Outdoor XP is uncertain"
    elseif pace>(outside or 0) then
        v.recommend=true
        v.reason="Est. "..pace.." XP/h with travel"..(outside and " vs "..outside or "")
    else v.reason="Quest pace matches or beats run" end
    local sample=pace and #v.clearXP.." matching clears • "..pace.." estimated XP/h with travel and wait."
        or #v.clearXP.."/3 matching clears with measured XP."
    v.detail=levels(v.wing).." • "..v.wing.zone.." • "..v.held.." active dungeon quests."
    if not v.block then
        v.detail=v.detail.."\nAbout "..math.ceil(minutes).." min through exit. Confirm party roles."
        if not s.cap then
            v.detail=v.detail.."\n"..sample.." No quest rewards assumed for the run."
            if outside then v.detail=v.detail.."\nOutdoor route projects "..outside.." XP/h." end
        end
    end
end
-- A nearby wing can be a useful source of giver leads when the player has
-- no dungeon objectives. This is a preview only, even with a full party.
local function prepLead(c,s,nearby)
    if s.inside or not s.origin or s.state.skip.visit then return end
    local best
    for _,v in ipairs(nearby) do
        local d=v.wing
        local p=d.x and d.y and {map=v.map,x=d.x,y=d.y}
        local distance=ns.RouteSolver.distance(s.origin,p)
        if distance and (not best or distance<best.distance) and not B.hostile(c,d) and
            not lockout(c,d,J.clock()) and s.state.visited~=d.name then
            for _,a in ipairs(d.quests or {}) do
                if not s.ctx.live[a.id] and not s.state.skip[a.id] and not s.exclusions["q"..a.id] and
                    (not a.side or a.side=="Both" or a.side==c.faction) then
                    local e=ns.QuestEligibility.resolve(s.ctx,a.id)
                    if (e.status=="lead" or e.status=="offer") and not s.state.skip[e.id] and
                        not s.exclusions["q"..e.id] then
                        best=v
                        v.distance=distance
                        v.block="No active dungeon objectives • Check quest prep"
                        v.reason=v.block
                        v.recommend=false
                        v.detail=levels(d).." • "..d.zone.." • Check quest givers before planning a run."
                        break
                    end
                end
            end
        end
    end
    return best
end
local function preferred(a,b)
    if a.recommend~=b.recommend then return a.recommend end
    if (a.block==nil)~=(b.block==nil) then return not a.block end
    if (a.rate or 0)~=(b.rate or 0) then return (a.rate or 0)>(b.rate or 0) end
    if a.held~=b.held then return a.held>b.held end
    if a.distance~=b.distance then return a.distance<b.distance end
    return a.wing.name<b.wing.name
end
function B.analyze(c,outdoor)
    if not c or c~=J.player() or not outdoor or outdoor.ctx.c~=c or not c.active or not c.completed or
        outdoor.ctx.liveList~=c.active or outdoor.ctx.finished~=c.completed or outdoor.ctx.level~=c.level then return end
    local R,n,list,nearby=ns.LevelRoute,G.read(GetNumGroupMembers),{},{}
    for _,d in ipairs(atlas) do
        if not d.raid then
            local quests=objectives(c,outdoor,d)
            local map=B.entrances[d.zone]
            local v={style="Run now",wing=d,map=outdoor.map,held=#quests,quests=quests}
            -- Only a measured history can justify a trip without a quest.
            if v.held>0 or (map and (map==outdoor.map or outdoor.progression) and B.fit(c,d)=="Level fit") then
                R.comparable(c,v)
                if not outdoor.cap and #v.clearXP>=3 then
                    table.sort(v.clearXP)
                    v.xp=v.clearXP[math.ceil(#v.clearXP/2)]
                end
                if v.held>0 or (v.xp or 0)>0 then
                    v.block=unavailable(c,outdoor,d,n)
                    local p=map and d.x and d.y and {map=map,x=d.x,y=d.y}
                    local dist=ns.RouteSolver.distance(outdoor.origin,p,outdoor.progression)
                    v.distance=dist or math.huge
                    local minutes=(v.clear or 45)+outdoor.wait+3+v.distance/outdoor.speed
                    if not v.block and not dist then v.block="Review travel to "..d.zone
                    elseif not v.block and minutes>outdoor.left then v.block="Visit exceeds budget" end
                    compare(v,outdoor,minutes)
                    list[#list+1]=v
                else nearby[#nearby+1]=v end
            end
        end
    end
    -- Rank all links cheaply, then verify at most two actual routes. A
    -- requested entrance can disappear after mandatory stops or hub rules.
    table.sort(list,preferred)
    local best
    for i=1,math.min(2,#list) do
        local v=list[i]
        if not v.block then
            local plan=R.snapshot(c,nil,true,{style="Run now",wing=v.wing,analyze=outdoor.analyze,rate=outdoor.rate,
                hubPoint=outdoor.hubPoint})
            local visit
            for _,step in ipairs(plan.steps) do if step.visit then visit=step;break end end
            if plan.block or not visit or not plan.visit or plan.wing~=v.wing then
                v.block=plan.block or "Entrance does not fit this route"
            else v.plan=plan end
            compare(v,outdoor,visit and visit.eta or math.huge)
        end
        if not best or preferred(v,best) then best=v end
    end
    return best or prepLead(c,outdoor,nearby)
end
