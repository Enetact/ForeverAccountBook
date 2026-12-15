-- Small, opt-in, player-only readout. All clicks open existing AccountBook views.
local _,ns=...
local G,J=ns.Gear,ns.Journey
local A={};ns.FieldBar=A
local mint,gold,blue,purple,red="6ee0c6","f0c989","91cafe","d8b2ff","ff9382"
local defaults={"space","xp","wallet","pos","timer","wear"}
local catalog,byKey={},{}
local function module(key,title,page,icon,tint,measure)
    local d={key=key,title=title,page=page,icon=icon,tint=tint,measure=measure}
    catalog[#catalog+1]=d;byKey[key]=d
end
local function pct(x) return string.format("%.1f%%",x*100) end
module("space","Bag space",3,133633,mint,function(c)
    local n=J.free(c)
    local z=(c.bagTotal or 0)-(c.keySlots or 0)
    return n and n.." free",z>0 and (z.." slots excluding keys") or "Scan your bags",n and z>0 and n/z or nil,n and n<4
end)
module("xp","Experience",51,133743,purple,function(c)
    local level=c.level and "Level "..c.level or "Level unknown"
    if (c.level or 0)>=60 then return "Level 60","Level cap",1 end
    if c.xp and (c.xpMax or 0)>0 then
        local r=c.xp/c.xpMax
        return pct(r),level.."   •   "..(c.xpMax-c.xp).." XP to go",r
    end
    return nil,level
end)
module("wallet","Gold",94,133785,gold,function(c)
    return c.money and (c.money>=1000000 and math.floor(c.money/10000).."g" or string.format("%dg %02ds",math.floor(c.money/10000),math.floor(c.money/100)%100)),J.money(c.money)
end)
module("pos","Position",91,134269,blue,function(c)
    local p=c==J.player() and not G.read(IsInInstance) and ns.Nav.here()
    return p and string.format("%.1f, %.1f",p.x,p.y) or nil,p and ns.Nav.zone(p.map) or "Current player outdoors only"
end)
module("timer","Timer",90,134376,gold,function(c)
    local v=ns.Focus.clock(c)
    return v.text,v.state.."   •   "..math.floor(v.budget/60).." minute plan",v.seconds/v.budget,v.remaining<=0
end)
module("wear","Durability",14,132637,mint,function(c)
    local x=c.durability
    return x and pct(x),"Lowest equipped durability",x,x and x<.25
end)
module("reals","Reals",33,133784,gold,function(c)
    return c.reals and tostring(c.reals),c.realSource or "Last recorded balance"
end)
module("quests","Quests",5,134332,blue,function(c)
    if not c.active then return nil,"Quest log unavailable" end
    local n=0
    for _,q in ipairs(c.active) do if q.done then n=n+1 end end
    return n.." ready",#c.active.." in the quest log",#c.active>0 and n/#c.active or nil
end)
module("gear","Upgrades",96,132620,purple,function(c)
    local a=ns.Progress.inbox(c)
    return c.gear and a.ready.." in bags",a.bank.." in bank   •   "..a.later.." for later"
end)
module("route","Skill route",93,134708,blue,function(c)
    local v=ns.SkillRoute.readout(c)
    return v.rank and v.goal and v.rank.." / "..v.goal,v.name or "Inspect a profession",v.rank and v.goal and v.goal>0 and v.rank/v.goal or nil
end)
module("calendar","Calendar",99,134376,blue,function(c)
    local count,v=ns.Deadlines.nextTimer(c)
    local left=v and v.at-J.clock()
    local fill=left and v.at>v.start and 1-left/(v.at-v.start) or nil
    return count>0 and count.." ready" or v and J.duration(left) or "No timers",
        v and v.name.."   •   "..J.duration(left) or "Manual reminders for this character",fill,count>0
end)
module("trail","Trail",106,134269,mint,function(c)
    local t=ns.Trails.summary(c)
    local p=ns.Trails.points(c)[t.index]
    return t.count>0 and ((t.active and "To " or "Stop ")..t.index.." / "..t.count) or "Add stops",
        t.name..(p and ("   •   "..p.label) or ""),t.count>0 and t.index/t.count or nil
end)
function A.keys(c)
    local keys,seen={},{}
    for _,k in ipairs(c.fieldKeys or defaults) do
        if byKey[k] and not seen[k] and #keys<6 then keys[#keys+1]=k;seen[k]=#keys end
    end
    if #keys==0 then for i,k in ipairs(defaults) do keys[i]=k;seen[k]=i end end
    return keys,seen
end
local function edit(c,key,first)
    local keys,selected=A.keys(c)
    local idx=selected and selected[key]
    if idx and (#keys>1 or first) then table.remove(keys,idx)
    elseif idx then return
    elseif #keys>=6 then return end
    if first then table.insert(keys,1,key)
    elseif not idx then keys[#keys+1]=key end
    c.fieldKeys=keys
    A.refresh()
end
function A.toggle()
    local c=J.player()
    if c then c.fieldOn=not c.fieldOn;A.refresh();ns.Changed() end
end
function A.reset(c)
    c.fieldX=nil;c.fieldY=nil;c.fieldScale=nil;c.fieldSplit=nil
    A.refresh()
end
function A.info(c,key)
    local d=byKey[key]
    local text,note,progress,warn=d.measure(c)
    local r={name=d.title,note=note,value=text or "Unknown",progress=progress,icon=d.icon,tint=warn and red or d.tint,
        page=d.page,key=key,kind=ns.PageName(d.page)}
    r.action=function(mouse)
        if mouse=="RightButton" then edit(c,key,true) else ns.Navigate(d.page,1) end
    end
    return r
end
function A.rows(c,m)
    local keys,index=A.keys(c)
    local out={}
    if m==1 then
        for _,k in ipairs(keys) do out[#out+1]=A.info(c,k) end
        return out,"Click to open a page. Right-click to move a readout first."
    elseif m==2 then
        for _,d in ipairs(catalog) do
            local i=index and index[d.key]
            local r={name=d.title,note="Opens "..ns.PageName(d.page),icon=d.icon,kind=i and "Position "..i or "Available",
                value=i and (#keys>1 and "Remove" or "Keep one") or #keys>=6 and "Bar full" or "Add",
                action=function(mouse) edit(c,d.key,mouse=="RightButton") end}
            r.verdict=i and "Upgrade" or nil;out[#out+1]=r
        end
        return out,#keys.." / 6 selected. Click to add or remove. Right-click to move first."
    end
    local function add(name,note,value,fn)
        out[#out+1]={name=name,note=note,kind="Field bar",icon=134063,value=value,action=function() fn();A.refresh() end}
    end
    if m==3 then
        add("Rows","Split the bar on smaller screens.",c.fieldSplit and "Two" or "One",function() c.fieldSplit=not c.fieldSplit end)
        for _,v in ipairs({80,90,100,110,120}) do
            add("Scale   •   "..v.."%","Applies to this character's field bar.",(c.fieldScale or 100)==v and "Selected" or "Choose",function() c.fieldScale=v end)
        end
        add("Reset layout","Reset position, scale and rows. Keep modules.","Reset",function() A.reset(c) end)
        add("Default modules","Restore the original six readouts.","Restore",function() c.fieldKeys=nil end)
        return out,"Drag the striped handle on the left edge of the bar to reposition."
    end
    if c==J.player() then add("Show field bar","Use /fabook bar to toggle.",c.fieldOn and "On" or "Off",A.toggle) end
    add("Lock position","The global lock also prevents dragging.",c.fieldLock and "On" or "Off",function() c.fieldLock=not c.fieldLock end)
    add("Hide inside instances","Hide the entire strip inside instances, raids and battlegrounds.",c.fieldOutside and "On" or "Off",function() c.fieldOutside=not c.fieldOutside end)
    add("Show icons","Hide icons for wider text.",c.fieldText and "Off" or "On",function() c.fieldText=not c.fieldText end)
    add("Show progress","Display a meter for readouts with a known maximum.",c.fieldPlain and "Off" or "On",function() c.fieldPlain=not c.fieldPlain end)
    return out,"Automatically hidden during combat. Right-click any readout on the live bar to edit it."
end
function A.install(u)
    local f
    local function redraw()
        local c=J.player()
        if not c or not c.fieldOn or G.read(InCombatLockdown) or (c.fieldOutside and G.read(IsInInstance)) then
            if f then
                if f.dragging then f:StopMovingOrSizing();f.dragging=nil end
                f:Hide()
            end
            return
        end
        if not f then
            f=CreateFrame("Frame","ForeverAccountBookFieldBar",UIParent)
            f:SetFrameStrata("MEDIUM");f:SetMovable(true);f:SetClampedToScreen(true)
            f:EnableMouse(true);f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart",function(self)
                if not J.opts().lock and not J.player().fieldLock then self.dragging=true;self:StartMoving() end
            end)
            f:SetScript("OnDragStop",function(self)
                if not self.dragging then return end
                self:StopMovingOrSizing();self.dragging=nil
                local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
                if x and a then
                    local p=J.player()
                    p.fieldX=x-a/self:GetScale();p.fieldY=y-b/self:GetScale()
                end
            end)
            f.bg=u.box(f,0,0,20,48,"091521")
            for i=0,2 do u.box(f,5,17+i*5,8,2,mint) end
            f.cells={}
            for i=1,6 do
                local b=u.button(f,0,0,128,42,"",function(self,mouse)
                    if G.read(InCombatLockdown) then return end
                    if mouse=="RightButton" then ns.VisitCharacter(ns.key,95,2)
                    else ns.VisitCharacter(ns.key,self.data.page,1) end
                end)
                b:RegisterForClicks("LeftButtonUp","RightButtonUp")
                b.art=u.icon(b,7,9,24)
                b.title=u.label(b,38,1,88,18,11,mint)
                b.value=u.label(b,38,17,88,20,13,"ecf4f7")
                b.meter=u.bar(b,2,39,124,3)
                b:SetScript("OnEnter",function(self)
                    local d=self.data
                    u.tip(self,d.name,d.note.."\nOpen "..ns.PageName(d.page)..". Right-click to edit the bar.")
                end)
                b:SetScript("OnLeave",u.hideTip)
                f.cells[i]=b
            end
            f:SetScript("OnUpdate",function(self,elapsed)
                self.elapsed=(self.elapsed or 0)+elapsed
                if self.elapsed>=1 then self.elapsed=0;A.refresh() end
            end)
        end
        local keys=A.keys(c)
        local cols=c.fieldSplit and math.ceil(#keys/2) or #keys
        local w,h=20+130*cols,4+44*math.ceil(#keys/cols)
        local scale=math.min((c.fieldScale or 100)/100,UIParent:GetWidth()/w)
        local layout=f.cols~=cols or f.height~=h or f.scaleValue~=scale or f.xPos~=c.fieldX or f.yPos~=c.fieldY or f.textOnly~=c.fieldText
        if not f.dragging and layout then
            f.cols=cols;f.height=h;f.scaleValue=scale;f.xPos=c.fieldX;f.yPos=c.fieldY;f.textOnly=c.fieldText
            f:SetScale(scale);f:SetSize(w,h);f.bg:SetSize(w,h)
            f:ClearAllPoints()
            if c.fieldX and c.fieldY then f:SetPoint("CENTER",UIParent,"CENTER",c.fieldX,c.fieldY)
            else f:SetPoint("TOP",UIParent,"TOP",0,-26) end
        end
        for i,b in ipairs(f.cells) do
            u.visible(b,keys[i]~=nil)
            if keys[i] then
                local r=A.info(c,keys[i]);b.data=r
                if layout or b.placed~=(c.fieldText and 2 or 1) or b.cols~=cols then
                    b.placed=c.fieldText and 2 or 1;b.cols=cols
                    b:ClearAllPoints();b:SetPoint("TOPLEFT",f,"TOPLEFT",18+((i-1)%cols)*130,-3-math.floor((i-1)/cols)*44)
                    local x=c.fieldText and 9 or 38
                    b.title:ClearAllPoints();u.at(b.title,b,x,1,125-x,18)
                    b.value:ClearAllPoints();u.at(b.value,b,x,17,125-x,20)
                end
                u.visible(b.art,not c.fieldText);ns.PaintIcon(b.art,r.icon)
                b.title:SetText(r.name);u.paint(b.title,r.tint);b.value:SetText(r.value)
                b.meter(not c.fieldPlain and r.progress or nil,r.tint)
            end
        end
        f:Show()
    end
    function A.refresh()
        if not ns.Trap("Field bar",redraw) and f then f:Hide() end
    end
    local e=CreateFrame("Frame")
    for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","UI_SCALE_CHANGED"}) do e:RegisterEvent(event) end
    e:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" then
            if f then if f.dragging then f:StopMovingOrSizing();f.dragging=nil end;f:Hide() end
        else A.refresh() end
    end)
end
