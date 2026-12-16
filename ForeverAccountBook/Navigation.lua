-- Local waypoints. Camera, movement, targets and quest acceptance are never changed.
local _,ns=...
local G,J,P=ns.Gear,ns.Journey,ns.Planner
local read=G.read
local N={}
ns.Nav=N
local function visible(v) return not (issecretvalue and issecretvalue(v)) end
local function finite(n) return visible(n) and type(n)=="number" and n==n and math.abs(n)<math.huge end
local function coord(x) return finite(x) and x>=0 and x<=100 end
local function mapID(m) return finite(m) and m>=1 and m<=100000 and math.floor(m)==m end
local function label(s)
    if not visible(s) or type(s)~="string" then return "Waypoint" end
    local t=s:gsub("[|%c]"," "):match("^%s*(.-)%s*$")
    if #t>90 then t=t:sub(1,91):gsub("[\192-\255][\128-\191]*$",""):sub(1,90) end
    return t~="" and t or "Waypoint"
end
local function point(m,x,y,s)
    if not mapID(m) or not coord(x) or not coord(y) then return end
    return {map=m,x=x,y=y,label=label(s)}
end
local function copy(t)
    if type(t)=="table" then return point(t.map,t.x,t.y,t.label) end
end
N.copy=copy
local function xy(v)
    if not v or type(v)~="table" and type(v)~="userdata" then return end
    local x,y=read(v.GetXY,v)
    if not x then x,y=v.x,v.y end
    if finite(x) and finite(y) then return x,y end
end
local function apiPoint(m,x,y,s)
    if finite(x) and finite(y) and x>=0 and y>=0 and x<=1 and y<=1 and (x~=0 or y~=0) then
        return point(m,x*100,y*100,s)
    end
end
function N.here()
    if read(InCombatLockdown) then return end
    local api=C_Map or {}
    local m=read(api.GetBestMapForUnit,"player")
    if not mapID(m) then return end
    local x,y=xy(read(api.GetPlayerMapPosition,m,"player"))
    return apiPoint(m,x,y,read(GetSubZoneText) or read(GetRealZoneText))
end
function N.zone(m)
    if not mapID(m) then return "Unknown map" end
    local info=read(C_Map and C_Map.GetMapInfo,m)
    return info and visible(info.name) and info.name or "Map "..m
end
function N.format(p)
    if not p then return "Position unavailable" end
    return string.format("%s  %.1f, %.1f",N.zone(p.map),p.x,p.y)
end
local function questAllowed(id)
    if not finite(id) or id<=0 or id~=math.floor(id) or id>4294967295 then return false end
    if InCombatLockdown then
        local ok,busy=pcall(InCombatLockdown)
        if not ok or not visible(busy) or busy then return false end
    end
    if IsInInstance then
        local ok,inside,kind=pcall(IsInInstance)
        if not ok or not visible(inside) or not visible(kind) or inside or kind and kind~="none" then return false end
    end
    return true
end
-- The second argument asks for the destination, ignoring intermediate travel steps.
-- An absent zone is unknown. It must never silently become the player's current zone.
local function questZone(id)
    local m=read(GetQuestUiMapID,id,true)
    if not mapID(m) then return end
    if type(C_Map)=="table" and C_Map.GetMapInfo then
        local info=read(C_Map.GetMapInfo,m)
        if type(info)~="table" or not visible(info.mapID) or info.mapID~=nil and info.mapID~=m then return end
    end
    return m
end
function N.questZone(id)
    if questAllowed(id) then return questZone(id) end
end
local function mappedStep(q,id,m,title)
    if not m then return end
    local x,y=read(q.GetNextWaypointForMap,id,m)
    return apiPoint(m,x,y,title)
end
local function questPOI(q,id,m,title,batch)
    if not m then return end
    -- A single render can inspect a full quest log. Query each map once per
    -- pass, including empty maps. Never reuse these rows on the next click.
    local rows=batch and batch[m]
    if rows==nil then
        rows=read(q.GetQuestsOnMap,m)
        if batch then batch[m]=rows or false end
    end
    if type(rows)~="table" then return end
    for _,r in ipairs(rows) do
        -- A continent can report projected child pins. Never reuse them as zone coordinates.
        if visible(r) and type(r)=="table" and visible(r.questID) and r.questID==id
            and visible(r.mapID) and r.mapID==m and visible(r.childDepth) and (r.childDepth==nil or r.childDepth==0)
            and visible(r.isQuestStart) and not r.isQuestStart then
            local pt=apiPoint(m,r.x,r.y,title)
            if pt then return pt end
        end
    end
end
function N.questPoint(id,title,batch)
    if not questAllowed(id) or type(C_QuestLog)~="table" then return end
    local q=C_QuestLog
    local m,x,y=read(q.GetNextWaypoint,id)
    local pt=apiPoint(m,x,y,title)
    if pt then return pt end
    if not q.GetNextWaypointForMap and not q.GetQuestsOnMap then return end
    -- At most two distinct UI maps, even when player coordinates are unavailable.
    local here=type(C_Map)=="table" and read(C_Map.GetBestMapForUnit,"player")
    if not mapID(here) then here=nil end
    pt=mappedStep(q,id,here,title)
    if pt then return pt end
    local dest=questZone(id)
    if dest==here then dest=nil end
    return mappedStep(q,id,dest,title) or questPOI(q,id,dest,title,batch) or questPOI(q,id,here,title,batch)
end
local function vec(x,y)
    return read(CreateVector2D,x,y) or {x=x,y=y}
end
local function world(m,x,y)
    local zone,v=read(C_Map and C_Map.GetWorldPosFromMapPos,m,vec(x,y))
    local a,b=xy(v)
    if finite(zone) and a then return zone,a,b end
end
-- Infer east and south from the current map's projection. Never mix continent spaces.
local axes={}
local function basis(m)
    if axes[m] then return axes[m] end
    local z,a,b=world(m,.25,.25)
    local r,e,f=world(m,.75,.25)
    local t,g,h=world(m,.25,.75)
    if z and z==r and z==t then
        local u,v=math.sqrt((e-a)^2+(f-b)^2),math.sqrt((g-a)^2+(h-b)^2)
        if u>0 and v>0 then
            axes[m]={z,(e-a)/u,(f-b)/u,(g-a)/v,(h-b)/v}
            return axes[m]
        end
    end
end
function N.vector(a,b)
    if not a or not b then return end
    if a.map==b.map then
        local w,h=read(C_Map and C_Map.GetMapWorldSize,a.map)
        if finite(w) and finite(h) and w>0 and h>0 then return (b.x-a.x)*w/100,(b.y-a.y)*h/100,true end
    end
    local ax=basis(a.map)
    if ax then
        local z,x,y=world(a.map,a.x/100,a.y/100)
        local w,u,v=world(b.map,b.x/100,b.y/100)
        if z and z==w and z==ax[1] then
            return (u-x)*ax[2]+(v-y)*ax[3],(u-x)*ax[4]+(v-y)*ax[5],true
        end
    end
    if a.map==b.map then return (b.x-a.x)*1.5,b.y-a.y,false end
end
local dirs={"N","NE","E","SE","S","SW","W","NW"}
function N.bearing(a,b,facing)
    local east,south,measured=N.vector(a,b)
    if not east then return nil,nil,"Travel to "..N.zone(b and b.map) end
    local distance=measured and math.sqrt(east*east+south*south) or nil
    if distance and distance<=12 or (east==0 and south==0) then return nil,distance,"Arrived" end
    local heading=math.atan2(east,-south)
    local dir=dirs[math.floor(heading*4/math.pi+.5)%8+1]
    local theta=finite(facing) and ((heading+facing+math.pi)%(2*math.pi)-math.pi) or nil
    return theta,distance,dir..(measured and "" or " approx.")
end
function N.parse(s,where)
    s=s.." "
    local m,x,y,desc=s:match("^%s*(%d+)%s+(%d*%.?%d+)[,%s]+(%d*%.?%d+)%s+(.-)%s*$")
    if not m then
        x,y,desc=s:match("^%s*(%d*%.?%d+)[,%s]+(%d*%.?%d+)%s+(.-)%s*$")
        if desc and desc:match("^%d[%d.]*%.") then return nil,"Check the coordinates." end
        m=where and where.map
    end
    if not x or not m then return nil,"Use /fabook way [mapID] x y name" end
    local pt=point(tonumber(m),tonumber(x),tonumber(y),desc)
    if not pt then return nil,"Use a positive map ID and coordinates between 0 and 100." end
    if C_Map and C_Map.GetMapInfo and not read(C_Map.GetMapInfo,pt.map) then return nil,"Map unavailable. Check the map ID." end
    return pt
end
local function takeOver(c)
    local r=ns.LevelRoute
    if r and r.current and not r.painting and r.current(c) then r.pause(c,"Manual destination") end
end
function N.set(c,p,questID)
    if not c or c~=J.player() then return nil,"Choose Current to navigate." end
    if read(InCombatLockdown) then return nil,"Set a destination after combat." end
    local dest=copy(p)
    if not dest then return nil,"No reliable coordinates for this step." end
    if questID and ns.QuestEligibility then
        local e=ns.QuestEligibility.resolve(ns.Guide.context(c),questID)
        if not e or not e.eligible then return nil,e and e.reason or "Check quest availability." end
        if ns.QuestEligibility.canFollowAt and not ns.QuestEligibility.canFollowAt(c,questID,p) then
            return nil,"Quest step changed • Check your log"
        end
    end
    takeOver(c)
    c.fabPoint=dest;c.guideWatch=questID
    if N.refresh then N.refresh() end
    P.message="Following  •  "..N.format(dest)
    return true
end
function N.clear(c)
    takeOver(c)
    c.fabPoint=nil;c.guideWatch=nil;P.message="Compass cleared"
    if N.refresh then N.refresh() end
end
function N.save(c,p,name)
    local v=copy(p)
    if not v then return nil,"Position unavailable." end
    if name and name~="" then v.label=label(name) end
    c.places=c.places or {}
    for i,q in ipairs(c.places) do
        if v.map==q.map and math.abs(v.x-q.x)<.01 and math.abs(v.y-q.y)<.01 then table.remove(c.places,i);break end
    end
    if #c.places>=60 then return nil,"60 places saved. Right-click one to remove it." end
    table.insert(c.places,1,v)
    P.message="Saved  •  "..v.label
    return true
end
local function publish(c)
    local p=c.fabPoint
    if c~=J.player() or not p or read(InCombatLockdown) then return nil,"Choose Current and leave combat first." end
    local api=C_Map or {}
    if read(api.CanSetUserWaypointOnMap,p.map)==false then return nil,"This map does not support a Blizzard pin." end
    local v=read(UiMapPoint and UiMapPoint.CreateFromCoordinates,p.map,p.x/100,p.y/100)
    if not v or not api.SetUserWaypoint then return nil,"Blizzard pins unavailable. The local compass still works." end
    local ok=read(api.SetUserWaypoint,v)
    if not ok then return nil,"Client declined the pin." end
    P.message="Blizzard map pin placed."
    return true
end
local function result(ok,err) if not ok then P.message=err end end
local function row(a,b,k,v,fn)
    return {name=a,note=b,kind=k,value=v,action=fn,icon=134269}
end
local function opacity()
    local v=J.opts().compassOpacity
    return finite(v) and math.max(0,math.min(100,math.floor(v+.5))) or 20
end
function N.rows(c,mode)
    local list={}
    local here=c==J.player() and N.here()
    local p=c.fabPoint
    if mode==1 then
        local _,d,b=N.indicator(here,p,read(GetPlayerFacing),false,N.blocked())
        list[1]=row("Your location",here and N.format(here) or "Select Current in the open world, outside combat.",here and "Map "..here.map or "No position",here and "Save place" or "Unavailable",function() result(N.save(c,here)) end)
        if p then
            list[2]=row(p.label,N.format(p),d and string.format("%.0f yd",d) or "Bearing",here and b or "No position",function() ns.Navigate(41,4) end)
            list[3]=row("Save this destination","Keep it in Places to revisit later.","Character","Save",function() result(N.save(c,p)) end)
            list[4]=row("Place a Blizzard pin","Replaces your current in-game map pin if supported. Local arrow stays separate.","World map","Set pin",function() result(publish(c)) end)
            list[5]=row("Stop navigation","Leaves saved places and Blizzard pins alone.","Direction","Clear",function() N.clear(c) end)
        else
            list[2]=row("Find a quest","Pick a quest, then choose Directions or a specific stop.","Level "..(c.level or "?"),"Open guide",function() ns.Navigate(38) end)
        end
        list[#list+1]=row("Enter coordinates","Use map ID and X Y, or just X Y for this map.","Custom","New pin",function() ns.Navigate(41,3) end)
        list[#list+1]=row("My quest route","Visit saved quests in order. Skip a stop if it is unavailable.","Quest guide","Open",function() ns.Navigate(47) end)
    elseif mode==2 then
        for i,v in ipairs(c.places or {}) do
            list[i]=row(v.label,N.format(v),"Map "..v.map,"Directions",function(mouse)
                if mouse=="RightButton" then table.remove(c.places,i);P.message="Removed  •  "..v.label
                else result(N.set(c,v)) end
            end)
        end
        return list,"Click to guide. Right-click to forget. Up to 60 places per character.","Save a destination or your current position in Direction."
    elseif mode==3 then
        list[1]=row("Type X Y and a label in the box above","Press Enter to follow it. Example  48.2 63.5 Fishing spot","Map","Current")
        list[2]=row("Another zone","Put the numeric UI map ID before X Y. Use percentages from 0 to 100.","Format","Map X Y")
        list[3]=row("Your current position",N.format(here),"Map ID",here and here.map or "Unknown")
        list[4]=row("Slash command","/fabook way 48.2 63.5 Fishing spot","Shortcut","Anywhere")
    else
        local function toggle(key,name,note,default)
            local value=J.setting(key,default)
            list[#list+1]=row(name,note,"Display",value and "On" or "Off",function()
                J.opts()[key]=not value
                if N.refresh then N.refresh() end
            end)
        end
        list[#list+1]=row("Direction arrow","Show the floating compass when you have a destination.",
            "Display",J.setting("showCompass",true) and "On" or "Off",function() N.toggleArrow() end)
        toggle("alwaysCoords","Always show coordinates","Keep a small position readout even without a destination.",false)
        toggle("smallCompass","Compact compass","Use a smaller floating tracker.",false)
        list[#list+1]=row("Restore position","Return the compass to the top of your screen.","Move","Reset",function()
            J.opts().nx=nil;J.opts().ny=nil
            if N.refresh then N.refresh() end
        end)
        list[#list+1]=row("How to read it","Straight-line direction only. Roads, floors, transport and blocked paths can differ.","Arrival","12 yards")
        list[#list+1]=row("Unavailable positions","Combat, instances and map restrictions can hide the direction. A compass letter is absolute.","North","N")
        toggle("contrastCompass","High contrast","Use a white rim, vivid yellow arrow and brighter directions.",false)
        toggle("stillCompass","Still compass","Keep north up and show a fixed compass letter instead of a rotating arrow.",false)
        list[#list+1]=row("Arrow background","Drag to adjust the box. The arrow and text stay visible.",
            "Opacity",opacity().."%",function() N.arrowSettings(ForeverAccountBookWindow) end)
    end
    return list,"Click for the guide. Right-click the compass for opacity. Drag to reposition."
end
-- Angles in the sheet advance clockwise from straight ahead. Never infer facing.
function N.heading(a)
    if finite(a) then return math.floor(a*16/math.pi+.5)%32 end
end
local stages={
    ["Turn in"]={"?","ffcd5a","Hand in"},
    ["Pick up"]={"!","83edbd","Talk to giver"},
    Objective={"Q","7ecbff","Search here"},
    Entrance={"D","ffb482","Check entrance"},
    Patrol={"P","83edbd","Look around"},
}
function N.stage(step)
    local art=stages[step.stage] or stages.Objective
    if step.goal and step.goal~=step.id then return "+","d9a5ff",art[3],"Chain • "..step.stage end
    return art[1],art[2],art[3],step.stage
end
-- A measured arrival belongs to this destination alone. Seeing it never
-- accepts a quest, advances the route or marks any objective as complete.
function N.indicator(here,p,facing,near,blocking)
    if not p then return nil,nil,"XY" end
    if blocking then return nil,nil,blocking end
    if not here then return nil,nil,"Check map" end
    if here.map~=p.map then return nil,nil,"Review travel" end
    if not finite(facing) or facing<0 or facing>2*math.pi+.001 then facing=nil end
    local a,d,dir=N.bearing(here,p,facing)
    if d and d<=(near and 18 or 12) then return nil,d,"Arrived" end
    if dir=="Arrived" then return nil,nil,"Check map" end
    return a,d,dir
end
function N.blocked()
    if ns.MapPins and not ns.MapPins.outdoors() then return "Check instance" end
    if read(UnitOnTaxi,"player") or read(UnitInVehicle,"player") then return "Review travel" end
end
local function same(a,b)
    return a and b and a.map==b.map and a.x==b.x and a.y==b.y
end
-- Compass and minimap must agree on the *published* stop. Never borrow a
-- point from a coach suggestion, a preview, or an orphaned trip on login.
-- The second result distinguishes personal navigation from a stale trip.
function N.activeStop(c)
    local r,p=ns.LevelRoute,c and c.fabPoint
    local plan=c and r and r.current and r.current(c)
    if not plan then return nil,p and p.levelRoute or false end
    local v=plan.steps and plan.steps[1]
    if plan.refreshing or not v or v.forecast or v.preview or not same(p,v.p)
        or p.floor or v.p.floor or not r.painting and not r.owns(c) then
        return nil,true
    end
    return v,false,plan
end
local function texture(t)
    if not t.GetTexture or not t.SetTexCoord then return end
    local path="Interface\\AddOns\\ForeverAccountBook\\Direction"
    local ok,result=pcall(t.SetTexture,t,path,"CLAMP","CLAMP","NEAREST")
    if not ok or result==false then ok,result=pcall(t.SetTexture,t,path) end
    return ok and result~=false and read(t.GetTexture,t)
end
N.directionArt=texture
local function updateText(t,s)
    if t.fabText~=s then t:SetText(s);t.fabText=s end
end
-- Use the very same heading cell as the arrow. Zero points straight ahead,
-- 8 right, 16 behind and 24 left. Near 180 degrees either turn works.
local cardinal={N="north",NE="northeast",E="east",SE="southeast",
    S="south",SW="southwest",W="west",NW="northwest"}
local function instruction(a,d,dir,cue)
    if dir=="Arrived" then return cue and ("Arrived • "..cue) or "Arrived" end
    local absolute=cardinal[dir:match("^(%u%u?)")]
    if not absolute then return dir end
    local i=not J.opts().stillCompass and N.heading(a)
    local turn
    if not i then turn="Head "..absolute
    elseif i==0 then turn="Straight ahead"
    elseif i>=15 and i<=17 then turn="Turn around"
    elseif i<16 then turn="Turn right"
    else turn="Turn left" end
    return turn..(d and string.format(" • %.0f yd",d) or " • approx.")
end
local function task(c,step)
    local q=step.q
    local verb=step.stage
    if verb=="Objective" then
        if q and ns.QuestAnalysis and ns.QuestAnalysis.instruction then
            local action=ns.QuestAnalysis.instruction(c,step)
            if action:find("^Defeat ") or action:find("^Collect ") then
                -- Only use an explicit count from this exact objective.
                -- The route progress string may combine several camps.
                local left=action:match("•%s+(%d+) left$")
                return (step.goal and step.goal~=step.id and "Chain • " or "")..action,left
            end
        end
        verb="Find objective"
        -- Only name a task at this exact point. A live quest waypoint may
        -- identify a different location than the first line in the atlas.
        local name
        for _,v in ipairs(q and q.objectives or {}) do
            if same(step.p,v) and v.name then
                if name and name~=v.name then name=nil;break end
                name=v.name
            end
        end
        if name then verb="Find "..name end
    elseif verb=="Turn in" then
        verb=q and q.finisher and same(step.p,q.finish) and "Turn in at "..q.finisher or "Turn in quest"
    elseif verb=="Pick up" then
        verb=step.source=="Open dialog" and "Accept in the open dialog" or "Pick up quest"
    elseif verb=="Entrance" then verb="Go to dungeon entrance"
    elseif verb=="Patrol" then verb="Look for nodes" end
    if step.goal and step.goal~=step.id then verb="Chain • "..verb end
    if step.progress and step.progress~="" and step.progress~="Ready" and step.progress~="Offered here" then
        verb=verb.." • "..step.progress
    end
    return verb
end
local arrivalVerbs={Objective="SEARCH",["Turn in"]="TURN IN",["Pick up"]="ACCEPT",Entrance="ENTRY",Patrol="GATHER"}
function N.arrivalVerb(c,step)
    if step.stage=="Objective" then
        local action,left=task(c,step)
        if left and #left<=3 then return left.." LEFT" end
        if action:find("Defeat ",1,true) then return "DEFEAT" end
        if action:find("Collect ",1,true) then return "COLLECT" end
    end
    return arrivalVerbs[step.stage]
end
-- Nine-pixel motifs. The same stage artwork reads as a small task badge
-- while moving and fills the dial at arrival. No special font required.
local motifs={
    ["Turn in"]={{0,4,2,2},{1,5,2,2},{2,6,2,2},{3,5,2,2},{4,4,2,2},{5,3,2,2},{6,2,2,2},{7,1,2,2}},
    ["Pick up"]={{3,0,3,4},{4,4,1,2},{3,7,3,2}},
    Objective={{2,0,3,1},{1,1,1,1},{5,1,1,1},{0,2,1,3},{6,2,1,3},
        {1,5,1,1},{2,6,3,1},{5,5,2,2},{6,6,2,2},{7,7,2,2}},
    Entrance={{2,0,5,2},{1,1,2,2},{6,1,2,2},{0,3,2,5},{7,3,2,5},{0,8,9,1},{4,0,1,3}},
    Patrol={{3,0,3,2},{2,1,5,3},{1,3,7,2},{3,5,3,2},{4,7,1,2}},
    Paused={{1,1,2,7},{6,1,2,7}}
}
local function motif(ui,parent)
    local art=CreateFrame("Frame",nil,parent)
    art:EnableMouse(false);art:Hide()
    local edges,tiles={},{}
    for i=1,10 do
        edges[i]=ui.box(art,0,0,1,1,"000000","BACKGROUND")
        tiles[i]=ui.box(art,0,0,1,1,"ffffff","ARTWORK")
    end
    function art:display(key,tint,large)
        local pattern=motifs[key]
        if not pattern then self:Hide();self.key=nil;return end
        if self.key==key and self.tint==tint and self.large==large then return end
        self.key,self.tint,self.large=key,tint,large
        local n=large and 4 or 2
        self:ClearAllPoints()
        self:SetPoint("CENTER",large and parent.dial or parent.badge,"CENTER",0,0)
        self:SetSize(9*n,9*n)
        for i,tile in ipairs(tiles) do
            local part,edge=pattern[i],edges[i]
            ui.visible(edge,part);ui.visible(tile,part)
            if part then
                local x,y,w,h=part[1]*n,part[2]*n,part[3]*n,part[4]*n
                edge:ClearAllPoints();edge:SetPoint("TOPLEFT",self,"TOPLEFT",x-1,1-y);edge:SetSize(w+2,h+2)
                tile:ClearAllPoints();tile:SetPoint("TOPLEFT",self,"TOPLEFT",x,-y);tile:SetSize(w,h)
                ui.color(tile,tint)
            end
        end
        self:Show()
    end
    return art
end
-- One movable compass, with a line-drawn chevron on older clients.
function N.install(ui)
    local f,elapsed,popup
    -- Tint the plates individually. Fading the whole frame would also dim
    -- the heading, the quest badge and the text against bright scenery.
    local function backdrop()
        if not f then return end
        local alpha=opacity()/100
        for _,t in ipairs(f.plates) do if t.SetAlpha then t:SetAlpha(alpha) end end
    end
    function N.toggleArrow()
        if popup then popup:Hide() end
        local enabled=not J.setting("showCompass",true)
        J.opts().showCompass=enabled
        N.refresh()
        if ns.Changed then ns.Changed() end
        return enabled
    end
    local function makeSettings()
        local p=CreateFrame("Frame","ForeverAccountBookArrowSettings",UIParent)
        p:Hide();p:SetSize(264,108);p:SetFrameStrata("DIALOG");p:SetClampedToScreen(true);p:EnableMouse(true)
        ui.box(p,0,0,264,108,"091521")
        ui.box(p,0,0,264,2,"6ee0c6","BORDER")
        ui.label(p,14,6,164,24,14,"ecf4f7","Arrow background")
        p.percent=ui.label(p,176,6,45,24,14,"6ee0c6","","RIGHT")
        local function control(x,y,w,title,fn)
            local b=CreateFrame("Button",nil,p)
            b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);b:SetSize(w,23)
            ui.box(b,0,0,w,23,"173547")
            local hover=ui.box(b,0,0,w,23,"6ee0c6","HIGHLIGHT")
            if hover.SetAlpha then hover:SetAlpha(.15) end
            ui.label(b,0,0,w,23,12,"ecf4f7",title,"CENTER")
            b:SetScript("OnClick",fn)
            return b
        end
        p.close=control(229,7,24,"×",function() p:Hide() end)
        ui.box(p,19,47,226,6,"274658","BORDER")
        p.fill=ui.box(p,19,47,1,6,"6ee0c6","ARTWORK")
        local slider=CreateFrame("Slider",nil,p)
        p.slider=slider
        slider:SetPoint("TOPLEFT",p,"TOPLEFT",13,-36);slider:SetSize(238,28)
        slider:SetOrientation("HORIZONTAL");slider:SetMinMaxValues(0,100);slider:SetValueStep(1)
        if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
        slider:EnableMouse(true);slider:EnableMouseWheel(true)
        local thumb=slider:CreateTexture(nil,"OVERLAY")
        thumb:SetColorTexture(1,.83,.49,1);thumb:SetSize(12,22);slider:SetThumbTexture(thumb)
        ui.label(p,13,69,60,23,12,"9fb9c7","Clear")
        ui.label(p,191,69,60,23,12,"9fb9c7","Solid","RIGHT")
        p.reset=control(85,70,94,"Reset 20%",function() slider:SetValue(20) end)
        local function display(value)
            updateText(p.percent,value.."%")
            p.fill:SetWidth(math.max(1,226*value/100));ui.visible(p.fill,value>0)
        end
        slider:SetScript("OnValueChanged",function(_,value)
            if p.syncing or not finite(value) then return end
            J.opts().compassOpacity=math.max(0,math.min(100,math.floor(value+.5)))
            p.changed=true;p.idle=0
            display(opacity());backdrop()
        end)
        slider:SetScript("OnMouseWheel",function(self,delta) self:SetValue(opacity()+delta*5) end)
        slider:SetScript("OnMouseDown",function() p.dragging=true end)
        slider:SetScript("OnMouseUp",function() p.dragging=nil end)
        p:SetScript("OnHide",function()
            p.anchor=nil;p.dragging=nil;p:ClearAllPoints()
            if p.changed and ns.Changed and not read(InCombatLockdown) then ns.Changed() end
            p.changed=nil
        end)
        p:SetScript("OnUpdate",function(self,dt)
            local anchor=self.anchor
            if not anchor or read(anchor.IsVisible,anchor)==false or read(InCombatLockdown) then self:Hide();return end
            if self.dragging and read(IsMouseButtonDown,"LeftButton")==false then self.dragging=nil end
            if self.dragging or read(self.IsMouseOver,self) or
                (anchor~=UIParent and anchor~=ForeverAccountBookWindow and read(anchor.IsMouseOver,anchor)) then
                self.idle=0
            else
                self.idle=self.idle+dt
                if self.idle>1.25 or read(IsMouseButtonDown,"LeftButton") then self:Hide() end
            end
        end)
        p.sync=function()
            p.syncing=true;slider:SetValue(opacity());p.syncing=nil
            display(opacity())
        end
        return p
    end
    function N.arrowSettings(anchor)
        if read(InCombatLockdown) then return end
        anchor=anchor or UIParent
        if not popup then popup=makeSettings() end
        local p=popup
        if p:IsShown() and p.anchor==anchor then p:Hide();return end
        if GameTooltip then GameTooltip:Hide() end
        p:ClearAllPoints()
        if anchor==UIParent or anchor==ForeverAccountBookWindow then p:SetPoint("CENTER",anchor,"CENTER",0,0)
        else p:SetPoint("TOPRIGHT",anchor,"BOTTOMRIGHT",0,-4) end
        p.anchor=anchor;p.idle=0;p.sync();p:Show()
        return p
    end
    local function layout()
        local o=J.opts()
        f:ClearAllPoints()
        if o.nx and o.ny then f:SetPoint("CENTER",UIParent,"CENTER",o.nx,o.ny)
        else f:SetPoint("TOP",UIParent,"TOP",0,-142) end
        f:SetScale(o.smallCompass and .82 or 1)
        ui.color(f.bg,o.contrastCompass and "000000" or "091521")
        ui.color(f.face,o.contrastCompass and "000000" or "173547")
        ui.paint(f.info,o.contrastCompass and "ffffff" or "6ee0c6")
        backdrop()
        for _,t in ipairs(f.labels) do
            local font,size=read(t.GetFont,t)
            if font and size then t:SetFont(font,size,"OUTLINE") end
            if t.SetShadowColor then t:SetShadowColor(0,0,0,1) end
            if t.SetShadowOffset then t:SetShadowOffset(1,-1) end
        end
    end
    local function dial(a,dir,arrived,mark)
        local o=J.opts()
        local i=not o.stillCompass and N.heading(a)
        local cell=i and (i+(o.contrastCompass and 32 or 0))
        local letter=arrived and (mark or "OK") or dir:match("^(%u%u?) approx") or (#dir<=3 and dir or "MAP")
        if f.cell==cell and f.fallback==letter then return end
        f.cell=cell;f.fallback=letter
        for _,line in ipairs(f.lines) do line:Hide() end
        f.arrow:Hide();f.tip:Hide()
        if f.shadow then f.shadow:Hide() end
        -- The outer jewel tracks the same discrete bearing as the atlas.
        -- Keep it off for arrival, unknown facing and fixed-letter mode.
        if i and (f.hasArt or #f.lines>0) then
            local radians=i*math.pi/16
            f.tip:ClearAllPoints()
            f.tip:SetPoint("CENTER",f.dial,"CENTER",math.floor(31*math.sin(radians)+.5),math.floor(31*math.cos(radians)+.5))
            ui.color(f.tip.gem,o.contrastCompass and "ffff00" or "59ffda")
            f.tip:Show()
        end
        if cell and f.hasArt then
            local x,y=cell%8*32,math.floor(cell/8)*32
            f.arrow:SetTexCoord((x+.5)/256,(x+31.5)/256,(y+.5)/256,(y+31.5)/256)
            if f.shadow then
                f.shadow:SetTexCoord((x+.5)/256,(x+31.5)/256,(y+.5)/256,(y+31.5)/256)
                f.shadow:Show()
            end
            f.arrow:Show();f.letter:Hide()
        elseif i and #f.lines>0 then
            a=i*math.pi/16
            local ca,sa=math.cos(a),math.sin(a)
            local function draw(i,x,y,u,v)
                local l=f.lines[i]
                l:SetStartPoint("CENTER",f.dial,x*ca+y*sa,-x*sa+y*ca)
                l:SetEndPoint("CENTER",f.dial,u*ca+v*sa,-u*sa+v*ca)
                l:Show()
            end
            draw(1,0,18,-14,-6);draw(2,0,18,14,-6);draw(3,0,12,0,-16)
            f.letter:Hide()
        else
            updateText(f.letter,letter)
            f.letter:Show()
        end
    end
    local function paint()
        local c=J.player()
        if not c then f:Hide();return end
        local p=c.fabPoint
        local step,stale=N.activeStop(c)
        if stale then f.arrival=nil;f:Hide();return end
        local blocked=N.blocked()
        local here=not blocked and N.here()
        local id=step and step.id or c.guideWatch
        local near=same(f.arrival,p) and f.arrivalQuest==id and f.arrivalStage==(step and step.stage)
        local a,d,dir=N.indicator(here,p,not blocked and read(GetPlayerFacing),near,blocked)
        local arrived=dir=="Arrived"
        local travel=here and p and here.map~=p.map
        local suspended=step and (blocked or travel or not here or dir=="Check map")
        f.arrival=arrived and p or nil
        f.arrivalQuest=id;f.arrivalStage=step and step.stage
        local mark,tint,cue
        if step then mark,tint,cue=N.stage(step) end
        local accent=J.opts().contrastCompass and "ffffff" or suspended and "ffcd5a" or arrived and "6ee0c6" or tint or "f0c989"
        if f.accent~=accent then
            f.accent=accent;ui.color(f.rail,accent);ui.paint(f.text,accent);ui.paint(f.letter,accent)
        end
        local title=p and p.label
        if title and c.guideWatch then title=title:gsub("^Live waypoint%s*•%s*","") end
        local heading=step and ("Stop 1 • "..step.title) or title or (here and N.zone(here.map) or "Position unavailable")
        if p then
            local action,left
            if step then action,left=task(c,step) end
            if suspended and not blocked then
                heading="Check the route to this zone"
                action=N.zone(p.map)
            elseif arrived and step then
                -- Put the count first so a long target name cannot clip it.
                heading=left and (left.." left • "..action:gsub("%s*•%s+%d+ left$","")) or action
                action=step.title
            end
            updateText(f.text,action or "Destination • "..N.zone(p.map))
            local line=instruction(a,d,dir,cue)
            if suspended then
                if blocked=="Check instance" then line="Check instance • Read your log"
                elseif blocked then line="In transit • Wait until you stop"
                elseif travel then line="Review travel • Click for map"
                else line="Check map • Click to preview" end
                updateText(f.info,line)
            elseif arrived and step then
                updateText(f.info,line)
            elseif travel then
                updateText(f.info,"Review travel • Go to "..N.zone(p.map))
            elseif here and not blocked then
                -- A long distance or larger font must not truncate a pair
                -- of coordinates. The tooltip always carries the full pin.
                local full=line..string.format(" • Pin %.1f, %.1f",p.x,p.y)
                if full~=f.full or f.large~=J.opts().large then
                    f.full=full;f.large=J.opts().large
                    updateText(f.info,full)
                    local width=read(f.info.GetUnboundedStringWidth,f.info)
                    f.compact=finite(width) and width>f.info:GetWidth()-2
                end
                updateText(f.info,f.compact and line or full)
            else updateText(f.info,line) end
        else
            updateText(f.text,here and string.format("You • %.1f, %.1f",here.x,here.y) or "Waiting for position")
            updateText(f.info,here and "Map "..here.map.."   •   Click for guide" or "Open world only")
        end
        updateText(f.nameText,heading)
        local large=step and (arrived or suspended) and true or false
        local badge=mark and (not large or mark=="+")
        if f.mark~=mark or f.largeArt~=large then
            f.fallback=nil
            f.mark=mark;f.largeArt=large;ui.visible(f.badge,badge)
            f.text:ClearAllPoints();f.text:SetPoint("TOPLEFT",f,"TOPLEFT",badge and 101 or 79,-27)
            f.text:SetWidth(badge and 230 or 252)
            if mark then
                updateText(f.badge.symbol,mark);ui.paint(f.badge.symbol,tint)
                ui.visible(f.badge.symbol,mark~="+" and not motifs[step.stage]);ui.visible(f.badge.link,mark=="+")
            end
        end
        local key=suspended and "Paused" or step and (large or mark~="+") and step.stage
        f.motif:display(key,accent,large)
        dial(a,dir,arrived,mark)
        if large and motifs[key] then f.letter:Hide() end
    end
    local function make()
        f=CreateFrame("Button","ForeverAccountBookCompass",UIParent)
        f:SetSize(342,74);f:SetFrameStrata("MEDIUM");f:SetClampedToScreen(true)
        f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:RegisterForClicks("LeftButtonUp","RightButtonUp")
        f.bg=ui.box(f,74,2,268,72,"091521");f.rail=ui.box(f,0,0,342,2,"f0c989")
        f.dial=CreateFrame("Frame",nil,f)
        f.dial:SetPoint("TOPLEFT",f,"TOPLEFT",6,-5);f.dial:SetSize(64,64)
        f.face=ui.box(f,0,2,74,72,"173547")
        f.plates={f.bg,f.face,f.rail}
        f.arrow=f.dial:CreateTexture(nil,"ARTWORK")
        f.arrow:SetAllPoints(f.dial);f.hasArt=texture(f.arrow)
        if f.hasArt and f.arrow.SetVertexColor then
            local shadow=f.dial:CreateTexture(nil,"BACKGROUND")
            if texture(shadow) then
                f.shadow=shadow
                shadow:SetSize(64,64);shadow:SetPoint("CENTER",f.dial,"CENTER",1,-2)
                shadow:SetVertexColor(0,0,0,.95)
            else shadow:Hide() end
        end
        f.tip=CreateFrame("Frame",nil,f.dial)
        f.tip:SetSize(11,11)
        for _,r in ipairs({{4,0,3,11},{2,2,7,7},{0,4,11,3}}) do
            ui.box(f.tip,r[1],r[2],r[3],r[4],"000000")
        end
        f.tip.gem=ui.box(f.tip,3,3,5,5,"59ffda","ARTWORK")
        ui.box(f.tip,4,3,2,2,"ffffff","OVERLAY")
        f.badge=CreateFrame("Frame",nil,f)
        f.badge:SetPoint("TOPLEFT",f,"TOPLEFT",79,-28);f.badge:SetSize(17,17)
        f.badge.symbol=ui.label(f.badge,0,0,17,17,14,"ffcd5a","","CENTER")
        -- Two square links overlap around a bright diagonal highlight.
        local link=CreateFrame("Frame",nil,f.badge)
        f.badge.link=link;link:SetAllPoints(f.badge)
        for _,v in ipairs({{2,7},{7,2}}) do
            local x,y=v[1],v[2]
            for _,r in ipairs({{1,0,6,2},{1,6,6,2},{0,1,2,6},{6,1,2,6}}) do
                ui.box(link,x+r[1],y+r[2],r[3],r[4],"d9a5ff")
            end
        end
        for i=0,4 do ui.box(link,6+i,10-i,2,2,"fff6ff","ARTWORK") end
        f.badge:Hide()
        f.motif=motif(ui,f)
        f.letter=ui.label(f,6,5,64,64,18,"6ee0c6","","CENTER")
        f.lines={}
        if f.CreateLine then
            for i=1,3 do
                local line=f:CreateLine(nil,"ARTWORK")
                line:SetColorTexture(1,.81,.43,1);line:SetThickness(i==3 and 4 or 5)
                f.lines[i]=line
            end
        end
        f.nameText=ui.label(f,79,5,252,23,15,"ecf4f7")
        f.text=ui.label(f,79,27,252,19,12,"f0c989")
        f.info=ui.label(f,79,47,252,19,12,"6ee0c6")
        f.labels={f.nameText,f.text,f.info,f.letter,f.badge.symbol}
        f:SetScript("OnDragStart",function(self)
            if popup and popup.anchor==self then popup:Hide() end
            if not J.opts().lock then self:StartMoving() end
        end)
        f:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing()
            local x,y=self:GetCenter();local u,v=UIParent:GetCenter()
            if x and u then J.opts().nx=x-u;J.opts().ny=y-v end
        end)
        f:SetScript("OnEnter",function()
            local c=J.player()
            local s,stale=N.activeStop(c)
            if stale or read(InCombatLockdown) then return end
            if GameTooltip and not (popup and popup.anchor==f) then
                GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
                local dest=c and c.fabPoint
                local here=not N.blocked() and N.here()
                GameTooltip:SetText(s and s.title or dest and dest.label or "Direction arrow",1,.85,.51)
                if dest then GameTooltip:AddLine("Destination • "..N.format(dest),.45,.9,.8,true) end
                if here then GameTooltip:AddLine("You • "..N.format(here),.82,.86,.93,true) end
                if s then
                    GameTooltip:AddLine(task(c,s),1,.85,.51,true)
                    GameTooltip:AddLine(s.why or s.stage,.72,.88,.96,true)
                    if s.nearby and s.nearby~="" then GameTooltip:AddLine(s.nearby,.45,.9,.8,true) end
                end
                if here and dest and here.map~=dest.map then
                    GameTooltip:AddLine("Travel to the destination zone first. The arrow resumes on that map.",.82,.82,.82,true)
                elseif dest and not here then
                    GameTooltip:AddLine("Directions resume outdoors with a usable position. Check your map and quest log.",.82,.82,.82,true)
                elseif f.arrival then
                    GameTooltip:AddLine("You are near the pin. Check the objective before moving on.",.82,.82,.82,true)
                elseif f.cell then
                    GameTooltip:AddLine("Turn until the arrow points up. Yards are straight-line distance, so follow safe terrain.",.82,.82,.82,true)
                elseif dest and here then
                    GameTooltip:AddLine("Compass letters use map north. Check the map for a path.",.82,.82,.82,true)
                end
                GameTooltip:AddLine(s and "Click to preview stops." or "Click to open the guide.",.82,.82,.82,true)
                GameTooltip:AddLine("Right-click for background opacity. Drag to move.",.45,.9,.8,true)
                GameTooltip:Show()
            end
        end)
        local function hideTooltip()
            if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,f) then GameTooltip:Hide() end
        end
        f:SetScript("OnLeave",hideTooltip)
        f:SetScript("OnHide",function()
            hideTooltip()
            if popup and popup.anchor==f then popup:Hide() end
        end)
        f:SetScript("OnClick",function(_,button)
            hideTooltip()
            if read(InCombatLockdown) then return end
            if button=="RightButton" then N.arrowSettings(f);return end
            if popup then popup:Hide() end
            local c=J.player()
            local step,stale=N.activeStop(c)
            if stale then return end
            if step then ns.QuestMap.showLevel(c)
            elseif c and c.guideWatch and ns.Guide then ns.Guide.open(c,c.guideWatch)
            else ns.VisitCharacter(ns.key,41,1) end
        end)
        elapsed=0
        f:SetScript("OnUpdate",function(self,dt)
            elapsed=elapsed+dt
            if elapsed<.15 then return end
            elapsed=0
            if read(InCombatLockdown) or not ns.Trap("Compass",paint) then self:Hide() end
        end)
    end
    function N.refresh()
        local c=J.player()
        if ns.MapPins and ns.MapPins.routeChanged then ns.MapPins.routeChanged(c) end
        if not c or read(InCombatLockdown) or not (c.fabPoint and J.setting("showCompass",true) or not c.fabPoint and J.opts().alwaysCoords) then
            if f then f:Hide() end
            return
        end
        if not f then make() end
        layout();f:Show();paint()
    end
    local e=CreateFrame("Frame")
    for _,k in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do pcall(e.RegisterEvent,e,k) end
    e:SetScript("OnEvent",function(_,k)
        if k=="PLAYER_REGEN_DISABLED" then
            if f then f:Hide() end
            if popup then popup:Hide() end
        else ns.Trap("Compass",N.refresh) end
    end)
end
