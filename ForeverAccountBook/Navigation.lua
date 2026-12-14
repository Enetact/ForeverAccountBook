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
function N.set(c,p,questID)
    if not c or c~=J.player() then return nil,"Choose Current to navigate." end
    if read(InCombatLockdown) then return nil,"Set a destination after combat." end
    local dest=copy(p)
    if not dest then return nil,"No reliable coordinates for this step." end
    c.fabPoint=dest;c.guideWatch=questID
    if N.refresh then N.refresh() end
    P.message="Following  •  "..N.format(dest)
    return true
end
function N.clear(c)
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
function N.rows(c,mode)
    local list={}
    local here=c==J.player() and N.here()
    local p=c.fabPoint
    if mode==1 then
        local a,d,b=N.bearing(here,p,read(GetPlayerFacing))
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
        toggle("showCompass","Direction arrow","Show the floating compass when you have a destination.",true)
        toggle("alwaysCoords","Always show coordinates","Keep a small position readout even without a destination.",false)
        toggle("smallCompass","Compact compass","Use a smaller floating tracker.",false)
        list[#list+1]=row("Restore position","Return the compass to the top of your screen.","Move","Reset",function()
            J.opts().nx=nil;J.opts().ny=nil
            if N.refresh then N.refresh() end
        end)
        list[#list+1]=row("How to read it","Straight-line direction only. Roads, floors, transport and blocked paths can differ.","Arrival","12 yards")
        list[#list+1]=row("Unavailable positions","Combat, instances and map restrictions can hide the direction. A compass letter is absolute.","North","N")
    end
    return list,"Click the floating compass to reopen the guide. Drag to reposition."
end
-- A line-drawn, rotating chevron and a stable text fallback on older clients.
function N.install(ui)
    local f,elapsed
    local function layout()
        local o=J.opts()
        f:ClearAllPoints()
        if o.nx and o.ny then f:SetPoint("CENTER",UIParent,"CENTER",o.nx,o.ny)
        else f:SetPoint("TOP",UIParent,"TOP",0,-142) end
        f:SetScale(o.smallCompass and .82 or 1)
    end
    local function paint()
        local c=J.player()
        local p=c and c.fabPoint
        local here=N.here()
        local a,d,dir=N.bearing(here,p,read(GetPlayerFacing))
        if not p then a=nil;dir="XY" elseif not here then dir="--" end
        local arrived=dir=="Arrived"
        local shade=arrived and "6ee0c6" or "f0c989"
        ui.color(f.rail,shade)
        f.nameText:SetText(p and p.label or (here and N.zone(here.map) or "Position unavailable"))
        local current=here and string.format("%.1f, %.1f",here.x,here.y) or "Waiting for position"
        f.text:SetText(p and N.format(p) or current)
        f.info:SetText(p and ((d and string.format("%.0f yd   ",d) or "")..dir.."   •   "..current) or (here and "Map "..here.map.."   •   Click for guide" or "Open world only"))
        for _,line in ipairs(f.lines) do line:Hide() end
        if a and #f.lines>0 then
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
            f.letter:SetText(arrived and "OK" or (#dir<=3 and dir or dir:find("approx",1,true) and dir:match("^%u+") or "MAP"))
            f.letter:Show()
        end
    end
    local function make()
        f=CreateFrame("Button","ForeverAccountBookCompass",UIParent)
        f:SetSize(342,74);f:SetFrameStrata("MEDIUM");f:SetClampedToScreen(true)
        f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        ui.box(f,0,0,342,74,"091521");f.rail=ui.box(f,0,0,342,2,"f0c989")
        f.dial=CreateFrame("Frame",nil,f)
        f.dial:SetPoint("TOPLEFT",f,"TOPLEFT",8,-9);f.dial:SetSize(56,56)
        ui.box(f,8,9,56,56,"173547")
        f.letter=ui.label(f,8,9,56,56,16,"6ee0c6","","CENTER")
        f.lines={}
        if f.CreateLine then
            for i=1,3 do
                local line=f:CreateLine(nil,"ARTWORK")
                line:SetColorTexture(1,.81,.43,1);line:SetThickness(i==3 and 4 or 5)
                f.lines[i]=line
            end
        end
        f.nameText=ui.label(f,74,5,257,23,15,"ecf4f7")
        f.text=ui.label(f,74,27,257,19,12,"f0c989")
        f.info=ui.label(f,74,47,257,19,11,"6ee0c6")
        f:SetScript("OnDragStart",function(self) if not J.opts().lock then self:StartMoving() end end)
        f:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing()
            local x,y=self:GetCenter();local u,v=UIParent:GetCenter()
            if x and u then J.opts().nx=x-u;J.opts().ny=y-v end
        end)
        f:SetScript("OnClick",function()
            local c=J.player()
            if c and c.guideWatch and ns.Guide then ns.Guide.open(c,c.guideWatch)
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
        if not c or read(InCombatLockdown) or not (c.fabPoint and J.setting("showCompass",true) or not c.fabPoint and J.opts().alwaysCoords) then
            if f then f:Hide() end
            return
        end
        if not f then make() end
        layout();paint();f:Show()
    end
    local e=CreateFrame("Frame")
    for _,k in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do pcall(e.RegisterEvent,e,k) end
    e:SetScript("OnEvent",function(_,k)
        if k=="PLAYER_REGEN_DISABLED" then if f then f:Hide() end else ns.Trap("Compass",N.refresh) end
    end)
end
