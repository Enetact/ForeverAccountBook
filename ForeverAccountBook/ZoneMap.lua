-- Display native map tiles from the installed client. Grid remains usable without map art.
local _,ns=...
local Q,N,G,J,P=ns.Guide,ns.Nav,ns.Gear,ns.Journey,ns.Planner
local read=G.read
local M={focus={}}
ns.ZoneMap=M
local w,h=486,324
local function coord(p)
    return string.format("%.1f, %.1f",p.x,p.y)
end
local function safe(x) return not (issecretvalue and issecretvalue(x)) end
local function size(x) return safe(x) and type(x)=="number" and x>0 and x<100000 end
local function art(view,id)
    local api=C_Map or {}
    local token=read(api.GetMapArtID,id)
    if view.map==id and view.token==token and view.drawn then return true end
    view.map=id;view.token=token;view.drawn=false
    for _,t in ipairs(view.tiles) do t:Hide() end
    if not id then return end
    local layers=read(api.GetMapArtLayers,id)
    if type(layers)~="table" or not safe(layers[1]) then return end
    local layer=layers[1]
    if type(layer)~="table" then return end
    local lw,lh,tw,th=layer.layerWidth,layer.layerHeight,layer.tileWidth,layer.tileHeight
    if not size(lw) or not size(lh) or not size(tw) or not size(th) then return end
    local cols,rows=math.ceil(lw/tw),math.ceil(lh/th)
    if cols*rows>48 then return end
    local files=read(api.GetMapArtLayerTextures,id,1)
    if type(files)~="table" or #files<cols*rows then return end
    for i=1,cols*rows do if not safe(files[i]) or type(files[i])~="number" or files[i]<=0 then return end end
    for i=1,cols*rows do
        local x,y=(i-1)%cols*tw,math.floor((i-1)/cols)*th
        local width,height=math.min(tw,lw-x),math.min(th,lh-y)
        local t=view.tiles[i] or view.surface:CreateTexture(nil,"BORDER")
        view.tiles[i]=t;t:ClearAllPoints()
        t:SetPoint("TOPLEFT",view.surface,"TOPLEFT",x*w/lw,-y*h/lh)
        t:SetSize(width*w/lw,height*h/lh);t:SetTexture(files[i])
        t:SetTexCoord(0,width/tw,0,height/th)
        if t.SetVertexColor then t:SetVertexColor(.84,.85,.84,1) end
        t:Show()
    end
    view.drawn=true;return true
end
function M.rows(c,mode)
    local ctx=Q.context(c,mode<3)
    local here=c==J.player() and N.here()
    local focus=M.focus[c]
    local map=focus or (here and here.map) or (c.fabPoint and c.fabPoint.map) or (c.places and c.places[1] and c.places[1].map)
    if mode==4 and not map and ns.Field then map=ns.Field.map(c) end
    M.map=map;M.here=here
    local list,seen={},{}
    local function add(p,title,sub,id,watch,score)
        if not p or not p.map or p.map~=map then return end
        local k=p.map.."/"..p.x.."/"..p.y.."/"..(id or (p.kind and p.kind.."/"..(title or "").."/"..(p.owner or "")) or "")
        if seen[k] then return end
        seen[k]=true
        list[#list+1]={name=title,note=sub,loc=p,questKey=id,watch=watch,score=score,
            keywords=(id or "").." "..coord(p),extra=Q.location(p)}
    end
    local function quest(id,rank)
        local q=Q.quest(ctx,id)
        local p,stage,actual=Q.destination(ctx,q)
        if not p or not p.map then return end
        local best=ctx.best[id]
        local note=(p.legacy and "Classic hint" or stage).."  •  "..coord(p)
        local gain=best and best.gain and best.gain>0 and string.format("+%.1f   ",best.gain) or ""
        add(p,gain..(actual and actual.name or q.name),note,id,true,rank)
    end
    if mode==4 then
        if c.fabPoint then add(c.fabPoint,c.fabPoint.label,"Destination  •  "..coord(c.fabPoint)) end
        for _,p in ipairs(c.places or {}) do add(p,p.label,"Saved  •  "..coord(p)) end
        if map and ns.Field then
            for _,p in ipairs(ns.Field.points(c,map)) do
                add(p,p.label,(p.shared and p.owner or p.kind or "Spot").."  •  "..coord(p))
            end
        end
    elseif mode==3 then
        for i,id in ipairs(c.routeQuests or {}) do quest(id,i) end
    elseif map then
        local ranked=Q.picks(ctx,mode==2 and 3 or 1)
        for i,r in ipairs(ranked) do quest(r.questKey,i) end
    end
    return list,"Click a number for details. Right-click a pin or the map to navigate.",
        map and "No mapped stops here. Try another filter." or "Position unavailable. Select a destination first."
end
local function move(o,where,x,y)
    o:ClearAllPoints();o:SetPoint("CENTER",where,"TOPLEFT",x,-y)
end
function M.make(parent,ui)
    local at,label,box,button=ui.at,ui.label,ui.box,ui.button
    local gold,mint,ink,dim="f0c989","6ee0c6","ecf4f7","adbfcb"
    local f=at(CreateFrame("Frame",nil,parent),parent,222,230,784,389)
    box(f,0,0,784,389,"102433")
    f.title=label(f,10,3,477,25,14,ink)
    f.side=label(f,510,3,264,25,12,gold)
    f.bottom=label(f,10,357,480,27,12,dim)
    f.surface=at(CreateFrame("Button",nil,f),f,8,31,w,h)
    f.tiles={};f.buttons={}
    local s=f.surface
    box(s,0,0,w,h,"0b1d2b")
    for i=1,9 do
        box(s,w*i/10,0,1,h,"1c3447")
        box(s,0,h*i/10,w,1,"1c3447")
    end
    s:RegisterForClicks("RightButtonUp")
    s:SetScript("OnClick",function(self,mouse)
        if mouse~="RightButton" or not f.map or not self.GetLeft or not self.GetTop then return end
        if f.circuit=="activity" and (f.c~=ns.Journey.player() or not ns.MapPins.outdoors()) then
            P.message="Choose Current outdoors after combat to set a map pin."
            return
        end
        local x,y=read(GetCursorPosition)
        local left,top,scale=self:GetLeft(),self:GetTop(),self:GetEffectiveScale()
        if not x or not y or not left or not top or not scale or scale<=0 then return end
        local ok,err=N.set(f.c,{map=f.map,x=(x/scale-left)*100/w,y=(top-y/scale)*100/h,label="Map pin"})
        if not ok then P.message=err end
        ns.Changed()
    end)
    local function selectStop(i,mouse)
        local r=f.buttons[i].record
        if not r then return end
        if f.circuit then
            ui.hideTip();P.message=nil
            r.action(mouse);ns.Changed();return
        end
        if mouse=="RightButton" or not r.questKey then
            if r.watch then Q.follow(f.c,r.questKey)
            else
                local ok,err=N.set(f.c,r.loc)
                if not ok then P.message=err end
            end
            ns.Changed()
        else Q.open(f.c,r.questKey) end
    end
    local function bind(b,i)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnEnter",function(self)
            local r=f.buttons[i].record
            if r then ui.tip(self,r.name,r.note.."\n"..r.extra..(f.circuit=="activity" and "" or f.circuit=="trail" and "\nFollow this stop. Right-click to edit." or f.circuit and "\nFollow this stop. Shift-click to start here. Right-click for details." or "\nRight-click for directions.")) end
        end)
        b:SetScript("OnLeave",ui.hideTip)
    end
    for i=1,6 do
        local function pick(_,mouse) selectStop(i,mouse) end
        local b=button(f,503,31+(i-1)*55,273,51,"",pick)
        local pin=button(s,0,0,24,24,tostring(i),pick)
        f.buttons[i]=b;b.pin=pin
        b.n=label(b,4,3,25,43,15,mint,tostring(i),"CENTER")
        b.text=label(b,32,2,235,23,13,ink)
        b.sub=label(b,32,24,235,22,12,dim)
        bind(b,i);bind(pin,i)
        ui.color(pin.bg,"0c2635");ui.paint(pin.cap,gold)
        pin.topRail=box(pin,0,0,24,2,gold);pin.baseRail=box(pin,0,22,24,2,gold)
    end
    f.dot=box(s,0,0,11,11,mint)
    if f.dot.SetDrawLayer then f.dot:SetDrawLayer("ARTWORK",4) end
    f.star=label(s,0,0,22,22,18,gold,"+","CENTER")
    f.empty=label(f,516,49,244,224,14,dim)
    f.empty:SetWordWrap(true)
    f.localMap=button(f,504,360,131,25,"My map",function()
        if f.circuit=="activity" then ns.ActivityMap.here(f.c);return end
        if f.circuit=="trail" then ns.Navigate(106,2);return end
        if f.circuit then ns.Navigate(87,1);return end
        M.focus[f.c]=nil;ns.Changed()
    end)
    f.destination=button(f,641,360,135,25,"Destination",function()
        if f.circuit=="activity" then ns.Navigate(112,3);return end
        if f.circuit=="trail" then ns.Navigate(106,3);return end
        if f.circuit then ns.Navigate(87,4);return end
        local p=f.c.fabPoint
        if p then M.focus[f.c]=p.map;ns.Changed() else ns.Navigate(41) end
    end)
    -- Small pooled dots connect only consecutive stops. Search gaps never imply a shortcut.
    local path={}
    local function connect(a,b,index)
        if not a or not b or a.map~=b.map then return index end
        local dx,dy=(b.x-a.x)*w/100,(b.y-a.y)*h/100
        local steps=math.min(26,math.ceil(math.sqrt(dx*dx+dy*dy)/8))
        for j=1,steps-1 do
            local t=path[index]
            if not t then
                t=box(s,0,0,3,3,"f0c989")
                if t.SetDrawLayer then t:SetDrawLayer("ARTWORK",1) end
                path[index]=t
            end
            move(t,s,a.x*w/100+dx*j/steps,a.y*h/100+dy*j/steps)
            t:Show();index=index+1
        end
        return index
    end
    f.path=path
    function f:update(c,list,offset,empty,circuit)
        self.c=c;self.circuit=circuit
        local m,hp=M.map,M.here
        self.localMap.cap:SetText(ns.T(circuit=="activity" and "My map" or circuit=="trail" and "Add stops" or circuit and "Nearby" or "My map"))
        self.destination.cap:SetText(ns.T(circuit=="activity" and "Zones" or circuit=="trail" and "Edit list" or circuit and "Options" or "Destination"))
        local dots=1
        if circuit=="activity" then
            m=list.mapID;hp=list.here
        elseif circuit then
            local first=list[offset+1]
            m=first and first.loc.map or nil
            hp=first and first.origin or nil
            for i=offset+1,math.min(#list,offset+6) do
                local b=list[i].loc
                local prev=list[i-1] and list[i-1].loc
                if b.number==1 then dots=connect(hp,b,dots)
                elseif prev and prev.number+1==b.number then dots=connect(prev,b,dots) end
            end
        end
        for j=dots,#path do path[j]:Hide() end
        local drawn=art(self,m)
        self.title:SetText((m and N.zone(m) or "Zone map")..(m and ("   /   "..m) or ""))
        self.side:SetText(#list..(circuit=="activity" and " locations" or circuit=="trail" and " stops   /   Trail" or circuit and (hp and " stops   /   Circuit" or " stops   /   Preview") or " mapped stops"))
        local p=c.fabPoint
        ui.visible(self.star,p and p.map==m)
        if p and p.map==m then move(self.star,s,p.x*w/100,p.y*h/100) end
        local same=hp and hp.map==m
        ui.visible(self.dot,same)
        if same then move(self.dot,s,hp.x*w/100,hp.y*h/100) end
        self.bottom:SetText((drawn and "Zone map" or "Coordinate grid").."   •   "..(same and ("You  "..coord(hp)) or "Away")..(p and p.map==m and "   •   +  Destination" or ""))
        self.empty:SetText(#list==0 and empty or "")
        local used={}
        for i,b in ipairs(self.buttons) do
            local r=list[offset+i]
            b.record=r
            ui.visible(b,r);ui.visible(b.pin,r)
            if r then
                b.text:SetText(r.name);b.sub:SetText(r.brief or r.note)
                local x,y=r.loc.x*w/100,r.loc.y*h/100
                local clash=false
                for _,a in ipairs(used) do
                    if math.abs(a.x-x)<22 and math.abs(a.y-y)<22 then clash=a;break end
                end
                local order=circuit=="activity" and i or circuit and r.loc.number or i
                local tint=circuit=="activity" and r.tint or gold
                ui.paint(b.pin.cap,tint)
                ui.color(b.pin.topRail,tint);ui.color(b.pin.baseRail,tint)
                ui.paint(b.n,circuit=="activity" and tint or "6ee0c6")
                ui.color(b.bg,circuit=="activity" and (i%2==0 and "132c3d" or "102433") or "122a39")
                b.pin.cap:SetText(tostring(order))
                if clash then
                    b.pin:Hide();clash.pin.cap:SetText(clash.i.."+")
                    b.n:SetText(clash.i.."+")
                else
                    b.n:SetText(tostring(order))
                    used[#used+1]={x=x,y=y,i=order,pin=b.pin}
                    move(b.pin,s,math.max(12,math.min(w-12,x)),math.max(12,math.min(h-12,y)))
                end
            end
        end
    end
    f:Hide()
    return f
end
