-- Per-character navigation, comparisons and player-authored observations.
local _,ns=...
local E={};ns.Explore=E
local G,I,J,P,Q,N,T=ns.Gear,ns.Insights,ns.Journey,ns.Planner,ns.Guide,ns.Nav,ns.T
E.sections={
    {"Boss journal",133739,{"Encounters","By boss","Targets","Details"}},
    {"Loot history",133741,{"Recent","By item","Goals","Sources"}},
    {"Training costs",133785,{"Skills","Recipes","Affordable","Missing"}},
    {"Recipe study",134708,{"Overview","Materials","Batches","Compare"}},
    {"Dungeon maps",134269,{"Instances","Map","Bosses","Quests"}},
    {"Compare alts",132485,{"Equipment","Skills","Factions","Currencies"}},
    {"Gear timeline",132637,{"By level","By slot","Dungeons","Tracked"}},
    {"My home",134414,{"My cards","Arrange","Recent","Start page"}},
    {"Quest steps",134332,{"My quests","Walkthrough","Chain","Map points"}},
    {"Field notes",133743,{"All notes","Places","Linked","Write"}}
}
for i,v in ipairs(E.sections) do P.groups[73+i]=v[3] end
local function go(n,m) return function() ns.Navigate(n,m) end end
local function row(name,note,kind,value,fn,art)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=art or 134400}
end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unscanned" end
local function ratio(a,b) if a and b and b>0 then return math.min(1,math.max(0,a/b)) end end
local function title(n) return T(ns.PageName(n)) end
local function indexed(a,n) for i,v in ipairs(a) do if v==n then return i end end end
local function playerList() return ForeverAccountBookDB.characters or {} end
local function state(c)
    local v=E.views[c]
    if not v then v={range=10};E.views[c]=v end
    return v
end
E.views=setmetatable({},{__mode="k"})

-- Preserve missing scans as unknown. Both columns always refer to the character in their header.
function E.others(c)
    local keys={}
    for key,alt in pairs(playerList()) do if alt~=c then keys[#keys+1]=key end end
    table.sort(keys,function(a,b)
        local x,y=playerList()[a],playerList()[b]
        if (x.name or "")~=(y.name or "") then return (x.name or "")<(y.name or "") end
        return tostring(a)<tostring(b)
    end)
    local v=state(c)
    local i=indexed(keys,v.peer) or 1
    return keys,i,playerList()[keys[i]]
end
function E.cycle(c,delta)
    local keys,i=E.others(c)
    if #keys>0 then state(c).peer=keys[(i-1+delta)%#keys+1] end
end
function E.choosePeer(c,start,first)
    local keys,active=E.others(c)
    if #keys==0 then return end
    local choices={}
    if start>1 then choices[#choices+1]={name="Previous characters",fn=function() E.choosePeer(c,start-18,first) end} end
    for i=start,math.min(start+17,#keys) do
        local key=keys[i];local alt=playerList()[key]
        choices[#choices+1]={name=(alt.name or "Alt").."   •   "..(alt.realm or "Saved").."   /   "..(alt.level or "?"),
            art=132485,on=i==active,fn=function() state(c).peer=key;first() end}
    end
    if start+18<=#keys then choices[#choices+1]={name="More characters",fn=function() E.choosePeer(c,start+18,first) end} end
    E.menu("Compare "..(c.name or "character").." with",choices)
end
function E.swap(c)
    local keys,i,other=E.others(c)
    if not other then ns.Navigate(2);return end
    for key,ch in pairs(playerList()) do if ch==c then state(other).peer=key;break end end
    ns.VisitCharacter(keys[i],79,P.mode)
end
local function pairList(c,m)
    local _,_,alt=E.others(c)
    if not alt then return {},"Compare snapshots from the same account.","Log into a second character with AccountBook enabled." end
    local rows,lookup={},{}
    local function pair(key,name)
        if not lookup[key] then
            local r={name=name,keywords=tostring(key)}
            lookup[key]=r;rows[#rows+1]=r
        end
        return lookup[key]
    end
    if m==1 then for _,slot in ipairs(G.slots) do pair(slot,G.labels[slot]).rawSlot=slot end end
    for i,ch in ipairs({c,alt}) do
        local function add(key,name,value,detail,icon,progress,item)
            local r=pair(key,name)
            r[i]={text=value,detail=detail,icon=icon,progress=progress,item=item,owner=ch}
            r.keywords=r.keywords.." "..value.." "..(detail or "").." "..(item and item.id or "")
        end
        if m==1 then
            local worn=G.inventory(ch).worn
            for _,slot in ipairs(G.slots) do
                local v=worn[slot]
                if v then
                    add(slot,G.labels[slot],G.title(v),"Item #"..v.id.."   •   "..stamp(ch.gearAt),v.icon or G.icon(v.id),nil,v)
                else add(slot,G.labels[slot],ch.gear and "Empty" or "Unscanned",stamp(ch.gearAt)) end
            end
        elseif m==2 then
            for _,v in ipairs(ch.skills or {}) do
                add(v.name,v.name,(v.rank or "?").." / "..(v.max or "?"),stamp(ch.skillAt),134708,ratio(v.rank,v.max))
            end
        elseif m==3 then
            for _,v in ipairs(ch.reps or {}) do
                add(v.id or v.name,v.name,v.standing or ("Rank "..(v.reaction or "?")),
                    v.value and v.max and v.max>0 and (v.value.." / "..v.max) or stamp(ch.repAt),132485,ratio(v.value,v.max))
            end
        else
            add("gold","Money",ch.money and J.money(ch.money) or "Unknown",stamp(ch.updated),133785)
            add("reals","Reals",tostring(ch.reals or "Unknown"),ch.realSource or stamp(ch.updated),133784)
            for _,v in ipairs(ch.currencies or {}) do
                if v.id~=3469 and not v.name:find("Tarnished Undermine Real",1,true) then
                    add(v.id or v.name,v.name,tostring(v.count or "?"),v.max and ("Cap  "..v.max) or stamp(ch.updated),v.icon,ratio(v.count,v.max))
                end
            end
        end
    end
    if m~=1 then
        local head={Money=1,Reals=2}
        table.sort(rows,function(a,b)
            local i,j=head[a.name] or 3,head[b.name] or 3
            if i~=j then return i<j end
            return a.name<b.name
        end)
    end
    return rows,"Hover for details. Select a column to open that character. Missing entries are unknown.","No matching snapshots for this view."
end

-- Reuse the scoring engine with the current spec and gear held fixed.
-- Cache a single horizon. Eligibility advances but the current scoring weights stay fixed.
local projection
local function project(c,ceiling,slot)
    local a=projection
    local now=J.clock()
    if a and a.c==c and a.slot==slot and a.ceiling==ceiling and a.untilTime>=now and a.level==c.level and a.gear==c.gear
        and a.bank==c.bank and a.bags==c.bags and a.talents==c.talents and a.style==c.bookStyle
        and a.plan==G.plan(c) and a.skills==c.skills and a.completed==c.completed and a.zone==c.zone and a.active==c.active
        and a.class==c.class and a.faction==c.faction and a.weights==c.bookWeights and a.cache==I.cache then return a.list end
    local data=c.level>=60 and I.candidates(c,slot) or ns.UpgradeRows(c,5,slot,nil,ceiling)
    local list={}
    for _,r in ipairs(data) do
        if r.level and r.gain and r.gain>0 and (c.level>=60 or r.level>c.level and r.level<=ceiling) then
            list[#list+1]={raw=r,level=c.level>=60 and 60 or r.level}
        end
    end
    projection={c=c,slot=slot,ceiling=ceiling,list=list,untilTime=now+20,level=c.level,gear=c.gear,bank=c.bank,bags=c.bags,
        talents=c.talents,style=c.bookStyle,plan=G.plan(c),skills=c.skills,completed=c.completed,zone=c.zone,active=c.active,
        class=c.class,faction=c.faction,weights=c.bookWeights,cache=I.cache,views={}}
    return list
end
local function timeline(c,m)
    if not c.level or not c.gear then return {},"Equipment and level required.","Scan equipment before planning upgrades." end
    local cap=c.level>=60
    local ceiling=math.min(60,c.level+state(c).range)
    local slot=state(c).slot
    local projected=project(c,ceiling,slot)
    local cached=projection.views[m]
    local header=(cap and "At cap" or "Through level "..ceiling).."   •   "..(G.labels[slot] or "All slots").."   •   Estimated gains. Right-click to track."
    local empty=cap and "No scores here. Check Find upgrades." or "No matching gains. Change slot or horizon."
    if m~=4 and cached and cached.slot==slot then return cached.rows,header,empty end
    local list,peak={},0
    for _,candidate in ipairs(projected) do
        local r,level=candidate.raw,candidate.level
        if (not slot or slot==r.slot) and (m<=2 or m==3 and r.source=="Dungeon" or m==4 and (J.tracked(c,r.id) or c.bookFav and c.bookFav[r.id] or r.isTarget)) then
            local item=row(r.name,r.source.."   •   "..r.note,G.labels[r.slot],r.value,function(mouse)
                if mouse=="RightButton" then I.track(c,r) else I.open(c,r) end
            end,r.icon or G.icon(r.id))
            item.id=r.id;item.raw=r;item.quality=r.quality;item.link=r.link;item.level=level;item.verdict=cap and "Upgrade" or "Future"
            peak=math.max(peak,r.gain)
            item.keywords=r.keywords.." "..r.source.." "..level
            item.extra=(cap and "Available level range at 60" or "Projected at level "..level).."  •  Current gear and spec held fixed.\nThe bar compares points with the best gain in this view before search.\n"..
                (r.extra or "").."\nVerify quest chains, prices, access and training. Right-click to toggle goal."
            list[#list+1]=item
        end
    end
    table.sort(list,function(a,b)
        if m==2 and a.raw.slot~=b.raw.slot then return a.raw.slot<b.raw.slot end
        if a.level~=b.level then return a.level<b.level end
        if a.raw.gain~=b.raw.gain then return a.raw.gain>b.raw.gain end
        if a.id~=b.id then return a.id<b.id end
        return a.note<b.note
    end)
    for _,item in ipairs(list) do item.progress=ratio(item.raw.gain,peak) end
    if m~=4 then projection.views[m]={slot=slot,rows=list} end
    return list,header,empty
end

local layoutOrder={"Personal","Leveling","Dungeons","Economy"}
local layouts={
    Personal={68,80,78,76,79,74},
    Leveling={107,109,112,105,113,106},
    Dungeons={108,115,113,114,102,100},
    Economy={114,110,104,111,93,54}
}
function E.homeLayout(c)
    return layouts[c.homeLayout] and c.homeLayout or "Personal",c.homeWide==true
end
function E.setHomeLayout(c,name)
    if not layouts[name] then return end
    c.homeLayout=name~="Personal" and name or nil
    state(c).replace=nil
    ns.Navigate(81,1)
end
function E.toggleHomeWide(c)
    c.homeWide=not c.homeWide or nil
    state(c).replace=nil
    ns.Navigate(81,1)
end
-- Leave pre-existing Personal shortcuts untouched when editing other sets.
-- Reset removes only one override. Empty tables are intentional empty layouts.
local function saveCards(c,list)
    local name=E.homeLayout(c)
    if name=="Personal" then c.accountHome=list;return end
    local saved=type(c.homeLayouts)=="table" and c.homeLayouts or {}
    saved[name]=list
    c.homeLayouts=next(saved) and saved or nil
end
local function allowed(n) return n and ns.PageName(n) and n~=35 and n~=81 end
local function cards(c)
    local list={}
    local name=E.homeLayout(c)
    local source
    if name=="Personal" then source=c.accountHome
    elseif type(c.homeLayouts)=="table" then source=c.homeLayouts[name] end
    for _,n in ipairs(type(source)=="table" and source or layouts[name]) do
        if #list<6 and allowed(n) and not indexed(list,n) then list[#list+1]=n end
    end
    return list
end
function E.start(c) return c.accountStart==81 and 81 or allowed(c.accountStart) and c.accountStart or nil end
function E.recent(c,n,mode)
    if ns.checking or n==24 and mode==4 then return end
    if n~=81 or mode~=2 then state(c).replace=nil end
    if n~=83 or mode~=4 then state(c).draft=nil end
    if not allowed(n) then return end
    local list=c.accountRecent or {}
    local i=indexed(list,n)
    if i then table.remove(list,i) end
    table.insert(list,1,n);list[11]=nil;c.accountRecent=list
end
local function replace(c,n)
    local list=cards(c)
    local choices={}
    for i,page in ipairs(list) do
        choices[i]={name=i.."    "..title(page),art=ns.PageIcon(page),fn=function()
            list[i]=n;saveCards(c,list)
            P.message="Pinned  •  "..title(n);ns.Changed()
        end}
    end
    E.menu("Which card should "..title(n).." replace?",choices)
end
function E.pin(c,n)
    if not allowed(n) then P.message="Choose a regular page to pin.";return end
    local list=cards(c)
    local index=indexed(list,n)
    if index then
        table.remove(list,index);P.message="Removed from My home  •  "..title(n)
    elseif #list>=6 then replace(c,n);return
    else list[#list+1]=n;P.message="Pinned  •  "..title(n) end
    saveCards(c,list)
end
local function rearrange(c,n,at)
    local list=cards(c)
    local i=indexed(list,n)
    if not i then return end
    table.remove(list,i)
    if at then table.insert(list,at,n) end
    saveCards(c,list);ns.Changed()
end
function E.homeMenu(c,r)
    local n=r.page
    if not n then ns.Navigate(81,2);return end
    local choices={}
    for i,v in ipairs(cards(c)) do
        choices[#choices+1]={name="Move to "..i.."   •   "..title(v),on=v==n,art=ns.PageIcon(v),fn=function() rearrange(c,n,i) end}
    end
    choices[#choices+1]={name="Replace card",art=134332,fn=function() state(c).replace=n;ns.Navigate(81,2) end}
    choices[#choices+1]={name="Remove from My home",art=132212,fn=function() rearrange(c,n) end}
    choices[#choices+1]={name="Set as start page",art=134414,fn=function() c.accountStart=n;P.message="Start on "..title(n);ns.Changed() end}
    E.menu(title(n),choices)
end
local function describe(c,n)
    if n>=119 then return ns.Coach.describe(c,n) end
    if n>=112 then return ns.Hub.describe(c,n) end
    if n>=102 then return ns.Track.describe(c,n) end
    if n>=91 then return ns.Kit.describe(c,n) end
    if n==84 then return ns.Focus.minutes(c).." min",c.focusSolo and "Solo activities and errands" or "Gear, quests, hunts and errands"
    elseif n==90 then
        local t=ns.Focus.clock(c)
        return t.text,t.state.."   •   "..#(c.focusLog or {}).." saved timers",ratio(t.seconds,t.budget)
    elseif n==89 then return #(c.savedPairs or {}).." / 24","Saved pairs   •   Recheck current stats"
    elseif n==88 then return #(c.farmLog or {}).." trials","Review gold and materials by route"
    elseif n==86 then
        local s=ns.Transfers.summary(c)
        return s.checked.." / "..s.steps,"Pickups checked   •   "..s.providers.." possible sources",ratio(s.checked,s.steps)
    elseif n==87 then
        local s=ns.Circuits.summary(c)
        return s.stops.." stops",s.best or "Check quest positions and prerequisites"
    elseif n==85 then return #ns.Hunts.picks(c).." hunts","Review targets, access and recorded attempts"
    elseif n==68 then return "Level "..(c.level or "?"),c.zone or "Plan your next adventure"
    elseif n==78 then return #ns.LootData.." routes","Browse floors, entrances, bosses and quests"
    elseif n==79 or n==2 then
        local keys,i,other=E.others(c)
        return #keys.." alts",other and ("Compare with "..other.name.."   •   "..(other.realm or "Saved")) or "Log into an alt to compare snapshots"
    elseif n==74 or n==75 then
        local s=ns.Encounters.summary(c)
        return s.kills.." kills",s.bosses.." bosses   •   "..s.drops.." recorded drops"
    elseif n==76 or n==77 then
        local s=ns.Training.summary(c)
        return s.recipes.." recipes",s.candidates>0 and (s.affordable.." affordable   •   "..s.stocked.." ready in bags") or "Open a profession to refresh recipes",ratio(s.affordable,s.candidates)
    elseif n==80 or n==25 or n==26 or n==14 or n==15 then
        local plan=G.plan(c);local a=G.compare(c,plan)
        return a.equipped.." / "..a.total,"Equipped targets   •   "..plan.name,ratio(a.equipped,a.total)
    elseif n==82 or n==5 or n==38 then
        local done=0
        for _,q in ipairs(c.active or {}) do if q.done then done=done+1 end end
        return #(c.active or {}).." quests",done.." ready to turn in",ratio(done,#(c.active or {}))
    elseif n==83 then return #(c.fieldNotes or {}).." / 80","Personal notes, locations, quests and items"
    elseif n==4 then return c.money and J.money(c.money) or "Unknown",c.money and "Last observed balance" or "Waiting for a wallet scan"
    elseif n==73 then return #(c.playAgenda or {}).." tasks","Open this character's agenda"
    end
    local labels=P.groups[n]
    return (c.name or "Character"),labels and table.concat(labels,"   /   ",1,math.min(3,#labels)) or ("Saved   •   "..stamp(c.updated))
end
local function home(c,m)
    local list,pins={},cards(c)
    local v=state(c)
    if m==1 then
        for i,n in ipairs(pins) do
            local value,note,progress=describe(c,n)
            local group=n>=119 and "Coach" or n>=112 and "Hub" or n>=102 and "Track" or n>=91 and "Kit" or n>=84 and "Focus" or n>=74 and "Explore" or n>=62 and "Play" or n>=50 and "Tools" or n>=38 and "Guide" or n>=26 and "More" or n>=14 and "Planner" or "Account"
            local r=row(title(n),note,"0"..i.."   /   "..T(group),value,go(n),ns.PageIcon(n))
            r.page=n;r.home=true;r.progress=progress;r.caption=T("Open").." "..title(n)
            r.tint=({"6ee0c6","f0c989","91cafe","d8b2ff","ffaf93","94e1ac"})[i]
            list[i]=r
        end
        if #list<6 then
            local r=row("Add a card","Choose a page or shift-click its + button.","My home",#pins.." / 6",go(81,2),134414)
            r.home=true;r.caption="Choose shortcuts";list[#list+1]=r
        end
        return list,E.homeLayout(c).."   •   Right-click a card to arrange. Shift-click + on a page to pin it."
    elseif m==3 then
        for i,n in ipairs(c.accountRecent or {}) do
            if allowed(n) then
                list[#list+1]=row(title(n),"Click to open. Right-click to toggle a home card.","Recent "..i,indexed(pins,n) and "Pinned" or "Open",function(mouse)
                    if mouse=="RightButton" then E.pin(c,n) else ns.Navigate(n) end
                end,ns.PageIcon(n))
            end
        end
        return list,"Most recent pages on this character.","Open other pages to populate your history."
    elseif m==4 then
        list[1]=row("Use account preference","Follow the existing Remember page setting.","Default",not E.start(c) and "Selected" or "Use",function() c.accountStart=nil end,134332)
    end
    local function option(n)
        local pos=indexed(pins,n)
        local r=row(title(n),m==4 and "Open this page first after login or a reload." or pos and "Right-click to reorder. Click to remove." or "Add a shortcut to this character's home.",
            m==4 and "On login" or pos and "Card "..pos or "Page",m==4 and (E.start(c)==n and "Selected" or "Choose") or pos and "Pinned" or "Add",function(mouse)
                if m==4 then c.accountStart=n;return end
                if mouse=="RightButton" and pos then E.homeMenu(c,{page=n});return end
                local old=indexed(pins,v.replace)
                if old and not pos then
                    pins[old]=n;saveCards(c,pins);v.replace=nil;ns.Navigate(81)
                else v.replace=nil;E.pin(c,n) end
            end,ns.PageIcon(n))
        list[#list+1]=r
    end
    if m==4 then option(81) else for _,n in ipairs(pins) do option(n) end end
    for n=1,ns.PageCount() do if allowed(n) and (m==4 or not indexed(pins,n)) then option(n) end end
    return list,m==4 and "Per character. Applies when you first open the book after login or reload." or
        indexed(pins,v.replace) and ("Select a new page to replace "..title(v.replace)..".") or "Choose up to six cards. Search by name. Right-click a pinned page to arrange."
end

local function questID(c)
    return Q.selected[c] or c.guideWatch or (c.active and c.active[1] and c.active[1].id)
end
function E.quest(c)
    local id=questID(c)
    if not id then return end
    local ctx=Q.context(c)
    local q=Q.quest(ctx,id)
    local p,status,actual=Q.destination(ctx,q)
    return q,ctx.live[id],p,status,actual
end
local function stepCounts(a)
    local n=0
    for _,s in ipairs(a.objectives or {}) do if s:sub(1,3)=="[+]" then n=n+1 end end
    return n,#(a.objectives or {})
end
local function steps(c,m)
    local rows={}
    if m==1 then
        for _,a in ipairs(c.active or {}) do
            local count,total=stepCounts(a)
            local note=a.done and "Ready to turn in" or "Inspect live quest text"
            for _,s in ipairs(a.objectives or {}) do if not a.done and s:sub(1,3)~="[+]" then note=s:sub(5);break end end
            local r=row(a.title,note,"Lv "..(a.level or "?"),a.done and "Turn in" or total>0 and count.." / "..total or "Steps",function(mouse)
                if mouse=="RightButton" then Q.queue(c,a.id)
                else Q.selected[c]=a.id;ns.Navigate(82,2) end
            end,a.done and 132272 or 134332)
            r.questKey=a.id;r.keywords="#"..a.id;r.progress=a.done and 1 or ratio(count,total)
            rows[#rows+1]=r
        end
        return rows,"Click a quest for its checklist. Right-click to toggle it in My route.","No quests in this snapshot. Find quests in Guide."
    end
    local q,a=E.quest(c)
    if not q then return {},"Choose a quest in the Guide.","Select a quest in My quests or the library." end
    if m==3 or m==4 then return Q.rows(c,40,m==3 and 2 or 4,"") end
    local ctx=Q.context(c)
    local turned=ctx.done[q.id] and not a
    local function add(name,desc,point,done,num,required,kind)
        local function preview()
            return ns.QuestEligibility and not ns.QuestEligibility.canFollowAt(c,q.id,point)
        end
        local r=row(name,point and point.map and ((point.legacy and "Classic hint   •   " or "")..N.format(point)) or desc,
            kind,done and "Done" or num and (num.." / "..required) or point and point.map and (preview() and "Preview" or "Follow") or "Guide",function()
                if point and point.map then
                    if preview() then
                        if ns.QuestMap then ns.QuestMap.showPoint(c,point,name) else Q.open(c,q.id,4) end
                        return
                    end
                    if ns.QuestEligibility then Q.follow(c,q.id);return end
                    local ok,why=N.set(c,{map=point.map,x=point.x,y=point.y,label=(point.legacy and "Classic hint  •  " or "")..name})
                    if not ok then P.message=why end
                else Q.open(c,q.id,1) end
            end,done and 132272 or 134332)
        r.done=done;r.progress=done and 1 or ratio(num,required);r.extra=desc
        rows[#rows+1]=r
    end
    add(q.starter or (q.startItem and G.title({id=q.startItem})) or "Pick up quest","Check the quest giver and any prerequisites.",q.start,a or turned,nil,nil,"Start")
    if a and a.objectives and #a.objectives>0 then
        local refs={}
        for i,o in ipairs(q.objectives or {}) do if o.map then refs[o.line or i]=refs[o.line or i] or o end end
        for i,s in ipairs(a.objectives) do
            local counts=a.counts and a.counts[i]
            add(s:sub(5),"Quest log   •   "..stamp(c.questAt),refs[i],s:sub(1,3)=="[+]",counts and counts.have,counts and counts.need,"Log")
        end
    elseif q.objectives and #q.objectives>0 then
        for _,o in ipairs(q.objectives) do
            add((o.name or o.label or "Objective")..((o.count or 0)>1 and "  ×"..o.count or ""),
                "Reference only. Check the quest log.",o,turned,nil,nil,"Ref")
        end
    elseif not (turned or a and a.done) then
        add("Check the live quest log","No objective list available for this quest.",nil,false,nil,nil,"Guide")
    end
    add(q.finisher or "Turn in quest",a and a.done and "Ready to hand in" or "Check quest hand-in details.",q.finish,turned,nil,nil,"Finish")
    return rows,"Follow the confirmed step. Other mapped rows preview their locations."
end

-- Save only player-authored text and the minimum reference needed to return.
function E.write(c,kind,id,label)
    local v=state(c)
    v.draft=kind and {kind=kind,id=id,label=label} or {}
    ns.Navigate(83,4);ns.FillInput("")
end
function E.input(c,t,text)
    local s=(text or ""):gsub("[%c|]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
    if #s==0 or #s>240 then P.message="Enter a note of 1 to 240 bytes.";return false end
    local list=c.fieldNotes or {}
    if #list>=80 then P.message="80 notes saved. Remove one to add another.";return false end
    local v=state(c);local draft=v.draft or {}
    local point
    if draft.kind=="place" then
        point=draft.point
        if not point or c~=J.player() then P.message="Choose Current and capture a position.";return false end
    end
    table.insert(list,1,{text=s,at=J.clock(),kind=draft.kind,id=draft.id,label=draft.label,point=point})
    c.fieldNotes=list;v.draft=nil;P.message="Saved in Field notes";return true
end
local function undo(c)
    local v=state(c)
    local u=v.removed
    if u and #c.fieldNotes<80 then
        table.insert(c.fieldNotes,math.min(#c.fieldNotes+1,u.at),u.note)
        v.removed=nil;P.message="Note restored"
    else P.message=u and "Clear space before restoring." or "No note to restore." end
    ns.Changed()
end
local function notes(c,m)
    local list,v={},state(c)
    if m==4 then
        local id=questID(c)
        list[1]=row("Plain text","Write a private note about this character.","New note","Select",function() E.write(c) end,133743)
        list[2]=row("Remember this place",c==J.player() and N.format(N.here()) or "Select Current to save a location.","Position","Capture",function()
            local p=c==J.player() and N.here()
            if not p then P.message="No reliable player position.";return end
            v.draft={kind="place",point={map=p.map,x=p.x,y=p.y,label=p.label},label=N.format(p)}
            ns.FillInput("")
        end,134269)
        if id then
            local name=Q.quest(Q.context(c),id).name
            list[#list+1]=row("Link selected quest",name,"Quest #"..id,"Link",function() E.write(c,"quest",id,name) end,134332)
        end
        if I.detail and I.detail.id then
            local item=I.detail
            list[#list+1]=row("Link item",item.name,"Item #"..item.id,"Link",function() E.write(c,"item",item.id,item.name) end,G.icon(item.id))
        end
        return list,"Writing   •   "..(v.draft and v.draft.label or "Plain text").."    /    Type above and press Enter."
    end
    for i,n in ipairs(c.fieldNotes or {}) do
        if m==1 or m==2 and n.point or m==3 and n.id then
            local function remove()
                local at=indexed(c.fieldNotes,n)
                if at then v.removed={note=n,at=at};table.remove(c.fieldNotes,at);P.message="Removed note. Click Undo to restore." end
            end
            local r=row(n.text,(n.label or "Private").."   •   "..stamp(n.at),n.kind or "Note",n.point and "Mark" or n.id and "Open" or "Read",function(mouse)
                if mouse=="RightButton" then remove()
                elseif n.kind=="item" then ns.ItemMenu(c,{id=n.id,name=n.label,link="item:"..n.id})
                elseif n.kind=="quest" then Q.open(c,n.id)
                elseif n.kind=="dungeon" then
                    for _,d in ipairs(ns.LootData) do if d.name==n.id then ns.DungeonMap.open(c,d);break end end
                elseif n.point then
                    local ok,why=N.set(c,n.point)
                    if not ok then P.message=why end
                else
                    local actions={{name="Remove note",fn=remove}}
                    if #n.text<=160 then table.insert(actions,1,{name="Add to My agenda",fn=function() ns.Play.add(c,n.text) end}) end
                    E.menu("Field note",actions)
                end
            end,n.point and 134269 or n.kind=="item" and G.icon(n.id) or 133743)
            r.keywords=n.id and tostring(n.id);list[#list+1]=r
        end
    end
    return list,"Click to open the link or set a marker. Right-click to remove. Undo restores the last removal.","No notes here. Choose Write or type /fabook note followed by text."
end

function E.rows(c,t,m)
    if t<=75 then return ns.EncounterRows(c,t,m)
    elseif t<=77 then return ns.TrainingRows(c,t,m)
    elseif t==78 then return ns.DungeonMap.rows(c,m)
    elseif t==79 then return pairList(c,m)
    elseif t==80 then return timeline(c,m)
    elseif t==81 then return home(c,m)
    elseif t==82 then return steps(c,m)
    elseif t==83 then return notes(c,m) end
end

local function noteQuest(c,id)
    if id then E.write(c,"quest",id,Q.quest(Q.context(c),id).name) else E.write(c) end
end
function E.toolbar(c,t,m,tile,action,menu,entry)
    local function card(i,n,v,sub,fn,k)
        tile(i,k or title(n):upper(),v,sub,ns.PageIcon(n),fn or go(n),({nil,"f0c989","91cafe","d8b2ff"})[i])
    end
    if t<=75 then
        local s=ns.Encounters.summary(c)
        card(1,74,s.kills.." kills",s.failed.." recorded failures")
        card(2,75,s.drops.." drops",s.legacy.." older receipts")
        card(3,74,s.atlasTargets.." targets","Find relevant bosses",go(74,3),"TARGETS")
        card(4,78,#ns.LootData.." routes","Explore boss locations")
        action("Runs",go(56))
    elseif t<=77 then
        local s=ns.Training.summary(c)
        card(1,76,s.recipes.." recipes",s.books.." profession books")
        card(2,76,s.stocked.." in bags",s.affordable.." within budget",go(76,3),"AFFORDABLE")
        card(3,77,s.best or "Study a recipe",s.cost and J.money(s.cost).." cash gap" or "Review materials")
        card(4,53,s.missing.." uncertain","Check recorded prices")
        action("Paths",go(58))
    elseif t==78 then
        local d,b=ns.DungeonMap.selection(c)
        card(1,78,d and d.name or "Instances","Open map and floor list",go(78,2))
        card(2,16,b and b.name or "Loot atlas","Browse linked drops",function() ns.Navigate(16,d and 3 or 1,d,b) end)
        card(3,74,"Boss journal","Review past encounters",function() if b then ns.Encounters.open(c,b,d) else ns.Navigate(74) end end)
        card(4,55,"Prepare a run","Quests, goals and loot",function() if d then ns.Expeditions.open(c,d) else ns.Navigate(55) end end)
        action("Note",function() if d then E.write(c,"dungeon",d.name,d.name) else E.write(c) end end)
    elseif t==79 then
        local _,_,alt=E.others(c)
        card(1,14,c.name,"Open paper doll")
        card(2,2,alt and alt.name or "No alt","Open roster")
        card(3,31,"Find an item","Across saved characters")
        card(4,71,"Rank runs","Compare group results")
        action(alt and "Swap" or "Alts",function() E.swap(c) end)
    elseif t==80 then
        local v=state(c)
        card(1,80,(c.level or 0)>=60 and "At level 60" or "To level "..math.min(60,(c.level or 0)+v.range),"Choose planning range",function()
            local choices={}
            for _,n in ipairs({5,10,15,60}) do
                choices[#choices+1]=entry(n==60 and "Through level 60" or "Next "..n.." levels",function()
                    v.range=n;ns.Navigate(80,m)
                end,132637,v.range==n)
            end
            menu("Plan ahead",choices)
        end,"HORIZON   +")
        card(2,26,"Available now","Find items by slot")
        card(3,28,G.plan(c).name,"Review scoring weights")
        card(4,11,"My goals","Review tracked items")
        action("Slot",function()
            local function pick(slot) v.slot=slot;ns.Navigate(80,m) end
            local choices={entry("All slots",function() pick(nil) end,132637,not v.slot)}
            for _,slot in ipairs(G.slots) do
                choices[#choices+1]=entry(G.labels[slot],function() pick(slot) end,132637,v.slot==slot)
            end
            menu("Filter projected upgrades",choices)
        end)
    elseif t==81 then
        local pins=cards(c)
        card(1,81,#pins.." of 6 cards","Choose and arrange",go(81,2),"PERSONALIZE")
        card(2,81,E.start(c) and title(E.start(c)) or "Account setting","First page after login",go(81,4),"START PAGE")
        card(3,81,#(c.accountRecent or {}).." pages","Open recent views",go(81,3),"RECENT")
        local active,wide=E.homeLayout(c)
        card(4,81,active,wide and "Wide   •   Switch layout" or "Classic   •   Switch layout",function()
            local options={}
            for i,name in ipairs(layoutOrder) do
                options[i]=entry(name,function() E.setHomeLayout(c,name) end,ns.PageIcon(layouts[name][1]),active==name)
            end
            options[5]=entry("Classic   •   Two columns",function() if wide then E.toggleHomeWide(c) end end,134414,not wide)
            options[6]=entry("Wide   •   Stacked list",function() if not wide then E.toggleHomeWide(c) end end,134332,wide)
            options[7]=entry("My agenda   •   "..#(c.playAgenda or {}).." tasks",go(73),ns.PageIcon(73))
            menu("My home   •   Layout",options)
        end,"LAYOUT   +")
        if m==2 then
            action("Reset",function()
                menu("Restore "..active.." shortcuts?",{entry("Keep current cards",function() end),entry("Restore defaults",function()
                    saveCards(c,nil);state(c).replace=nil;ns.Navigate(81)
                end)})
            end)
        else action("Edit",go(81,2)) end
    elseif t==82 then
        local id=questID(c)
        card(1,82,#(c.active or {}).." quests","Choose from quest log")
        card(2,40,"Rewards","Check gear and reputation",id and function() Q.open(c,id,3) end or go(38,3))
        card(3,47,"My route","Review queued quests")
        card(4,48,"Zone map","Points and coordinates")
        action("Note",function() noteQuest(c,id) end)
    else
        card(1,83,#(c.fieldNotes or {}).." / 80","Write a new note",function() E.write(c) end)
        card(2,83,"Locations","Browse saved markers",go(83,2),"PLACES")
        card(3,83,"References","Quests, gear and maps",go(83,3),"LINKED")
        card(4,73,"My agenda","Tasks and reminders")
        action("Undo",function() undo(c) end)
    end
end
