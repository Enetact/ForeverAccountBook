-- Character-local, opt-in overlays. These frames never handle input on Blizzard maps.
local _,ns=...
local J,N,P=ns.Journey,ns.Nav,ns.Planner
local read=ns.Gear.read
local M={};ns.MapPins=M
local modes={"Both","World","Mini","Off"}
local kinds={"All","Herb","Ore","Fishing","Skinning","Treasure","Landmark"}
local sizes={14,18,22}
local layers={
    {key="compass",title="Compass",mark="+",hint="Current AccountBook destination",rgb={1,.82,.32},icon=134269},
    {key="circuit",title="Quest circuit",mark="#",hint="Numbered stops on the planned circuit",rgb={.44,1,.83},icon=134400},
    {key="entrance",title="Entrances",mark="D",hint="Outdoor approaches to dungeons and raids",rgb={.93,.69,1},icon=133739},
    {key="places",title="Saved places",mark="S",hint="Locations saved in your compass",rgb={.55,.81,1},icon=134344},
    {key="gather",title="Gathering",mark="G",hint="Only this character’s manual field notes",rgb={.73,1,.41},icon=134206},
    {key="farm",title="Farm landmarks",mark="F",hint="Approximate outdoor reference points",rgb={1,.63,.42},icon=134566},
    {key="trail",title="Trail stops",mark="T",hint="Selected custom trail, numbered in your order",rgb={.45,.89,1},icon=134269},
    {key="quests",title="Quest log",mark="Q",hint="Q objective, ? turn-in, W live waypoint",rgb={1,.91,.52},icon=134332}
}
local function isVisible(x) return not (issecretvalue and issecretvalue(x)) end
local function number(x) return isVisible(x) and type(x)=="number" and x==x and math.abs(x)<1e9 end
local function size(x) return number(x) and x>0 end
local function mapID(x) return size(x) and x<=100000 and x==math.floor(x) end
local function valid(p)
    return isVisible(p) and type(p)=="table" and mapID(p.map) and number(p.x) and p.x>=0 and p.x<=100
        and number(p.y) and p.y>=0 and p.y<=100 and (p.x~=0 or p.y~=0)
end
local function list(t) return type(t)=="table" and t or {} end
local function option(values,selected,default)
    for _,x in ipairs(values) do if x==selected then return x end end
    return default
end
local function settings(c)
    local a=list(c and c.mapLayers)
    local o={world=a.world==true,mini=a.mini==true,allLevels=a.allLevels==true,
        kind=option(kinds,a.kind,"All"),size=option(sizes,a.size,18)}
    for i,l in ipairs(layers) do o[l.key]=option(modes,a[l.key],i<=3 and "Both" or "Off") end
    return o
end
local function paused()
    if InCombatLockdown then
        local ok,v=pcall(InCombatLockdown)
        if not ok or not isVisible(v) or v then return "Combat or restricted" end
    end
    if IsInInstance then
        local ok,inside,kind=pcall(IsInInstance)
        if not ok or not isVisible(inside) or not isVisible(kind) or inside or kind and kind~="none" then
            return "Instance or restricted"
        end
    end
end
local function eligible(c,o,v)
    if v.side and c.faction~=v.side then return false end
    if o.allLevels or not c.level then return true end
    return c.level>=(v.min or v.lo or 1) and c.level<=(v.max or v.hi or 60)
end

-- Resolve only logged quests. No reward ranking or scan through the quest library.
local function questPoint(ctx,id,batch)
    local Q=ns.Guide
    local a=ctx and ctx.live[id]
    if not a then return end
    local q=Q.quest(ctx,id)
    local p,step=read(Q.destination,ctx,q,batch)
    if not valid(p) then return end
    local token=step=="Live waypoint" and "W" or step=="Turn in" and "?" or "Q"
    local label=(p.legacy and "Classic hint  •  " or "")..step.."  •  "..(a.title or q.name)
    return p,label,token
end
local function questPins(c,add)
    if c~=J.player() or not ns.Guide or not c.active or #c.active==0 then return end
    local ctx=read(ns.Guide.context,c)
    if not ctx then return end
    local seen,batch={},{}
    for _,a in ipairs(c.active) do
        local id=a.id
        if size(id) and not seen[id] then
            seen[id]=true
            local p,label,token=questPoint(ctx,id,batch)
            if p then add(8,p,label,token,id) end
        end
    end
end

-- One shared snapshot for both surfaces. Keep only light references to a circuit.
local cache
local function snapshot(c,o,isolated)
    local now=read(GetTime) or read(GetServerTime) or read(time) or 0
    local old=cache
    if not isolated and old and old.c==c and old.opts==c.mapLayers and old.dest==c.fabPoint and (old.live==c.active or now-old.at<1) and
        old.level==c.level and now>=old.at and now-old.at<4 then return old end
    local t={c=c,opts=c.mapLayers,dest=c.fabPoint,live=c.active,level=c.level,at=now,maps={},n=0}
    local function add(i,p,label,token,link)
        local layer=layers[i]
        local target=o[layer.key]
        if target=="Off" or not valid(p) or t.n>=(isolated and 768 or 448) then return end
        local a=t.maps[p.map] or {}
        t.maps[p.map]=a;t.n=t.n+1
        a[#a+1]={map=p.map,x=p.x,y=p.y,label=label or p.label or layer.title,
            token=token or layer.mark,layer=layer,link=link,target=target}
    end
    add(1,c.fabPoint)
    if o.trail~="Off" and ns.Trails then
        for i,p in ipairs(ns.Trails.points(c)) do add(7,p,p.label,"T"..i,i) end
    end
    if o.circuit~="Off" and ns.Circuits and not paused() then
        local path=ns.Circuits.points(c)
        for i=1,math.min(24,#path) do
            local p=path[i]
            add(2,p,p.label or p.name,tostring(p.number or i),{action=p.action,questKey=p.questKey})
        end
    end
    -- Activity map builds its own quest and reward entries. Do not duplicate them.
    if not isolated and o.quests~="Off" then questPins(c,add) end
    if o.entrance~="Off" and ns.MapData then
        for _,d in ipairs(ns.LootData or {}) do
            local ref=ns.MapData.instances[d.name]
            if ref and eligible(c,o,d) then
                add(3,{map=ref.zone,x=d.x,y=d.y},d.name,nil,d)
            end
        end
    end
    if o.places~="Off" then
        local places=list(c.places)
        for i=1,math.min(60,#places) do add(4,places[i]) end
    end
    if o.gather~="Off" then
        -- Gathering journal sharing is separate. No alt positions on the native maps.
        local notes=list(c.fieldSpots)
        for i=1,math.min(250,#notes) do
            local p=notes[i]
            if valid(p) and (o.kind=="All" or p.kind==o.kind) then add(5,p) end
        end
    end
    if o.farm~="Off" and ns.Farming then
        for _,r in ipairs(ns.Farming.routes or {}) do
            if mapID(r.map) and eligible(c,o,r) then
                for _,p in ipairs(r.points or {}) do
                    add(6,{map=r.map,x=p[1],y=p[2]},(p[3] or r.zone).."  •  "..r.title,nil,r.key)
                end
            end
        end
    end
    if not isolated then cache=t end
    return t
end
-- Dashboard previews have independent filters and never change native map layers.
function M.outdoors() return not paused() end
function M.catalog(c,allLevels)
    local o={allLevels=allLevels,kind="All"}
    for _,l in ipairs(layers) do o[l.key]="Preview" end
    local reason=paused()
    return snapshot(c,o,true).maps,not reason
end
local world={pool={},n=0,status="Off",cap=48}
local mini={pool={},n=0,status="Off",cap=12}
-- An explicitly selected quest can be previewed without changing saved layers.
-- Keep it outside the snapshot so it cannot reach the minimap or Points.
local selection
local highlight={rgb={1,.77,.08}}
local function clear(v,reason)
    for i=1,math.max(v.n,v.used or 0) do v.pool[i]:Hide() end
    v.used=0
    v.status=reason;v.n=0;v.key=nil;v.map=nil;v.data=nil;v.selected=nil
end
local function frame(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:Hide();f:SetSize(1,1);f:EnableMouse(false)
    local level=read(parent.GetFrameLevel,parent)
    if number(level) and f.SetFrameLevel then f:SetFrameLevel(level+5) end
    -- Counter-scale the glyph, keeping the anchor in the parent canvas coordinate system.
    local pin=CreateFrame("Frame",nil,f)
    f.glyph=pin
    pin:SetPoint("CENTER",f,"CENTER",0,0);pin:EnableMouse(false)
    local rim=pin:CreateTexture(nil,"BACKGROUND")
    rim:SetAllPoints(pin);rim:SetColorTexture(.015,.055,.085,.97)
    local color=pin:CreateTexture(nil,"ARTWORK")
    color:SetPoint("TOPLEFT",pin,"TOPLEFT",1,-1)
    color:SetPoint("BOTTOMRIGHT",pin,"BOTTOMRIGHT",-1,1)
    f.color=color
    local text=pin:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("CENTER",pin,"CENTER",0,0);text:SetTextColor(.035,.085,.13)
    f.text=text
    return f
end
local function put(v,parent,p,x,y,n,scale,anchor)
    for i=1,v.used do
        local a=v.pool[i]
        if math.abs(a.px-x)*scale<n+1 and math.abs(a.py-y)*scale<n+1 then return end
    end
    local i=v.used+1
    local f=v.pool[i]
    if not f then f=frame(parent);v.pool[i]=f end
    v.used=i
    if f.parent~=parent then
        if f.parent then f:SetParent(parent) end
        f.parent=parent;f.px=nil
    end
    if f.px~=x or f.py~=y then
        f:ClearAllPoints();f:SetPoint("CENTER",parent,anchor,x,y)
        f.px=x;f.py=y
    end
    if f.zoom~=scale then f.glyph:SetScale(1/scale);f.zoom=scale end
    local chars=#p.token
    if f.diameter~=n or f.chars~=chars then
        f.glyph:SetSize(n,n);f.diameter=n;f.chars=chars
        local ratio=chars>=3 and .46 or .64
        if STANDARD_TEXT_FONT then f.text:SetFont(STANDARD_TEXT_FONT,math.max(chars>=3 and 8 or 9,math.floor(n*ratio)),"") end
    end
    if f.layer~=p.layer then
        local a=p.layer.rgb
        f.color:SetColorTexture(a[1],a[2],a[3],1);f.layer=p.layer
    end
    if f.token~=p.token then f.text:SetText(p.token);f.token=p.token end
    f:Show()
end
local function finish(v,map,key,points)
    for i=v.used+1,v.n do v.pool[i]:Hide() end
    v.n=v.used;v.map=map;v.key=key;v.data=points
    v.status=v.n>0 and (v.n.." drawn") or "No visible points"
end
local function visibleMap()
    local f=WorldMapFrame
    if f and read(f.IsVisible,f) then
        local m=read(f.GetMapID,f)
        if mapID(m) then return m end
    end
end
local function viewport(map)
    local rect=read(map.GetViewRect,map)
    if type(rect)=="table" then
        local x1,x2=read(rect.GetLeft,rect),read(rect.GetRight,rect)
        local y1,y2=read(rect.GetTop,rect),read(rect.GetBottom,rect)
        if number(x1) and number(x2) and number(y1) and number(y2) and x1~=x2 and y1~=y2 then
            return math.min(x1,x2)*100,math.max(x1,x2)*100,math.min(y1,y2)*100,math.max(y1,y2)*100
        end
    end
    return 0,100,0,100
end
local function drawWorld(c,o)
    local m=visibleMap()
    if not m then clear(world,"Open world map");return end
    local f=WorldMapFrame
    local canvas=read(f.GetCanvas,f)
    local w=canvas and read(canvas.GetWidth,canvas)
    local h=canvas and read(canvas.GetHeight,canvas)
    local zoom=read(f.GetCanvasScale,f)
    if not size(w) or not size(h) or not size(zoom) or zoom<.01 or zoom>100 then
        clear(world,"Canvas unavailable");return
    end
    local points=o.world and snapshot(c,o)
    local left,right,top,bottom=viewport(f)
    local key=table.concat({m,w,h,zoom,o.size,left,right,top,bottom},"/")
    if world.key==key and world.data==points and world.canvas==canvas and world.selected==selection then return end
    world.canvas=canvas;world.used=0
    if selection and selection.point.map==m then
        local p=selection.point
        put(world,canvas,selection,w*p.x/100,-h*p.y/100,o.size,zoom,"TOPLEFT")
    end
    world.selected=world.used==1 and selection or nil
    for _,p in ipairs(points and points.maps[m] or {}) do
        if p.target~="Mini" and p.x>=left and p.x<=right and p.y>=top and p.y<=bottom then
            put(world,canvas,p,w*p.x/100,-h*p.y/100,o.size,zoom,"TOPLEFT")
            if world.used>=world.cap then break end
        end
    end
    finish(world,m,key,points)
end
local function facing()
    local api=C_Minimap or {}
    if api.IsRotateMinimapIgnored then
        local ignored=read(api.IsRotateMinimapIgnored)
        if ignored==true then return 0 elseif ignored~=false then return end
    end
    local rotate=read(C_CVar and C_CVar.GetCVarBool or GetCVarBool,"rotateMinimap")
    if rotate==nil then
        local raw=read(C_CVar and C_CVar.GetCVar or GetCVar,"rotateMinimap")
        if raw=="0" then rotate=false elseif raw=="1" then rotate=true end
    end
    if rotate==false then return 0 end
    if rotate==true then
        local angle=read(GetPlayerFacing)
        if number(angle) and angle>=0 and angle<=math.pi*2+.001 then return angle end
    end
end
local function drawMini(c,o)
    local f,api=Minimap,C_Minimap or {}
    if not f or not read(f.IsVisible,f) then clear(mini,"Minimap hidden");return end
    local p=N.here()
    local map=read(api.GetUiMapID)
    if not valid(p) or not mapID(map) or map~=p.map then clear(mini,"Position unavailable");return end
    local w,h=read(f.GetWidth,f),read(f.GetHeight,f)
    local radius=read(api.GetViewRadius)
    if not size(w) or not size(h) or not size(radius) or math.abs(w-h)>2 then
        clear(mini,"Scale unavailable");return
    end
    local angle=facing()
    if not angle then clear(mini,"Rotation unavailable");return end
    local sx,sy,measured=N.vector({map=map,x=0,y=0},{map=map,x=100,y=100})
    if not measured or not size(sx) or not size(sy) then clear(mini,"Map scale unknown");return end
    local points=snapshot(c,o)
    local key=table.concat({map,p.x,p.y,w,h,radius,sx,sy,angle,o.size},"/")
    if mini.key==key and mini.data==points and mini.canvas==f then return end
    mini.canvas=f;mini.used=0
    local n=o.size-2
    local r=math.min(w,h)/2
    local pixel=r/radius
    local sin,cos=math.sin(angle),math.cos(angle)
    for _,v in ipairs(points.maps[map] or {}) do
        if v.target~="World" then
            local east=(v.x-p.x)*sx*pixel/100
            local north=(p.y-v.y)*sy*pixel/100
            local len=east*east+north*north
            -- Leave the player arrow clear. Keep every corner inside a circular mask.
            if len>(n*.75+4)^2 and r>n and len<(r-n*.72-2)^2 then
                put(mini,f,v,east*cos+north*sin,north*cos-east*sin,n,1,"CENTER")
                if mini.used>=mini.cap then break end
            end
        end
    end
    finish(mini,map,key,points)
end

-- The update callback is idle until a map layer or temporary preview is active.
local driver=CreateFrame and CreateFrame("Frame")
local elapsed=0
local poiPending=false
local function stop(reason)
    poiPending=false
    selection=nil
    if driver then driver:SetScript("OnUpdate",nil) end
    clear(world,reason);clear(mini,reason)
end
local function tryDraw(v,fn,c,o)
    if v.failed then return end
    local ok=pcall(fn,c,o)
    if not ok then
        clear(v,"Client rejected overlay")
        v.failed=true
    end
end
local function update()
    local c=J.player()
    local o=settings(c)
    local issue=paused()
    if issue then stop(issue);return end
    if selection and (selection.c~=c or selection.point.map~=visibleMap()) then selection=nil end
    if not o.world and not o.mini and not selection then stop("Off");return end
    if o.world or selection then
        tryDraw(world,drawWorld,c,o)
        if selection and world.selected~=selection then
            selection=nil
            if not o.world and not o.mini then stop(world.status);return end
        end
    else clear(world,"Off") end
    if o.mini then tryDraw(mini,drawMini,c,o) else clear(mini,"Off") end
end
local function tick(_,dt)
    elapsed=elapsed+dt
    if elapsed<.2 then return end
    elapsed=0
    if poiPending then
        poiPending=false
        if selection and ns.QuestMap then read(ns.QuestMap.refresh,J.player()) end
    end
    update()
end
function M.refresh()
    cache=nil;elapsed=0;world.failed=nil;mini.failed=nil
    local o=settings(J.player())
    if not o.world and not o.mini and not selection then stop("Off");return end
    if not driver then stop("UI unavailable");return end
    driver:SetScript("OnUpdate",tick)
    update()
end
function M.previewQuest(c,p)
    if not c or c~=J.player() then return false,"Choose Current to preview a quest." end
    if not driver then return false,"Map display unavailable." end
    if p==nil then
        if selection then selection=nil;update() end
        return true
    end
    selection=nil
    local reason=paused()
    if not reason then
        if not valid(p) then reason="No reliable quest coordinates."
        elseif visibleMap()~=p.map then reason="Open the quest's zone on the World Map." end
    end
    if reason then update();return false,reason end
    selection={c=c,point=N.copy(p),token="!",layer=highlight}
    world.failed=nil
    driver:SetScript("OnUpdate",tick)
    update()
    if not selection then return false,"World map canvas unavailable." end
    return true
end
function M.previewing(c)
    if selection and (selection.c~=J.player() or paused() or selection.point.map~=visibleMap()) then
        update()
    end
    return selection and selection.c==c and selection.point or nil
end
function M.enableQuests(c)
    if not c or c~=J.player() then return false,"Choose Current to show quest pins." end
    if paused() then return false,"Show quest pins outdoors after combat." end
    local o=settings(c)
    o.world=true
    o.quests=(o.quests=="Both" or o.quests=="Mini") and "Both" or "World"
    c.mapLayers=o
    M.refresh()
    return true
end
function M.disableQuests(c)
    if not c or c~=J.player() then return false,"Choose Current to hide quest pins." end
    local o=settings(c)
    o.quests="Off"
    c.mapLayers=o
    M.refresh()
    return true
end
if driver then
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD",
        "ZONE_CHANGED_NEW_AREA","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT","QUEST_POI_UPDATE"}) do
        pcall(driver.RegisterEvent,driver,event)
    end
    driver:SetScript("OnEvent",function(_,event)
        if event=="QUEST_POI_UPDATE" then
            -- Coalesce bursts without scanning the character or starting an idle driver.
            if selection then poiPending=true end
        elseif event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then cache=nil;stop("Loading")
        elseif event=="PLAYER_REGEN_DISABLED" then stop("Combat")
        else M.refresh() end
    end)
end

local function preview(c,o)
    if not c or paused() then return {} end
    local map=c==J.player() and visibleMap()
    if not map then
        local here=c==J.player() and N.here()
        map=valid(here) and here.map or valid(c.fabPoint) and c.fabPoint.map
    end
    local data=snapshot(c,o)
    if not map then
        local n=0
        for k,bucket in pairs(data.maps) do
            if #bucket>n or #bucket==n and k<map then map=k;n=#bucket end
        end
    end
    return data.maps[map] or {},map
end
function M.summary(c)
    local o=settings(c)
    local a,map=preview(c,o)
    return {world=o.world,mini=o.mini,quests=o.quests,points=#a,zone=map and N.zone(map) or nil,
        worldDrawn=c==J.player() and world.n or 0,miniDrawn=c==J.player() and mini.n or 0}
end
local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 134269}
end
local function change(c,key,values)
    return function(mouse)
        local o=settings(c)
        if values then
            for i,v in ipairs(values) do
                if v==o[key] then
                    local by=mouse=="RightButton" and -1 or 1
                    o[key]=values[(i-1+by)%#values+1]
                    break
                end
            end
        else o[key]=not o[key] end
        c.mapLayers=o
        if c==J.player() then M.refresh() end
    end
end
local function toggle(v) return v and "On" or "Off" end
local function display(c,o)
    local showing=o.world and (o.quests=="World" or o.quests=="Both")
    return {
        row("World map","Click-through markers on the open zone map.","Character",toggle(o.world),change(c,"world")),
        row("Minimap","Nearby points only. Requires position, orientation and measured scale.","Character",toggle(o.mini),change(c,"mini")),
        row("Marker size","Cycle small, medium and large markers. Right-click to reverse.","Both maps",o.size,change(c,"size",sizes)),
        row("Level filter","Limit approaches and farm landmarks to your planning range.","Levels",o.allLevels and "All" or "Level fit",change(c,"allLevels"),133739),
        row("Gathering filter","Show only your manual marks of the chosen type.","Field notes",o.kind,change(c,"kind",kinds),134206),
        row("Refresh markers","Rebuild this character’s points and recheck the client.","Local","Refresh",function()
            cache=nil
            if c==J.player() then M.refresh() end
        end),
        row("Hide both overlays","Keep your layer choices and saved locations.","Character","Hide",function()
            local current=settings(c);current.world=false;current.mini=false;c.mapLayers=current
            if c==J.player() then selection=nil;M.refresh() end
        end),
        row(showing and "Hide quest log pins" or "Show quest log pins",
            showing and "Turn off the Quest log layer on both maps." or "Enable World map and Quest log. Keep your minimap choices.",
            "Current",showing and "Hide" or "Enable",function()
            local toggleQuests=showing and M.disableQuests or M.enableQuests
            local ok,why=toggleQuests(c)
            P.message=ok and (showing and "Quest log pins hidden." or "Quest pins on. Open the world map or review Points.") or why
        end,134332)
    },"Each character opts in separately. Overlays pause during combat and instances."
end
local function filters(c,o)
    local a={}
    for _,l in ipairs(layers) do
        local r=row(l.title,l.hint,"Marker  "..l.mark,o[l.key],change(c,l.key,modes),l.icon)
        r.extra=l.hint..".\nClick to cycle Both, World, Mini and Off. Right-click to reverse.\nEnable the map itself in Display."
        a[#a+1]=r
    end
    return a,"Choose a surface for each layer. Turn on the world map or minimap under Display."
end
local function inspect(c,p,mouse)
    local k=p.layer.key
    if k=="quests" then
        if c~=J.player() or paused() then P.message="Choose Current outdoors after combat.";return end
        if mouse=="RightButton" then ns.Guide.open(c,p.link);return end
        -- A turn-in, a completed objective or abandoning a quest can stale an open row.
        local fresh,label,token=questPoint(read(ns.Guide.context,c),p.link)
        if not fresh or fresh.map~=p.map or fresh.x~=p.x or fresh.y~=p.y or token~=p.token then
            P.message="Quest changed. Review the updated points."
        else
            local ok,why=N.set(c,{map=p.map,x=p.x,y=p.y,label=label},p.link)
            if not ok then P.message=why end
        end
        M.refresh()
        return
    end
    if k=="trail" then
        if mouse=="RightButton" or c~=J.player() then ns.Navigate(106,1)
        else
            local current=ns.Trails.points(c)[p.link]
            if current and current.map==p.map and current.x==p.x and current.y==p.y and current.label==p.label then
                ns.Trails.follow(c,p.link)
            else P.message="Trail changed. Choose a stop again." end
        end
        return
    end
    if k=="compass" then ns.Navigate(41,1);return end
    if k=="circuit" and p.link.action then p.link.action(mouse);return end
    if mouse=="RightButton" or c~=J.player() then
        if k=="entrance" then ns.DungeonMap.open(c,p.link)
        elseif k=="farm" then ns.Farming.review(c,p.link)
        elseif k=="gather" then ns.Navigate(57,2)
        elseif k=="places" then ns.Navigate(41,2)
        else ns.Navigate(87,2) end
        return
    end
    local ok,why=N.set(c,p)
    if ok then M.refresh() else P.message=why end
end
local function points(c,o)
    local a,map=preview(c,o)
    local out={}
    for _,p in ipairs(a) do
        local r=row(p.label,string.format("%s   •   %.1f, %.1f",p.layer.title,p.x,p.y),
            "Marker  "..p.token,p.target,function(mouse) inspect(c,p,mouse) end,p.layer.icon)
        r.loc=p
        if p.layer.key=="quests" then r.questKey=p.link;r.keywords="Quest #"..p.link end
        r.extra=N.format(p).."\n"..p.layer.hint..".\n"..(c==J.player() and
            "Click for directions or compass details. Right-click to inspect." or "Click to inspect this character’s record.")
        out[#out+1]=r
    end
    local reason=paused()
    return out,(map and N.zone(map) or "Preview").."  •  Available points before crowding, range and display limits.",
        reason or "No points on this map. Review Layers or save a location."
end
local function status(c,o)
    local s=M.summary(c)
    local current=c==J.player()
    local function state(v,enabled)
        if not enabled then return "Off" end
        if not current then return "Log in" end
        return paused() or v.status
    end
    return {
        row("World map",world.map and current and N.zone(world.map) or "Open a supported zone map.",world.cap.." maximum",state(world,o.world)),
        row("Minimap","Requires the same UI map as your character. Leaves the player arrow clear.",mini.cap.." maximum",state(mini,o.mini)),
        row("Available points",s.zone or "No preview map","Before limits",s.points,function() ns.Navigate(91,3) end),
        row("Visibility","Your character’s pins only. Nearby markers can overlap.","Privacy","Local only"),
        row("Fallback map","Open AccountBook’s zone map with its independent controls.","Guide","Zone map",function() ns.Navigate(48,4) end)
    },"Pin counts reflect markers drawn on the canvas. The visible area can be smaller after zooming."
end
function M.rows(c,m)
    if not c then return {},"Choose a character.","No character selected." end
    local o=settings(c)
    if m==2 then return filters(c,o)
    elseif m==3 then return points(c,o)
    elseif m==4 then return status(c,o) end
    return display(c,o)
end
