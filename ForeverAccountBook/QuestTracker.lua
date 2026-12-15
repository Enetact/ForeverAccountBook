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
local function inCombat()
    if not InCombatLockdown then return false end
    local ok,busy=pcall(InCombatLockdown)
    return not ok or (issecretvalue and issecretvalue(busy)) or busy
end
local function range(a,here,batch)
    if not C_QuestLog then return end
    if C_QuestLog.GetDistanceSqToQuest then
        local d,on=G.read(C_QuestLog.GetDistanceSqToQuest,a.id)
        if type(d)=="number" and d>=0 and d<1e12 and on~=false then return math.floor(math.sqrt(d)+.5) end
    elseif here then
        -- Some clients supply only an objective waypoint. Estimate straight-line
        -- distance only for a measured projection in the player's current zone.
        local p=N.questPoint(a.id,a.title,batch)
        if p and here.map==p.map then
            local _,d=N.bearing(here,p)
            if d and d>=0 and d<1e6 then return math.floor(d+.5),true end
        end
    end
end
local function objective(a,q)
    if not a then return q.starter or q.zone or "Review quest" end
    if a.done then return "Turn in  •  "..(q.finisher or q.zone or a.title),1,"Ready" end
    -- Give each objective one share of the bar. Items count toward their
    -- own share only. The quest log alone decides when a turn-in is ready.
    local text,count,total,n,finished=nil,nil,0,0,0
    local lines={}
    for i,s in ipairs(a.objectives or {}) do
        n=n+1
        local complete=s:sub(1,3)=="[+]"
        local pair=a.counts and a.counts[i]
        local fraction,items=0,nil
        if pair and type(pair.have)=="number" and type(pair.need)=="number" and
            pair.have>=0 and pair.need>0 and pair.need<1e7 then
            fraction=math.min(1,pair.have/pair.need)
            items=math.min(pair.have,pair.need).."/"..pair.need
        end
        if complete then
            finished=finished+1
        elseif not text then
            text=s:gsub("^%[%-%]%s*","")
            count=items
        end
        lines[n]=s..(items and not s:find(items,1,true) and ("  "..items) or "")
        total=total+(complete and 1 or fraction)
    end
    return text or "Check the quest log",n>0 and total/n or nil,
        count or (n>0 and finished.."/"..n.." steps" or nil),table.concat(lines,"\n")
end
local function chain(ctx,q)
    local step=ctx.steps[q.id]
    if step then
        local group,done=step.group,0
        for _,v in ipairs(group.steps) do if ctx.done[v[1]] then done=done+1 end end
        return "Step "..step.index.."/"..#group.steps,group.name.."  •  "..done.." turned in"
    end
    -- For unsequenced links don't place alternative branches in a false order.
    local parents=q.parents or (q.prev and q.prev>0 and {q.prev})
    if parents and #parents>0 then
        local done=0
        for _,id in ipairs(parents) do if ctx.done[id] then done=done+1 end end
        return done.."/"..#parents.." linked", "Earlier links turned in. Some may be alternatives."
    end
    if q.next or q.children and #q.children>0 then return "Linked quests" end
end
local function reward(ctx,q)
    local r=ctx.best[q.id]
    if r and r.verdict=="Upgrade" and r.gain and r.gain>0 then
        return string.format("Upgrade +%.1f  %s",r.gain,r.name or "gear")
    end
    if q.choices and #q.choices>1 then return #q.choices.." reward choices" end
    if q.choices and #q.choices==1 then return "Item reward" end
    if q.rewards and #q.rewards>0 then return #q.rewards==1 and "Item reward" or #q.rewards.." item rewards" end
    if q.xp and q.xp>0 then return "~"..q.xp.." XP" end
    if q.money and q.money>0 then return J.money(q.money) end
end
function H.entries(c,filter)
    local live=c==J.player() and not inCombat()
    local rewards=opt("questRewards",true)
    local ctx=Q.context(c,rewards and c.gear and live)
    local where=live and C_QuestLog and not C_QuestLog.GetDistanceSqToQuest and N.here()
    local list,seen,batch={},{},{}
    local function add(id,route)
        if seen[id] then return end
        seen[id]=true
        local a,q=ctx.live[id],Q.quest(ctx,id)
        if ctx.done[id] and not a and filter~=2 then return end
        local star=pos(c,id)
        if filter==2 and not star or filter==3 and not route then return end
        local follow=c.guideWatch==id
        local status=Q.state(ctx,q)
        local note,progress,count,lines=objective(a,q)
        if ctx.done[id] and not a then note="Turn-in recorded. Shift-click to remove this pin." end
        local d,estimated
        local zone=q.zone or "Unassigned"
        if a and live then
            d,estimated=range(a,where,batch)
            if zone=="Unassigned" then
                local map=N.questZone(id)
                if map then zone=N.zone(map) end
            end
        end
        local here=c.zone and c.zone==zone
        local priority=follow and 100000 or star and 90000-star or a and a.done and 80000 or route and 70000-route or
            d and 50000-math.min(d,39000) or here and 10000 or 0
        local distance=d and ((estimated and "~" or "")..d.." yd")
        local tag=follow and "Guiding" or a and a.done and "Turn in" or distance or route and "Stop "..route or status
        local step,detail=chain(ctx,q)
        local prize=rewards and reward(ctx,q)
        local hints={}
        if d and (follow or a.done) then hints[#hints+1]=distance end
        if step then hints[#hints+1]=step end
        if prize then hints[#hints+1]=prize end
        local hint=table.concat(hints,"  •  ")
        local extra=zone..(detail and "\n"..detail or "")..(hint~="" and "\n"..hint or "")
        if d and not (follow or a.done) then extra=extra.."\n"..distance end
        if prize then extra=extra.."\nEstimated reward. Verify at turn-in." end
        if lines and lines~="" then extra=extra.."\n"..lines end
        list[#list+1]={id=id,title=a and a.title or q.name,tag=tag,star=star,progress=progress,
            zone=zone,distance=d,near=d and d<=100,count=count,extra=extra,hint=hint,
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
local function dungeonMode()
    if opt("questHideGroup",true) then return "Hide" end
    return opt("questDungeonCompact",false) and "Compact" or "Show"
end
local function opacity()
    local n=opt("questOpacity",100)
    return (n==60 or n==80) and n or 100
end
local function textSize()
    local n=opt("questText",0)
    return (n==1 or n==2) and n or 0
end
-- The client supplies these badges in QuestUtils and POIButton. Never infer a
-- turn-in from a full local count. Only the live completion flag qualifies.
local badges={
    turnin={file="Interface/GossipFrame/ActiveQuestIcon",atlas="UI-QuestIcon-TurnIn-Normal",text="?"},
    active={file="Interface/GossipFrame/IncompleteQuestIcon",atlas="SideInProgressquesticon",text="..."},
    lead={file="Interface/GossipFrame/AvailableQuestIcon",atlas="QuestNormal",text="!"}
}
local function badge(v)
    return v.live and (v.live.done and badges.turnin or badges.active) or badges.lead
end
local function setBadge(texture,art)
    if texture.SetAtlas and C_Texture and G.read(C_Texture.GetAtlasInfo,art.atlas) then
        local ok,applied=pcall(texture.SetAtlas,texture,art.atlas,false)
        if ok and applied~=false and (not texture.GetAtlas or G.read(texture.GetAtlas,texture)==art.atlas) then return true end
    end
    texture:SetTexCoord(0,1,0,1)
    local ok,applied=pcall(texture.SetTexture,texture,art.file)
    return ok and applied~=false and (not texture.GetTexture or G.read(texture.GetTexture,texture)~=nil)
end
-- Compare rectangles in the tracker's coordinate system. Reserve enough space
-- for a full page so paging, folding and short last pages keep the header still.
local function defaultPosition(f,height)
    local x,y=26,26
    local frame=PlayerFrame
    if not frame or not G.read(frame.IsShown,frame) then return x,y end
    local left,right=G.read(frame.GetLeft,frame),G.read(frame.GetRight,frame)
    local top,bottom=G.read(frame.GetTop,frame),G.read(frame.GetBottom,frame)
    if not (left and right and top and bottom) then return x,y end
    local scale=f:GetScale()
    local factor=(G.read(frame.GetEffectiveScale,frame) or UIParent:GetEffectiveScale())/UIParent:GetEffectiveScale()/scale
    local screen=UIParent:GetHeight()/scale
    left,right=left*factor,right*factor
    top,bottom=screen-top*factor,screen-bottom*factor
    if left>=x+f:GetWidth()+8 or right<=x or top>=y+height+8 or bottom<=y then return x,y end
    if top>=height+16 then return x,top-height-8 end
    if bottom<screen/3 and bottom+height+20<screen then return x,bottom+12 end
    if right+12+f:GetWidth()<=UIParent:GetWidth()/scale then return right+12,y end
    return x,y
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
        list[#list+1]=Q.row("Dungeon mode","Cycle between hidden, compact and normal during a run.","In dungeon",dungeonMode(),function()
            local mode=dungeonMode()
            o.questHideGroup=mode=="Show";o.questDungeonCompact=mode=="Hide";H.refresh()
        end,134063)
        toggle("questSmall","Compact tracker","Scale to 85% and move reward and chain hints to the tooltip.",false)
        toggle("questPace","XP bar","Show XP progress and estimated time to level.",true)
        list[#list+1]=Q.row("Visible quests","Click to cycle between two and six entries.","Rows",opt("questRows",4),function() o.questRows=2+(opt("questRows",4)-1)%5;H.refresh() end)
        list[#list+1]=Q.row("Restore tracker position","Move the tracker back to the left side of the screen.","Location","Reset",function() o.qx=nil;o.qy=nil;H.refresh() end)
        toggle("questZones","Group by zone","Click a zone heading in the floating tracker to fold it.",false)
        toggle("questRewards","Reward hints","Show a possible gear upgrade, item choice or other reference reward.",true)
        list[#list+1]=Q.row("Tracker text","Increase quest titles, objectives and hints by up to two points.","Text","+"..textSize(),function()
            o.questText=(textSize()+1)%3;H.refresh()
        end)
        list[#list+1]=Q.row("Background opacity","Cycle between 100%, 80% and 60%. Text stays bright.","Opacity",opacity().."%",function()
            o.questOpacity=opacity()==60 and 100 or opacity()-20;H.refresh()
        end)
        return list,"Close AccountBook and the World Map to see the tracker. It hides in combat."
    end
    for _,v in ipairs(H.entries(c,mode)) do
        local r=Q.row((v.star and "+  " or "")..v.title,v.note,v.route and "Stop "..v.route or v.here and "Local" or "Quest #"..v.id,
            v.tag,function(mouse)
                if IsShiftKeyDown and IsShiftKeyDown() then H.star(c,v.id)
                elseif mouse=="RightButton" then Q.follow(c,v.id)
                else Q.open(c,v.id) end
            end,v.star and 133784 or v.follow and 134269 or badge(v).file)
        r.questKey=v.id;r.progress=v.progress;r.verdict=v.live and v.live.done and "Upgrade" or v.follow and "Sidegrade" or nil
        r.extra=v.extra.."\nOpen quest details with a click. Shift-click toggles the pin. Right-click for directions. Ctrl-click for World Map."
        list[#list+1]=r
    end
    return list,"Ctrl-click for World Map. Shift-click to pin. Right-click to follow.",
        mode==2 and "Shift-click an entry in Smart list to pin it here." or "No matching quests. Choose a route or accept a quest in game."
end
function H.install(ui)
    local f
    local monitor=CreateFrame("Frame")
    local tipOwner
    local width=360
    local function place(obj,parent,x,y)
        obj:ClearAllPoints();obj:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    end
    local function covered()
        local map=WorldMapFrame
        local book=ForeverAccountBookWindow
        return map and G.read(map.IsVisible or map.IsShown,map) or book and G.read(book.IsVisible or book.IsShown,book)
    end
    local function current()
        return f and f:IsShown() and f.c==J.player() and not inCombat() and not covered()
    end
    local function clearTip(self)
        if not tipOwner or self and tipOwner~=self then return end
        local owner=tipOwner
        tipOwner=nil
        if GameTooltip and (G.read(GameTooltip.IsOwned,GameTooltip,owner) or G.read(GameTooltip.GetOwner,GameTooltip)==owner) then
            ui.hideTip()
        end
    end
    local function hide()
        clearTip()
        if not f then return end
        if f.dragging then f:StopMovingOrSizing();f.dragging=nil end
        f:Hide()
    end
    local function stop()
        monitor:SetScript("OnUpdate",nil)
        hide()
    end
    -- The hidden panel receives no OnUpdate. Use its existing combat listener
    -- for cheap visibility checks and refresh quest data only when visible.
    local elapsed,check=0,0
    local function tick(_,dt)
        check=check+dt;elapsed=elapsed+dt
        if check<.15 then return end
        check=0
        if covered() then
            if f:IsShown() then hide() end
        elseif not f:IsShown() or elapsed>=4 then
            elapsed=0
            if not ns.Trap("Tracked quests",H.refresh) then stop() end
        end
    end
    local function preview(c,id)
        clearTip()
        ns.QuestMap.showQuest(c,id)
        if covered() then hide() end
    end
    local box,label,button,bar=ui.box,ui.label,ui.button,ui.bar
    local mint,gold,ink,dim="6ee0c6","f0c989","ecf4f7","adbfcb"
    local function selectRow(self,mouse)
        local c=J.player()
        local v=self.record
        if not c or not current() or not v then return end
        if ns.QuestMap and ns.QuestMap.modified(mouse) then preview(c,v.id);return end
        if IsShiftKeyDown and IsShiftKeyDown() then
            H.star(c,v.id);ns.Changed()
        elseif mouse=="RightButton" then
            if c.guideWatch==v.id then N.clear(c)
            else
                Q.follow(c,v.id)
                if c.guideWatch~=v.id then Q.open(c,v.id,4) end
            end
            H.refresh()
        else
            Q.open(c,v.id)
            if covered() then hide() end
        end
    end
    local function layout(list,grouped)
        if not grouped then return list end
        local order,byZone,slots={},{},{}
        for _,v in ipairs(list) do
            local g=byZone[v.zone]
            if not g then
                g={name=v.zone,ready=0}
                order[#order+1]=g;byZone[v.zone]=g
            end
            g[#g+1]=v;v.group=g
            if v.live and v.live.done then g.ready=g.ready+1 end
        end
        for _,g in ipairs(order) do
            if f.collapsed[g.name] then slots[#slots+1]={group=g}
            else for _,v in ipairs(g) do slots[#slots+1]=v end end
        end
        return slots
    end
    local function tip(b,title,note)
        b:SetScript("OnEnter",function(self) tipOwner=self;ui.tip(self,title,note) end)
        b:SetScript("OnLeave",clearTip)
    end
    local function make()
        f=CreateFrame("Frame","ForeverAccountBookQuests",UIParent)
        f.monitor=monitor
        f:SetSize(width,290);f:SetMovable(true);f:SetClampedToScreen(true)
        f:SetFrameStrata("MEDIUM");f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self) if not J.opts().lock then self.dragging=true;self:StartMoving() end end)
        f:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing();self.dragging=nil
            local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
            if x and a then J.opts().qx=x-a/self:GetScale();J.opts().qy=y-b/self:GetScale() end
        end)
        f.bg=box(f,0,0,width,290,"091521")
        box(f,0,0,width,2,mint);box(f,10,10,3,19,gold)
        f.heading=label(f,20,5,122,28,14,ink)
        f.zones=button(f,143,6,58,25,"",function()
            if current() then J.opts().questZones=not J.opts().questZones;H.refresh();ns.Changed() end
        end)
        tip(f.zones,"Group by zone","Switch between the priority list and foldable zone groups.")
        f.open=button(f,204,6,65,25,"Guide",function(_,mouse)
            if current() then
                ns.VisitCharacter(ns.key,52,mouse=="RightButton" and 4 or 1)
                if covered() then hide() end
            end
        end)
        f.open:RegisterForClicks("LeftButtonUp","RightButtonUp")
        tip(f.open,"Quest tracker","Click for the full list. Right-click for display settings.")
        f.fold=button(f,272,6,38,25,"-",function() J.opts().qFold=not J.opts().qFold;H.refresh() end)
        f.close=button(f,313,6,38,25,"×",H.toggle)
        f.xp=label(f,10,35,340,18,11,dim)
        f.bar=bar(f,10,55,340,4)
        f.rows={};f.headers={}
        for i=1,6 do
            local h=button(f,8,0,344,23,"",function(self)
                if not current() or not self.group then return end
                local zone=self.group.name
                f.collapsed[zone]=not f.collapsed[zone] or nil;H.refresh()
            end)
            h.cap:SetJustifyH("LEFT");h.cap:SetWidth(242)
            h.summary=label(h,248,0,90,23,11,mint,nil,"RIGHT")
            ui.color(h.bg,"1c4250")
            tip(h,"Zone","Click to fold or expand this zone.")
            f.headers[i]=h
            local b=button(f,8,0,344,58,"",selectRow)
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b.icon=ui.icon(b,6,8,21,badges.active.file)
            b.fallback=label(b,4,6,25,23,18,gold,nil,"CENTER")
            -- The tracker keeps native state badges and follow / favorite markers.
            b.flag=ui.icon(b,1,22,14)
            b.name=label(b,34,1,177,19,13,ink)
            b.tag=label(b,213,1,77,19,11,gold,nil,"RIGHT")
            b.note=label(b,34,19,212,18,11,dim)
            b.count=label(b,212,19,78,18,11,mint,nil,"RIGHT")
            b.hint=label(b,34,40,302,17,11,dim)
            b.bar=bar(b,34,37,256,2)
            b.map=button(b,296,5,43,29,"Map",function()
                if current() and b.record and ns.QuestMap then preview(f.c,b.record.id) end
            end)
            tip(b.map,"World map","Preview the next known step. Your compass target stays in place.")
            b:SetScript("OnEnter",function(self)
                local v=self.record
                tipOwner=self
                if v then ui.tip(self,v.title,v.note.."\n"..v.extra.."\nClick for steps   •   Shift-click to pin\nRight-click to toggle directions. Ctrl-click for World Map.") end
            end)
            b:SetScript("OnLeave",clearTip)
            f.rows[i]=b
        end
        f.empty=label(f,10,67,340,33,12,dim)
        f.prev=button(f,8,0,53,23,"<",function() if current() then f.page=(f.page-2)%f.pages+1;H.refresh() end end)
        f.next=button(f,299,0,53,23,">",function() if current() then f.page=f.page%f.pages+1;H.refresh() end end)
        f.pageInfo=label(f,65,0,230,23,12,dim,nil,"CENTER")
    end
    local function alpha(texture)
        if texture.SetAlpha then texture:SetAlpha(opacity()/100) end
    end
    local function draw(b,v,y,compact,i)
        local height=compact and 41 or 58
        b.record=v;b:SetHeight(height);b.bg:SetHeight(height)
        place(b,f,8,y)
        local ready=v.live and v.live.done
        local art=badge(v)
        if b.badge~=art then
            local shown=setBadge(b.icon,art)
            ui.visible(b.icon,shown);ui.visible(b.fallback,not shown)
            b.fallback:SetText(art.text)
            b.badge=shown and art or nil
        end
        ui.visible(b.flag,v.follow or v.star)
        if v.follow or v.star then b.flag:SetTexture(v.follow and 134269 or 133784) end
        local size=textSize()+(J.opts().large and 1 or 0)
        b.name:SetFont(STANDARD_TEXT_FONT,13+size,"")
        b.note:SetFont(STANDARD_TEXT_FONT,11+size,"")
        b.hint:SetFont(STANDARD_TEXT_FONT,11+size,"")
        b.name:SetText(v.title);b.note:SetText(v.note);b.tag:SetText(v.tag)
        b.note:SetWidth(v.count and 176 or 256)
        b.count:SetText(v.count or "")
        ui.visible(b.hint,not compact)
        b.hint:SetText(v.hint~="" and v.hint or v.zone)
        ui.paint(b.tag,(ready or v.near) and mint or gold);b.bar(v.progress,mint)
        ui.color(b.bg,v.follow and "21594f" or v.near and "153947" or i%2==1 and "132c3d" or "102433")
        alpha(b.bg);b:Show()
        return y+height+3
    end
    function H.refresh()
        local c=J.player()
        local dungeon=J.sessions[c] and J.sessions[c].run
        if not c or not opt("questOverlay",false) or inCombat() or
            (dungeon and dungeonMode()=="Hide") then
            stop()
            return
        end
        if not f then make() end
        monitor:SetScript("OnUpdate",tick)
        if covered() then hide();return end
        if f.dragging then return end
        local o=J.opts()
        local compact=o.questSmall or dungeon and dungeonMode()=="Compact"
        if f.c~=c then f.collapsed={} end
        if f.c~=c or f.grouped~=o.questZones or f.pinned~=o.questPinOnly or f.limit~=o.questRows then f.page=1 end
        f.c=c;f.grouped=o.questZones;f.pinned=o.questPinOnly;f.limit=o.questRows
        local list=H.entries(c,o.questPinOnly and 2 or 1)
        if o.questPinOnly then
            for i=#list,1,-1 do
                if list[i].done and not list[i].live then table.remove(list,i) end
            end
        end
        local slots=layout(list,o.questZones)
        local limit=math.max(2,math.min(6,math.floor(tonumber(o.questRows) or 4)))
        f.pages=math.max(1,math.ceil(#slots/limit));f.page=math.min(f.page,f.pages)
        local pace=opt("questPace",true) and c.xpMax and c.xpMax>0 and c.xp and (c.level or 0)<60
        local y=pace and 65 or 37
        f.zones.cap:SetText(o.questZones and "List" or "Zones")
        f.fold.cap:SetText(o.qFold and "+" or "-")
        f.heading:SetText((o.questPinOnly and "Pinned" or "Quests").."   /   "..#list)
        ui.visible(f.xp,pace and not o.qFold)
        if pace and not o.qFold then
            local rate,eta=ns.Activity.pace(c)
            local fraction=math.min(1,c.xp/c.xpMax)
            f.xp:SetText(string.format("Lv %d    %.1f%%",c.level,100*fraction)..(rate and "   •   "..rate.." XP/h" or "")..(eta and "   •   "..J.duration(eta).." left" or ""))
            f.bar(fraction,mint)
        else f.bar(nil) end
        local start=(f.page-1)*limit
        local last,rows,headers=nil,0,0
        if not o.qFold then
            for i=start+1,math.min(start+limit,#slots) do
                local v=slots[i]
                if v.group and last~=v.group then
                    last=v.group;headers=headers+1
                    local h=f.headers[headers]
                    h.group=last
                    place(h,f,8,y);y=y+25
                    h.cap:SetText((f.collapsed[last.name] and "  +   " or "  -   ")..last.name.."  ("..#last..")")
                    h.summary:SetText(last.ready>0 and last.ready.." ready" or "")
                    alpha(h.bg);h:Show()
                end
                if v.id then rows=rows+1;y=draw(f.rows[rows],v,y,compact,rows) end
            end
        end
        for i=rows+1,#f.rows do f.rows[i].record=nil;f.rows[i]:Hide() end
        for i=headers+1,#f.headers do f.headers[i].group=nil;f.headers[i]:Hide() end
        ui.visible(f.empty,#list==0 and not o.qFold)
        if #list==0 then
            place(f.empty,f,10,y);y=y+37
            f.empty:SetText(o.questPinOnly and "No open pins. Shift-click a Smart list row." or "Open Guide to add quests to your route.")
        end
        local paged=not o.qFold and f.pages>1
        ui.visible(f.prev,paged);ui.visible(f.next,paged);ui.visible(f.pageInfo,paged)
        if paged then
            place(f.prev,f,8,y);place(f.next,f,299,y);place(f.pageInfo,f,65,y)
            f.pageInfo:SetText("Page "..f.page.." / "..f.pages);y=y+23
        end
        local height=o.qFold and 37 or y+6
        f.bg:SetSize(width,height);f:SetSize(width,height);alpha(f.bg)
        f:SetScale(compact and .85 or 1);f:ClearAllPoints()
        if o.qx and o.qy then f:SetPoint("CENTER",UIParent,"CENTER",o.qx,o.qy)
        else
            -- Both layouts reserve the same number of possible zone headers.
            -- A large log in one zone needs only one header on any page.
            local zones,heads={},0
            for _,v in ipairs(list) do
                if not zones[v.zone] then zones[v.zone]=true;heads=heads+1 end
                if heads==limit then break end
            end
            local peak=(pace and 65 or 37)+6+(#list>limit and 23 or 0)+25*heads+
                math.max(1,math.min(limit,#list))*(compact and 44 or 61)
            local x,y=defaultPosition(f,peak)
            f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
        end
        f:Show()
    end
    monitor:RegisterEvent("PLAYER_REGEN_DISABLED")
    monitor:SetScript("OnEvent",stop)
end
