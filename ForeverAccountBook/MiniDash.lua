-- One compact frame for the current player. The editor uses the same readout
-- widgets at native size and never borrows the active player's data for alts.
local _,ns=...
local M={};ns.MiniDash=M
local J,G,A=ns.Journey,ns.Gear,ns.FieldBar
local mint,gold,blue,purple,ink,dim="6ee0c6","f0c989","91cafe","d8b2ff","ecf4f7","a8bfcb"
local catalog={"xp","quests","space","wallet","wear","pos","timer","route","trail","reals","calendar","build","journal","wing"}
local defaults={"xp","quests","space","wallet"}
local anchors={"LEFT","RIGHT","TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}
local anchorNames={"Middle left","Middle right","Upper left","Upper right","Lower left","Lower right"}
local allowed={}
for _,k in ipairs(catalog) do allowed[k]=true end
local function go(m) return function() ns.Navigate(126,m) end end
function M.keys(c)
    local list,seen={},{}
    for _,key in ipairs(type(c.miniPanels)=="table" and c.miniPanels or defaults) do
        if allowed[key] and not seen[key] and #list<6 then
            list[#list+1]=key;seen[key]=#list
        end
    end
    if #list==0 then for i,key in ipairs(defaults) do list[i]=key;seen[key]=i end end
    return list,seen
end
local function info(c,k)
    if k=="build" then
        local p,a=G.upgradeProfile(c)
        return {name=a and "Spec" or "Plan",value=p and p.name or "Unknown",note=G.talentLabel(c,c==J.player()),tint=purple,icon=132337,page=125}
    elseif k=="journal" then
        local skill,note=ns.Harvest.describe(c)
        return {name="Gathering",value=skill,note=note,tint=mint,icon=134566,page=122}
    elseif k=="wing" then
        return {name="Dungeon",value=c.dungeonChoice or "Pick a wing",note="Review access and linked quests.",tint=gold,icon=133739,page=124}
    end
    local r=A.info(c,k)
    if k=="xp" then r.page=120 elseif k=="quests" then r.page=121 elseif k=="wallet" then r.page=123 end
    return r
end
local function edit(c,key,move)
    local list,selected=M.keys(c)
    local i=selected[key]
    if i and move then
        local dest=(i-1+move)%#list+1
        table.remove(list,i);table.insert(list,dest,key)
    elseif i and #list>1 then table.remove(list,i)
    elseif not i and #list<6 then list[#list+1]=key
    else ns.Planner.message=i and "Keep one panel visible." or "Remove a panel first. Six is the limit.";return end
    c.miniPanels=list
end
function M.toggle(c)
    if not c or c~=J.player() then return end
    c.miniOn=not c.miniOn
    M.refresh();ns.Changed()
end
function M.describe(c)
    return c.miniOn and "Enabled" or "Off",#M.keys(c).." panels   •   "..(c.miniFold and "Folded" or "Expanded")
end
function M.rows(c,m)
    local list,selected=M.keys(c)
    local out={}
    local function add(name,note,kind,value,fn,icon,on)
        local r=ns.Guide.row(name,note,kind,value,fn,icon)
        r.accent=on and mint or blue;out[#out+1]=r
        return r
    end
    if m==1 or m==2 then
        for _,key in ipairs(m==1 and list or catalog) do
            local r=info(c,key)
            local i=selected[key]
            local b=add(r.name,r.note,"Panel",m==1 and "Move up" or i and "On  •  "..i or "Add",function(mouse)
                if m==1 then edit(c,key,mouse=="RightButton" and 1 or -1)
                else edit(c,key) end
            end,r.icon,i~=nil)
            b.accent=i and r.tint or dim
            b.extra=r.value.."   •   "..r.note.."\n"..(m==1 and "Click to move up. Right-click to move down." or "Click to add or remove this panel.")
        end
        return out,m==1 and "Click to move up. Right-click to move down. Choose readouts in Panels." or "Choose one to six panels. Use Preview to reorder."
    elseif m==3 then
        for i,name in ipairs(anchorNames) do
            local set=not c.miniX and i==(c.miniAnchor or 1)
            add(name,"Anchor the display here. Drag the header for finer placement.","Position",set and "Selected" or "Choose",function()
                c.miniAnchor=i;c.miniX=nil;c.miniY=nil
            end,134269,set)
        end
        add("Reset placement","Restore middle left, 100% size and expanded panels.","Layout","Reset",function()
            c.miniX,c.miniY,c.miniAnchor,c.miniScale,c.miniFold=nil,nil,nil,nil,nil
        end,134400)
        return out,"Select the Size tile for scaling. Keep the mini display clear of other addons."
    end
    local function switch(key,title,note)
        add(title,note,"Display",c[key] and "On" or "Off",function() c[key]=not c[key] end,134414,c[key])
    end
    if c==J.player() then
        add("Mini dashboard","Close AccountBook to see it outside combat.","Display",c.miniOn and "On" or "Off",function() M.toggle(c) end,134414,c.miniOn)
    end
    switch("miniLock","Lock placement","The global lock also prevents dragging.")
    switch("miniFold","Collapse to header","Use the + or – button on the display to expand or collapse.")
    switch("miniOutside","Hide in instances","Keep the display off in dungeons, raids and battlegrounds.")
    switch("miniQuiet","Hide when grouped","Keep the screen clear in parties and raids.")
    switch("miniPlain","Hide meters","Keep icons and values visible without the bars.")
    add("Restore default panels","Experience, quests, bag space and wallet. Keeps placement.","Panels","Restore",function() c.miniPanels=nil end,134400)
    return out,"Always hidden in combat, on the World Map and while AccountBook is open."
end
function M.toolbar(c,t,m,tile,action,menu,entry)
    local player=c==J.player()
    tile(1,"MINI DASHBOARD",c.miniOn and "Enabled" or "Disabled",player and "Toggle for this player" or "Saved character",134414,
        player and function() M.toggle(c) end or go(4),mint)
    tile(2,"PANELS",#M.keys(c).." / 6","Choose readouts",134332,go(2),blue)
    tile(3,"SIZE",(c.miniScale or 100).."%",c.miniX and "Custom position" or anchorNames[c.miniAnchor or 1],134269,function()
        local a={}
        for i,v in ipairs({75,85,100,115,125}) do
            a[i]=entry(v.."%",function() c.miniScale=v;ns.Navigate(126,3) end,134269,v==(c.miniScale or 100))
        end
        menu("Live display size",a)
    end,gold)
    tile(4,"VISIBILITY",c.miniFold and "Folded" or "Expanded","Locks and auto-hide",132485,go(4),purple)
    action("Edit",go(2))
end
local width=258
local function make(u,parent,live)
    local f=CreateFrame("Frame",live and "ForeverAccountBookMiniDash" or nil,parent)
    f.bg=u.box(f,0,0,width,34,"091521")
    u.box(f,0,0,width,2,mint)
    for i=0,2 do u.box(f,9,12+4*i,9,2,mint) end
    f.heading=u.label(f,26,3,166,30,13,ink)
    local function button(x,w,text,fn)
        return u.button(f,x,6,w,23,text,function()
            if live and not G.read(InCombatLockdown) then fn() elseif not live then ns.Navigate(126,4) end
        end)
    end
    f.fold=button(196,24,"–",function() local c=J.player();c.miniFold=not c.miniFold;M.refresh() end)
    f.edit=button(224,28,"...",function() ns.VisitCharacter(ns.key,126,1) end)
    f.cells={}
    for i=1,6 do
        local b=u.button(f,4,34+38*(i-1),250,36,"",function(self,mouse)
            if live and not G.read(InCombatLockdown) then
                ns.VisitCharacter(ns.key,mouse=="RightButton" and 126 or self.data.page,mouse=="RightButton" and 2 or 1)
            elseif not live then ns.Navigate(126,2) end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.art=u.icon(b,6,6,24)
        b.nameText=u.label(b,37,1,92,31,12,dim)
        b.value=u.label(b,131,1,111,31,13,ink,nil,"RIGHT")
        b.meter=u.bar(b,37,31,205,3)
        b:SetScript("OnEnter",function(self)
            local r=self.data
            u.tip(self,r.name.."   •   "..r.value,r.note..(live and "\nOpen "..ns.PageName(r.page)..". Right-click to edit." or "\nClick to edit panels."))
        end)
        b:SetScript("OnLeave",u.hideTip)
        f.cells[i]=b
    end
    function f:update(c)
        local list=M.keys(c)
        local h=36+(c.miniFold and 0 or #list*38)
        if h~=self.height and not self.dragging then self.height=h;self:SetSize(width,h);self.bg:SetSize(width,h) end
        self.heading:SetText((c.name or "AccountBook").."   •   "..(c.level or "?"))
        self.fold.cap:SetText(c.miniFold and "+" or "–")
        for i,b in ipairs(self.cells) do
            local key=list[i]
            u.visible(b,key and not c.miniFold or false)
            if key and not c.miniFold then
                local r=info(c,key);b.data=r;ns.PaintIcon(b.art,r.icon)
                b.nameText:SetText(r.name);b.value:SetText(r.value);u.paint(b.value,r.tint)
                b.meter(not c.miniPlain and r.progress or nil,r.tint)
            end
        end
    end
    return f
end
function M.preview(u,parent) return make(u,parent,false) end
function M.install(u,isOpen)
    local f
    local function hide()
        if f then
            if f.dragging then f:StopMovingOrSizing();f.dragging=nil end
            f:Hide()
        end
    end
    local function redraw()
        local c=J.player()
        if not c or not c.miniOn or isOpen() or ns.checking or G.read(InCombatLockdown)
            or (WorldMapFrame and G.read(WorldMapFrame.IsShown,WorldMapFrame))
            or (c.miniOutside and G.read(IsInInstance)) or (c.miniQuiet and G.read(IsInGroup)) then
            hide();return
        end
        if not f then
            f=make(u,UIParent,true)
            f:SetFrameStrata("MEDIUM");f:SetMovable(true);f:SetClampedToScreen(true)
            f:EnableMouse(true);f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart",function(self)
                if not J.opts().lock and not J.player().miniLock then self.dragging=true;self:StartMoving() end
            end)
            f:SetScript("OnDragStop",function(self)
                if not self.dragging then return end
                self:StopMovingOrSizing();self.dragging=nil
                local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
                if x and a then
                    local player=J.player()
                    player.miniX=x-a/self:GetScale();player.miniY=y-b/self:GetScale()
                end
            end)
        end
        f:update(c)
        local scale=math.min((c.miniScale or 100)/100,UIParent:GetWidth()/width,UIParent:GetHeight()/f.height)
        local anchor=anchors[c.miniAnchor or 1] or "LEFT"
        if not f.dragging and (f.atX~=c.miniX or f.atY~=c.miniY or f.alignKey~=anchor or f.scaleValue~=scale) then
            f.atX=c.miniX;f.atY=c.miniY;f.alignKey=anchor;f.scaleValue=scale
            f:SetScale(scale);f:ClearAllPoints()
            if c.miniX and c.miniY then f:SetPoint("CENTER",UIParent,"CENTER",c.miniX,c.miniY)
            else f:SetPoint(anchor,UIParent,anchor,anchor:find("LEFT") and 28 or -28,
                anchor:find("TOP") and -110 or anchor:find("BOTTOM") and 150 or 0) end
        end
        f:Show()
    end
    local watcher=CreateFrame("Frame")
    local elapsed=0
    local function tick(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0;M.refresh() end
    end
    function M.refresh()
        local c=J.player()
        local enabled=c and c.miniOn or false
        if watcher.enabled~=enabled then watcher.enabled=enabled;watcher:SetScript("OnUpdate",enabled and tick or nil) end
        if not enabled or not ns.Trap("Mini dashboard",redraw) then hide() end
    end
    for _,e in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","ZONE_CHANGED_NEW_AREA"}) do
        watcher:RegisterEvent(e)
    end
    watcher:SetScript("OnEvent",function(_,e) if e=="PLAYER_REGEN_DISABLED" then hide() else M.refresh() end end)
end
