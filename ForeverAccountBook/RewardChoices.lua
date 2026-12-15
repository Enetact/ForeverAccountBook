-- Passive observations from an open quest reward dialog. No quest selection or submission.
local _,ns=...
local G,J=ns.Gear,ns.Journey
local R={};ns.RewardChoices=R
local active,paint
local selection=setmetatable({},{__mode="k"})
local keep=24
local function safe(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function number(v,max)
    if type(safe(v))=="number" and v>=0 and v<=(max or 2147483647) and v==math.floor(v) then return v end
end
local function text(v)
    if type(safe(v))=="string" and #v>0 and #v<=512 then return v end
end
local function id(v)
    local n=number(v)
    if n and n>0 then return n end
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m=pcall(fn,...)
    if ok then return safe(a),safe(b),safe(c),safe(d),safe(e),safe(f),safe(g),safe(h),safe(i),safe(j),safe(k),safe(l),safe(m) end
end
local function identify()
    local quest=id(read(GetQuestID))
    local title=text(read(GetTitleText))
    return quest,title
end
local function same(a)
    if not a or a~=active or a.c~=J.player() or read(InCombatLockdown) then return false end
    local quest,title=identify()
    return a.id and a.id==quest or not a.id and a.title==title
end
local function observe(kind,i)
    local name,icon,count,quality,usable,item=read(GetQuestItemInfo,kind,i)
    local link=text(read(GetQuestItemLink,kind,i))
    local parsed=link and id(tonumber(link:match("item:(%d+)")))
    item=id(item)
    if item and parsed and item~=parsed then return {} end
    local x={id=item or parsed,name=text(name),icon=id(icon),count=id(count),quality=number(quality,8),link=parsed and link or nil}
    if type(usable)=="boolean" then x.usable=usable end
    return x
end
local function enrich(x)
    if not x.id then return true end
    local name,_,quality,_,level,_,_,_,loc,art,price,class,sub=read((C_Item or {}).GetItemInfo or GetItemInfo,x.link or x.id)
    x.name=x.name or text(name)
    x.icon=x.icon or id(art)
    x.quality=x.quality or number(quality,8)
    x.level=x.level or number(level)
    x.invType=x.invType or text(loc)
    x.classID=x.classID or number(class)
    x.subClassID=x.subClassID or number(sub)
    x.price=x.price or number(price,100000000000)
    return not x.name or not x.count or not x.price
end
local function snapshot(a)
    if not same(a) then return end
    local n=number(read(GetNumQuestChoices),32)
    local k=number(read(GetNumQuestRewards),32)
    if not n and not k then return true end
    if (n or 0)+(k or 0)==0 then return true end
    local q={id=a.id,title=a.title,at=a.at,choices={},fixed={},n=n,k=k,
        money=number(read(GetRewardMoney),100000000000),xp=number(read(GetRewardXP))}
    local waiting=not n or not k
    for _,spec in ipairs({{"choice",n,q.choices},{"reward",k,q.fixed}}) do
        for i=1,spec[2] or 0 do
            local x=observe(spec[1],i)
            if enrich(x) then waiting=true end
            spec[3][i]=x
        end
    end
    if not same(a) then return end
    local c=a.c
    -- A late, incomplete callback cannot erase a more complete observation.
    if a.offer then
        local old=a.offer
        if old.n and q.n~=old.n or old.k and q.k~=old.k then return true end
        for _,key in ipairs({"choices","fixed"}) do
            for i,v in ipairs(old[key]) do
                local x=q[key][i]
                if v.id and x.id and v.id~=x.id then return end
                for field,value in pairs(v) do if x[field]==nil then x[field]=value end end
            end
        end
        q.money=q.money or old.money;q.xp=q.xp or old.xp
    end
    a.offer=q
    if not c.rewardNoHistory and not a.forgotten then
        local saved=c.rewardOffers or {}
        for i=#saved,1,-1 do
            local v=saved[i]
            if q.id and q.id==v.id or not q.id and not v.id and q.title==v.title then table.remove(saved,i) end
        end
        table.insert(saved,1,q)
        while #saved>keep do table.remove(saved) end
        c.rewardOffers=saved
    end
    if paint then paint() end
    if ns.Changed then ns.Changed() end
    return waiting
end
local function current(c)
    if active and active.c==c and c==J.player() then return active.offer,true end
    local s=selection[c]
    return (s and s.q) or (c.rewardOffers or {})[1],false
end
local function owned(c,item)
    if not item then return "Unknown item" end
    local n=G.inventory(c).quantities[item]
    if n then return n.gear.." worn, "..n.bags.." in bags, "..n.bank.." in bank" end
    return G.location(c,item)
end
local function amount(x)
    if x.price and x.count then return x.price*x.count end
end
local function sale(n) return n==0 and "No sale" or J.money(n) end
local function label(x,i)
    return (x.name or (x.id and "Item #"..x.id) or "Loading item "..i)..(x.count and x.count>1 and " ×"..x.count or "")
end
local function signed(v) return string.format("%+.1f pts",v) end
-- Use a read-only view of the character to simulate exactly one change against worn gear.
-- Empty storage avoids indexing the whole bank for each candidate. Ownership comes from the real scan.
local function score(c,x,evaluate)
    if not x.id then return {status="Unknown",reason="Item data unavailable."} end
    local a=evaluate(x,nil,true)
    local s={slot=a.slot,status="Inspect",reason=a.error or a.unknown}
    if not a.slot then
        s.status=(x.classID and x.classID~=2 and x.classID~=4) and "Other" or "Inspect"
        s.reason="No wearable slot identified."
        return s
    end
    if x.usable==false then s.status="Check use";s.reason="The quest dialog reported this item unusable. Check requirements.";return s end
    if a.error then s.status="Restricted";return s end
    if a.unknown or not c.gear or not c.level then s.reason=s.reason or "Check level and equipment scan.";return s end
    local main=G.inventory(c).worn[16]
    if main and (a.slot==17 or a.slot==16 and not a.two) and evaluate(main,16,false).two then
        s.reason="Compare both weapon slots in Loadout lab.";return s
    end
    local trial=setmetatable({bags={},bank={}},{__index=c})
    local pair=a.slot==11 or a.slot==13
    for slot=a.slot,a.slot+(pair and 1 or 0) do
        trial.labDraft={slot=slot,items={[slot]=x},future=true}
        local t=ns.Loadouts.summary(trial)
        local r=t.bySlot[slot]
        if t.gain and t.blocked==0 and not r.locked then
            if not s.gain or t.gain>s.gain then
                s.slot=slot;s.gain=t.gain;s.replaces=r.worn and G.title(r.worn) or "Empty"
                s.reason="Replaces "..s.replaces..(a.two and " including off hand" or "")
                s.future=a.future and a.level or nil
                s.status=s.future and "Lv "..s.future or s.gain>.005 and "Upgrade" or s.gain<-.005 and "Lower" or "Even"
            end
        elseif not s.gain then s.reason=r.issue or "Check the affected slots in Loadout lab." end
    end
    return s
end
local function model(c)
    if not c then return {title="No character",choices=0,guaranteed=0,upgrades=0,recent=0,items={},enabled=false,live=false} end
    local q,live=current(c)
    local a={title=q and q.title or "No offer",live=live and q~=nil,choices=q and q.n or 0,guaranteed=q and q.k or 0,
        choicesKnown=q and q.n~=nil or false,guaranteedKnown=q and q.k~=nil or false,
        money=q and q.money,upgrades=0,enabled=c.rewardPanel==true,recent=#(c.rewardOffers or {}),items={},offer=q}
    if not q then return a end
    local evaluate=ns.LoadoutEvaluator(c)
    local complete=true
    for i,x in ipairs(q.choices) do
        enrich(x)
        local s=score(c,x,evaluate)
        s.x=x;s.index=i;s.name=label(x,i);s.value=amount(x)
        s.hint=s.gain and signed(s.gain) or s.status
        if s.future and s.gain then s.hint=s.status.."  "..s.hint end
        if s.status=="Upgrade" then a.upgrades=a.upgrades+1 end
        if not s.value then complete=false else a.topVendor=math.max(a.topVendor or 0,s.value) end
        a.items[i]=s
    end
    if not complete or a.topVendor==0 then a.topVendor=nil end
    return a
end
function R.summary(c) return model(c) end
function R.toggle(c)
    if not c then return end
    c.rewardPanel=not c.rewardPanel
    if active and active.c==c then active.dismissed=nil end
    if paint then paint() end
    if ns.Changed then ns.Changed() end
end
local function row(name,note,kind,value,action,art)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=art or 134332}
end
local function view(c,i)
    selection[c]={index=i,q=not (active and active.c==c) and current(c) or nil}
    ns.Navigate(98,2)
end
local function decorate(c,a,s)
    local x=s.x
    local high=a.topVendor and s.value==a.topVendor
    local r=row(s.name,(high and "Top vendor   " or "Vendor   ")..sale(s.value).."   •   "..owned(c,x.id),
        G.labels[s.slot] or "Choice "..s.index,s.hint,function(mouse)
            if mouse=="RightButton" and s.slot then ns.Loadouts.add(c,x,s.slot) else view(c,s.index) end
        end,x.icon)
    r.quality=x.quality;r.id=x.id;r.link=x.link or x.id and "item:"..x.id;r.slot=s.slot
    r.vendor=(high and "Top vendor   " or "Vendor   ")..sale(s.value)
    r.ownership=owned(c,x.id);r.bestSale=high
    r.verdict=s.status=="Upgrade" and "Upgrade" or nil
    r.extra=(s.reason or "Inspect the tooltip.").."\n"..r.note.."\n"..(s.slot and "Right-click to try in Loadout lab. " or "").."Choose rewards in the quest window."
    return r
end
local function when(t) return date("%d %b  %H:%M",t) end
function R.rows(c,m)
    if not c then return {},"","Select a character." end
    local rows={}
    if m==4 then
        rows[1]=row("Reward panel","Optional floating comparison during turn-in. Drag its header to move.","Display",c.rewardPanel and "On" or "Off",function() R.toggle(c) end)
        rows[2]=row("Remember offers","Retain the latest offer per quest, up to "..keep.." quests.","History",c.rewardNoHistory and "Off" or "On",function() c.rewardNoHistory=not c.rewardNoHistory end)
        rows[3]=row("Reset panel position","Return the panel to the right side of the screen.","Layout","Reset",function()
            c.rewardX=nil;c.rewardY=nil;if paint then paint() end
        end)
        rows[4]=row("Forget saved offers","Right-click to clear this character's saved offers only.","History","Clear",function(mouse)
            if mouse=="RightButton" then
                c.rewardOffers=nil;selection[c]=nil
                if active and active.c==c then active.forgotten=true end
            end
        end)
        return rows,"No reward is ever selected. Use the game's quest window to choose."
    elseif m==3 then
        for _,v in ipairs(c.rewardOffers or {}) do
            rows[#rows+1]=row(v.title,when(v.at).."   •   "..(v.n or "?").." choices   •   "..(v.k or "?").." guaranteed",
                v.id and "#"..v.id or "Offer",J.money(v.money),function()
                    if active and active.c==c then ns.Planner.message="Close the quest dialog to review saved offers.";return end
                    selection[c]={q=v,index=1};ns.Navigate(98,1)
                end)
        end
        return rows,"Offers only. Reviewing an old reward uses your latest equipment and weights.","No offers saved. Visit a quest giver with a completed quest."
    end
    local a=model(c)
    local q=a.offer
    if not q then return {},"Only open quest reward dialogs can supply offers.","Turn in a quest to see its offered items here." end
    local note=(a.live and "Live" or "Saved  "..when(q.at)).."   •   "..q.title
    if m==1 then
        for _,s in ipairs(a.items) do rows[#rows+1]=decorate(c,a,s) end
        return rows,note.."   •   Click for details.",q.n==0 and "No choices. See Details for guaranteed items." or "Choice data unavailable."
    end
    local s=a.items[selection[c] and selection[c].index or 1]
    if s then
        local r=decorate(c,a,s)
        r.note=s.reason or "Inspect the tooltip."
        r.action=function()
            if s.slot then ns.Loadouts.add(c,s.x,s.slot) elseif s.x.id then ns.ItemMenu(c,r) end
        end
        rows[#rows+1]=r
        if s.x.id then
            rows[#rows+1]=row("Owned copies",owned(c,s.x.id),"Vendor stack",sale(s.value),nil,133633)
        end
        rows[#rows+1]=row("Scoring profile",G.talentLabel(c,c==J.player()),"Estimates","Weights",function() ns.Navigate(28,2) end,132637)
    end
    rows[#rows+1]=row("Guaranteed rewards",(q.k or "?").." items   •   "..(q.xp and q.xp.." XP" or "XP unknown"),"Quest money",J.money(q.money),nil,133785)
    for i,x in ipairs(q.fixed) do
        enrich(x)
        local r=row(label(x,i),owned(c,x.id),"Guaranteed",sale(amount(x)),nil,x.icon)
        r.id=x.id;r.link=x.link or x.id and "item:"..x.id;r.quality=x.quality
        if x.id then r.action=function() ns.ItemMenu(c,r) end end
        rows[#rows+1]=r
    end
    if q.id then rows[#rows+1]=row(q.title,"Review quest steps and known prerequisites.","Quest #"..q.id,"Guide",function() ns.Guide.open(c,q.id) end) end
    return rows,note.."   •   Estimated gains only. Check restrictions."
end

-- This strip is independent of Blizzard's frames. It can only open the book.
function R.install(ui)
    local panel
    local mint,gold,ink,dim="6ee0c6","f0c989","ecf4f7","adbfcb"
    local function hide()
        if panel then
            if panel.dragging then panel.dragging=nil;panel:StopMovingOrSizing() end
            panel:Hide()
        end
    end
    local function close()
        if active then
            local owner=active.c
            active=nil;selection[owner]=nil
            hide()
            if ns.Changed then ns.Changed() end
        end
    end
    local function open(i)
        if not same(active) then hide();return end
        selection[active.c]={index=i}
        ns.VisitCharacter(ns.key,98,i and 2 or 1)
    end
    local function create()
        local p=CreateFrame("Frame","ForeverAccountBookRewards",UIParent)
        p:SetSize(348,248);p:SetMovable(true);p:SetClampedToScreen(true);p:EnableMouse(true)
        p:SetFrameStrata("MEDIUM");p:RegisterForDrag("LeftButton")
        p:SetScript("OnDragStart",function(self)
            if same(active) and not J.opts().lock then self.dragging=true;self:StartMoving() end
        end)
        p:SetScript("OnDragStop",function(self)
            if not self.dragging then return end
            self:StopMovingOrSizing();self.dragging=nil
            local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
            if x and a and same(active) then active.c.rewardX=x-a;active.c.rewardY=y-b end
        end)
        -- Stop displaying stale recommendations if the client's quest identity changes.
        p:SetScript("OnUpdate",function(self,dt)
            self.tick=(self.tick or 0)+dt
            if self.tick>=.5 then
                self.tick=0
                if not same(active) then ns.Trap("Reward close",close) end
            end
        end)
        p.bg=ui.box(p,0,0,348,248,"091521")
        ui.box(p,0,0,348,3,mint)
        ui.label(p,11,6,212,17,11,mint,"QUEST REWARDS")
        p.quest=ui.label(p,11,23,275,21,14,ink)
        p.dismiss=ui.button(p,308,10,29,27,"×",function() if active then active.dismissed=true end;hide() end)
        p.cells={}
        for i=1,4 do
            local b=ui.button(p,8,47+(i-1)*45,332,42,"",function(self) open(self.index) end)
            b.art=ui.icon(b,6,5,32)
            b.title=ui.label(b,46,1,183,20,13,ink)
            b.note=ui.label(b,46,20,277,19,11,dim)
            b.score=ui.label(b,228,1,96,20,12,mint,nil,"RIGHT")
            b:SetScript("OnEnter",function(self)
                local r=self.record
                if r then ui.tip(self,r.name,r.extra,r.link) end
            end)
            b:SetScript("OnLeave",ui.hideTip)
            p.cells[i]=b
        end
        p.foot=CreateFrame("Frame",nil,p);p.foot:SetSize(332,34)
        p.more=ui.button(p.foot,0,1,111,28,"All choices",function() open() end)
        ui.label(p.foot,118,1,214,28,11,dim,"Choose in the quest window.","RIGHT")
        return p
    end
    paint=function()
        if not active or not active.c.rewardPanel or active.dismissed or not active.offer or #active.offer.choices==0 or not same(active) then hide();return end
        if not panel then panel=create() end
        local c=active.c
        local a=model(c)
        local n=math.min(4,#a.items)
        local height=82+n*45
        panel.quest:SetText(a.title)
        panel:SetHeight(height);panel.bg:SetHeight(height)
        if not panel.dragging then
            panel:ClearAllPoints()
            if c.rewardX and c.rewardY then panel:SetPoint("CENTER",UIParent,"CENTER",c.rewardX,c.rewardY)
            else panel:SetPoint("RIGHT",UIParent,"RIGHT",-38,44) end
        end
        panel.foot:ClearAllPoints();panel.foot:SetPoint("TOPLEFT",panel,"TOPLEFT",8,-47-n*45)
        panel.more.cap:SetText(#a.items>4 and "All "..#a.items or "All choices")
        for i,b in ipairs(panel.cells) do
            local s=a.items[i]
            ui.visible(b,s~=nil)
            if s then
                b.index=i;b.record=decorate(c,a,s)
                if ns.PaintIcon then ns.PaintIcon(b.art,s.x.icon or 134400,s.x.id,s.slot)
                else b.art:SetTexture(s.x.icon or 134400) end
                b.title:SetText(i..". "..s.name)
                b.score:SetText(s.future and s.status or s.hint)
                ui.paint(b.score,s.status=="Upgrade" and mint or s.future and gold or dim)
                b.note:SetText((a.topVendor and a.topVendor==s.value and "Top vendor   " or "Vendor   ")..sale(s.value).."   •   "..(G.labels[s.slot] or "Check item"))
                ui.color(b.bg,s.status=="Upgrade" and "153947" or "132c3d")
            end
        end
        panel:Show()
    end
    local function refresh(a,step)
        if not same(a) then return end
        local waiting=snapshot(a)
        local delay=({.25,.75,2})[step]
        if waiting and delay and C_Timer and C_Timer.After then
            C_Timer.After(delay,function()
                if a==active then ns.Trap("Reward cache",refresh,a,step+1) end
            end)
        end
    end
    local function handle(event)
        if event=="QUEST_COMPLETE" then
            close()
            local c=J.player()
            if not c or read(InCombatLockdown) then return end
            local quest,title=identify()
            if not quest and not title then return end
            selection[c]=nil
            active={c=c,id=quest,title=title or "Quest #"..quest,at=J.clock()}
            refresh(active,1)
        else close() end
    end
    local events=CreateFrame("Frame")
    for _,event in ipairs({"QUEST_COMPLETE","QUEST_FINISHED","QUEST_TURNED_IN","QUEST_DETAIL","QUEST_PROGRESS",
        "PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT"}) do
        ns.Trap("Reward events",events.RegisterEvent,events,event)
    end
    events:SetScript("OnEvent",function(_,event)
        if not ns.Trap("Reward choices",handle,event) then active=nil;hide() end
    end)
end
