-- Live, click-through guidance. MapPins owns the timer and suspension rules.
-- Never ask the solver to preview a route while drawing. Only the published
-- first stop (or an explicitly followed waypoint) can direct the player.
local _,ns=...
local M,N,J,read=ns.MapPins,ns.Nav,ns.Journey,ns.Gear.read
local T={status="No destination"};ns.MinimapRoute=T
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
local root
local function number(v)
    return not (issecretvalue and issecretvalue(v)) and type(v)=="number" and v==v and math.abs(v)<1e8
end
local function valid(p)
    return type(p)=="table" and number(p.map) and p.map>=1 and p.map%1==0 and not p.floor and
        number(p.x) and p.x>=0 and p.x<=100 and number(p.y) and p.y>=0 and p.y<=100 and (p.x>0 or p.y>0)
end
local function same(a,b)
    return valid(a) and valid(b) and a.map==b.map and a.x==b.x and a.y==b.y
end
function T.enabled(c) return c and c.miniGuide~=false end
function T.wants(c)
    return T.enabled(c) and c==J.player() and valid(c.fabPoint)
end
function T.toggle(c)
    if not c or c~=J.player() then return end
    c.miniGuide=not T.enabled(c)
    M.refresh()
    if ns.Changed then ns.Changed() end
end
function T.hide(why)
    T.drawn=false;T.status=why or "No destination"
    if root then
        root:Hide()
        local r=ns.LevelRoute
        local s=r and r.current and r.current(J.player())
        if not (s and s.refreshing) then root.pin=nil;root.atPin=nil end
    end
end
-- Use the client radius whenever possible. Legacy six-step outdoor zoom
-- covers 1400/3 to 400/3 yards across. Never change the zoom to probe it.
local function radius(f,api)
    if api.GetViewRadius then
        local r=read(api.GetViewRadius)
        if number(r) and r>0 then return r end
        return
    end
    local z=read(f.GetZoom,f)
    if not number(z) or z%1~=0 or z<0 or z>5 then return end
    local count=read(f.GetZoomLevels,f)
    if count and count~=6 then return end
    if read(IsOutdoors)==true then return (7-z)*100/3 end
end
local function move(t,x,y)
    t:ClearAllPoints()
    t:SetPoint("CENTER",root,"CENTER",x,y)
end
local function plate(f,size,layer,r,g,b,a)
    local t=f:CreateTexture(nil,layer)
    t:SetSize(size,size);t:SetPoint("CENTER",f,"CENTER",0,0)
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function font(f,n)
    local t=f:CreateFontString(nil,"OVERLAY")
    t:SetFont(STANDARD_TEXT_FONT,n,"OUTLINE")
    t:SetPoint("CENTER",f,"CENTER",0,0)
    return t
end
local function make(f)
    root=CreateFrame("Frame","ForeverAccountBookMinimapRoute",f)
    root:SetAllPoints(f);root:EnableMouse(false)
    root:SetFrameLevel((read(f.GetFrameLevel,f) or 1)+20)
    root.dots={};root.markers={}
    for i=1,4 do
        local b=CreateFrame("Frame",nil,root)
        b:EnableMouse(false)
        local n=i==1 and 18 or 15
        b:SetSize(n,n)
        plate(b,n+2,"BACKGROUND",.02,.05,.09)
        if i==1 then plate(b,n,"BORDER",1,.78,.22) else plate(b,n,"BORDER",.23,.94,.88) end
        plate(b,n-4,"ARTWORK",.04,.11,.17)
        b.num=font(b,i==1 and 13 or 11)
        b.num:SetTextColor(1,1,1);b.num:SetText(i)
        root.markers[i]=b
    end
    root.arrow=root:CreateTexture(nil,"OVERLAY")
    root.arrow:SetSize(26,26)
    root.art=N.directionArt and N.directionArt(root.arrow)
    root.fallback=font(root,15)
    root.fallback:SetTextColor(1,.85,.34)
    root.here=font(root,12)
    root.here:SetTextColor(.45,1,.8);root.here:SetText("HERE")
    move(root.here,0,-20)
    root.action=font(root,11)
    root.action:SetTextColor(1,1,1);move(root.action,0,-34)
end
local function dot(x,y,primary)
    local n=root.used+1
    if n>48 then return end
    local t=root.dots[n]
    if not t then
        t=CreateFrame("Frame",nil,root)
        t:SetFrameLevel(root:GetFrameLevel()+1);t:EnableMouse(false)
        t:SetSize(5,5)
        t.back=plate(t,6,"BACKGROUND",.02,.04,.08,.92)
        t.core=plate(t,4,"ARTWORK",1,.83,.25)
        root.dots[n]=t
    end
    if t.primary~=primary then
        t.primary=primary
        if primary then
            t.back:SetSize(6,6);t.core:SetSize(4,4);t.core:SetColorTexture(1,.83,.25,1)
        else
            t.back:SetSize(5,5);t.core:SetSize(3,3);t.core:SetColorTexture(.3,.97,.91,.88)
        end
    end
    root.used=n;move(t,x,y);t:Show()
end
local function farFromPins(x,y,limit)
    for _,b in ipairs(root.markers) do
        if b.active and (x-b.cx)^2+(y-b.cy)^2<limit*limit then return false end
    end
    return true
end
local function trail(x,y,a,b,first)
    local dx,dy=a-x,b-y
    local len=sqrt(dx*dx+dy*dy)
    if len<1 then return end
    for k=first and 14 or 11,len-8,first and 7 or 8 do
        local u,v=x+dx*k/len,y+dy*k/len
        if u*u+v*v>=13*13 and farFromPins(u,v,11) and
            (not root.atPin or math.abs(u)>root.captionWidth or v>-11 or v<root.captionEdge) and
            (not root.ax or (u-root.ax)^2+(v-root.ay)^2>10*10) then dot(u,v,first) end
        if root.used>=48 then break end
    end
end
local fallback={"N","NE","E","SE","S","SW","W","NW"}
local function pointer(x,y,screen,north)
    root.ax=x;root.ay=y
    if root.art and not J.opts().stillCompass then
        local cell=N.heading(screen)+(J.opts().contrastCompass and 32 or 0)
        if root.cell~=cell then
            root.cell=cell
            local u,v=cell%8*32,floor(cell/8)*32
            root.arrow:SetTexCoord((u+.5)/256,(u+31.5)/256,(v+.5)/256,(v+31.5)/256)
        end
        move(root.arrow,x,y);root.arrow:Show()
    else
        root.fallback:SetText(fallback[floor(north*4/math.pi+.5)%8+1])
        move(root.fallback,x,y);root.fallback:Show()
    end
end
local function marker(i,x,y)
    local b=root.markers[i]
    b.cx=x;b.cy=y;b.active=true;move(b,x,y);b:Show()
end
local function draw(c)
    local pin=c.fabPoint
    local first,stale,plan=N.activeStop(c)
    if stale or first and not same(first.p,pin) then T.hide("Updating route");return end
    local f,api=Minimap,C_Minimap or {}
    if not f or not read(f.IsVisible,f) then T.hide("Minimap hidden");return end
    if read(UnitOnTaxi,"player") or read(UnitInVehicle,"player") then T.hide("In transit");return end
    local p=N.here()
    if not valid(p) then T.hide("Check map");return end
    if pin.map~=p.map then T.hide("Travel to "..N.zone(pin.map));return end
    -- A building or submap may have its own minimap ID, or no ID. In
    -- either case the player and the pin still share a zone coordinate
    -- system. Point along that bearing without projecting zone pins onto it.
    local aligned=not api.GetUiMapID or read(api.GetUiMapID)==p.map
    local w,h,rotation=read(f.GetWidth,f),read(f.GetHeight,f),M.miniFacing()
    if not number(w) or not number(h) or min(w,h)<84 or not number(rotation) then T.hide("Check minimap");return end
    local sx,sy,measured=N.vector({map=p.map,x=0,y=0},{map=p.map,x=100,y=100})
    if not number(sx) or not number(sy) or sx<=0 or sy<=0 then T.hide("Check map scale");return end
    local half=min(w,h)/2
    local yards=aligned and measured and math.abs(w-h)<3 and radius(f,api)
    local scale=yards and half/yards or 1
    local sn,cs=math.sin(rotation),math.cos(rotation)
    local function position(q)
        local east,north=(q.x-p.x)*sx/100,(p.y-q.y)*sy/100
        return (east*cs+north*sn)*scale,(north*cs-east*sn)*scale,sqrt(east*east+north*north)
    end
    local x,y,d=position(pin)
    local len=d*scale
    if not root then make(f) end
    local id,stage=first and first.id or c.guideWatch,first and first.stage
    local near=root.atPin and same(root.pin,pin) and root.quest==id and root.stage==stage
    local arrived=measured and d<=(near and 18 or 12)
    if not arrived and len<.001 then T.hide("Check map scale");return end
    root.pin=pin;root.quest=id;root.stage=stage;root.atPin=arrived;root.used=0
    root.arrow:Hide();root.fallback:Hide();root.here:Hide();root.action:Hide();root.ax=nil;root.ay=nil
    for _,b in ipairs(root.markers) do b.active=false;b:Hide() end
    local edge=half-16
    local inside=yards and len<=edge
    if arrived then
        T.status="At destination";root.here:Show()
        -- Leave the player arrow clear. Add the current task only where
        -- both text lines fit, and keep later legs out of the caption.
        local verb=first and half>=60 and N.arrivalVerb(c,first)
        root.captionWidth=verb and 34 or 22
        root.captionEdge=verb and -43 or -29
        if verb then
            if verb~=root.verb then root.verb=verb;root.action:SetText(verb) end
            root.action:Show()
        end
        for i=0,2 do dot(15*math.cos(i*math.pi/2),15*math.sin(i*math.pi/2),false) end
    elseif not inside or len<21 then
        -- A rim arrow indicates direction only. Never clamp a numbered
        -- destination to the border and imply it is actually within range.
        local reach=inside and 25 or edge
        x=x/len*reach;y=y/len*reach
        pointer(x,y,math.atan2(x,y),math.atan2(x,y)-rotation)
        trail(0,0,x,y,true)
        T.status=inside and "Close to pin" or yards and "Follow rim arrow" or "Bearing only"
    else
        marker(1,x,y)
        if len>=47 then
            pointer(x*24/len,y*24/len,math.atan2(x,y),math.atan2(x,y)-rotation)
        elseif len+23<=edge then
            pointer(x*(len+23)/len,y*(len+23)/len,math.atan2(x,y),math.atan2(x,y)-rotation)
        end
        trail(0,0,x,y,true)
        T.status="Follow gold to 1"
    end
    if plan and inside and (arrived or len>=21) then
        -- Only show contiguous, visible legs. Never join across an unseen
        -- zone boundary, an out-of-range stop or a missing waypoint.
        for i=2,min(4,#plan.steps) do
            local step=plan.steps[i]
            local q=step.p
            if step.forecast or step.preview or not valid(q) or q.map~=p.map then break end
            local a,b,dist=position(q)
            if dist*scale>edge then break end
            if dist*scale>=20 and farFromPins(a,b,22) and
                (not root.ax or (a-root.ax)^2+(b-root.ay)^2>23*23) and
                (not arrived or math.abs(a)>root.captionWidth+10 or b>0 or b<root.captionEdge-10) then
                marker(i,a,b);trail(x,y,a,b,false)
                x,y=a,b
            elseif not farFromPins(a,b,11) then
                -- Multiple tasks at one pin. Keep the next segment anchored
                -- to the visible marker rather than an invisible waypoint.
            else break end
        end
    end
    for i=root.used+1,#root.dots do root.dots[i]:Hide() end
    T.drawn=true;root:Show()
end
function T.update(c)
    if not T.wants(c) then T.hide();return end
    if not ns.Trap("Minimap guidance",draw,c) then T.hide("Check minimap") end
end
