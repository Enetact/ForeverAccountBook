-- Optional, read-only overlay for the current player. It never changes
-- Blizzard's tracked quest list or replaces the game's objective tracker.
local _,ns=...
local G,Q,J,N,P=ns.Gear,ns.Guide,ns.Journey,ns.Nav,ns.Planner
local H={}
ns.QuestTracker=H
local function opt(k,d) return J.setting(k,d) end
local function pos(c,id)
    for i,v in ipairs(c.questStars or {}) do if v==id then return i end end
end
function H.star(c,id)
    c.questStars=c.questStars or {}
    local i=pos(c,id)
    if i then table.remove(c.questStars,i);P.message="Removed tracker pin"
    elseif #c.questStars<20 then table.insert(c.questStars,1,id);P.message="Pinned to quest tracker"
    else P.message="Remove a tracker pin first. The limit is 20." end
    if H.refresh then H.refresh() end
end
function H.toggle()
    J.opts().questOverlay=not opt("questOverlay",false)
    H.refresh()
    if ns.Changed then ns.Changed() end
end
local function range(c,id)
    if c~=J.player() or G.read(InCombatLockdown) then return end
    local d,on=G.read(C_QuestLog and C_QuestLog.GetDistanceSqToQuest,id)
    if type(d)=="number" and d>=0 and d<1e12 and on~=false then return math.floor(math.sqrt(d)+.5) end
end
local function objective(a,q)
    if not a then return q.starter or q.zone or "Review quest",nil end
    if a.done then return "Turn in  •  "..(q.finisher or q.zone or a.title),1 end
    local text,done,n=nil,0,0
    for _,s in ipairs(a.objectives or {}) do
        n=n+1
        if s:sub(1,3)=="[+]" then done=done+1
        elseif not text then text=s:gsub("^%[%-%]%s*","") end
    end
    return text or "Check the quest log",n>0 and done/n or nil
end
function H.entries(c,filter)
    local ctx=Q.context(c)
    local list,seen={},{}
    local function add(id,route)
        if seen[id] then return end
        seen[id]=true
        local a,q=ctx.live[id],Q.quest(ctx,id)
        if ctx.done[id] and not a and filter~=2 then return end
        local star=pos(c,id)
        if filter==2 and not star or filter==3 and not route then return end
        local follow=c.guideWatch==id
        local status=Q.state(ctx,q)
        local note,progress=objective(a,q)
        if ctx.done[id] and not a then note="Turn-in recorded. Shift-click to remove this pin." end
        local d=a and range(c,id)
        local here=c.zone and c.zone==q.zone
        local priority=follow and 100000 or star and 90000-star or a and a.done and 80000 or route and 70000-route or
            d and 50000-math.min(d,39000) or here and 10000 or 0
        local tag=follow and "Guiding" or a and a.done and "Turn in" or d and (d.." yd") or route and "Stop "..route or status
        list[#list+1]={id=id,title=a and a.title or q.name,tag=tag,star=star,progress=progress,
            note=note,rank=filter==3 and -route or priority,live=a,route=route,done=ctx.done[id],here=here,follow=follow}
    end
    if filter~=2 and filter~=3 and c.guideWatch then add(c.guideWatch) end
    if filter~=2 then for i,id in ipairs(c.routeQuests or {}) do add(id,i) end end
    if filter~=3 then
        for _,id in ipairs(c.questStars or {}) do add(id) end
        if filter~=2 then for _,v in ipairs(c.active or {}) do add(v.id) end end
    end
    table.sort(list,function(a,b) return a.rank>b.rank or a.rank==b.rank and a.id<b.id end)
    return list
end
function H.rows(c,mode)
    local list={}
    if mode==4 then
        local o=J.opts()
        local function toggle(k,name,desc,default)
            list[#list+1]=Q.row(name,desc,"Account",opt(k,default) and "On" or "Off",function()
                o[k]=not opt(k,default);H.refresh()
            end,134063)
        end
        toggle("questOverlay","Floating tracker","A separate draggable panel for the active character.",false)
        toggle("questPinOnly","Pinned quests only","Use Shift-click on a tracker entry to pin or unpin it.",false)
        toggle("questHideGroup","Hide during a dungeon","Leave room for the dungeon companion.",true)
        toggle("questSmall","Compact tracker","Scale the panel down to 85%.",false)
        toggle("questPace","XP bar","Show XP progress and estimated time to level.",true)
        list[#list+1]=Q.row("Visible quests","Click to cycle between two and six entries.","Rows",opt("questRows",4),function() o.questRows=2+(opt("questRows",4)-1)%5;H.refresh() end)
        list[#list+1]=Q.row("Restore tracker position","Move the tracker back to the left side of the screen.","Location","Reset",function() o.qx=nil;o.qy=nil;H.refresh() end)
        return list,"The tracker hides in combat. Blizzard's own tracker stays unchanged."
    end
    for _,v in ipairs(H.entries(c,mode)) do
        local r=Q.row((v.star and "+  " or "")..v.title,v.note,v.route and "Stop "..v.route or v.here and "Local" or "Quest #"..v.id,
            v.tag,function(mouse)
                if IsShiftKeyDown and IsShiftKeyDown() then H.star(c,v.id)
                elseif mouse=="RightButton" then Q.follow(c,v.id)
                else Q.open(c,v.id) end
            end,v.star and 133784 or v.follow and 134269 or 134400)
        r.questKey=v.id;r.progress=v.progress;r.verdict=v.progress==1 and "Upgrade" or v.follow and "Sidegrade" or nil
        r.extra="Open quest details with a click. Shift-click toggles the pin. Right-click for directions. Ctrl-click for World Map."
        list[#list+1]=r
    end
    return list,"Ctrl-click for World Map. Shift-click to pin. Right-click to follow.",
        mode==2 and "Shift-click an entry in Smart list to pin it here." or "No matching quests. Choose a route or accept a quest in game."
end
function H.install(ui)
    local f
    local box,label,button,bar=ui.box,ui.label,ui.button,ui.bar
    local mint,gold,ink,dim="6ee0c6","f0c989","ecf4f7","adbfcb"
    local function selectRow(self,mouse)
        local c=J.player()
        local v=self.record
        if not c or c~=f.c or not v or G.read(InCombatLockdown) then return end
        if ns.QuestMap and ns.QuestMap.modified(mouse) then ns.QuestMap.showQuest(c,v.id);return end
        if IsShiftKeyDown and IsShiftKeyDown() then
            H.star(c,v.id);ns.Changed()
        elseif mouse=="RightButton" then
            if c.guideWatch==v.id then N.clear(c)
            else
                Q.follow(c,v.id)
                if c.guideWatch~=v.id then Q.open(c,v.id,4) end
            end
            H.refresh()
        else Q.open(c,v.id) end
    end
    local function make()
        f=CreateFrame("Frame","ForeverAccountBookQuests",UIParent)
        f:SetSize(322,290);f:SetMovable(true);f:SetClampedToScreen(true)
        f:SetFrameStrata("MEDIUM");f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self) if not J.opts().lock then self.dragging=true;self:StartMoving() end end)
        f:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing();self.dragging=nil
            local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
            if x and a then J.opts().qx=x-a/self:GetScale();J.opts().qy=y-b/self:GetScale() end
        end)
        f.bg=box(f,0,0,322,290,"091521")
        box(f,0,0,322,2,mint);box(f,10,10,3,19,gold)
        f.heading=label(f,20,5,165,28,14,ink)
        f.open=button(f,192,6,53,25,"Guide",function() ns.VisitCharacter(ns.key,52,1) end)
        f.fold=button(f,248,6,31,25,"-",function() J.opts().qFold=not J.opts().qFold;H.refresh() end)
        f.close=button(f,282,6,31,25,"×",H.toggle)
        f.xp=label(f,10,35,302,18,11,dim)
        f.bar=bar(f,10,55,302,4)
        f.rows={}
        for i=1,6 do
            local b=button(f,8,65+43*(i-1),306,41,"",selectRow)
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b.icon=ui.icon(b,6,9,21,134400)
            b.name=label(b,34,2,185,19,13,ink)
            b.tag=label(b,220,2,79,19,11,gold,nil,"RIGHT")
            b.note=label(b,34,20,264,17,11,dim)
            b.bar=bar(b,34,38,264,2)
            b:SetScript("OnEnter",function(self)
                local v=self.record
                if v then ui.tip(self,v.title,v.note.."\nClick for steps   •   Shift-click to pin\nRight-click to toggle directions. Ctrl-click for World Map.") end
            end)
            b:SetScript("OnLeave",ui.hideTip)
            f.rows[i]=b
        end
        f.empty=label(f,10,67,302,33,12,dim)
        local passed=0
        f:SetScript("OnUpdate",function(self,dt)
            passed=passed+dt
            if passed<4 then return end
            passed=0
            if not ns.Trap("Tracked quests",H.refresh) then self:Hide() end
        end)
    end
    function H.refresh()
        local c=J.player()
        if not c or not opt("questOverlay",false) or G.read(InCombatLockdown) or
            (opt("questHideGroup",true) and J.sessions[c] and J.sessions[c].run) then
            if f then f.dragging=nil;f:Hide() end
            return
        end
        if not f then make() end
        if f.dragging then return end
        f.c=c
        local o=J.opts()
        local list=H.entries(c,o.questPinOnly and 2 or 1)
        if o.questPinOnly then
            for i=#list,1,-1 do
                if list[i].done and not list[i].live then table.remove(list,i) end
            end
        end
        local n=math.max(1,math.min(#list,opt("questRows",4)))
        local pace=opt("questPace",true) and c.xpMax and c.xpMax>0 and c.xp and (c.level or 0)<60
        local y=pace and 65 or 37
        local height=o.qFold and 37 or y+43*n+6
        f.bg:SetSize(322,height);f:SetSize(322,height)
        f:SetScale(o.questSmall and .85 or 1);f:ClearAllPoints()
        if o.qx and o.qy then f:SetPoint("CENTER",UIParent,"CENTER",o.qx,o.qy)
        else f:SetPoint("LEFT",UIParent,"LEFT",26,30) end
        f.fold.cap:SetText(o.qFold and "+" or "-")
        f.heading:SetText((o.questPinOnly and "Pinned" or "Quests").."   /   "..#list)
        ui.visible(f.xp,pace and not o.qFold)
        if pace and not o.qFold then
            local rate,eta=ns.Activity.pace(c)
            local fraction=math.min(1,c.xp/c.xpMax)
            f.xp:SetText(string.format("Lv %d    %.1f%%",c.level,100*fraction)..(rate and "   •   "..rate.." XP/h" or "")..(eta and "   •   "..J.duration(eta).." left" or ""))
            f.bar(fraction,mint)
        else f.bar(nil) end
        for i,b in ipairs(f.rows) do
            local v=list[i]
            b.record=v
            ui.visible(b,not o.qFold and i<=n and v)
            if i<=n and v and not o.qFold then
                b:ClearAllPoints();b:SetPoint("TOPLEFT",f,"TOPLEFT",8,-y-43*(i-1))
                b.icon:SetTexture(v.follow and 134269 or v.star and 133784 or v.progress==1 and 132272 or 134400)
                b.name:SetText(v.title);b.note:SetText(v.note);b.tag:SetText(v.tag)
                ui.paint(b.tag,v.progress==1 and mint or gold);b.bar(v.progress,mint)
                ui.color(b.bg,v.follow and "21594f" or i%2==1 and "132c3d" or "102433")
            end
        end
        ui.visible(f.empty,#list==0 and not o.qFold)
        f.empty:ClearAllPoints();f.empty:SetPoint("TOPLEFT",f,"TOPLEFT",10,-y)
        f.empty:SetText(o.questPinOnly and "No open pins. Shift-click a Smart list row." or "Open Guide to add quests to your route.")
        f:Show()
    end
    local e=CreateFrame("Frame")
    e:RegisterEvent("PLAYER_REGEN_DISABLED")
    e:SetScript("OnEvent",function() if f then f.dragging=nil;f:Hide() end end)
end
