-- Local dungeon plans and observed visit comparisons. No saved selection or party names.
local _,ns=...
local G,I,J,Q,P=ns.Gear,ns.Insights,ns.Journey,ns.Guide,ns.Planner
local E={}
ns.Expeditions=E
local choice,review={},{}
local atlas,complex,questRows={},{},{}
local entrances={
 ["Orgrimmar"]=1454,["Ironforge"]=1455,["Tirisfal Glades"]=1420,["The Barrens"]=1413,
 Westfall=1436,["Silverpine Forest"]=1421,Ashenvale=1440,["Stormwind City"]=1453,Wetlands=1437,
 ["Alterac Mountains"]=1416,["Dun Morogh"]=1426,["Stranglethorn Vale"]=1434,Badlands=1418,
 Riverglades=2548,Tanaris=1446,Desolace=1443,["Dustwallow Marsh"]=1445,["Swamp of Sorrows"]=1435,
 ["Searing Gorge"]=1427,Azshara=1447,Feralas=1444,["Western Plaguelands"]=1422,
 ["Eastern Plaguelands"]=1423,["Un'Goro Crater"]=1449,["Mount Hyjal"]=2482
}
local aliases={["The Barrow Deeps"]="Barrow Deeps",["The Shaper's Terrace"]="Shaper's Terrace",
    ["Sunken Temple"]="The Temple of Atal'Hakkar",["The Stockades"]="The Stockade",Deadmines="The Deadmines"}
local function family(name)
    return name:match("^(Scarlet Monastery):") or name:match("^(Dire Maul):")
        or name:match("(Blackrock Spire)$") or aliases[name] or name
end
for _,d in ipairs(ns.LootData or {}) do
    atlas[d.name]=d
    local k=family(d.name)
    complex[k]=complex[k] or {}
    table.insert(complex[k],d)
end
local function lookup(s) return s and atlas[aliases[s] or s] end
local function applicable(d,name)
    return name and (lookup(name)==d or name==family(d.name)
        or (d.name=="Blackrock Depths" and name=="BRD prison")
        or (d.name=="Barrow Deeps" and name=="Vord'anaar Prison"))
end
-- A shared instance name alone does not identify a particular wing.
local function match(t)
    if not t then return end
    if lookup(t.name) then return lookup(t.name) end
    local wings=complex[t.name]
    if not wings then return end
    local found
    for _,d in ipairs(wings) do
        for _,b in ipairs(d.bosses) do
            if not b.extra and t.bosses and t.bosses[b.name] then
                if found and d~=found then return end
                found=d
            end
        end
    end
    return found
end
local function current(c) return c==J.player() end
local function active(c) return current(c) and J.sessions[c] and J.sessions[c].run or nil end
local function visits(c)
    local out={}
    local t=active(c)
    if t then out[1]=t end
    for _,v in ipairs(c.visits or {}) do if v~=t then out[#out+1]=v end end
    return out
end
local function known(c,want)
    if want then for _,v in ipairs(visits(c)) do if v==want then return v end end end
end
function E.open(c,dungeon)
    if not c then return end
    local d=lookup(type(dungeon)=="table" and dungeon.name or dungeon)
    choice[c]=d
    ns.Navigate(55,d and 2 or 1)
end
function E.review(c,t)
    if not c then return end
    review[c]=known(c,t)
    ns.Navigate(56,review[c] and 2 or 1)
end
local art={
    ["Shortcut"]=134344,["Approach"]=134269,["Party check"]=132485,["Access check"]=134344,["Saved instance"]=134376,
    ["Bags and repairs"]=133633,["Gear plan"]=132637,["Quests and chains"]=134400,["Boss loot"]=133639,
    ["Review this visit"]=133739,["Experience"]=133743,["Wallet change"]=133785,["Personal loot"]=133633,
    ["Compare earlier visits"]=134939,["Plan a return"]=134269,["Encounter timeline"]=133741
}
local function row(name,note,kind,value,action,extra)
    return {name=name,note=note,kind=kind,value=value,action=action,extra=extra,icon=art[name] or (kind=="Dungeon" and 133739)}
end
local function go(t,m,d,b) return function() ns.Navigate(t,m,d,b) end end
local function prep(c,d) return function() E.open(c,d) end end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unknown date" end
local function levels(d)
    if not d.min then return "Level ?" end
    return "Lv "..d.min..(d.max and d.max>d.min and "–"..d.max or "")
end
local function partySize(d) return d.players and d.players.." players" or "Group size ?" end
local function fit(c,d)
    if not c.level or not d.min then return "Check level" end
    if c.level<d.min then return "Later" end
    if d.max and c.level>d.max then return "Lower level" end
    return "Level fit"
end
local function hostile(c,d)
    return (c.faction=="Alliance" and d.zone=="Orgrimmar") or
        (c.faction=="Horde" and (d.zone=="Stormwind City" or d.zone=="Ironforge"))
end

-- First link explicit atlas IDs. Additional observed quest headers are shown
-- only for uniquely named instances, never distributed across shared wings.
for _,id in ipairs(ns.QuestIDs or {}) do
    local q=ns.QuestIndex[id]
    local d=q and lookup(q.zone)
    if d and q.observed and (q.kind=="dungeon" or q.kind=="raid") then
        questRows[d]=questRows[d] or {}
        table.insert(questRows[d],id)
    end
end
local function eligible(c,v)
    if v.side and v.side~="Both" and v.side~=c.faction and (v.side=="Alliance" or v.side=="Horde") then return false end
    local q=ns.QuestIndex[v.id]
    return not q or Q.allowed(c,q)
end
local function quests(c,d)
    local ctx=Q.context(c,false)
    local rows,seen,names={},{},{}
    local n={active=0,turn=0,chain=0,checks=0}
    local function add(id,reason,fallback)
        if seen[id] or (not ctx.live[id] and not eligible(c,fallback or {id=id})) then return end
        seen[id]=true
        local q=ns.QuestIndex[id] or fallback or Q.quest(ctx,id)
        local state=Q.state(ctx,q)
        local a=ctx.live[id]
        local e=ns.QuestEligibility and ns.QuestEligibility.resolve(ctx,id)
        local first=e and e.q or Q.root(ctx,q)
        local earlier=first.id~=id
        local note=q.starter or q.zone or d.name
        local order=4
        if e and (e.status=="blocked" or e.status=="unknown") then
            order=6;note=(earlier and (first.name.."  •  ") or "")..e.reason
        elseif a then
            if a.done then
                n.turn=n.turn+1;order=2;note="Turn in  •  "..(q.finisher or q.zone or "Check log")
            else
                n.active=n.active+1;order=1
                for _,step in ipairs(a.objectives or {}) do
                    if step:sub(1,3)~="[+]" then note=step;break end
                end
            end
        elseif e and e.status=="offer" and not earlier then
            n.checks=n.checks+1;order=3;note=e.reason.."  •  "..note
        elseif e and e.status=="done" or not e and ctx.done[id] then order=7
        elseif earlier then
            order=3;n.chain=n.chain+1
            note="First check  •  "..first.name.."  •  "..Q.state(ctx,first)
        else
            if state:find("^Needs") or state=="Past level" then order=6
            else n.checks=n.checks+1 end
        end
        local info={reason.."  •  #"..id.."  •  "..state}
        if e and e.reason~=state then info[#info+1]=e.reason end
        if q.starter then info[#info+1]="Start  •  "..q.starter end
        if q.finisher then info[#info+1]="Return  •  "..q.finisher end
        if q.repeatable then info[#info+1]="Repeatable. Check reset and current availability." end
        if earlier then info[#info+1]="Earlier  •  #"..first.id.."  "..first.name.."  •  "..(first.starter or first.zone or "Check guide") end
        for _,obj in ipairs(a and a.objectives or {}) do info[#info+1]=obj end
        info[#info+1]="Click for this quest. Right-click for the known chain."
        if earlier then info[#info+1]="Shift-click to inspect the earlier step." end
        local function show(mouse)
            if mouse=="RightButton" then Q.open(c,id,2)
            elseif earlier and IsShiftKeyDown and IsShiftKeyDown() then Q.open(c,first.id)
            else Q.open(c,id) end
        end
        local r=row((a and a.title) or q.name,note,reason,state,show,table.concat(info,"\n"))
        names[r.name]=(names[r.name] or 0)+1
        r.questKey=id;r.order=order;r.keywords=id.." "..(q.zone or "")
        rows[#rows+1]=r
    end
    for _,v in ipairs(d.quests or {}) do add(v.id,"Atlas",v) end
    for _,id in ipairs(questRows[d] or {}) do add(id,"Zone match") end
    for _,g in ipairs(ns.Chains(c)) do
        if applicable(d,g.name) then
            for _,step in ipairs(g.steps or {}) do add(step[1],"Access") end
        end
    end
    for _,r in ipairs(rows) do
        if names[r.name]>1 then r.kind="#"..r.questKey end
    end
    table.sort(rows,function(a,b)
        if a.order~=b.order then return a.order<b.order end
        if a.name~=b.name then return a.name<b.name end
        return a.questKey<b.questKey
    end)
    return rows,n
end

-- Separate explicit equipment plans from the active specialization. Scored
-- rows come from the same cached comparison engine as the slot finder.
local function equipment(c,d)
    local profile,auto=G.upgradeProfile(c)
    local plan=G.plan(c)
    local build={plan=plan,profile=profile,auto=auto,slots=G.compare(c,plan),saved={},scored={}}
    build.active=auto and G.compare(c,profile) or build.slots
    for _,v in ipairs(c.goals or {}) do if v.kind=="item" then build.saved[v.id]="Tracked" end end
    for id in pairs(c.bookFav or {}) do if not build.saved[id] then build.saved[id]="Favorite" end end
    local function collect(src)
        for _,r in ipairs(I.candidates(c,nil,src)) do build.scored[r.id]=r end
    end
    if profile and (not d or not d.raid) then collect("Dungeon") end
    if profile and (not d or d.raid) and (c.level or 0)>=60 then collect("Raid") end
    return build
end
local function reason(b,id)
    local goal,active=b.slots.targets[id],b.active.targets[id]
    local hit=b.scored[id]
    if b.saved[id] then return b.saved[id] end
    if goal==true then return "Plan target" end
    if active==true then return "Spec target" end
    if hit and hit.verdict=="Upgrade" then return "Upgrade" end
    if goal or active then return "Alternate" end
    if hit then return "Compare" end
end
local function targets(c,d,build)
    local unique,total,gains={},0,0
    for _,boss in ipairs(d.bosses) do
        for _,v in ipairs(boss.items) do
            local id=v.id
            if not unique[id] and reason(build,id) and not G.inventory(c).quantities[id] then
                unique[id]=true;total=total+1
                if build.scored[id] and build.scored[id].verdict=="Upgrade" then gains=gains+1 end
            end
        end
    end
    return total,gains
end
local function itemRow(c,b,v,where,boss,d)
    local id=v.id
    local hit=b.scored[id]
    local tag=reason(b,id)
    local have=G.location(c,id)
    local note=where.."  •  "..have
    local info={note}
    if v.level then info[#info+1]="Item level requirement  •  "..v.level end
    if hit and hit.extra then info[#info+1]=hit.extra end
    if b.saved[id] then info[#info+1]=b.saved[id] end
    if b.slots.targets[id] then info[#info+1]=b.plan.name.."  •  "..(b.slots.targets[id]==true and "Target" or "Alternate") end
    if b.auto and b.active.targets[id] then info[#info+1]=b.profile.name.."  •  Specialization plan" end
    info[#info+1]=(hit and "Click to compare." or boss and "Click to see this drop source." or "Click for item details.").." Right-click to track."
    local function act(mouse)
        if mouse=="RightButton" then P.pin(c,v)
        elseif hit then I.open(c,hit)
        elseif boss then ns.Navigate(16,3,d,boss)
        else I.open(c,{id=id,name=v.name,link="item:"..id,source="Encounter",note=note}) end
    end
    local value=hit and hit.verdict or v.slot or "Item"
    if hit and hit.gain and hit.verdict=="Upgrade" then value=string.format("+%.1f pts",hit.gain) end
    if v.level and c.level and v.level>c.level then value="Lv "..v.level end
    local r=row(v.name or G.title(v),note,tag or "Loot",value,act,table.concat(info,"\n"))
    r.id=id;r.link="item:"..id;r.quality=v.quality;r.verdict=hit and hit.verdict
    return r
end

local function choose(c)
    local build=equipment(c)
    local here=match(active(c)) or lookup(c.zone)
    local ctx=Q.context(c,false)
    local rows={}
    for _,d in ipairs(ns.LootData or {}) do
        local count,gains=targets(c,d,build)
        local exact=here==d
        local band=fit(c,d)
        local live={}
        for _,v in ipairs(d.quests or {}) do
            if ctx.live[v.id] and eligible(c,v) then live[v.id]=true end
        end
        for _,id in ipairs(questRows[d] or {}) do if ctx.live[id] and eligible(c,{id=id}) then live[id]=true end end
        local n=0
        for _ in pairs(live) do n=n+1 end
        local note=d.zone.."  •  "..partySize(d).."  •  "..count.." picks  •  "..(c.active and n.." in log" or "Log unknown")
        local state=exact and "Here" or hostile(c,d) and "Opposing city" or band
        local rank=(exact and 5000 or 0)+(hostile(c,d) and -1000 or 0)+(band=="Level fit" and 500 or 0)
            +(c.zone==d.zone and 60 or 0)+math.min(50,n*10)+math.min(25,count)+math.min(20,gains*3)
            -math.abs((c.level or 0)-(d.min or 0))
        local r=row(d.name,note,levels(d),state,nil,
            gains.." estimated gains. Picks also include plans, tracked items and comparisons absent from recorded inventory.\nClick to prepare. Right-click for the atlas.")
        r.action=function(mouse)
            if mouse=="RightButton" then ns.Navigate(16,2,d) else E.open(c,d) end
        end
        r.rank=rank;r.keywords=d.raid and "Raid" or "Dungeon"
        rows[#rows+1]=r
    end
    table.sort(rows,function(a,b) if a.rank~=b.rank then return a.rank>b.rank end return a.name<b.name end)
    return rows,"Choose an instance. Level ranges guide planning. Confirm entry and party requirements in game."
end
local function party(c,d)
    if not current(c) then return row("Party check","Log in on this character to see current group assignments.","Party","Offline") end
    local n=G.read(GetNumGroupMembers)
    local raid=G.read(IsInRaid)
    if type(n)~="number" or n<0 or n>40 or (n>1 and raid==nil) then
        return row("Party check","Group information is unavailable. Check the group panel.","Party","Unknown",go(45,3))
    end
    local slots={TANK=0,HEALER=0,DAMAGER=0}
    local offline,unknown,below=0,0,0
    local size=math.max(1,n)
    for i=1,size do
        local unit=raid and "raid"..i or i==1 and "player" or "party"..(i-1)
        local role=G.read(UnitGroupRolesAssigned,unit)
        local connected=G.read(UnitIsConnected,unit)
        local level=G.read(UnitLevel,unit)
        if connected==false then offline=offline+1
        elseif not slots[role] or (unit~="player" and connected~=true) then unknown=unknown+1
        else slots[role]=slots[role]+1 end
        if type(level)=="number" and level>0 and d.min and level<d.min then below=below+1 end
    end
    local parts={"Tank "..slots.TANK,"Heal "..slots.HEALER,"Damage "..slots.DAMAGER}
    if unknown>0 then parts[#parts+1]=unknown.." unknown" end
    if offline>0 then parts[#parts+1]=offline.." offline" end
    local note=table.concat(parts,"  •  ")
    local extra="Assigned roles only. "..below.." observed below the suggested range. Confirm actual roles before travelling."
    if d.players==5 and (raid or size>5) then extra=extra.."\nCheck group type and size for this five-player dungeon." end
    return row("Party check",note,raid and "Raid group" or n==0 and "Solo" or "Party",
        size.." / "..(d.players or "?"),go(45,3),extra)
end
local function before(c,d)
    local b=equipment(c,d)
    local count,gains=targets(c,d,b)
    local linked,q=quests(c,d)
    local out={row(d.name,levels(d).."  •  "..partySize(d).."  •  Click to choose another instance.",
        d.raid and "Raid" or "Dungeon",hostile(c,d) and "Opposing city" or fit(c,d),go(55,1))}
    local map=entrances[d.zone]
    local p=map and d.x and d.y and {map=map,x=d.x,y=d.y,label=d.name.." approach"}
    local function navigate()
        if current(c) and ns.Nav and p then
            local ok,msg=ns.Nav.set(c,p)
            if not ok then P.message=msg end
        end
    end
    local point=p and string.format("%.1f, %.1f",p.x,p.y) or "Check map"
    out[#out+1]=row("Approach",d.zone.."  •  "..point,"Zone map",current(c) and p and "Direction" or "Reference",
        current(c) and p and navigate or nil,"Approximate approach. Shared entrances and other paths can exist.")
    out[#out+1]=party(c,d)
    local keys=0
    for _,v in ipairs(c.access or {}) do
        if applicable(d,v.name) then
            keys=keys+1
            out[#out+1]=row(v.kind,v.detail,v.name,v.status,go(6,1),"Check which doors and summons your planned route uses.")
        end
    end
    if keys==0 then out[#out+1]=row("Access check","Confirm entry, shortcut keys and summons with the party.","Keys",
        c.access and "Check route" or "Unscanned",go(6,1)) end
    local lock
    for _,v in ipairs(c.lockouts or {}) do
        if applicable(d,v.name) and v.reset and v.reset>J.clock() then lock=v;break end
    end
    out[#out+1]=row("Saved instance",lock and ("Reset  •  "..stamp(lock.reset)) or "Check Raid Info for current limits.",
        "Lockouts",lock and "Recorded" or c.lockouts and "None recorded" or "Unscanned",go(23,1))
    local free=J.free(c)
    out[#out+1]=row("Bags and repairs","Lowest durability  •  "..(c.durability and math.floor(100*c.durability).."%" or "Unknown"),
        "Space",free and free.." free" or "Unscanned",go(3,1),"Check room for quest items, repair costs, food and role supplies.")
    out[#out+1]=row("Gear plan",b.plan.name.."  •  "..b.plan.phase.."  •  "..G.talentLabel(c,current(c)),"Equipped",
        b.slots.equipped.." / "..b.slots.total,go(15,2),"Plan progress is optional. Upgrade estimates follow committed talents when available.")
    out[#out].progress=b.slots.total>0 and b.slots.equipped/b.slots.total or nil
    local log=c.active and (q.active.." active  •  "..q.turn.." turn-ins") or "Quest log unscanned"
    out[#out+1]=row("Quests and chains",log.."  •  "..q.chain.." to check for prerequisites",
        c.active and "Quest log" or "Log unknown","Review",go(55,3))
    -- Surface one open chain right on the checklist so the player can inspect
    -- a possible prerequisite before travelling.
    for _,r in ipairs(linked) do
        if r.order==3 then
            local ctx=Q.context(c,false)
            local first=Q.root(ctx,Q.quest(ctx,r.questKey))
            if first.id~=r.questKey then
                out[#out+1]=row("Earlier step  •  "..first.name,"Linked to "..r.name.."  •  "..(first.starter or first.zone or "Check guide"),
                    "Quest chain",Q.state(ctx,first),function() Q.open(c,first.id) end)
                break
            end
        end
    end
    out[#out+1]=row("Boss loot",count.." picks absent from inventory scans  •  "..gains.." estimated gains","Sources",#d.bosses,go(55,4),
        "Ownership uses saved bag, equipment and bank scans. Visit your bank to refresh.")
    for _,t in ipairs(visits(c)) do
        if match(t)==d then
            out[#out+1]=row("Review this visit",stamp(t.start).."  •  "..(t.kills or 0).." observed encounters","Run review","Open",function() E.review(c,t) end)
            break
        end
    end
    return out,"Check the approach, party, access and quests. These checks cannot certify entry."
end
local function lootPlan(c,d)
    local build=equipment(c,d)
    local out={}
    for _,boss in ipairs(d.bosses) do
        local picks={}
        for _,v in ipairs(boss.items) do
            if reason(build,v.id) then picks[#picks+1]=itemRow(c,build,v,boss.name,boss,d) end
        end
        out[#out+1]=row(boss.name,#boss.items.." listed items  •  Click to see all drops.",boss.extra and "Extra source" or "Atlas",
            #picks.." picks",go(16,3,d,boss))
        for _,r in ipairs(picks) do out[#out+1]=r end
    end
    return out,d.name.."  •  Plan, specialization, tracked and comparison picks. Right-click an item to track."
end
local function prepare(c,m)
    if m==1 then return choose(c) end
    local d=choice[c] or match(active(c)) or lookup(c.zone)
    if not d then return {row("Select a dungeon","Choose a specific wing or raid in the atlas list.","Prep","Choose",go(55,1))},"Choose an instance for this character." end
    if m==2 then return before(c,d) end
    if m==3 then
        local rows=quests(c,d)
        return rows,d.name.."  •  Click a quest for steps, right-click for its chain. Verify availability.",
            "No linked quests for the recorded faction and class. Check the quest library."
    end
    return lootPlan(c,d)
end

local function elapsed(c,t)
    if t==active(c) and t.start then return math.max(0,J.clock()-t.start) end
    return t.elapsed or (t.finish and t.start and math.max(0,t.finish-t.start))
end
local function span(n) return n and J.duration(n) or "Unknown" end
local function recent(c)
    local out={}
    for _,t in ipairs(visits(c)) do
        local live=t==active(c)
        local d=match(t)
        local note=stamp(t.start).."  •  "..(t.kills or "?").." encounters  •  "..#(t.loot or {}).." loot events"
        out[#out+1]=row(t.name or "Unknown instance",note,live and "Live" or d and "Review" or "Visit",
            span(elapsed(c,t)),function() E.review(c,t) end,d and ("Atlas  •  "..d.name) or "No unique wing match. Review recorded events only.")
    end
    return out,"Select a visit for encounter splits, current gear matches and prior comparisons. Visits can be partial.",
        "Enter an instance and let AccountBook observe a visit on this character."
end
local function encounters(t)
    local times={}
    for name,sec in pairs(t.bosses or {}) do
        if type(name)=="string" and type(sec)=="number" and sec>=0 then times[#times+1]={name=name,time=sec} end
    end
    table.sort(times,function(a,b) if a.time~=b.time then return a.time<b.time end return a.name<b.name end)
    return times
end
local function signature(t)
    local names={}
    for _,v in ipairs(encounters(t)) do names[#names+1]=v.name end
    table.sort(names)
    return table.concat(names,"\n")
end
-- Never include a newer observation when reviewing an older visit.
local function baseline(c,t)
    local d=match(t)
    local sig=signature(t)
    local same,others={},{}
    for _,v in ipairs(c.visits or {}) do
        if v~=t and t.name and t.start and v.start and v.start<t.start and v.elapsed and v.elapsed>0 and v~=active(c) then
            local past=match(v)
            local related=d and past==d or (not d and not past and v.name==t.name and not complex[t.name])
            if related then
                others[#others+1]=v
                if sig~="" and signature(v)==sig then same[#same+1]=v end
            end
        end
    end
    if #same>0 then return same,"Same recorded encounters" end
    return others,"Same instance, mixed coverage"
end
local function median(list,metric)
    local values={}
    for _,v in ipairs(list) do
        local n=metric(v)
        if type(n)=="number" then values[#values+1]=n end
    end
    table.sort(values)
    local size=#values
    if size==0 then return nil,0 end
    return (values[math.ceil(size/2)]+values[math.floor(size/2)+1])/2,size
end
local function signed(n) return string.format("%+.1f",n) end
local function difference(n,format)
    return (n>0 and "+" or n<0 and "-" or "")..format(math.abs(n))
end
local function clockDiff(n) return difference(n,J.duration) end
local function encounterSource(d,name)
    if d then for _,b in ipairs(d.bosses) do if b.name==name then return b end end end
end
local function summary(c,t)
    local d=match(t)
    local seconds=elapsed(c,t)
    local prior,scope=baseline(c,t)
    local list={row(d and d.name or t.name or "Observed visit",stamp(t.start).."  •  Click to change visit.",
        t==active(c) and "Live" or "Observed",span(seconds),go(56,1))}
    local pace=seconds and seconds>=60 and t.xp and math.floor(t.xp*3600/seconds)
    list[#list+1]=row("Experience",tostring(t.xp or "?").." XP  •  "..(t.deaths or "?").." personal deaths","XP / hour",pace or "Collecting",go(56,4))
    list[#list+1]=row("Wallet change","Reals  •  "..(t.reals or "Unknown").." net. Includes spending and transfers.","Net",J.money(t.net))
    list[#list+1]=row("Personal loot","Review current ownership and plan matches.","Loot events",#(t.loot or {}),go(56,3))
    list[#list+1]=row("Compare earlier visits",scope,"Prior visits",#prior,go(56,4))
    if d then
        local linked,q=quests(c,d)
        local n=targets(c,d,equipment(c,d))
        local log=c.active and (q.turn.." ready to turn in now  •  "..q.active.." active now") or "Quest log unknown"
        list[#list+1]=row("Plan a return",log.."  •  "..n.." picks now","Dungeon prep","Open",prep(c,d),
            "Quest status and loot targets are calculated from current snapshots, even for historical visits.")
        for _,r in ipairs(linked) do
            if r.order==2 then
                list[#list+1]=row(r.name,r.note,"Current log","Turn in",r.action,r.extra)
            end
        end
    else list[#list+1]=row("Confirm the wing","No unique match for this visit. Choose a route manually.","Dungeon prep","Choose",go(55,1)) end
    local last=0
    local events=encounters(t)
    for i,event in ipairs(events) do
        local b=encounterSource(d,event.name)
        local note=i==1 and "First observed encounter" or (span(event.time-last).." after previous encounter")
        local ref,n=median(prior,function(v) return v.bosses and v.bosses[event.name] end)
        if ref then note=note.."  •  "..clockDiff(event.time-ref).." vs prior median" end
        local info="Elapsed time from entry, including travel and breaks."
        if ref then info=info.."\nPrior median  •  "..span(ref).." from "..n.." visits." end
        list[#list+1]=row(event.name,note,"Since entry",span(event.time),b and go(16,3,d,b) or nil,info)
        last=event.time
    end
    if #events==0 then list[#list+1]=row("Encounter timeline","No timestamped encounter events in this visit.","Coverage","Unknown") end
    return list,"Splits measure elapsed visit time. Unreported kills and wipes cannot be reconstructed."
end
local function drops(c,t)
    local d=match(t)
    local b=equipment(c,d)
    for _,r in ipairs(I.candidates(c,nil,"Owned")) do b.scored[r.id]=r end
    local seen,counts,list={},{},{}
    local function locate(id)
        if d then
            for _,boss in ipairs(d.bosses) do
                for _,v in ipairs(boss.items) do if v.id==id then return v,boss end end
            end
        end
        return {id=id,name=G.title({id=id})}
    end
    for _,id in ipairs(t.loot or {}) do
        if not counts[id] then seen[#seen+1]=id end
        counts[id]=(counts[id] or 0)+1
    end
    for _,id in ipairs(seen) do
        local v,boss=locate(id)
        local r=itemRow(c,b,v,counts[id].." observed  •  "..(boss and ("Atlas  •  "..boss.name) or "Encounter"),boss,d)
        r.extra=r.extra.."\nCurrent ownership and plan. Source is an atlas possibility."
        list[#list+1]=r
    end
    return list,(t.name or "Visit").."  •  Counts are personal encounter events. Ownership and comparisons use today's gear.",
        "No personal loot events recorded. Ordinary bag drops and party loot may be absent."
end
local function compare(c,t)
    local prior,scope=baseline(c,t)
    local list={row(t.name or "Observed visit",stamp(t.start).."  •  "..scope,"Prior visits",#prior,go(56,1))}
    if #prior==0 then
        list[2]=row("No earlier baseline","Choose another visit or record another run in the same instance.","Recent","Open",go(56,1))
        return list,"A comparison needs an earlier timed visit. Ambiguous wings are kept separate."
    end
    local function metric(title,fn,format,delta)
        local currentValue=fn(t)
        local value,n=median(prior,fn)
        local function show(x) return x and format(x) or "Unknown" end
        local note=show(currentValue).." selected  •  "..show(value).." prior median"
        list[#list+1]=row(title,note,n.." prior",value and currentValue and delta(currentValue-value) or "Unknown")
    end
    local function number(x) return string.format("%.1f",x) end
    local function money(x) return J.money(math.floor(x+.5)) end
    local function rate(key)
        return function(v)
            local sec=elapsed(c,v)
            if sec and sec>=60 and v[key] then return v[key]*3600/sec end
        end
    end
    metric("Visit time",function(v) return elapsed(c,v) end,span,clockDiff)
    metric("Experience",function(v) return v.xp end,number,signed)
    metric("XP per hour",rate("xp"),number,signed)
    metric("Wallet net",function(v) return v.net end,money,function(n) return difference(n,money) end)
    metric("Wallet per hour",rate("net"),money,function(n) return difference(n,money) end)
    metric("Reals net",function(v) return v.reals end,number,signed)
    metric("Personal deaths",function(v) return v.deaths end,number,signed)
    metric("Observed encounters",function(v) return v.kills end,number,signed)
    metric("Loot events",function(v) if v.loot then return #v.loot end end,number,signed)
    return list,(t==active(c) and "Live visit. " or "").."Delta is selected minus prior median. Rates require 60 seconds. Coverage can differ."
end
-- Share the same wing, access and loot rules with the dungeon board.
E.prep={lookup=lookup,applicable=applicable,active=active,match=match,fit=fit,hostile=hostile,
    quests=quests,equipment=equipment,reason=reason,itemRow=itemRow,party=party,entrances=entrances,
    selected=function(c) return choice[c] end}
function ns.ExpeditionRows(c,t,m)
    if not c then return {},"Select a character.","Log in first." end
    if t==55 then return prepare(c,m or 1) end
    if not m or m==1 then return recent(c) end
    local visit=known(c,review[c]) or active(c) or (c.visits and c.visits[1])
    if not visit then return recent(c) end
    if m==2 then return summary(c,visit) end
    if m==3 then return drops(c,visit) end
    return compare(c,visit)
end
