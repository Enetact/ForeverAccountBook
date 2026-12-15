-- Shared controls for finder, actions, account shortcuts and compact companion.
local _,ns=...
local G,P,J,I=ns.Gear,ns.Planner,ns.Journey,ns.Insights
local mint,gold,ink,dim,navy,deep="6ee0c6","f0c989","ecf4f7","adbfcb","091521","102433"
function ns.Workbench(f,ui)
    local at,box,icon,label,button,bar=ui.at,ui.box,ui.icon,ui.label,ui.button,ui.bar
    local visible,color,paint,go=ui.visible,ui.color,ui.paint,ns.Navigate
    local shade=at(CreateFrame("Button",nil,f),f,0,0,1024,664)
    shade:SetFrameLevel(f:GetFrameLevel()+50)
    local dark=at(shade:CreateTexture(nil,"BACKGROUND"),shade,0,0,1024,664)
    dark:SetColorTexture(.015,.04,.07,.8)
    shade:SetScript("OnClick",function() shade:Hide() end)
    local panel=at(CreateFrame("Frame",nil,shade),shade,266,68,613,529)
    panel:EnableMouse(true)
    box(panel,0,0,613,529,"13283a");box(panel,0,0,613,2,mint)
    panel.title=label(panel,19,13,514,30,18,ink)
    button(panel,556,12,41,32,"×",function() shade:Hide() end)
    panel.entries={}
    for i=1,26 do
        local x=17+(i-1)%2*292
        local b=button(panel,x,52+math.floor((i-1)/2)*36,286,34,"",function(self)
            local chosen=self.choice
            shade:Hide()
            if chosen then chosen.fn() end
            ui.draw()
        end)
        b.art=icon(b,6,5,24)
        b.text=label(b,38,2,244,30,13,ink)
        panel.entries[i]=b
    end
    shade:Hide();f.menu=panel;f.overlay=shade
    local function menu(title,entries)
        panel.title:SetText(title)
        for i,b in ipairs(panel.entries) do
            local v=entries[i]
            b.choice=v
            visible(b,v)
            if v then
                b.text:SetText((v.on and "•   " or "")..v.name)
                ns.PaintIcon(b.art,v.art or (v.on and 132272 or 134400),v.itemID)
                color(b.bg,v.on and "21594f" or "19354a")
                paint(b.text,v.on and mint or ink)
            end
        end
        ui.hideTip();shade:Show()
    end
    ns.Explore.menu=menu
    local function entry(name,fn,art,on,itemID) return {name=name,fn=fn,art=art,on=on,itemID=itemID} end
    local function switch(n,m) return function() go(n,m) end end
    function ns.RunFilterMenu(c,mode)
        local choices={}
        for i,label in ipairs(ns.Play.scopes) do
            choices[i]=entry(label,function()
                ns.Play.scope[c]=i
                go(71,mode)
            end,133739,(ns.Play.scope[c] or 1)==i)
        end
        menu("Include visits",choices)
    end
    function ns.ItemMenu(c,r)
        local fav=c.bookFav and c.bookFav[r.id]
        local a=G.sources()[r.id]
        local entries={
            entry("Compare item",function() I.open(c,r) end,G.icon(r.id),nil,r.id),
            entry(J.tracked(c,r.id) and "Remove goal" or "Track item",function() I.track(c,r) end,132620),
            entry(fav and "Remove favorite" or "Save favorite",function() I.saved(c,r) end,133784),
            entry("Other sources",function() I.open(c,r);go(35,2) end,134269),
            entry("Market history",function() ns.MarketOpen(c,r.id) end,133785),
            entry("Toggle price watch",function() ns.MarketWatch(c,r.id,r.name) end,133784),
            entry("Search account",function() go(31);f.edit:SetText(tostring(r.id)) end,133633),
            entry("Other gear for this slot",function() I.find(c,r.slot) end,132637),
            entry("Enchants for this slot",function() I.find(c,r.slot,nil,3) end,136244)
        }
        entries[#entries+1]=entry("Loot history",function() ns.Encounters.item(c,r.id) end,133739)
        entries[#entries+1]=entry("Write item note",function() ns.Explore.write(c,"item",r.id,r.name) end,134332)
        entries[#entries+1]=entry("Add to packing list",function() ns.Pack.adjust(c,r,1) end,132625)
        entries[#entries+1]=entry("Craft routes",function() ns.Supplies.open(c,r.id) end,134708)
        entries[#entries+1]=entry("Locate in Bag atlas",function() ns.BagAtlas.show(c,r.id,r.name) end,133633)
        entries[#entries+1]=entry("Inspect bags and bank",function() ns.Pack.open(c,r.id) end,133633)
        if a then entries[#entries+1]=entry("Boss loot",function() go(16,3,a.dungeon,a.boss) end,133741) end
        if r.questID then
            entries[#entries+1]=entry("Open quest guide",function() ns.Guide.open(c,r.questID) end,134400)
            entries[#entries+1]=entry("Track quest",function() ns.Guide.pin(c,r.questID) end,132620)
        end
        entries[#entries+1]=entry("Find spare supplies",function() ns.Transfers.open(c,r.id) end,133633)
        entries[#entries+1]=entry(ns.BagReview.kept(c,r.id) and "Remove manual keep" or "Keep in bag review",function() ns.BagReview.toggle(c,r.id) end,132625)
        if r.slot and G.labels[r.slot] then
            entries[#entries+1]=entry("Compare as left item",function() ns.GearCompare.pick(c,r,1) end,132637)
            entries[#entries+1]=entry("Compare as right item",function() ns.GearCompare.pick(c,r,2) end,132637)
            entries[#entries+1]=entry("Try in Loadout lab",function() ns.Loadouts.add(c,r,r.slot) end,132637)
            entries[#entries+1]=entry("Why this score?",function() ns.GearReasons.open(c,r) end,132637)
        end
        entries[#entries+1]=entry("Add one to shopping",function()
            if ns.Shopping.add(c,r,1) then ns.Navigate(114,1) end
        end,133633)
        menu(r.name,entries)
    end
    local function choose(c,k)
        local entries={}
        if k=="slot" then
            local selected=I.pref(c,k)
            local worn=G.inventory(c).worn
            entries[1]=entry("Every slot",function() I.set(c,k,nil);ui.reset() end,132637,not selected)
            for _,n in ipairs(G.slots) do
                local v=worn[n]
                entries[#entries+1]=entry(G.labels[n].."   •   "..(v and G.title(v) or "Empty"),function()
                    I.set(c,k,n)
                    if P.mode==1 then P.mode=2 end
                    ui.reset()
                end,v and (v.icon or G.icon(v.id)) or 132637,selected==n,v and v.id)
            end
        else
            local values=({source=I.sources,order=I.orders,filter=I.show})[k]
            local graphics={134269,133633,133741,134400,136241,133784,133785,132272,134269,132341,132485}
            for i,v in ipairs(values) do
                entries[#entries+1]=entry(v,function()
                    I.set(c,k,v)
                    if P.mode==3 or P.mode==4 then P.mode=2 end
                    ui.reset()
                end,graphics[i],I.pref(c,k,values[1])==v)
            end
        end
        menu(({slot="Which slot would you like to replace?",source="Where can you get it?",order="Sort comparisons",filter="Show items"})[k],entries)
    end
    local function first(c)
        if ui.page()==26 then choose(c,"slot") else go(26) end
    end
    f.tools={}
    for i=1,4 do
        local b=button(f,222+(i-1)*198,77,190,88,"",function(self) if self.launch then self.launch() end end)
        b.rail=box(b,0,0,190,3,mint)
        b.art=icon(b,11,15,26)
        b.art:SetTexCoord(.06,.94,.06,.94)
        b.kicker=label(b,45,12,140,26,11,mint)
        b.main=label(b,10,40,171,24,15,ink)
        b.sub=label(b,10,64,173,20,11,dim)
        b:SetScript("OnEnter",function(self)
            if ui.page()>=119 then
                ui.tip(self,self.kicker:GetText(),self.main:GetText().."\n"..self.sub:GetText())
            end
        end)
        b:SetScript("OnLeave",ui.hideTip)
        f.tools[i]=b
    end
    local function tile(i,k,v,subtitle,id,fn,tint,itemID,slot)
        local b=f.tools[i]
        b.kicker:SetText(k);b.main:SetText(v);b.sub:SetText(subtitle)
        ns.PaintIcon(b.art,id,itemID,slot)
        b.launch=fn
        color(b.bg,i==1 and "153947" or "132c3d")
        color(b.rail,tint or mint);paint(b.kicker,tint or mint)
        b:Show()
    end
    f.action=button(f,649,181,59,32,"",function(self) if self.launch then self.launch() end end)
    function f:toolbar(c,t)
        local inv=G.inventory(c)
        for _,b in ipairs(f.tools) do b:Hide() end
        local function action(s,fn) f.action.cap:SetText(s);f.action.launch=fn;f.action:Show() end
        f.action:Hide()
        if t>=102 then return ns.Track.toolbar(c,t,P.mode,tile,action,menu,entry) end
        if t>=91 then return ns.Kit.toolbar(c,t,P.mode,tile,action,menu,entry) end
        if t>=84 then return ns.Focus.toolbar(c,t,P.mode,tile,action,menu,entry) end
        if t>=74 then return ns.Explore.toolbar(c,t,P.mode,tile,action,menu,entry) end
        if t>=62 then return ns.Play.toolbar(c,t,P.mode,tile,action) end
        if t>=50 then return ns.Toolkit.toolbar(c,t,P.mode,tile,action) end
        if t>=38 then return ns.Guide.toolbar(c,t,P.mode,tile,action) end
        if t==1 then action(ns.T("Start"),switch(61))
        elseif t==2 then action("Compare",switch(79))
        elseif t==21 then action("Supply",switch(64))
        elseif t==7 or t==20 then action("Goals",switch(66))
        elseif t==36 or t==27 then action("Trips",switch(62))
        elseif t==23 then action("Pack",switch(70))
        elseif t==30 then action("Rank",switch(71))
        elseif t==8 then action("Paths",switch(58))
        elseif t==3 then action("Browse",switch(69))
        elseif t==5 then
            action("Guide",switch(38))
            if ns.QuestMap then return ns.QuestMap.toolbar(c,tile) end
        elseif t==6 then action("Guide",switch(38,4))
        elseif t==19 then action("Guide",switch(38,4))
        elseif t==22 then action("Gold",switch(42))
        elseif t==14 then action("Slot",function() I.find(c,P.slot) end)
        elseif t==15 then action("Spec",switch(28,3))
        elseif t==16 then action("Filters",switch(34,3))
        elseif t==24 then action("Prefs",switch(34))
        elseif t==25 then action("Later",switch(80))
        elseif t==35 and I.detail and I.detail.slot and not I.detail.questID then action("Pair",function() ns.GearCompare.pick(c,I.detail,1) end)
        elseif t==35 and I.detail and I.detail.questID then action("Quest",function() ns.Guide.open(c,I.detail.questID) end)
        elseif t==26 then action("Reset",function() c.finder=nil;ui.reset();ui.draw() end)
        elseif t==29 then action("Float",function() J.opts().companion=not J.setting("companion",true);ns.ApplyOptions() end)
        end
        if t==16 or t==29 then
            local target=t==16 and P.dungeon
            tile(1,"DUNGEON PREP",target and target.name or "Choose instance","Keys, quests and loot",134344,function()
                if target then ns.Expeditions.open(c,target) else go(55) end
            end)
            tile(2,"GROUP FINDER","Plan a group","Party and roles",132485,switch(45,3),gold)
            if target then
                tile(3,"DUNGEON MAPS",target.name,"Floors and boss list",134269,function() ns.DungeonMap.open(c,target,P.boss) end,"91cafe")
                tile(4,"BOSS JOURNAL",P.boss and P.boss.name or "Encounters","Review kills and loot",133739,function()
                    if P.boss then ns.Encounters.open(c,P.boss,target) else go(74) end
                end,"d8b2ff")
            else
                tile(3,"RUN REVIEW",#(c.visits or {}).." visits","Loot and comparisons",133739,switch(56),"91cafe")
                tile(4,"DUNGEON MAPS","Browse instances","Floors and boss list",134269,switch(78),"d8b2ff")
            end
        elseif t==26 then
            local slot=I.pref(c,"slot");local v=inv.worn[slot]
            tile(1,"SLOT   +",G.labels[slot] or "Every slot",v and G.title(v) or "Choose equipment",v and (v.icon or G.icon(v.id)) or 132637,function() choose(c,"slot") end,nil,v and v.id,slot)
            if P.mode==3 then
                local profile,automatic=G.upgradeProfile(c)
                tile(2,"LEVEL",tostring(c.level or "?"),"Review requirements",136244,switch(9),gold)
                tile(3,automatic and "ENCHANT SPEC" or "PLAN ONLY",profile and profile.name or "Unknown","Review profiles",132341,switch(28,3),"91cafe")
                tile(4,"GUIDE","Item effects","Check your gear",133741,switch(14),"d8b2ff")
            else
                tile(2,"SOURCE   +",I.pref(c,"source","Any source"),"Drops, quests, AH...",134269,function() choose(c,"source") end,gold)
                tile(3,"SHOW   +",P.mode==4 and "Saved" or I.pref(c,"filter","Suggestions"),"Filter results",132620,function() choose(c,"filter") end,"91cafe")
                tile(4,"SORT   +",I.pref(c,"order","Recommended"),"Choose priority",133741,function() choose(c,"order") end,"d8b2ff")
            end
        elseif t==35 and I.detail then
            local r=I.detail
            local replacing,_,old=I.replacement(c,r)
            tile(1,"EQUIPPED",replacing,r.oldScore and string.format("%.2f points",r.oldScore) or "Unscored",old and old.icon or 132637,switch(14),nil,old and old.id,r.slot)
            tile(2,"CANDIDATE",r.name,r.score and string.format("%.2f points",r.score) or "Inspect item",G.icon(r.id),function() ns.ItemMenu(c,r) end,gold,r.id,r.slot)
            local _,verdict=I.acquisition(c,r)
            tile(3,"DIFFERENCE",r.gain and G.formatGain(r.gain).." points" or "Review",verdict or "Partial data",132272,switch(28),verdict=="Potential" and gold or r.gain and r.gain<0 and "ff9982" or mint)
            tile(4,"SHORTLIST",J.tracked(c,r.id) and "Tracked" or "Track item","Toggle goal",132620,function() I.track(c,r);ui.draw() end,"d8b2ff")
        elseif t==1 or t==36 then
            local name,sub,to,m=I.journal(c)
            local p,automatic=G.upgradeProfile(c)
            local label=automatic and (c==J.player() and "ACTIVE BUILD" or "SAVED BUILD") or "PLAN ONLY"
            tile(1,"NEXT STEP",name,sub,134269,switch(to,m))
            tile(2,label,p and p.name or "Check talents",c.talents and c.talents.points and table.concat(c.talents.points," / ") or "Plan only",132341,switch(28,3),gold)
            tile(3,"PROGRESS",c.xpMax and c.xpMax>0 and string.format("%.1f%% XP",100*(c.xp or 0)/c.xpMax) or "Level "..(c.level or "?"),"XP pace and sessions",133743,switch(51),"91cafe")
            if t==1 then
                tile(4,"GAME PLAN",c.zone or "Level "..(c.level or "?"),"Trips, quests and tasks",134269,switch(68),"d8b2ff")
            else
                tile(4,"BAGS",J.free(c) and J.free(c).." slots free" or "Scan inventory",J.money(c.money),133633,switch(31),"d8b2ff")
            end
        elseif t==14 or t==25 then
            local n=P.slot or 1
            local a=inv.worn[n]
            tile(1,"FIND UPGRADES",t==14 and G.labels[n] or "All sources",t==14 and (a and G.title(a) or "Choose a slot") or "Compare by slot",a and t==14 and a.icon or 132637,function() I.find(c,t==14 and n or nil) end)
            tile(2,"ENCHANTS","Level "..(c.level or "?"),"Slot recommendations",136244,function() I.find(c,t==14 and n or nil,nil,3) end,gold)
            tile(3,"SCORING",c.bookStyle or "Auto","Adjust weights",134063,switch(28),"91cafe")
            tile(4,"TARGETS","Weak slots","Ranked by stat gain",132620,switch(36,2),"d8b2ff")
        end
    end
end

-- Small, draggable, passive companion. All buttons only navigate this add-on.
function ns.InstallCompanion(ui)
    local frame,toast,last,targets
    local box,label,button=ui.box,ui.label,ui.button
    local function location(f)
        local o=J.opts()
        f:ClearAllPoints()
        if o.cx and o.cy then f:SetPoint("CENTER",UIParent,"CENTER",o.cx,o.cy)
        else f:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-40,-215) end
    end
    local function make()
        local f=CreateFrame("Frame","ForeverAccountBookCompanion",UIParent)
        f:SetSize(310,245);f:SetFrameStrata("MEDIUM")
        f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self) if not J.opts().lock then self:StartMoving() end end)
        f:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing()
            local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
            if x and a then J.opts().cx=x-a;J.opts().cy=y-b end
        end)
        location(f)
        box(f,0,0,310,43,navy);box(f,0,0,310,2,gold)
        f.head=label(f,9,4,199,22,14,ink)
        f.time=label(f,9,24,202,17,11,mint)
        button(f,220,7,36,29,"−",function() J.opts().fold=not J.opts().fold;ns.RefreshCompanion() end)
        button(f,261,7,39,29,"×",function() J.opts().companion=false;f:Hide() end)
        local body=ui.at(CreateFrame("Frame",nil,f),f,0,43,310,202)
        f.body=body
        box(body,0,0,310,202,"102433");f.rows={}
        for i=1,5 do
            local b=button(body,7,4+(i-1)*31,296,30,"",function(self)
                if self.boss then ns.VisitCharacter(ns.key,16,3,self.instance,self.boss) end
            end)
            b.name=label(b,6,2,220,26,12,ink)
            b.tag=label(b,228,2,62,26,12,mint,nil,"RIGHT")
            f.rows[i]=b
        end
        button(body,7,163,93,31,"Bosses",function() ns.VisitCharacter(ns.key,29,2) end)
        button(body,108,163,92,31,"Quests",function() ns.VisitCharacter(ns.key,29,3) end)
        button(body,207,163,96,31,"Targets",function() ns.VisitCharacter(ns.key,29,4) end)
        local wait=0
        f:SetScript("OnUpdate",function(_,elapsed)
            wait=wait+elapsed
            if wait<1 then return end
            wait=0
            local c=J.player()
            local s=J.sessions[c]
            if s and s.run then
                f.time:SetText(J.duration(J.clock()-s.run.start).."    •    "..s.run.xp.." XP    •    "..(J.free(c) or "?").." free")
            end
        end)
        return f
    end
    function ns.RefreshCompanion()
        local c=J.player()
        local s=J.sessions[c]
        local t=s and s.run
        if not t or not J.setting("companion",true) or (G.read(InCombatLockdown) and J.setting("quiet",true)) then
            if frame then frame:Hide() end
            return
        end
        if G.read(InCombatLockdown) then return end
        frame=frame or make()
        local f=frame;local d=J.here(c)
        f.head:SetText(t.name)
        local fold=J.opts().fold
        f:SetHeight(fold and 43 or 245)
        ui.visible(f.body,not fold)
        f.time:SetText(J.duration(J.clock()-t.start).."    •    "..t.xp.." XP    •    "..(J.free(c) or "?").." free")
        local now=J.clock()
        if d and (not targets or not last or last.d~=d or last.c~=c or now-last.at>=5 or last.gear~=c.gear or last.level~=c.level or last.talents~=c.talents) then
            local _,counts=I.localTargets(c,d)
            targets=counts;last={d=d,c=c,at=now,gear=c.gear,level=c.level,talents=c.talents}
        end
        local sorted={}
        for _,boss in ipairs(d and d.bosses or {}) do
            if not t.bosses[boss.name] and (targets[boss.name] or 0)>0 then sorted[#sorted+1]=boss end
        end
        for _,boss in ipairs(d and d.bosses or {}) do
            if t.bosses[boss.name] or (targets[boss.name] or 0)==0 then sorted[#sorted+1]=boss end
        end
        for i,b in ipairs(f.rows) do
            local x=sorted[i];b.boss=x;b.instance=d
            b.name:SetText(x and x.name or (i==1 and "Recording visit" or ""))
            b.tag:SetText(x and (t.bosses[x.name] and "Killed" or (targets[x.name] or 0).." gear") or "")
            ui.paint(b.tag,x and t.bosses[x.name] and dim or mint)
        end
        f:Show()
    end
    local queue={}
    -- Quiet hours or a category mute can begin while another toast is visible.
    local function allowed(title)
        return not J.opts()["mute"..title] and J.setting("notices","Toast")=="Toast"
            and not (ns.Inbox and ns.Inbox.silent(J.player(),title,J.clock()))
    end
    local function showNotice(title,note)
        toast.noticeKind=title
        toast.title:SetText("Forever AccountBook    /    "..title)
        toast.note:SetText(note)
        toast.left=5;toast:Show()
    end
    function ns.Toast(title,note)
        if not toast then
            toast=CreateFrame("Frame",nil,UIParent)
            toast:SetSize(452,57);toast:SetFrameStrata("DIALOG")
            toast:SetPoint("TOP",UIParent,"TOP",0,-75)
            box(toast,0,0,452,57,navy);box(toast,0,0,4,57,mint)
            toast.title=label(toast,14,4,424,21,12,gold)
            toast.note=label(toast,14,24,424,27,13,ink)
            toast:SetScript("OnUpdate",function(self,elapsed)
                self.left=self.left-elapsed
                if self.left<=0 or not allowed(self.noticeKind) then
                    self:Hide()
                    while #queue>0 do
                        local nextNotice=table.remove(queue,1)
                        if allowed(nextNotice[1]) then
                            showNotice(nextNotice[1],nextNotice[2])
                            break
                        end
                    end
                end
            end)
        elseif toast:IsShown() then
            if #queue<5 then queue[#queue+1]={title,note} end
            return
        end
        showNotice(title,note)
    end
    local e=CreateFrame("Frame")
    pcall(e.RegisterEvent,e,"PLAYER_REGEN_DISABLED")
    e:SetScript("OnEvent",function()
        if frame and J.setting("quiet",true) then frame:Hide() end
        if toast then toast:Hide() end
        queue={}
    end)
end
-- Append to existing tooltip data only. Never request or change another unit's inventory.
local function itemTooltip(tip,data)
    if tip~=GameTooltip or not J.setting("tooltips",true) or G.read(InCombatLockdown) then return end
    if not data or (issecretvalue and (issecretvalue(data) or issecretvalue(data.id))) then return end
    local id=data.id
    local c=J.player()
    if not c or type(id)~="number" then return end
    local n,alt,unknown=0,0,0
    for _,a in pairs(ForeverAccountBookDB.characters) do
        local q=G.inventory(a).quantities[id]
        if q then
            local total=q.gear+q.bags+q.bank
            if a==c then n=total else alt=alt+total end
        end
        if not a.bankAt then unknown=unknown+1 end
    end
    if ns.Progress and n>0 then ns.Progress.tooltip(tip,c,id) end
    if n+alt>0 or J.tracked(c,id) then
        tip:AddLine("AccountBook   •   "..n.." here   •   "..alt.." on alts"..(J.tracked(c,id) and "   •   Tracked" or ""),.41,.86,.78,true)
        if unknown>0 then tip:AddLine(unknown.." banks unscanned",.58,.72,.8,true) end
    end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    ns.Trap("Tooltip registration",TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Item,function(t,d)
        ns.Trap("Account tooltip",itemTooltip,t,d)
    end)
end
