-- Native markers pass clicks through unless the player opts into World Map quest inspection.
local _,ns=...
local J,N,P=ns.Journey,ns.Nav,ns.Planner
local read=ns.Gear.read
local M={};ns.MapPins=M
local modes={"Both","World","Mini","Off"}
local kinds=ns.Field and ns.Field.kinds or {"All","Herb","Ore","Fishing","Skinning","Treasure","Landmark","Vendor","Repair","Rare","Flight"}
local sizes={14,18,22}
local questFilters={"All","In progress","Turn-in","Live","Upgrades"}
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
        inspectQuests=a.inspectQuests==true,questFilter=option(questFilters,a.questFilter,"All"),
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

-- Use the guide's cached item comparisons only on request. A future or unverified
-- reward is not an upgrade. Include an eligible choice even if another scores higher.
local function upgrade(ctx,id)
    local best
    for _,r in pairs(ctx and ctx.byQuest and ctx.byQuest[id] or {}) do
        if r.verdict=="Upgrade" and size(r.gain) and (not best or r.gain>best.gain) then best=r end
    end
    return best
end
local function reward(ctx,id)
    local r=upgrade(ctx,id)
    if not r then return end
    local slot=ns.Gear.labels[r.slot]
    local score=ns.Gear.formatGain and ns.Gear.formatGain(r.gain) or string.format("+%.1f",r.gain)
    return (r.name or "Quest reward").."  "..score.." pts"..(slot and "  •  "..slot or "")
end
M.upgrade=upgrade
local function matches(filter,ctx,a,token)
    if filter=="In progress" then return not a.done end
    if filter=="Turn-in" then return a.done==true end
    if filter=="Live" then return token=="W" end
    if filter=="Upgrades" then return upgrade(ctx,a.id)~=nil end
    return true
end
-- One destination per logged quest. Share the client's map query results.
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
local function questPins(c,add,filter)
    if c~=J.player() or not ns.Guide or not c.active or #c.active==0 then return end
    if filter=="Upgrades" and not c.gear then return end
    local ctx=read(ns.Guide.context,c,filter=="Upgrades")
    if not ctx then return end
    local seen,batch={},{}
    for _,a in ipairs(c.active) do
        local id=a.id
        if size(id) and not seen[id] then
            seen[id]=true
            local p,label,token=questPoint(ctx,id,batch)
            if p and matches(filter,ctx,a,token) then add(8,p,label,token,id) end
        end
    end
end

-- One shared snapshot for both surfaces. Keep only light references to a circuit.
local cache
local function activePlan(c)
    if c and c==J.player() and ns.LevelRoute and ns.LevelRoute.current then return ns.LevelRoute.current(c) end
end
local levelColors={["Turn in"]={1,.79,.35},["Pick up"]={.51,.93,.74},
    Entrance={1,.71,.51},Patrol={.51,.93,.74},Objective={.49,.8,1},Chain={.85,.65,1}}
-- Keep the original number even after map filtering and pagination.
function M.levelPage(plan,map,page)
    local out,n={},0
    if not plan or not mapID(map) or not size(page) or page%1~=0 then return out,0 end
    for i,s in ipairs(plan.steps) do
        if valid(s.p) and s.p.map==map then
            n=n+1
            if math.ceil(n/6)==page then
                local p=N.copy(s.p)
                p.token=tostring(i);p.active=i==1
                p.label=s.stage.."  •  "..s.title
                p.id=s.id;p.goal=s.goal;p.stage=s.stage
                p.layer={rgb=(s.goal and s.goal~=s.id and levelColors.Chain) or levelColors[s.stage] or levelColors.Objective}
                out[#out+1]=p
            end
        end
    end
    return out,math.ceil(n/6)
end
local function snapshot(c,o,isolated)
    local now=read(GetTime) or read(GetServerTime) or read(time) or 0
    local old=cache
    local plan=not isolated and activePlan(c)
    local rev=plan and plan.revision
    if not isolated and old and old.c==c and old.opts==c.mapLayers and old.dest==c.fabPoint and (old.live==c.active or now-old.at<1) and
        old.rev==rev and old.level==c.level and now>=old.at and now-old.at<4 then return old end
    local t={c=c,opts=c.mapLayers,dest=c.fabPoint,live=c.active,level=c.level,at=now,maps={},n=0,rev=rev}
    local function add(i,p,label,token,link)
        local layer=layers[i]
        local target=o[layer.key]
        if target=="Off" or not valid(p) or t.n>=(isolated and 768 or 448) then return end
        local a=t.maps[p.map] or {}
        t.maps[p.map]=a;t.n=t.n+1
        a[#a+1]={map=p.map,x=p.x,y=p.y,label=label or p.label or layer.title,
            token=token or layer.mark,layer=layer,link=link,target=target}
    end
    if plan then
        -- The optional circuit layer shows this plan while it is active. The
        -- minimap gets only the current compass stop. Preserve saved filters.
        local seen={}
        for _,step in ipairs(plan.steps) do
            local m=valid(step.p) and step.p.map
            if m and not seen[m] then
                seen[m]=true
                for _,v in ipairs(M.levelPage(plan,m,1)) do
                    local worldPin=o.circuit=="World" or o.circuit=="Both"
                    local miniPin=v.active and (o.compass=="Mini" or o.compass=="Both")
                    worldPin=worldPin or v.active and (o.compass=="World" or o.compass=="Both")
                    if worldPin or miniPin then
                        local group=t.maps[m] or {};t.maps[m]=group;t.n=t.n+1
                        v.target=worldPin and (miniPin and "Both" or "World") or "Mini"
                        v.levelStep=true
                        v.layer.title="Leveling";v.layer.hint="Preview this zone's numbered route"
                        v.layer.key="level";v.layer.icon=134269
                        group[#group+1]=v
                    end
                end
            end
        end
    else add(1,c.fabPoint) end
    if o.trail~="Off" and ns.Trails then
        for i,p in ipairs(ns.Trails.points(c)) do add(7,p,p.label,"T"..i,i) end
    end
    if not plan and o.circuit~="Off" and ns.Circuits and not paused() then
        local path=ns.Circuits.points(c)
        for i=1,math.min(24,#path) do
            local p=path[i]
            add(2,p,p.label or p.name,tostring(p.number or i),{action=p.action,questKey=p.questKey})
        end
    end
    -- Activity map builds its own quest and reward entries. Do not duplicate them.
    if not isolated and o.quests~="Off" then questPins(c,add,o.questFilter) end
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
            if mapID(r.map) and eligible(c,o,r) and (not r.gather or o.allLevels or ns.GatherRoutes.inBand(c,r)) then
                for _,p in ipairs(r.points or {}) do
                    add(6,{map=r.map,x=p[1],y=p[2]},(r.gather and (r.skill.."  •  ") or "")..(p[3] or r.zone).."  •  "..r.title,nil,r.key)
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
-- Explicit previews live outside the saved layers, minimap and Points list.
local selection
local highlight={rgb={1,.77,.08}}
local routeMarker={rgb={.44,1,.83}}
local visibleMap
local panel
local function dismiss()
    if panel then panel.group=nil;panel:Hide() end
end
local function hideTip(pin)
    local tip=GameTooltip
    if tip and read(tip.IsOwned,tip,pin) then read(tip.Hide,tip) end
end
local function current(g)
    local c=g and g.c
    return c and c==J.player() and not paused() and visibleMap()==g.map and c.mapLayers==g.opts
        and g.opts.inspectQuests==true and g.opts.world==true
end
local function describe(g,tooltip)
    local ctx=read(ns.Guide.context,g.c,g.c.gear~=nil) or read(ns.Guide.context,g.c)
    local rows={}
    for i,p in ipairs(g.items) do
        if not ctx or not ctx.live[p.link] then return end
        local bonus=g.c.gear and reward(ctx,p.link)
        rows[i]={label=N.copy(p).label,note=string.format("%.1f, %.1f",p.x,p.y)..(bonus and "   •   "..bonus or "")}
        if tooltip and i>=4 then break end
    end
    return rows
end
local function hover(pin)
    local g,tip=pin.group,GameTooltip
    if not tip or not current(g) then return end
    local rows=describe(g,true)
    if not rows then return end
    tip:SetOwner(pin,"ANCHOR_RIGHT")
    tip:SetText(#g.items==1 and "Quest log" or #g.items.." quests nearby",1,.84,.51)
    for _,r in ipairs(rows) do
        tip:AddLine(r.label,.91,.96,1,true)
        tip:AddLine(r.note,.53,.88,.78,true)
    end
    if #rows<#g.items then tip:AddLine("+"..(#g.items-#rows).." more",.93,.84,.54) end
    tip:AddLine(#g.items>1 and "Click to choose a quest" or "Click to preview   •   Right-click for guide",.69,.8,.92,true)
    tip:Show()
end
local function choose(g,index,mouse)
    dismiss()
    local p=g.items[index]
    if not p or not current(g) then return end
    local ctx=read(ns.Guide.context,g.c)
    if not ctx or not ctx.live[p.link] then M.refresh();return end
    if mouse=="RightButton" then ns.Guide.open(g.c,p.link)
    elseif ns.QuestMap then ns.QuestMap.showQuest(g.c,p.link) end
end
-- A bounded, reusable picker belongs to the World Map and takes no keyboard focus.
local pageSize=4
local showPage
local function makePanel()
    local f=CreateFrame("Frame",nil,WorldMapFrame)
    f:Hide();f:SetPoint("TOPLEFT",WorldMapFrame,"TOPLEFT",20,-56)
    f:SetSize(324,250);f:EnableMouse(true)
    f:SetFrameLevel(WorldMapFrame:GetFrameLevel()+120)
    local function paint(parent,r,g,b)
        local bg=parent:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(parent);bg:SetColorTexture(r,g,b,.98)
    end
    local function text(parent,x,y,w,r,g,b)
        local t=parent:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
        t:SetSize(w,16);t:SetJustifyH("LEFT");t:SetWordWrap(false);t:SetTextColor(r,g,b)
        return t
    end
    local function button(x,y,w,h,caption,action)
        local b=CreateFrame("Button",nil,f)
        b:SetPoint("TOPLEFT",f,"TOPLEFT",x,y);b:SetSize(w,h)
        paint(b,.075,.18,.24)
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnClick",action)
        if caption then text(b,6,-3,w-7,.95,.84,.6):SetText(caption) end
        return b
    end
    paint(f,.024,.066,.095)
    f.heading=text(f,12,-10,228,1,.84,.51)
    button(260,-7,54,22,"Close",dismiss)
    f.rows={}
    for i=1,pageSize do
        local b=button(10,-34-(i-1)*44,304,41,nil,function(self,mouse)
            if f.group then choose(f.group,self.index,mouse) end
        end)
        b.nameLine=text(b,8,-4,288,.96,.97,1)
        b.detail=text(b,8,-21,288,.55,.87,.81)
        f.rows[i]=b
    end
    text(f,12,-218,219,.74,.84,.92):SetText("Preview   •   Right-click for guide")
    f.prev=button(235,-215,35,23,"<",function() showPage(f.group,f.first-pageSize) end)
    f.next=button(279,-215,35,23,">",function() showPage(f.group,f.first+pageSize) end)
    return f
end
showPage=function(g,first)
    if not current(g) or first<1 or first>#g.items then dismiss();return end
    local rows=describe(g)
    if not rows then dismiss();M.refresh();return end
    panel=panel or makePanel()
    local endAt=math.min(#rows,first+pageSize-1)
    panel.group=g;panel.first=first
    panel.heading:SetText(string.format("Quest pins   •   %d–%d of %d",first,endAt,#rows))
    for i,b in ipairs(panel.rows) do
        b.index=first+i-1
        local r=rows[b.index]
        if r then
            b.nameLine:SetText(r.label);b.detail:SetText(r.note);b:Show()
        else b:Hide() end
    end
    if first>1 then panel.prev:Show() else panel.prev:Hide() end
    if endAt<#rows then panel.next:Show() else panel.next:Hide() end
    panel:Show()
end
local function clickPin(pin,mouse)
    hideTip(pin)
    local g=pin.group
    if not current(g) then return end
    if #g.items>1 then showPage(g,1) else choose(g,1,mouse) end
end
local function bind(pin,g)
    if not g and not pin.group then return end
    if pin.group and pin.group~=g then hideTip(pin) end
    if (pin.group==nil)~=(g==nil) then
        pin:SetScript("OnEnter",g and hover or nil)
        pin:SetScript("OnLeave",g and hideTip or nil)
        pin:SetScript("OnClick",g and clickPin or nil)
        if g then pin:RegisterForClicks("LeftButtonUp","RightButtonUp") end
        pin:EnableMouse(g~=nil)
    end
    pin.group=g
end
local function retire(f)
    bind(f.glyph,nil)
    f:Hide()
end
local function clear(v,reason)
    if v==world then dismiss() end
    for i=1,math.max(v.n,v.used or 0) do retire(v.pool[i]) end
    v.used=0
    v.status=reason;v.n=0;v.key=nil;v.map=nil;v.data=nil;v.selected=nil
end
local function frame(parent,worldPin)
    local f=CreateFrame("Frame",nil,parent)
    f:Hide();f:SetSize(1,1);f:EnableMouse(false)
    local level=read(parent.GetFrameLevel,parent)
    if number(level) and f.SetFrameLevel then f:SetFrameLevel(level+5) end
    -- Counter-scale the glyph, keeping the anchor in the parent canvas coordinate system.
    local pin=CreateFrame(worldPin and "Button" or "Frame",nil,f)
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
-- Blizzard's pins use absolute frame levels, independent of the canvas level.
-- Read the top of the pin stack without registering a layer or touching a native pin.
local function previewLevel(map,canvas)
    local manager=read(map.GetPinFrameLevelsManager,map)
    local top=type(manager)=="table" and read(manager.GetValidFrameLevel,manager,"PIN_FRAME_LEVEL_TOPMOST",65535)
    local base=read(canvas.GetFrameLevel,canvas)
    -- Forever's default pin level is 2000. Older skins may omit the manager.
    if not size(top) or top>65000 then top=4096 end
    if number(base) and base<=65000 then top=math.max(top,base+5) end
    return math.floor(top)+3
end
local function emphasis(f,level,focus)
    if level~=f.previewLevel then
        local z=level or f.normalLevel
        if z then
            read(f.SetFrameLevel,f,z)
            read(f.glyph.SetFrameLevel,f.glyph,z+1)
        end
        f.previewLevel=level
    end
    if focus and not f.halo then
        local function border(depth,pad,r,g,b,a)
            local t=f.glyph:CreateTexture(nil,"BACKGROUND",nil,depth)
            t:SetPoint("TOPLEFT",f.glyph,"TOPLEFT",-pad,pad)
            t:SetPoint("BOTTOMRIGHT",f.glyph,"BOTTOMRIGHT",pad,-pad)
            t:SetColorTexture(r,g,b,a)
            return t
        end
        f.halo={border(-3,7,1,.66,.05,.24),border(-2,4,.03,.08,.12,.96),border(-1,2,1,.95,.59,1)}
    end
    if f.halo then
        for _,t in ipairs(f.halo) do if focus then t:Show() else t:Hide() end end
    end
end
local function put(v,parent,p,x,y,n,scale,anchor,level)
    for i=1,v.used do
        local a=v.pool[i]
        if math.abs(a.px-x)*scale<n+1 and math.abs(a.py-y)*scale<n+1 then return a end
    end
    local i=v.used+1
    local f=v.pool[i]
    if not f then f=frame(parent,v==world);v.pool[i]=f end
    v.used=i
    f.items=nil
    if f.parent~=parent then
        if f.parent then f:SetParent(parent) end
        f.parent=parent;f.px=nil
        local z=read(parent.GetFrameLevel,parent)
        f.normalLevel=number(z) and z+5 or 5
    end
    if level or f.previewLevel or p.active or f.halo then emphasis(f,level,p.token=="!" or p.active) end
    f.levelNumber=p.levelStep and p.token or nil
    f.merged=0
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
    return f
end
local function finish(v,map,key,points)
    for i=v.used+1,v.n do retire(v.pool[i]) end
    v.n=v.used;v.map=map;v.key=key;v.data=points
    v.status=v.n>0 and (v.n.." drawn") or "No visible points"
end
visibleMap=function()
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
local function sameGroup(g,items,c,map)
    if not g or not items or g.c~=c or g.opts~=c.mapLayers or g.map~=map or #g.items~=#items then return false end
    if g.gear~=c.gear or g.talents~=c.talents or g.profile~=c.bookProfile then return false end
    for i,p in ipairs(items) do
        local old=g.items[i]
        if old.link~=p.link or old.label~=p.label or old.x~=p.x or old.y~=p.y then return false end
    end
    return true
end
local function bindGroups(c,map,enabled)
    local keep
    for i=1,world.used do
        local f=world.pool[i]
        local items=f.items
        local g=f.glyph.group
        if f.levelNumber then items=nil end
        if not enabled or not sameGroup(g,items,c,map) then
            g=enabled and items and {c=c,opts=c.mapLayers,map=map,items=items,
                gear=c.gear,talents=c.talents,profile=c.bookProfile} or nil
            bind(f.glyph,g)
        end
        if g and panel and panel.group==g then keep=true end
        if items and f.token~="!" and (f.layer==layers[8] and #items>1 or g and f.layer~=layers[8]) then
            f.token=#items==1 and "Q+" or #items>=10 and "9+" or tostring(#items).."Q"
            f.text:SetText(f.token)
        end
    end
    if not keep and panel and panel.group then dismiss() end
end
local function collapse(marker,p,n)
    if not marker.levelNumber or marker.levelNumber==p.token then return end
    marker.merged=marker.merged+1
    marker.token=marker.levelNumber.."+"..marker.merged
    marker.text:SetText(marker.token)
    marker.glyph:SetSize(math.max(n,6*#marker.token+5),n)
    if STANDARD_TEXT_FONT then marker.text:SetFont(STANDARD_TEXT_FONT,10,"") end
    marker.diameter=nil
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
    local route=selection and selection.route
    local points=not route and o.world and snapshot(c,o)
    local left,right,top,bottom=viewport(f)
    local level=selection and previewLevel(f,canvas)
    local key=table.concat({m,w,h,zoom,o.size,left,right,top,bottom,level or 0},"/")
    if world.key==key and world.data==points and world.canvas==canvas and world.selected==selection then return end
    world.canvas=canvas;world.used=0
    if route then
        -- Keep original stop numbers while panning, even if no stops are in view.
        for _,p in ipairs(route) do
            if p.x>=left and p.x<=right and p.y>=top and p.y<=bottom then
                local marker=put(world,canvas,p,w*p.x/100,-h*p.y/100,o.size,zoom,"TOPLEFT",level)
                if p.levelStep then collapse(marker,p,o.size)
                elseif marker.token~=p.token then
                    -- Very close stops can share a glyph until the player zooms in.
                    marker.token=marker.token.."/"..p.token
                    marker.text:SetText(marker.token)
                    marker.glyph:SetSize(math.max(o.size,6*#marker.token+5),o.size)
                    if STANDARD_TEXT_FONT then marker.text:SetFont(STANDARD_TEXT_FONT,10,"") end
                    marker.diameter=nil
                end
            end
        end
    elseif selection then
        local p=selection.point
        put(world,canvas,selection,w*p.x/100,-h*p.y/100,math.max(22,o.size),zoom,"TOPLEFT",level)
    end
    world.selected=selection
    for _,p in ipairs(points and points.maps[m] or {}) do
        if p.target~="Mini" and p.x>=left and p.x<=right and p.y>=top and p.y<=bottom then
            local marker=put(world,canvas,p,w*p.x/100,-h*p.y/100,o.size,zoom,"TOPLEFT")
            if p.levelStep then collapse(marker,p,o.size) end
            if p.layer==layers[8] and marker.token~="!" then
                marker.items=marker.items or {}
                marker.items[#marker.items+1]=p
            end
            if world.used>=world.cap then break end
        end
    end
    bindGroups(c,m,o.inspectQuests)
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
M.miniFacing=facing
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
    local trail=ns.MinimapRoute and ns.MinimapRoute.drawn
    local key=table.concat({map,p.x,p.y,w,h,radius,sx,sy,angle,o.size,trail and 1 or 0},"/")
    if mini.key==key and mini.data==points and mini.canvas==f then return end
    mini.canvas=f;mini.used=0
    local n=o.size-2
    local r=math.min(w,h)/2
    local pixel=r/radius
    local sin,cos=math.sin(angle),math.cos(angle)
    for _,v in ipairs(points.maps[map] or {}) do
        if v.target~="World" and not (trail and (v.layer==layers[1] or v.levelStep and v.active)) then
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
    if ns.MinimapRoute then ns.MinimapRoute.hide(reason) end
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
local function levelSelection(c,plan,map,page,live)
    local route=M.levelPage(plan,map,page)
    if #route==0 then return end
    for _,p in ipairs(route) do p.levelStep=true end
    return {c=c,map=map,route=route,guidance=true,page=page,revision=plan.revision,live=live,plan=plan}
end
-- Map opening can trigger a burst of POI events. Retain the explicit
-- request for this page, but never draw an invalidated set of positions.
local function awaitLevelPage()
    if selection.waiting then return end
    selection.waiting=true;selection.route={}
    clear(world,"Refreshing route")
end
local function validatePreview(c,checkPreview)
    if not selection or not selection.guidance then return end
    local active=activePlan(c)
    if selection.live~=(active~=nil) then selection=nil;return end
    if not active and not checkPreview then return end
    local plan=active or ns.LevelRoute.preview(c)
    if not plan then selection=nil;return end
    if plan.refreshing then awaitLevelPage();return end
    -- Only a freshly published snapshot may replace markers. A mutated
    -- revision or coordinates on the old snapshot are still rejected.
    if plan~=selection.plan and plan.revision~=selection.revision then
        selection=levelSelection(c,plan,selection.map,selection.page,selection.live)
        return
    end
    if selection.waiting or plan.revision~=selection.revision then selection=nil;return end
    for _,v in ipairs(selection.route) do
        local s=plan.steps[tonumber(v.token)]
        if not s or s.id~=v.id or s.goal~=v.goal or s.stage~=v.stage or not valid(s.p)
            or s.p.map~=v.map or s.p.x~=v.x or s.p.y~=v.y then selection=nil;return end
    end
end
local function update()
    local c=J.player()
    local o=settings(c)
    local issue=paused()
    if issue then stop(issue);return end
    if selection and (selection.c~=c or selection.map~=visibleMap()) then selection=nil end
    validatePreview(c,false)
    local guiding=ns.MinimapRoute and ns.MinimapRoute.wants(c)
    if not o.world and not o.mini and not selection and not guiding then stop("Off");return end
    if ns.MinimapRoute then ns.MinimapRoute.update(c) end
    if o.world or selection then
        tryDraw(world,drawWorld,c,o)
        if selection and world.selected~=selection then
            selection=nil
            if not o.world and not o.mini and not guiding then stop(world.status);return end
        end
    else clear(world,"Off") end
    if o.mini then tryDraw(mini,drawMini,c,o) else clear(mini,"Off") end
end
local function tick(_,dt)
    elapsed=elapsed+dt
    if elapsed<(ns.MinimapRoute and ns.MinimapRoute.drawn and .1 or .2) then return end
    elapsed=0
    if poiPending then
        poiPending=false
        if selection and (selection.point or selection.lens or selection.guidance) and ns.QuestMap then
            read(ns.QuestMap.refresh,J.player())
        end
    end
    update()
end
function M.refresh()
    cache=nil;elapsed=0;world.failed=nil;mini.failed=nil
    local o=settings(J.player())
    if not o.world and not o.mini and not selection and
        not (ns.MinimapRoute and ns.MinimapRoute.wants(J.player())) then stop("Off");return end
    if not driver then stop("UI unavailable");return end
    driver:SetScript("OnUpdate",tick)
    update()
end
function M.routeChanged(c)
    if not ns.MinimapRoute or ns.LevelRoute and ns.LevelRoute.painting then return end
    if ns.MinimapRoute.wants(c) or ns.MinimapRoute.drawn then M.refresh() end
end
local function startPreview(v)
    selection=v
    world.failed=nil
    driver:SetScript("OnUpdate",tick)
    update()
    if not selection then return false,"World map canvas unavailable." end
    return true
end
function M.previewLevel(c,plan,map,page,live)
    if not driver or c~=J.player() or not c or paused() or visibleMap()~=map then
        return false,"Open this zone outdoors after combat."
    end
    local v=levelSelection(c,plan,map,page,live)
    if not v then return false,"No mapped stops here." end
    return startPreview(v)
end
function M.levelPreview(c)
    if selection and selection.guidance and selection.c==c then
        validatePreview(c,true)
        update()
        return selection and selection.guidance and selection.route
    end
end
local lensLayers={ready={rgb={1,.79,.45}},gain={rgb={.43,.88,.78}},earlier={rgb={.85,.7,1}},
    log={rgb={.57,.79,1}},lead={rgb={.92,.95,.97}}}
local function previewStops(c,points,lens)
    if not c or c~=J.player() then return false,"Choose Current to preview a route." end
    if not driver then return false,"Map display unavailable." end
    local reason=paused()
    if reason then stop(reason);return false,reason end
    if not isVisible(points) or type(points)~="table" or #points<(lens and 1 or 3) or #points>6 then
        if lens then return false,"Select one to six quests on the map." end
        return false,"Choose a route with three to six stops."
    end
    local map=visibleMap()
    local route={}
    for i=1,#points do
        local p=points[i]
        if not valid(p) then return false,"No reliable coordinates for stop "..i.."." end
        if p.map~=map then return false,"Open the route's zone on the World Map." end
        local v=N.copy(p)
        v.token=tostring(i);v.layer=i==1 and highlight or routeMarker
        if lens then v.layer=lensLayers[p.style] or lensLayers.lead end
        route[i]=v
    end
    return startPreview({c=c,map=map,route=route,lens=lens})
end
function M.previewRoute(c,points)
    return previewStops(c,points)
end
function M.previewLens(c,points)
    return previewStops(c,points,true)
end
function M.lensPreview(c)
    M.previewing(c)
    return selection and selection.c==c and selection.lens and selection.route or nil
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
    return startPreview({c=c,map=p.map,point=N.copy(p),token="!",layer=highlight})
end
function M.previewing(c)
    if selection and (selection.c~=J.player() or paused() or selection.map~=visibleMap()) then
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
function M.setInspect(c,on)
    if not c or c~=J.player() then return false,"Choose Current to change quest inspection." end
    if on and paused() then return false,"Enable quest inspection outdoors after combat." end
    local o=settings(c)
    o.inspectQuests=on==true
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
            if selection and selection.guidance and not selection.live then
                awaitLevelPage();poiPending=true
            end
            if ns.LevelRoute and ns.LevelRoute.invalidate then ns.LevelRoute.invalidate("poi") end
            cache=nil
            if selection and (selection.point or selection.lens) then poiPending=true end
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
        inspectQuests=o.inspectQuests,questFilter=o.questFilter,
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
        row("World map","Show this character’s markers on the open zone map.","Character",toggle(o.world),change(c,"world")),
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
            if ns.MinimapRoute then c.miniGuide=false end
            if c==J.player() then selection=nil;M.refresh() end
        end),
        row(showing and "Hide quest log pins" or "Show quest log pins",
            showing and "Turn off the Quest log layer on both maps." or "Enable World map and Quest log. Keep your minimap choices.",
            "Current",showing and "Hide" or "Enable",function()
            local toggleQuests=showing and M.disableQuests or M.enableQuests
            local ok,why=toggleQuests(c)
            P.message=ok and (showing and "Quest log pins hidden." or "Quest pins on. Open the world map or review Points.") or why
        end,134332),
        row("Inspect quest pins","Hover for rewards. Click a World Map pin to preview or choose a quest.",
            "World map",toggle(o.inspectQuests),function()
            local ok,why=M.setInspect(c,not o.inspectQuests)
            if not ok then P.message=why
            elseif not o.inspectQuests and not showing then P.message="Enable quest log pins to inspect the World Map." end
        end,134332),
        row("Quest filter",o.questFilter=="Upgrades" and not c.gear and "No equipment recorded. Choose All to see other steps." or
            "Cycle all, in progress, ready to turn in, live waypoints or gear upgrades.",
            "Quest log",o.questFilter,change(c,"questFilter",questFilters),132620),
        ns.MinimapRoute and row("Minimap route","Gold leads to your current stop. Teal connects later stops in view.",
            "Guidance",toggle(ns.MinimapRoute.enabled(c)),function() ns.MinimapRoute.toggle(c) end,134269)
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
    if k=="level" then ns.QuestMap.showLevel(c,p.map);return end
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
