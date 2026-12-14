-- Per-character shopping list, route and observed visit evidence.
local _,ns=...
local G,J,I=ns.Gear,ns.Journey,ns.Insights
local H={}
ns.Hunts=H
local focus=setmetatable({},{__mode="k"})
local aliases={["The Barrow Deeps"]="Barrow Deeps",["The Shaper's Terrace"]="Shaper's Terrace",
    ["Sunken Temple"]="The Temple of Atal'Hakkar",["The Stockades"]="The Stockade",Deadmines="The Deadmines"}
local function family(name)
    return name:match("^(Scarlet Monastery):") or name:match("^(Dire Maul):") or name:match("(Blackrock Spire)$") or name
end
local atlas,wings,items,byBoss={},{},{},{}
local function unique(t,key,v)
    if t[key]==nil then t[key]=v elseif t[key]~=v then t[key]=false end
end
for _,d in ipairs(ns.LootData) do
    atlas[d.name]=d
    byBoss[d]={}
    local group=family(d.name)
    if group~=d.name then wings[group]=wings[group] or {} end
    for _,b in ipairs(d.bosses) do
        unique(byBoss[d],b.name,b)
        if group~=d.name and not b.extra then unique(wings[group],b.name,d) end
        for _,v in ipairs(b.items) do
            items[v.id]=items[v.id] or {}
            table.insert(items[v.id],{d=d,b=b,v=v})
        end
    end
end
local function lookup(name) return atlas[aliases[name] or name] end
local function belongs(d,name)
    return name and (lookup(name)==d or family(d.name)==name or
        (name=="BRD prison" and d.name=="Blackrock Depths") or
        (name=="Vord'anaar Prison" and d.name=="Barrow Deeps"))
end
local function resolve(t)
    local exact=lookup(t.name)
    if exact then return exact end
    local group=wings[t.name]
    if not group then return end
    local found
    local function match(name)
        local d=group[name]
        if d then
            if found==nil then found=d elseif found~=d then found=false end
        end
    end
    for _,e in ipairs(t.encounters or {}) do match(e.name) end
    for name in pairs(t.bosses or {}) do match(name) end
    return found or nil
end
H.resolve=resolve
local function row(name,note,kind,value,fn,extra,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,extra=extra,icon=icon or 133739}
end
local function page(t,m) return function() ns.Navigate(t,m) end end
local function plural(n,s) return n.." "..s..(n==1 and "" or "s") end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unknown time" end
local function median(a)
    if #a==0 then return end
    table.sort(a)
    local i=math.floor((#a+1)/2)
    return math.ceil((a[i]+a[#a-i+1])/2)
end
function H.open(c,dungeon,boss)
    if not c then return end
    local d=lookup(type(dungeon)=="table" and dungeon.name or dungeon)
    local b=d and byBoss[d][type(boss)=="table" and boss.name or boss]
    focus[c]=d and {d=d,b=b or nil} or nil
    ns.Navigate(85,d and 4 or 1)
end
local function open(c,d,b) return function() H.open(c,d,b) end end
local function targets(c)
    local out={}
    local function add(id,tag,n)
        if not items[id] then return end
        local v=out[id] or {id=id,tag=tag,want=1}
        out[id]=v
        v.want=math.max(v.want,n or 1)
        return v
    end
    for _,g in ipairs(c.goals or {}) do if g.kind=="item" then add(g.id,"Goal",g.qty) end end
    for id in pairs(c.bookFav or {}) do add(id,"Favorite") end
    for _,item in pairs(G.plan(c).items or {}) do
        local v=add(item.id,"Plan")
        if v then v.slots=(v.slots or 0)+1;v.want=math.max(v.want,v.slots) end
    end
    local q=G.inventory(c).quantities
    for id,v in pairs(out) do
        local qty=q[id]
        v.have=qty and (qty.gear+qty.bags+qty.bank) or 0
        v.done=v.have>=v.want
        v.unknown=not v.done and not (c.gear and c.bags and c.bank)
        v.where=G.location(c,id)
    end
    return out
end
local function instance(c,d)
    return {name=d.name,dungeon=d,action=open(c,d),targets=0,missing=0,unknown=0,goals=0,plan=0,
        times={},runs=0,visits=0,keys={},unique={},sources={},logs={},entries={}}
end
local function stop(p,b)
    local s=p.sources[b]
    if not s then
        s={b=b,entries={},ids={},kills=0,failed=0,unknown=0,times={},receipts=0,remaining=0}
        p.sources[b]=s
    end
    return s
end
local function include(p,src,v)
    local b=src.b
    local s=stop(p,b)
    if s.ids[v.id] then return end
    local entry={v=v,item=src.v,p=p,s=s,reports=0,qty=0,incomplete=0}
    s.ids[v.id]=entry;s.entries[#s.entries+1]=entry;p.entries[#p.entries+1]=entry
    if not v.done then s.remaining=s.remaining+1 end
    if p.unique[v.id] then return end
    p.unique[v.id]=v
    p.targets=p.targets+1
    if v.done then return end
    if v.unknown then p.unknown=p.unknown+1 else p.missing=p.missing+1 end
    if v.tag=="Goal" then p.goals=p.goals+1 end
    if v.slots then p.plan=p.plan+1 end
end
local function restrictions(c,p,now)
    local d=p.dungeon
    local hostile=(c.faction=="Alliance" and d.zone=="Orgrimmar") or
        (c.faction=="Horde" and (d.zone=="Stormwind City" or d.zone=="Ironforge"))
    p.near=c.zone==d.name or c.zone==d.zone
    p.distance=(c.level and d.min) and math.max(d.min-c.level,c.level-(d.max or d.min),0) or math.huge
    local needs=d.name=="Onyxia's Lair"
    for _,v in ipairs(c.access or {}) do
        if belongs(d,v.name) then
            table.insert(p.keys,v)
            if v.kind=="Attunement" and v.status=="Attuned" then needs=false end
        end
    end
    for _,v in ipairs(c.lockouts or {}) do
        if belongs(d,v.name) and v.reset and v.reset>now then p.reset=math.max(p.reset or 0,v.reset) end
    end
    p.reason=hostile and "Opposing city" or not c.level and "Check level" or
        d.min and c.level<d.min and ("Lv "..d.min.."+") or p.reset and "Saved" or needs and "Check amulet" or nil
    p.blocked=p.reason~=nil
    p.tier=p.targets==0 and 5 or p.missing+p.unknown==0 and 4 or p.blocked and 3 or p.missing==0 and 2 or 1
end
local function better(a,b)
    if a.tier~=b.tier then return a.tier<b.tier end
    if a.tier>=4 and a.blocked~=b.blocked then return not a.blocked end
    if a.goals~=b.goals then return a.goals>b.goals end
    if a.missing~=b.missing then return a.missing>b.missing end
    if a.plan~=b.plan then return a.plan>b.plan end
    if a.unknown~=b.unknown then return a.unknown>b.unknown end
    if a.near~=b.near then return a.near end
    if a.tier>=4 and a.distance~=b.distance then return a.distance<b.distance end
    local x,y=a.minutes or math.huge,b.minutes or math.huge
    if x~=y then return x<y end
    return a.name<b.name
end


-- Count one timed visit even when several wanted bosses appear in it. Keep deaths,
-- pulls, unresolved starts and personal receipts distinct from confirmed kills.
local function observe(p,t,live)
    local ids,won,logs={},{},{}
    local reached=false
    if not live then p.visits=p.visits+1 end
    if t.encountersLimited or t.receiptsLimited then p.limited=true end
    local function event(name,result,id,split,legacy)
        local b=byBoss[p.dungeon][name]
        if id and id>0 then
            unique(ids,id,b or false)
            if result=="Kill" then won[id]=true end
        end
        local s=p.sources[b]
        if not s then return end
        local log=logs[b]
        if not log then
            log={p=p,s=s,t=t,legacy=legacy,live=live,kills=0,failed=0,unknown=0,reports=0}
            logs[b]=log;table.insert(p.logs,log)
        end
        if result=="Kill" then
            s.kills=s.kills+1;log.kills=log.kills+1
            if split and split>=0 then log.split=math.min(log.split or split,split) end
            if s.remaining>0 then reached=true end
        elseif result=="Failed" then s.failed=s.failed+1;log.failed=log.failed+1
        else s.unknown=s.unknown+1;log.unknown=log.unknown+1 end
    end
    if t.encounters then
        for _,e in ipairs(t.encounters) do
            event(e.name,e.result,e.id,e.finish and t.start and e.finish-t.start)
        end
    else
        for name,split in pairs(t.bosses or {}) do
            if type(split)=="number" and split>=0 then event(name,"Kill",nil,split,true) end
        end
    end
    -- Encounter IDs are not NPC IDs. Do not distribute a visit's item IDs to
    -- the nearest boss, or match by item ID alone, even for a unique source.
    for _,e in ipairs(t.receipts or {}) do
        local b=e.encounter and won[e.encounter] and ids[e.encounter]
        local log=b and logs[b]
        local hit=log and log.s.ids[e.id]
        if hit then
            hit.reports=hit.reports+1;log.reports=log.reports+1
            log.s.receipts=log.s.receipts+1
            if e.quantity then hit.qty=hit.qty+e.quantity else hit.incomplete=hit.incomplete+1 end
        end
    end
    if live then return end
    local sec=t.elapsed or (t.start and t.finish and t.finish-t.start)
    for _,log in pairs(logs) do
        if log.split and (not sec or log.split<=sec) then table.insert(log.s.times,log.split) end
    end
    if reached then
        p.runs=p.runs+1
        if sec and sec>0 then table.insert(p.times,sec) end
    end
end
local order={Goal=1,Favorite=2,Plan=3}
local function entryOrder(a,b)
    if a.v.done~=b.v.done then return not a.v.done end
    if a.p~=b.p then return better(a.p,b.p) end
    if a.v.tag~=b.v.tag then return order[a.v.tag]<order[b.v.tag] end
    if a.item.name~=b.item.name then return a.item.name<b.item.name end
    return a.s.b.name<b.s.b.name
end
local function build(c,all,sel)
    local a={list={},byDungeon={},entries={},targets=targets(c),count=0}
    local function add(d)
        local p=a.byDungeon[d]
        if not p then p=instance(c,d);a.byDungeon[d]=p;table.insert(a.list,p) end
        return p
    end
    for id,v in pairs(a.targets) do
        a.count=a.count+1
        for _,src in ipairs(items[id]) do include(add(src.d),src,v) end
    end
    if all then for _,d in ipairs(ns.LootData) do add(d) end end
    if sel and sel.b then stop(add(sel.d),sel.b) end
    local function load(t,live)
        local d=resolve(t)
        local p=a.byDungeon[d]
        if p then observe(p,t,live)
        elseif not d and wings[t.name] then a.unclear=(a.unclear or 0)+1 end
    end
    local session=J.player()==c and J.sessions[c]
    local live=session and session.run
    if live then load(live,true) end
    for i,t in ipairs(c.visits or {}) do
        if i>60 then break end
        if t~=live then load(t,false) end
    end
    local now=J.clock()
    for _,p in ipairs(a.list) do
        restrictions(c,p,now)
        local med=median(p.times)
        p.timed=#p.times;p.minutes=med and math.ceil(med/60)
        if all then
            for _,entry in ipairs(p.entries) do table.insert(a.entries,entry) end
            for _,s in pairs(p.sources) do
                s.typical=median(s.times)
                table.sort(s.entries,entryOrder)
            end
        end
    end
    table.sort(a.list,better)
    table.sort(a.entries,entryOrder)
    return a
end
function H.picks(c)
    local list={}
    if c then
        for _,p in ipairs(build(c).list) do
            if p.missing+p.unknown>0 then
                list[#list+1]={name=p.name,dungeon=p.dungeon,action=p.action,targets=p.targets,missing=p.missing,
                    unknown=p.unknown,minutes=p.minutes,runs=p.runs,timed=p.timed,visits=p.visits,tier=p.tier,
                    reason=p.reason,blocked=p.blocked}
            end
        end
    end
    return list
end

local function map(c,d,b)
    return function(mouse)
        if mouse=="RightButton" then ns.Encounters.open(c,b,d)
        elseif ns.DungeonMap then ns.DungeonMap.open(c,d,b)
        else ns.Navigate(16,3,d,b) end
    end
end
local function evidence(x)
    return plural(x.kills,"kill").."  •  "..x.failed.." failed"..(x.unknown>0 and "  •  "..x.unknown.." unresolved" or "")
end
local function qty(x)
    local v=x.v
    return v.have.."/"..v.want..(v.unknown and " ?" or "")
end
local function receipt(x)
    if x.reports==0 then return "No linked receipt" end
    local q=x.incomplete==0 and x.qty.." units" or x.qty>0 and "at least "..x.qty.." units" or "quantity unknown"
    return plural(x.reports,"receipt").."  •  "..q
end
local function targetRow(c,x,details)
    local item,p,s,v=x.item,x.p,x.s,x.v
    local note=details and (v.where.."  •  "..receipt(x)) or (s.b.name.."  •  "..p.name)
    local info={v.tag.."  •  "..v.where.."  •  "..qty(x).." held",p.name.."  •  "..s.b.name,
        evidence(s).."  •  "..receipt(x),item.level and ("Requires level "..item.level) or "Check item requirements"}
    if v.unknown then table.insert(info,"Storage incomplete. Check gear, bags and bank before farming.") end
    if p.reason then table.insert(info,p.reason.."  •  Check the plan first.") end
    table.insert(info,(details and "Click for loot history." or "Click for this source's plan.").." Right-click to toggle the item goal.")
    local r=row(item.name,note,v.tag,qty(x),nil,table.concat(info,"\n"))
    r.icon=nil;r.id=v.id;r.link="item:"..v.id;r.quality=item.quality
    r.keywords=p.name.." "..p.dungeon.zone.." "..s.b.name.." "..v.id.." "..v.where
    r.progress=math.min(1,v.have/v.want)
    r.action=function(mouse)
        if mouse=="RightButton" then I.track(c,r)
        elseif details then ns.Encounters.item(c,v.id) else H.open(c,p.dungeon,s.b) end
    end
    return r
end
local function counts(p)
    return p.missing.." missing"..(p.unknown>0 and "  •  "..p.unknown.." to check" or "").."  •  "..plural(p.targets,"target")
end
local function length(p) return p.minutes and p.minutes.." min" or "Untimed" end
local function timing(p)
    return plural(p.timed,"timed visit").." of "..p.runs.." past visits with a kill for an outstanding target.\n"..
        "Median whole visit rounded up. Can include other fights, breaks and partial clears. Excludes outside travel and live visits."
end
local function levels(d) return d.min and ("Lv "..d.min..(d.max and d.max>d.min and "–"..d.max or "")) or "Lv ?" end
local function list(c,a,m)
    local out={}
    if m==1 then
        for _,x in ipairs(a.entries) do table.insert(out,targetRow(c,x)) end
        if #out==0 then
            table.insert(out,row("Pick a dungeon","Browse the atlas and choose drops to track.","Atlas","Browse",page(16,1)))
            table.insert(out,row("Choose a gear plan","Targets use primary items from the selected set or profile.","Gear","Open",page(15,2)))
        end
        return out,plural(a.count,"unique item").."  •  One row per source. Held / needed. ? means incomplete scans."
    end
    for _,p in ipairs(a.list) do
        local d=p.dungeon
        local desc=p.targets>0 and counts(p) or d.zone.."  •  "..levels(d)
        local tag=p.reason or (p.tier==4 and "Owned") or (p.tier==2 and "Check stock") or (d.raid and "Raid" or "Dungeon")
        local r=row(p.name,desc,tag,p.targets>0 and length(p) or d.players and plural(d.players,"player") or "Group ?",
            function(mouse) if mouse=="RightButton" then ns.Expeditions.open(c,d) else p.action() end end,
            d.zone.."  •  "..levels(d).."\n"..timing(p).."\nClick for a plan. Right-click for dungeon prep.")
        r.keywords=d.zone.." "..levels(d)
        if p.targets>0 then r.progress=(p.targets-p.unknown-p.missing)/p.targets end
        table.insert(out,r)
    end
    return out,"Missing first, then unverified, restricted, owned and other instances. Click for the plan."
end


local function attempts(c,a,sel)
    local out,logs={},{}
    local kills,reports,limited=0,0,false
    for _,p in ipairs(a.list) do
        if not sel or p.dungeon==sel.d then
            if p.limited then limited=true end
            for _,log in ipairs(p.logs) do
                if not sel or not sel.b or sel.b==log.s.b then
                    table.insert(logs,log)
                    kills=kills+log.kills;reports=reports+log.reports
                end
            end
        end
    end
    table.sort(logs,function(x,y)
        if x.live~=y.live then return x.live end
        if x.t.start~=y.t.start then return (x.t.start or 0)>(y.t.start or 0) end
        return x.s.b.name<y.s.b.name
    end)
    local title=sel and (sel.b and sel.b.name or sel.d.name) or "All targets"
    local r=row(title,plural(kills,"kill").."  •  "..plural(reports,"linked target receipt"),
        sel and "Clear focus" or "Journal",sel and "Show all" or "Open",
        sel and function() focus[c]=nil;ns.Navigate(85,3) end or page(74,1),
        "One row per source per visit. A receipt requires the same encounter ID and one identifiable boss with a kill."..
        "\nNo receipt does not establish a missed drop or a dry streak."..
        (a.unclear and "\n"..a.unclear.." shared visits lacked a unique wing." or ""))
    out[1]=r
    for _,log in ipairs(logs) do
        local b,d=log.s.b,log.p.dungeon
        local note=(log.live and "Live" or stamp(log.t.start)).."  •  "..evidence(log)
        local info=d.name.."\n"..(log.split and "Visit start to first recorded kill  •  "..J.duration(log.split) or "No first-kill split.")..
            (log.legacy and "\nLegacy split only. Receipt attribution unavailable." or "")..
            "\nClick for the boss journal. Right-click for this visit."
        table.insert(out,row(b.name,note,log.legacy and "Legacy" or "Receipts",log.legacy and "Unknown" or log.reports,
            function(mouse)
                if mouse=="RightButton" then ns.Expeditions.review(c,log.t) else ns.Encounters.open(c,b,d) end
            end,info,133741))
    end
    if #logs==0 then table.insert(out,row("No matching reports","Choose a target or review your visit history.","Visits","Review",page(56,1))) end
    return out,(limited and "Visit cap reached. " or "").."Personal reports only. No drop rate inferred. Right-click a report for the visit."
end
local function suggestions(out,c,p,b)
    local d=p.dungeon
    if not c.gear or not c.level or not G.upgradeProfile(c) or p.blocked then return end
    local wanted={}
    for _,source in ipairs(d.bosses) do
        if not b or b==source then
            for _,v in ipairs(source.items) do if not p.unique[v.id] then wanted[v.id]=source end end
        end
    end
    local seen,list={},{}
    for _,r in ipairs(I.candidates(c,nil,d.raid and "Raid" or "Dungeon")) do
        if wanted[r.id] and r.verdict=="Upgrade" and r.gain and r.gain>0 and not seen[r.id] and
            not G.inventory(c).quantities[r.id] then
            seen[r.id]=true;table.insert(list,r)
        end
    end
    table.sort(list,function(x,y) if x.gain~=y.gain then return x.gain>y.gain end;return x.id<y.id end)
    for i=1,math.min(4,#list) do
        local v=list[i]
        local r=row(v.name,wanted[v.id].name.."  •  "..G.location(c,v.id),"Consider",string.format("+%.1f pts",v.gain),
            function(mouse) if mouse=="RightButton" then I.track(c,v) else I.open(c,v) end end,
            "Individual upgrade estimate. Click to compare. Right-click to add a goal.\n"..(v.extra or ""))
        r.id=v.id;r.icon=v.icon;r.link=v.link or "item:"..v.id;r.quality=v.quality
        table.insert(out,r)
    end
end
local function plan(c,a,sel)
    local p=sel and a.byDungeon[sel.d] or a.list[1]
    if not p then return {},"","No instance selected." end
    local d,b=p.dungeon,sel and sel.b
    local out={row(d.name,levels(d).."  •  "..d.zone.."  •  "..counts(p),p.reason or (d.raid and "Raid" or "Dungeon"),
        "Change",page(85,2),"Distinct item IDs. Counts use saved equipment, bags and bank records. Level ranges are planning advice.")}
    if b then
        table.insert(out,row("Focused source",b.name.."  •  Totals cover the instance.","Focus","All targets",p.action))
    end
    table.insert(out,row("Time to allow",plural(p.timed,"timed visit").."  •  "..plural(p.visits,"past visit"),"Median",length(p),
        function() focus[c]={d=d,b=b};ns.Navigate(85,3) end,timing(p).."\nClick to inspect matching attempts.",133741))
    local ref=ns.MapData and ns.MapData.instances[d.name]
    local point=ref and ref.zone and d.x and d.y and {map=ref.zone,x=d.x,y=d.y,label=d.name.." approach"}
    local can=point and J.player()==c and ns.Nav
    table.insert(out,row("Entrance",d.zone..(point and string.format("  •  %.1f, %.1f",d.x,d.y) or ""),"Approach",can and "Direction" or "Map",
        function(mouse)
            if can and mouse~="RightButton" then
                local ok,err=ns.Nav.set(c,point);if not ok then ns.Planner.message=err end
            else map(c,d,b)() end
        end,"Approximate entrance. Right-click for the dungeon map. Confirm the path in game.",134269))
    table.insert(out,row("Dungeon prep","Check group roles, bag space, repairs and linked quests.",d.players and plural(d.players,"player") or "Group",
        "Review",function() ns.Expeditions.open(c,d) end))
    table.insert(out,row("Saved instance",p.reset and ("Reset  •  "..stamp(p.reset)) or "Verify availability in Raid Info.",
        "Lockouts",p.reset and "Recorded" or c.lockouts and "No record" or "Unscanned",page(23,1)))
    for _,v in ipairs(p.keys) do
        table.insert(out,row(v.kind,v.detail,v.name,v.status,page(6,1),"Confirm this route with your party. A shortcut key may be optional.",134344))
    end
    if #p.keys==0 then
        table.insert(out,row("Access check","Check keys, summons and any required attunement.","Access","Review",page(6,1)))
    end
    if p.unknown>0 then
        table.insert(out,row("Verify inventory","Scan bags, equipment and bank before farming.","Unverified",p.unknown,page(3,1)))
    end
    for _,boss in ipairs(d.bosses) do
        local s=p.sources[boss]
        if s and (not b or b==boss) then
            local r=row(boss.name,evidence(s).."  •  "..plural(s.receipts,"receipt"),boss.extra and "Extra source" or "First kill",
                s.typical and J.duration(s.typical) or "Untimed",map(c,d,boss),
                "Median time from entry to first recorded kill across "..plural(#s.times,"prior visit")..".\nClick for map. Right-click for boss journal.")
            table.insert(out,r)
            for _,x in ipairs(s.entries) do table.insert(out,targetRow(c,x,true)) end
        end
    end
    table.insert(out,row("Browse more drops",b and b.name or p.name,"Atlas","Open",function() ns.Navigate(16,b and 3 or 2,d,b) end))
    suggestions(out,c,p,b)
    return out,"Atlas order. Click a source for the map. Right-click an item to toggle its goal."
end
function H.rows(c,m)
    if not c then return {},"","Select a character." end
    local sel=focus[c]
    local a=build(c,true,sel)
    local out,info
    if m==4 then out,info=plan(c,a,sel)
    elseif m==3 then out,info=attempts(c,a,sel)
    else out,info=list(c,a,m) end
    return out,info,"No matching hunts. Track a drop in the loot atlas."
end
