-- A character's field notebook. A bag change alone never creates a visit.
local _,ns=...
local G,J,N,P,D=ns.Gear,ns.Journey,ns.Nav,ns.Planner,ns.GatherData
local H={}
ns.Harvest=H
local professions={"Mining","Herbalism","Skinning","Fishing"}
local icons={Mining=134566,Herbalism=134206,Skinning=134366,Fishing=136245}
local names={[186]="Mining",[182]="Herbalism",[393]="Skinning",[356]="Fishing"}
local aliases={ore="Mining",mining="Mining",herb="Herbalism",herbs="Herbalism",herbalism="Herbalism",
    skin="Skinning",skinning="Skinning",fish="Fishing",fishing="Fishing"}
local targets={}
for _,r in ipairs(D.routes) do
    targets[r.skill]=targets[r.skill] or {}
    for _,id in ipairs(r.targets) do targets[r.skill][id]=true end
end
local green,gold,blue,rose="6ee0c6","f0c989","91cafe","ff9487"
local limit=240
local states=setmetatable({},{__mode="k"})
local function state(c)
    if not states[c] then states[c]={} end
    return states[c]
end
local function list(v) return type(v)=="table" and v or {} end
local function number(v) return type(v)=="number" and v==v and math.abs(v)<1e12 end
local function count(v) return number(v) and v>0 and v<=1000000 and v==math.floor(v) end
local function profession(c)
    if icons[state(c).skill] then return state(c).skill end
    if icons[c.gatherSkill] then return c.gatherSkill end
    for _,v in ipairs(list(c.skills)) do
        if type(v)=="table" then
            local skill=names[v.line] or v.name
            if icons[skill] and count(v.rank) then return skill end
        end
    end
    return professions[1]
end
local function validPoint(raw)
    local p=N.copy(raw)
    if p and (p.x~=0 or p.y~=0) then return p end
end
local function valid(v,now)
    return type(v)=="table" and icons[v.skill] and type(v.hit)=="boolean" and number(v.at)
        and v.at>0 and v.at<=now and validPoint(v)
end
local function allowed(c)
    return c and not ns.checking and c==J.player() and (not ns.SelectedCharacter or ns.SelectedCharacter()==c)
        and ns.MapPins.outdoors()
end
local locked="Choose Current outdoors after combat."
local function position(c)
    if allowed(c) then return validPoint(N.here()) end
end
local function distance(a,b)
    return (a.x-b.x)^2+(a.y-b.y)^2
end
local function same(a,b,r)
    return a and b and a.map==b.map and distance(a,b)<=r*r
end
local function coord(v) return string.format("%.1f, %.1f",v.x,v.y) end
local function ratio(hit,n)
    return n>0 and string.format("%d%%",math.floor(100*hit/n+.5)) or "No visits"
end
local function stamp(at)
    return G.read(date,"%d %b %H:%M",at) or J.duration(J.clock()-at).." ago"
end
local function itemText(v)
    if v.hit and count(v.id) and count(v.qty) and targets[v.skill][v.id] then
        return "+"..v.qty.." "..D.names[v.id]
    end
end

-- A sample lives only in memory. Both endpoints require a fresh complete capture.
local function inventory(c)
    local prior=c.bags
    if not ns.Capture or ns.Capture()~=c or not allowed(c) or type(c.bags)~="table"
        or prior==c.bags or not number(c.bagAt) or math.abs(J.clock()-c.bagAt)>2 then return end
    local totals={}
    for _,v in ipairs(c.bags) do
        if type(v)~="table" or not count(v.id) or not count(v.count) then return end
        totals[v.id]=(totals[v.id] or 0)+v.count
    end
    return totals
end
local function sample(c,skill)
    if not allowed(c) then return false,locked end
    local p=position(c)
    if not p then return false,"Wait for a valid outdoor position." end
    local before=inventory(c)
    if not before or not same(p,position(c),.1) then return false,"Wait for fresh bags at this spot." end
    local v=state(c)
    v.skill=skill;v.map=nil
    v.sample={before=before,at=J.clock(),point=p,skill=skill}
    return true,"Gather once here, then choose Hit within 90 seconds."
end
local function measured(c,p,at,skill,b)
    if b.skill~=skill or at<b.at or at-b.at>90 or not same(p,b.point,.15) then return end
    local after=inventory(c)
    if not after or not same(b.point,position(c),.15) then return end
    for id,n in pairs(b.before) do if (after[id] or 0)<n then return end end
    local item,gain
    for id,n in pairs(after) do
        local diff=n-(b.before[id] or 0)
        if diff>0 then
            if item or not targets[skill][id] or not count(diff) then return end
            item,gain=id,diff
        end
    end
    return item,gain
end
function H.record(c,hit,skill)
    if not allowed(c) then return false,locked end
    if type(hit)~="boolean" then return false,"Choose Hit or Miss." end
    skill=skill or profession(c)
    if not icons[skill] then return false,"Choose a gathering profession." end
    local p,at=position(c),J.clock()
    if not p then return false,"Wait for a valid outdoor position." end
    if c.harvestLog~=nil and type(c.harvestLog)~="table" then return false,"Visit history unavailable." end
    local log,v=list(c.harvestLog),state(c)
    for i=1,math.min(#log,limit) do
        local last=log[i]
        if valid(last,at) and last.skill==skill and at-last.at<4 and same(last,p,.25) then
            return false,"Already recorded. Undo to correct this visit."
        end
    end
    local row={at=at,map=p.map,x=p.x,y=p.y,skill=skill,hit=hit}
    local sampled=hit and v.sample
    if sampled then
        row.id,row.qty=measured(c,p,at,skill,sampled)
        if not allowed(c) then return false,locked end
    end
    v.sample=nil;v.skill=skill;v.map=nil
    local dropped
    table.insert(log,1,row)
    if #log>limit then dropped=table.remove(log) end
    c.harvestLog=log
    v.undo={row=row,dropped=dropped}
    return true,(hit and "Hit" or "Miss").."  •  "..skill.." "..coord(row)
        ..(sampled and ("  •  "..(itemText(row) or "No clear bag gain")) or "")
end
local function undo(c)
    if not allowed(c) then return false,locked end
    local v=state(c)
    local log=list(c.harvestLog)
    if not v.undo or v.undo.row~=log[1] then return false,"No recent visit to undo." end
    table.remove(log,1)
    if v.undo.dropped then table.insert(log,v.undo.dropped) end
    v.undo=nil
    return true,"Undid your last visit."
end
-- Cluster against a fixed observation, not an ever-drifting average. Route to an
-- actual hit within that cluster. A miss-only cluster is never a destination.
local function cluster(s,v)
    local spot,dist
    for _,x in ipairs(s.spots) do
        local d=distance(v,x.anchor)
        if d<=.25^2 and (not dist or d<dist) then spot,dist=x,d end
    end
    if not spot then
        spot={anchor=v,last=v,n=0,hits=0,units=0}
        s.spots[#s.spots+1]=spot
    end
    spot.n=spot.n+1
    if v.hit then
        spot.hits=spot.hits+1
        spot.hit=spot.hit or v
        if itemText(v) then spot.units=spot.units+v.qty end
    end
end
local function circuit(s)
    local top={}
    for _,x in ipairs(s.spots) do
        if x.hits>0 and #top<6 then top[#top+1]=x end
    end
    if #top==0 then return end
    local last=s.here and s.map==s.here.map and s.here
    local w,h=N.vector({map=s.map,x=0,y=0},{map=s.map,x=100,y=100})
    local scale=number(w) and number(h) and h~=0 and w/h or 1.5
    while #top>0 do
        local best,nearest=1
        if last then
            for i,x in ipairs(top) do
                local d=((x.p.x-last.x)*scale)^2+(x.p.y-last.y)^2
                if not nearest or d<nearest then nearest=d;best=i end
            end
        end
        local x=table.remove(top,best)
        s.loop[#s.loop+1]=x
        local p=N.copy(x.p)
        p.number=#s.loop
        s.points[#s.loop]=p;last=p
    end
end
function H.snapshot(c)
    local v,at=state(c),J.clock()
    local s={skill=profession(c),here=position(c),history={},spots={},loop={},points={},maps={},hits=0,
        at=at,days=v.days,ready=allowed(c),undo=v.undo and v.undo.row}
    local seen={}
    if v.sample and v.sample.skill==s.skill and at>=v.sample.at and at-v.sample.at<=90 then s.sample=v.sample end
    for i,a in ipairs(list(c.harvestLog)) do
        if i>limit then break end
        if valid(a,at) and a.skill==s.skill and (not v.days or at-a.at<=v.days*86400) then
            if not seen[a.map] then seen[a.map]=true;s.maps[#s.maps+1]=a.map end
            s.history[#s.history+1]=a
        end
    end
    s.map=seen[v.map] and v.map or (s.here and seen[s.here.map] and s.here.map) or s.maps[1]
    s.zone=s.map and N.zone(s.map) or "No visits"
    s.n=0
    for _,a in ipairs(s.history) do
        if a.map==s.map then
            s.n=s.n+1
            if a.hit then s.hits=s.hits+1 end
            cluster(s,a)
        end
    end
    for _,x in ipairs(s.spots) do
        x.score=(x.hits+1)/(x.n+2)
        x.p=N.copy(x.hit or x.last)
        x.p.label=s.skill.."  •  "..x.hits.."/"..x.n.." hits"
    end
    table.sort(s.spots,function(a,b)
        if (a.hits==0)~=(b.hits==0) then return a.hits>0 end
        if a.score~=b.score then return a.score>b.score end
        if a.n~=b.n then return a.n>b.n end
        if a.last.at~=b.last.at then return a.last.at>b.last.at end
        if a.p.x~=b.p.x then return a.p.x<b.p.x end
        return a.p.y<b.p.y
    end)
    circuit(s)
    return s
end
function H.describe(c)
    local skill=profession(c)
    local last=list(c.harvestLog)[1]
    return skill,valid(last,J.clock()) and last.skill==skill and ((last.hit and "Hit" or "Miss").." • "..coord(last)) or "Log a spot outdoors"
end

local function go(m) return function() ns.Navigate(122,m) end end
local function show(c,s,save)
    if not allowed(c) then return false,locked end
    if #s.points<3 then return false,"Log hits at three distinct spots in one zone first." end
    if save then
        local title=s.skill.." "..s.zone
        if #title>48 then title=s.skill.." map "..s.map end
        if ns.Trails.importLoop(c,title,s.points) then ns.Navigate(106,1);return true,"Saved your editable circuit." end
    else
        local opened=ns.QuestMap.showRoute(c,s.map,s.points)
        return opened,P.message,true -- QuestMap already reports its own result.
    end
    return false,P.message or "Map unavailable."
end
local function doCommand(c,arg)
    if not c or ns.checking then return false,locked end
    if arg=="" then ns.Navigate(122,1);return true end
    if arg=="circuit" then ns.Navigate(122,3);return true end
    if arg=="map" then return show(c,H.snapshot(c)) end
    if arg=="undo" then return undo(c) end
    if arg=="cancel" then
        if not allowed(c) then return false,locked end
        state(c).sample=nil;return true,"Sample cleared."
    end
    local a,b=arg:match("^(%a+)%s*(%a*)$")
    local skill=aliases[a]
    if skill and b=="" then
        if profession(c)~=skill then state(c).sample=nil end
        state(c).skill=skill;state(c).map=nil
        ns.Navigate(122,1);return true
    end
    local cmd=skill and b or b=="" and a
    if cmd=="hit" or cmd=="miss" then return H.record(c,cmd=="hit",skill) end
    if cmd=="sample" then return sample(c,skill or profession(c)) end
    return false,"Use /fabook harvest [mining, herbs, skin or fish] hit, miss, sample, undo or map."
end
function H.command(c,arg)
    local ok,msg,reported=doCommand(c,(arg or ""):lower():match("^%s*(.-)%s*$"))
    if msg and not ns.checking then
        P.message=msg
        if not reported then print("AccountBook  •  "..msg) end
        ns.Changed()
    end
    return ok,msg
end
local function scout(c,s)
    return function()
        if allowed(c) then ns.GatherRoutes.command(c,"gatherroute",s.skill:lower())
        else ns.Navigate(118,1) end
    end
end
local function execute(c,cmd)
    return function()
        local _,why=doCommand(c,cmd)
        P.message=why
        ns.Changed()
    end
end
local function route(c,s,save)
    return function()
        local _,why=show(c,s,save)
        P.message=why;ns.Changed()
    end
end
function H.toolbar(c,t,m,tile,action,menu,entry)
    local s,v=H.snapshot(c),state(c)
    local function choose()
        local options={}
        for _,skill in ipairs(professions) do
            options[#options+1]=entry(skill,function()
                if skill~=s.skill then v.sample=nil end
                v.skill=skill;v.map=nil;ns.Navigate(122,m)
            end,icons[skill],skill==s.skill)
        end
        menu("Profession for visits",options)
    end
    local function zone(start)
        if #s.maps==0 then ns.Navigate(122,1);return end
        local function jump(map)
            return function()
                v.map=map
                ns.Navigate(122,m==3 and 3 or 2)
            end
        end
        if #s.maps==1 then jump(s.map)();return end
        local first=type(start)=="number" and start or 1
        local choices={entry("Follow current or recent zone",jump(nil),134332,not v.map)}
        for i=first,math.min(first+23,#s.maps) do
            local map=s.maps[i]
            choices[#choices+1]=entry(N.zone(map),jump(map),134269,map==s.map)
        end
        if #s.maps>24 then
            choices[#choices+1]=entry("More zones",function() zone(first+24>#s.maps and 1 or first+24) end,134376)
        end
        menu("Choose a zone for spots and circuits",choices)
    end
    local function period()
        if v.days==7 then v.days=30 elseif v.days then v.days=nil else v.days=7 end
        ns.Navigate(122,m)
    end
    tile(1,"PROFESSION",s.skill,"Choose skill",icons[s.skill],choose,green)
    tile(2,"STUDY ZONE",s.zone,#s.maps>1 and ("Choose • "..#s.maps.." zones") or "View visited spots",134269,zone,blue)
    tile(3,"VISIT WINDOW",s.days and s.days.." days" or "All saved",#s.history.." visits • Switch",134376,period,gold)
    tile(4,"CIRCUIT",#s.loop.." / 6 stops",#s.loop<3 and "Need 3 hit spots" or "Preview and save",134332,go(3),"d8b2ff")
    action("Tools",function()
        menu("Harvest notebook",{
            entry("Profession",choose,icons[s.skill]),
            entry("Choose study zone",zone,134269),
            entry("Change visit window",period,134376),
            entry("Undo last visit",execute(c,"undo"),134400),
            entry("Preview circuit",route(c,s),134269),
            entry("Save as trail",route(c,s,true),134332),
            entry("Gathering routes",scout(c,s),icons[s.skill]),
            entry("Review profits",function() ns.Navigate(123,1) end,133784)})
    end)
    return {owner=c,tab=t,data=s}
end
local function row(name,note,kind,value,fn,icon,accent,extra,progress)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon,accent=accent,extra=extra,progress=progress}
end
local function recordRows(c,s)
    local place=s.here and N.format(s.here) or s.ready and "Wait for map coordinates" or locked
    local skill=s.skill:lower().." "
    local enabled=s.ready and s.here
    local sampleNote=s.sample and (coord(s.sample.point).."  •  Choose Hit by "..(G.read(date,"%H:%M:%S",s.sample.at+90) or "90s"))
        or "Optional before gathering. Stand still, gather once, then choose Hit."
    local out={
        row(s.skill.."  •  Your position",place,"Live",enabled and "Refresh" or "Check",go(1),134269,blue,
            "Each click reads your current location. Choose the profession above before logging."),
        row("Hit  •  Gathered here","Save one successful visit here. Count a node once, even with several taps.",
            "Found",enabled and "Log hit" or "Unavailable",enabled and execute(c,skill.."hit"),icons[s.skill],green,
            "Shortcut  /fabook harvest "..skill.."hit\nA confirmed Hit always saves a visit. An ambiguous sample adds no quantity."),
        row("Miss  •  Empty spot","Record a checked spot without a gather. This also clears a bag sample.",
            "Empty",enabled and "Log miss" or "Unavailable",enabled and execute(c,skill.."miss"),134400,rose,
            "Shortcut  /fabook harvest "..skill.."miss\nMisses reduce this spot's observed success rate."),
        row(s.sample and "Watching your bags" or "Measure bag gain",sampleNote,"Optional",s.sample and "Cancel" or enabled and "Sample" or "Unavailable",
            s.ready and (s.sample and execute(c,"cancel") or enabled and execute(c,skill.."sample")),133633,gold,
            "Adds a quantity for one known material increase with no other count changes. Purchases and transfers can change bag counts too.",
            s.sample and (90-s.at+s.sample.at)/90),
        row(s.undo and "Last visit" or "Visit history",s.undo and (s.undo.skill.."  •  "..N.format(s.undo).."  •  "..(s.undo.hit and "Hit" or "Miss")) or "After recording a visit, you can undo it here.",
            s.undo and "Correction" or "Journal",s.undo and s.ready and "Undo" or "History",s.undo and s.ready and execute(c,"undo") or go(4),134376,s.undo and rose or blue),
        row(s.map and "Success in "..s.zone or "Success by zone",s.n>0 and (s.hits.." hits  •  "..(s.n-s.hits).." misses  •  "..#s.spots.." distinct spots") or "Record a hit or miss to start comparing spots.",
            ratio(s.hits,s.n),"View spots",go(2),icons[s.skill],green,"Your own observations. No live spawn data.",s.n>0 and s.hits/s.n or 0),
        row("Build a personal circuit","Rank hit spots in this zone and link up to six stops on the World Map.",
            #s.loop.." stops","My circuit",go(3),134332,blue)}
    return out,"Log one visit per spot. The profession and your current position determine where it goes."
end
local function inspect(c,p)
    return function(mouse)
        if not allowed(c) then P.message=locked;return end
        if mouse=="RightButton" then ns.QuestMap.showPoint(c,p);return end
        local ok,why=N.set(c,p)
        if not ok then P.message=why end
    end
end
local function spot(c,s,x,index)
    local pct=ratio(x.hits,x.n)
    local note=x.hits.." hits  •  "..(x.n-x.hits).." misses  •  "..stamp(x.last.at)
    local title=(index and ("Stop "..index.."  •  ") or (x.hits>0 and "Hit spot  •  " or "Empty  •  "))..coord(x.p)
    local b=row(title,note,pct,"Directions",inspect(c,x.p),icons[s.skill],x.hits>0 and green or rose,
        s.zone.."  •  "..x.units.." units in clear samples\nNearby checks within 0.25 map units share a spot. Bar shows your hit rate. Right-click for the World Map.",x.hits/x.n)
    b.origin=s.here;b.loc=x.p
    return b
end
function H.rows(c,m,s)
    s=s or H.snapshot(c)
    if m==1 then return recordRows(c,s) end
    local out={}
    if s.n==0 and m~=3 then
        out[1]=row("Start a "..s.skill.." notebook","Choose Hit after a gather, or Miss after checking an empty spot.","First visit","Record",
            go(1),icons[s.skill],green,"Choose your profession above. History includes every zone within the selected visit window.")
        out[2]=row("Find a scouting route","Explore route maps by skill. You can log visits anywhere outdoors.",
            "Explore","Gather routes",scout(c,s),134269,blue)
        return out,"No visits for this skill and window. Choose another profession or widen the window."
    end
    if m==4 then
        for _,a in ipairs(s.history) do
            local p=N.copy(a)
            p.label=s.skill.."  •  "..(a.hit and "Hit" or "Miss")
            local qty=itemText(a)
            out[#out+1]=row(N.format(a),stamp(a.at).."  •  "..(qty or "Manual visit"),a.hit and "Hit" or "Miss","Directions",
                inspect(c,p),qty and G.icon(a.id) or icons[s.skill],a.hit and green or rose,
                "Right-click for a World Map preview. Quantities are optional bag samples. Visit history is separate from timed trial values.")
        end
        return out,"All zones for "..s.skill..". Newest first. Right-click for the World Map.","Log a visit in Record or widen the window."
    end
    if m==3 then
        local ready=#s.loop>=3
        out[1]=row(ready and "Preview  •  "..s.zone or "Build a three-stop circuit",
            ready and "Click for the World Map. Right-click to save as an editable trail." or "Log hits at three distinct spots in this zone. Miss-only spots stay out.",
            #s.loop.." / 6 stops",ready and "World Map" or "Record",ready and function(mouse) route(c,s,mouse=="RightButton")() end or go(1),134269,blue,
            "Takes up to six spots ranked by (hits + 1) / (visits + 2), then links nearest neighbors from your position if available. Check terrain yourself.",#s.loop/6)
        for i,x in ipairs(s.loop) do out[#out+1]=spot(c,s,x,i) end
        return out,"A scouting order based on personal observations. Check terrain before you follow it."
    end
    for _,x in ipairs(s.spots) do out[#out+1]=spot(c,s,x) end
    return out,s.zone.."  •  Ranked by hits and repeat checks. Click for directions. Right-click for the map.",
        "Choose Record to log a visit, or switch the profession or window above."
end
