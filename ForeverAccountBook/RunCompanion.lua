-- Read the current Journey visit or preview one atlas wing. No new event
-- collector, party inspection or gameplay actions are needed for the tracker.
local _,ns=...
local G,J,P=ns.Gear,ns.Journey,ns.Planner
local B,S=ns.Expeditions.prep,ns.Splits
local R={};ns.RunCompanion=R
local preview=setmetatable({},{__mode="k"})
local function row(name,note,kind,value,action,icon,extra)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133739,extra=extra or note}
end
local function go(tab,mode) return function() ns.Navigate(tab,mode) end end
local function board(c) return B.lookup(c.dungeonChoice) or B.selected(c) end
function R.open(c,d,mode)
    if not c then return end
    local wing=B.lookup(type(d)=="table" and d.name or d)
    if d and not wing then ns.DungeonPrep.open(c);return end
    preview[c]=wing and {wing=wing,active=B.active(c)} or nil
    ns.Navigate(115,mode or 1)
end
function R.board(c)
    local d=board(c)
    if d then R.open(c,d) else ns.DungeonPrep.open(c) end
end
function R.toggle(c)
    if not c then return end
    c.companionHUD=not c.companionHUD
    if R.refresh then R.refresh() end
    if ns.Changed then ns.Changed() end
end
local function selectVisit(c,liveOnly)
    local active=B.active(c)
    local pick=preview[c]
    if pick and pick.active~=active then preview[c]=nil;pick=nil end
    if pick and not liveOnly then return nil,pick.wing,"Preview" end
    local t=active or not liveOnly and (c.visits or {})[1]
    if t then return t,ns.Hunts.resolve(t),active and "Live" or "Latest" end
    local d=not liveOnly and board(c) or nil
    return nil,d,d and "Preview" or "No visit"
end
local function duration(t,live)
    if not t then return end
    local n
    if live and t.start then n=J.clock()-t.start
    else n=t.elapsed or t.finish and t.start and t.finish-t.start end
    if type(n)=="number" and n>=0 and n<math.huge then return n end
end
-- A target is an item ID, not a drop row. Two planned copies and explicit
-- quantities take the larger requirement, including across overlapping plans.
local function targets(c)
    local goals={}
    local function add(id,want,tag,rank)
        if not id then return end
        local a=goals[id] or {want=0}
        goals[id]=a
        if not a.rank or rank<a.rank then a.tag=tag;a.rank=rank end
        a.want=math.max(want or 1,a.want)
    end
    for _,v in ipairs(c.goals or {}) do if v.kind=="item" then add(v.id,v.qty,"Goal",1) end end
    for id in pairs(c.bookFav or {}) do add(id,1,"Favorite",2) end
    local function plan(p,tag,rank)
        local slots={}
        for _,v in pairs(p.items or {}) do
            slots[v.id]=(slots[v.id] or 0)+1
            add(v.id,slots[v.id],tag,rank)
        end
    end
    local chosen=G.plan(c)
    plan(chosen,"Gear plan",3)
    local active,automatic=G.upgradeProfile(c)
    if active and automatic and active~=chosen then plan(active,"Active spec",4) end
    return goals
end
local function order(a,b)
    if a.state~=b.state then return a.state<b.state end
    if a.rank~=b.rank then return a.rank<b.rank end
    return a.id<b.id
end
local fields={"needed","uncertain","owned"}
local function status(s,a)
    local key=fields[a.state]
    s[key]=s[key]+1
end
local function atlas(c,s)
    local goals=targets(c)
    local inv=G.inventory(c).quantities
    local complete=c.gear and c.bags and c.bank
    local names,known={},{}
    for _,b in ipairs(s.dungeon.bosses) do
        local v
        if not b.extra then
            v={boss=b,number=#s.bosses+1,needed=0,uncertain=0,owned=0,attempts=0,failed=0,killed=false}
            s.bosses[v.number]=v
            if names[b.name]==nil then names[b.name]=v else names[b.name]=false end
        end
        for _,item in ipairs(b.items or {}) do
            local a=goals[item.id]
            if a then
                if not known[item.id] then
                    known[item.id]=true
                    local q=inv[item.id]
                    a.have=q and q.gear+q.bags+q.bank or 0
                    a.state=a.have>=a.want and 3 or complete and 1 or 2
                    a.sources={};a.item=item;a.id=item.id
                    a.name=item.name or ("Item #"..item.id)
                    s.items[#s.items+1]=a
                    status(s,a)
                end
                if a.last~=b then
                    a.last=b
                    a.sources[#a.sources+1]=b.name
                    if v then
                        status(v,a)
                        if not v.best or order(a,v.best) then v.best=a;v.highlight=a.name end
                    end
                end
            end
        end
    end
    table.sort(s.items,order)
    s.total=#s.bosses
    return names
end
local function timing(s,names)
    local t=s.visit
    if not t then return end
    local function valid(n)
        return type(n)=="number" and n>=0 and n<math.huge and (not s.elapsed or n<=s.elapsed)
    end
    for _,e in ipairs(t.encounters or {}) do
        local v=names[e.name]
        if v then
            v.attempts=v.attempts+1
            if e.result=="Kill" then
                v.killed=true
                local at=t.start and e.finish and e.finish-t.start
                if valid(at) and (not v.atSeconds or at<v.atSeconds) then v.atSeconds=at end
            elseif e.result=="Failed" then v.failed=v.failed+1 end
        end
    end
    for name,at in pairs(t.bosses or {}) do
        local v=names[name]
        if v and valid(at) then
            v.killed=true
            v.attempts=math.max(1,v.attempts)
            v.atSeconds=at
        end
    end
    for _,v in ipairs(s.bosses) do if v.killed then s.kills=s.kills+1 end end
    if s.total>0 then s.progress=s.kills/s.total end
end
-- The quest list uses the same links, faction filters and chain rules as
-- Dungeon board. Reuse it between timer ticks until the quest snapshot changes.
local questCache={}
local function quests(c,s)
    local ctx=ns.Guide.context(c)
    local a=questCache
    if a.ctx~=ctx or a.d~=s.dungeon or a.story~=c.story then
        local rows,counts=B.quests(c,s.dungeon)
        a={ctx=ctx,d=s.dungeon,story=c.story,rows=rows,counts=counts}
        questCache=a
    end
    s.links=a.rows;s.linked=#a.rows
    s.ready=a.counts.turn;s.quests=a.counts.active+s.ready
end
local function model(c,liveOnly)
    local t,d,source=selectVisit(c,liveOnly)
    local s={title=d and d.name or t and t.name or "Choose a wing",source=source,visit=t,dungeon=d,
        live=source=="Live",preview=source=="Preview",unknown=t~=nil and not d,enabled=c.companionHUD==true,
        elapsed=duration(t,source=="Live"),observed=t and t.kills or 0,board=board(c),
        kills=0,total=0,needed=0,uncertain=0,owned=0,quests=0,ready=0,linked=0,
        receipts=t and #(t.receipts or {}) or 0,bosses={},items={},links={}}
    if not d then return s end
    local names=atlas(c,s)
    timing(s,names)
    quests(c,s)
    local pick
    for _,v in ipairs(s.bosses) do
        if not v.killed and (not pick or v.needed>pick.needed or
            v.needed==pick.needed and v.uncertain>pick.uncertain) then pick=v end
    end
    s.next=pick and pick.boss.name
    return s
end
function R.summary(c) return model(c or {}) end
local function targetsText(v)
    return v.needed.." needed  •  "..v.uncertain.." unverified  •  "..v.owned.." owned"
end
local function bossRows(c,s)
    local rows={}
    for i,v in ipairs(s.bosses) do
        local b,d=v.boss,s.dungeon
        local label=s.preview and "Preview" or v.killed and "Recorded" or v.failed>0 and "Tried" or "Unmarked"
        local note=v.highlight or (#(b.items or {}).." atlas items")
        if v.best then note=note.."  •  "..v.best.tag end
        local extra=d.name.."  •  "..label.."\n"..targetsText(v)
        if v.attempts>0 then extra=extra.."\n"..v.attempts.." recorded attempts  •  "..v.failed.." failed" end
        if v.atSeconds then extra=extra.."\nFirst observed kill  •  "..S.format(v.atSeconds) end
        extra=extra.."\nClick for atlas loot. Right-click for encounter history."
        local r=row(b.name,note,label,v.atSeconds and S.format(v.atSeconds) or v.needed>0 and (v.needed.." needed") or "Loot",
            function(mouse)
                if mouse=="RightButton" then ns.Encounters.open(c,b,d) else ns.Navigate(16,3,d,b) end
            end,v.killed and 132272 or 133739,extra)
        for k,x in pairs(v) do r[k]=x end
        r.keywords=d.name.." "..b.name.." "..(v.highlight or "")
        rows[i]=r
    end
    local hint=s.preview and "Wing preview  •  No visit evidence applied." or
        "Atlas order   •   Observed kills only. Right-click for encounter history."
    if s.visit and s.visit.encountersLimited then hint="Encounter history reached its limit. Attempt counts may be incomplete." end
    local empty=s.unknown and (s.observed.." recorded kills. Wing unresolved. Check My drops or choose a preview in Options.")
        or "Choose a wing on Dungeon board, or enter a dungeon to track live progress."
    return rows,hint,empty
end
local function objectiveRows(c,s)
    local rows={}
    for _,link in ipairs(s.links) do
        local r={}
        for k,v in pairs(link) do r[k]=v end
        r.icon=r.value=="Turn in" and 132272 or r.kind=="Access" and 134344 or 134400
        rows[#rows+1]=r
    end
    return rows,(c.active and (s.quests.." logged  •  "..s.ready.." ready") or "Quest log unscanned")..
        "  •  Current character snapshot. Check prerequisites before traveling.",
        s.unknown and "Wing unresolved. Select a preview to see wing-specific quests." or "No linked objectives for this wing."
end
-- A receipt must share an encounter ID with one unambiguous successful
-- encounter in this visit. NPC IDs, nearby timestamps and loot tables cannot
-- establish a recipient or identify a kill.
local function sources(t)
    local names={}
    for _,e in ipairs(t and t.encounters or {}) do
        if e.id and e.name and e.result=="Kill" then
            if names[e.id]==nil then names[e.id]=e.name
            elseif names[e.id]~=e.name then names[e.id]=false end
        end
    end
    return names
end
local function itemRow(c,id,title,note,kind,value,extra)
    local r=row(title,note,kind,value,function(mouse)
        if mouse=="RightButton" then
            if J.tracked(c,id) then ns.Navigate(11,1) else P.pin(c,{id=id,name=title}) end
        else ns.Encounters.item(c,id) end
    end,G.icon(id),extra.."\nClick for item history. Right-click to track or open an existing goal.")
    r.id=id;r.link="item:"..id
    return r
end
local function drops(c,s)
    local t=s.visit
    local rows={}
    local names=sources(t)
    local function receipt(x,legacy)
        local id=x.id
        local boss=names[x.encounter]
        local label=legacy and "Legacy" or "Received"
        local note=legacy and "Older item ID  •  Recipient unverified" or boss or "Source unconfirmed"
        local extra=legacy and "Old visit entry. Quantity, recipient and encounter unknown." or
            (x.encounter and ("Encounter #"..x.encounter) or "Encounter ID unavailable").."  •  "..note
        local r=itemRow(c,id,G.title({id=id}),note,label,x.quantity and "×"..x.quantity or "Qty ?",extra)
        r.legacy=legacy;r.receipt=not legacy;r.quantity=x.quantity
        rows[#rows+1]=r
    end
    if s.receipts>0 then
        for i=s.receipts,1,-1 do receipt(t.receipts[i],false) end
    elseif t and not t.receipts then
        for _,id in ipairs(t.loot or {}) do receipt({id=id},true) end
    end
    for _,v in ipairs(s.items) do
        local status=v.state==1 and "Needed" or v.state==2 and "Check storage" or "Owned"
        local where=table.concat(v.sources,", ")
        local count=(v.state==2 and "≥ " or "")..v.have.." / "..v.want
        local extra=v.tag.."  •  "..status.."  •  "..G.location(c,v.id).."\nAtlas sources  •  "..where
        if v.state==2 then extra=extra.."\nScan equipment and bags, then visit the bank to check remaining copies." end
        local r=itemRow(c,v.id,v.name,v.tag.."  •  "..where,status,count,extra)
        r.quality=v.item.quality;r.have=v.have;r.want=v.want
        rows[#rows+1]=r
    end
    local hint=t and t.receiptsLimited and "Receipt limit reached. Some items may be absent." or
        "Recorded receipts and current inventory are separate. Right-click to track a drop."
    return rows,hint,"No receipts or matching goals. Track an item, favorite it or choose a gear plan."
end
local function options(c,s)
    local rows={}
    local function add(name,note,kind,value,fn,icon)
        rows[#rows+1]=row(name,note,kind,value,fn,icon)
    end
    add("Run companion HUD","Live visits only. Hides in combat. Drag the title to move.","Display",
        s.enabled and "On" or "Off",function() R.toggle(c) end,134269)
    if ns.RaidNight then
        add("Raid Night","Open your logged-in character's wishlist, journal and errands.","Raid","Open",
            function() ns.RaidNight.go(J.player()) end,133741)
    end
    if ns.RaidSocial then
        add("Raid Social","Games, standings, awards and pull recaps.","Optional","Open",function() ns.RaidSocial.open() end,134400)
    end
    add("Reset HUD position","Return the companion to its starting position.","Display","Reset",function()
        c.companionX=nil;c.companionY=nil
        if R.refresh then R.refresh() end
    end,134269)
    add("Follow visits","Return to the active run or most recent visit.","Source",s.source,function() R.open(c) end)
    add("Preview a wing",s.board and s.board.name or "Choose a wing on Dungeon board first.","Source",
        s.board and "Preview" or "Board",function() R.board(c) end)
    add("Dungeon board","Compare wings and check requirements before a visit.","Plan","Choose",go(108,1))
    if s.visit then
        add("Visit report","Inspect the evidence behind this run.","Visit","Review",function()
            ns.Expeditions.review(c,s.visit)
        end,134939)
        add("Run splits","Compare first kills with earlier matching boss orders.","Timing","Compare",function()
            S.follow(c)
        end,134376)
    end
    if s.dungeon then
        add("All loot",s.dungeon.name.."  •  Review drops and gear estimates.","Board","Compare",function()
            ns.DungeonPrep.open(c,s.dungeon,4)
        end,133639)
        add("Boss hunts","Explore saved item targets, earlier kills and other sources.","Items","Hunts",function()
            ns.Hunts.open(c,s.dungeon)
        end,133741)
    end
    return rows,"The HUD follows live visits independently of the dashboard preview."
end
R.snapshot=model
function R.rows(c,m,context)
    if not c then return {},"","Choose a character first." end
    local s=context or model(c)
    if m==1 then return bossRows(c,s)
    elseif m==2 then return objectiveRows(c,s)
    elseif m==3 then return drops(c,s) end
    return options(c,s)
end

local function paused()
    if not InCombatLockdown then return false end
    local ok,v=pcall(InCombatLockdown)
    return not ok or issecretvalue and issecretvalue(v) or v
end
function R.install(u)
    local hud,tick
    local driver=CreateFrame("Frame")
    local sky,mint,gold,ink,dim="91cafe","6ee0c6","f0c989","ecf4f7","adbfcb"
    local function hide()
        if not hud then return end
        if hud.dragging then hud:StopMovingOrSizing();hud.dragging=nil end
        hud:Hide()
    end
    local function stop()
        driver:SetScript("OnUpdate",nil)
        hide()
    end
    local function make()
        local f=CreateFrame("Frame","ForeverAccountBookRunCompanion",UIParent)
        f:SetSize(306,136);f:SetMovable(true);f:SetClampedToScreen(true)
        f:SetFrameStrata("MEDIUM");f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self)
            if not J.opts().lock and not paused() then self.dragging=true;self:StartMoving() end
        end)
        f:SetScript("OnDragStop",function(self)
            if not self.dragging then return end
            self:StopMovingOrSizing();self.dragging=nil
            local c=J.player()
            local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
            if c and x and y and a and b then c.companionX=x-a;c.companionY=y-b end
        end)
        local function show(m)
            return function()
                local c=J.player()
                if c and not paused() then preview[c]=nil;ns.VisitCharacter(ns.key,115,m) end
            end
        end
        u.box(f,0,0,306,136,"091521")
        u.box(f,0,0,306,3,mint)
        f.title=u.label(f,10,5,250,24,13,sky)
        f.close=u.button(f,267,6,31,22,"×",function()
            local c=J.player()
            if c and c.companionHUD and not paused() then R.toggle(c) end
        end)
        f.boss=u.button(f,6,32,294,58,"",show(1))
        f.count=u.label(f.boss,8,1,164,24,15,mint)
        f.clock=u.label(f.boss,173,1,113,24,15,ink,nil,"RIGHT")
        f.focus=u.label(f.boss,8,24,278,22,12,ink)
        f.meter=u.bar(f.boss,8,49,278,4)
        f.objectives=u.button(f,6,95,145,34,"",show(2))
        f.drops=u.button(f,155,95,145,34,"",show(3))
        f.questText=u.label(f.objectives,3,2,139,30,12,sky,nil,"CENTER")
        f.itemText=u.label(f.drops,3,2,139,30,12,gold,nil,"CENTER")
        if ns.RaidNight then
            f.raid=u.button(f,6,133,294,30,"",function()
                local _,kind=G.read(IsInInstance)
                ns.RaidNight.command(J.player(),"",kind=="party")
            end)
            f.raid:Hide()
        end
        return f
    end
    local function repaint()
        local c=J.player()
        if not c or not c.companionHUD or paused() then stop();return end
        local inside,kind=G.read(IsInInstance)
        if not inside or (kind~="party" and kind~="raid") then stop();return end
        driver:SetScript("OnUpdate",tick)
        local t=B.active(c)
        local instance=G.read(GetInstanceInfo)
        if not t or not instance or instance~=t.name then hide();return end
        local s=model(c,true)
        hud=hud or make()
        if not hud.dragging and (hud.owner~=c or hud.px~=c.companionX or hud.py~=c.companionY) then
            hud:ClearAllPoints()
            hud:SetPoint("CENTER",UIParent,"CENTER",c.companionX or -322,c.companionY or 196)
            hud.owner=c;hud.px=c.companionX;hud.py=c.companionY
        end
        hud.title:SetText(s.title)
        if hud.raid then
            hud:SetHeight(164)
            hud.raid:Show()
            hud.raid.cap:SetText(ns.RaidNight.hud(c) or (kind=="party" and "Open Party Night" or "Open Raid Night"))
            u.paint(hud.raid.cap,mint)
        end
        hud.clock:SetText(S.format(s.elapsed))
        hud.count:SetText(s.unknown and (s.observed.." observed") or (s.kills.." / "..s.total.." bosses"))
        hud.focus:SetText(s.unknown and "Awaiting a unique wing match" or
            s.next and ("Unmarked  •  "..s.next) or "No other listed bosses unmarked")
        hud.meter(s.progress,mint)
        hud.questText:SetText(s.unknown and "Wing unknown" or not c.active and "Log unscanned" or
            s.quests.." quests  •  "..s.ready.." ready")
        hud.itemText:SetText(s.unknown and (s.receipts.." receipts") or
            s.needed.." needed"..(s.uncertain>0 and ("  •  "..s.uncertain.." ?") or ("  •  "..s.receipts.." drops")))
        u.paint(hud.count,s.unknown and dim or mint)
        hud:Show()
    end
    function R.refresh()
        if not ns.Trap("Run companion HUD",repaint) then stop() end
    end
    tick=function(self,dt)
        self.dt=(self.dt or 0)+dt
        if self.dt>=1 then self.dt=0;R.refresh() end
    end
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ZONE_CHANGED_NEW_AREA",
            "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do
        pcall(driver.RegisterEvent,driver,event)
    end
    driver:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then stop()
        else R.refresh() end
    end)
end
