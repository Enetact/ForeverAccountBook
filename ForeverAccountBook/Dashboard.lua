-- Forever AccountBook. Read-only view over the account's last observations.
local _, ns = ...
local G,P,T=ns.Gear,ns.Planner,ns.T
local I,J,Q,N=ns.Insights,ns.Journey,ns.Guide,ns.Nav
local E=ns.Explore
local captions,fonts={},{}
local function bind(o,s)
    if s and s~="" then captions[o]=s end
end
function ns.Relabel()
    if ns.QuickJump.labels then ns.QuickJump.labels() end
    for o,s in pairs(captions) do o:SetText(T(s)) end
end
local W,H = 1024,664
local MARK = "Interface\\AddOns\\ForeverAccountBook\\Mark"
local navy,deep,panel,alt,line = "091521","0d1e2c","122a39","102433","274658"
local ash,ink,gold,jade,hot = "9fb9c7","ecf4f7","f0c989","6ee0c6","1c4250"
local quality = {[0]="a4a09b",[1]="dae8ee",[2]="59e988",[3]="55b4ff",[4]="c78bff",[5]="ffaf42",[6]="ffd686",[7]="b8dfed"}
local surfaces,letters={},{}
local function rgb(h,raw) if not raw then h=ns.Toolkit.shade(h) end;return tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255 end
local function color(t,c) surfaces[t]=c;t:SetColorTexture(rgb(c)) end
local function paint(s,c) letters[s]=c;s:SetTextColor(rgb(c)) end
local function at(o,p,x,y,w,h)
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    o:SetSize(w,h)
    return o
end
-- Explicit layers keep signed bars above the track when WoW batches textures.
local function box(p,x,y,w,h,c,layer)
    local t=at(p:CreateTexture(nil,layer or "BACKGROUND"),p,x,y,w,h)
    color(t,c)
    return t
end
local function icon(p,x,y,n,id)
    local t=at(p:CreateTexture(nil,"ARTWORK"),p,x,y,n,n)
    if type(id)=="number" then ns.PaintIcon(t,id) else t:SetTexture(id or 134400) end
    return t
end
local function label(p,x,y,w,h,size,c,str,align)
    local t=at(p:CreateFontString(nil,"OVERLAY","GameFontNormal"),p,x,y,w,h)
    fonts[t]={size,c}
    t:SetFont(STANDARD_TEXT_FONT,size+(J.opts().large and 1 or 0),"")
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    paint(t,c)
    t:SetText(T(str or ""))
    bind(t,str)
    return t
end
local function button(p,x,y,w,h,caption,fn)
    local b=at(CreateFrame("Button",nil,p),p,x,y,w,h)
    b.bg=box(b,0,0,w,h,panel)
    local light=b:CreateTexture(nil,"HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(.36,.85,.76,.12)
    b.cap=label(b,3,0,w-6,h,13,ink,caption,"CENTER")
    b:SetScript("OnClick",ns.Guard(caption~="" and caption or "Dashboard button",fn))
    return b
end
local function bar(p,x,y,w,h)
    local back=box(p,x,y,w,h,line,"BORDER")
    local t=at(p:CreateTexture(nil,"ARTWORK"),p,x,y,w,h)
    return function(r,c)
        back:SetShown(r~=nil)
        if r and r>0 then
            t:SetWidth(math.max(1,math.min(r,1)*w))
            color(t,c or jade)
            t:Show()
        else t:Hide() end
    end
end
local function tip(owner,title,note,link)
    -- Keep native side-by-side comparisons inside the screen for wide rows.
    local anchor="ANCHOR_RIGHT"
    if owner:GetWidth()>400 then
        anchor="ANCHOR_TOP"
    elseif owner.GetCenter then
        local x=owner:GetCenter()
        if x and x*owner:GetEffectiveScale()>UIParent:GetWidth()*UIParent:GetEffectiveScale()/2 then
            anchor="ANCHOR_LEFT"
        end
    end
    GameTooltip:SetOwner(owner,anchor)
    local ok=false
    if link and link:find("item:",1,true) then ok=pcall(GameTooltip.SetHyperlink,GameTooltip,link) end
    if not ok then GameTooltip:SetText(title or "",1,.84,.51,1,true) end
    if note then GameTooltip:AddLine(note,.74,.88,.94,true) end
    GameTooltip:Show()
end
local function hideTip() GameTooltip:Hide() end
local function fmt(v) return v~=nil and tostring(v) or "—" end
local function ratio(a,b) if a and b and b>0 then return a/b end end
local function count(t) return t and #t end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unscanned" end
local function coins(v)
    if not v then return "Unknown" end
    return string.format("%dg %02ds %02dc",math.floor(v/10000),math.floor(v/100)%100,v%100)
end
local function capacity(f,t)
    if f and t then return tostring(t-f).." / "..t end
    return "—"
end
local function fill(f,t) if f and t then return ratio(t-f,t) end end
local function options()
    local d=ForeverAccountBookDB
    if d and d.schema==1 then d.ui=d.ui or {}; return d.ui end
end
local function chars() return ForeverAccountBookDB and ForeverAccountBookDB.characters or {} end
local function roster()
    local out={}
    for k,v in pairs(chars()) do out[#out+1]={key=k,c=v} end
    table.sort(out,function(a,b)
        local n,m=(a.c.name or "")..(a.c.realm or ""),(b.c.name or "")..(b.c.realm or "")
        return n==m and a.key<b.key or n<m
    end)
    return out
end
local pages={
    {"Journal",133741},{"Characters",132328},{"Inventory",133633},{"Currencies",133784},
    {"Quests",134400},{"Access & keys",134344},{"Reputation",132486},
    {"Professions",134708},{"Statistics",135932},{"Lockouts",134376},
    {"My goals",132620},{"History",134939},{"Help",134400},
    {"Equipment",132637},{"BiS plans",133705},{"Loot atlas",133639},{"Farm routes",134269},
    {"Gear sets",132625},{"Quest chains",134332},{"Faction rewards",133693},{"Crafting",134708},
    {"Economy",133785},{"Raid prep",132341},{"Settings",134063},{"Upgrades",132620}
}
for _,def in ipairs(I.sections) do pages[#pages+1]=def end
for _,def in ipairs(Q.sections) do pages[#pages+1]=def end
for _,def in ipairs(ns.Toolkit.sections) do pages[#pages+1]=def end
for _,def in ipairs(ns.Play.sections) do pages[#pages+1]=def end
for _,def in ipairs(E.sections) do pages[#pages+1]=def end
local Focus=ns.Focus
for _,def in ipairs(Focus.sections) do pages[#pages+1]=def end
local Kit=ns.Kit
for _,def in ipairs(Kit.sections) do pages[#pages+1]=def end
local Track=ns.Track
for _,def in ipairs(Track.sections) do pages[#pages+1]=def end
for _,def in ipairs(ns.Hub.sections) do pages[#pages+1]=def end
for _,def in ipairs(ns.Coach.sections) do pages[#pages+1]=def end
function ns.PageIcon(i) return pages[i] and pages[i][2] end
function ns.PageCount() return #pages end
function ns.PageName(i) return pages[i] and pages[i][1] end
local areas={{"bags","Bags"},{"bank","Bank"},{"gear","Worn"}}
local win,mini,chosen,render,ensureWindow,showPage,goChar
local addInput
local metric=1
local metricNames={"Gold","Reals","Level","Turn-ins"}
local metricKeys={"money","reals","level","quests"}
local tab,page,area,allOwners,finished,query=1,1,1,false,false,""
local function current()
    local all=chars()
    if not chosen or not all[chosen] then chosen=ns.key end
    return all[chosen]
end
ns.SelectedCharacter=current
local stack={}
function ns.PrevPath(id)
    local a=stack[#stack]
    if a and a.tab==105 then a.path=id end
end
function ns.PrevQuest(id)
    local a=stack[#stack]
    if a and a.tab==40 then a.quest=id end
end
local function remember()
    if not win or not win:IsShown() or ns.checking then return end
    local a={tab=tab,page=page,area=area,all=allOwners,finished=finished,metric=metric,query=query,key=chosen,detail=I.detail,quest=Q.selected[current()],region=Q.zones[current()],path=tab==105 and current() and current().pathQuest}
    for _,k in ipairs({"mode","dungeon","boss","slot","chain","browse","preview"}) do a[k]=P[k] end
    a.analyzed=tab==120 and P.analysis~=nil
    stack[#stack+1]=a
    if #stack>24 then table.remove(stack,1) end
end
local function back()
    local a=table.remove(stack)
    if not a then return showPage(1) end
    chosen,tab,area,allOwners,finished,metric,query=a.key,a.tab,a.area,a.all,a.finished,a.metric,a.query
    P.reset(tab)
    if a.analyzed and current()==J.player() then P.analysis=ns.QuestAnalysis.evaluate(current()) end
    for _,k in ipairs({"mode","dungeon","boss","slot","chain","browse","preview"}) do P[k]=a[k] end
    I.detail=a.detail
    if tab==40 then Q.selected[current()]=a.quest end
    if tab==105 and current() then current().pathQuest=a.path end
    if tab==39 then Q.zones[current()]=a.region end
    win.edit:ClearFocus();win.edit:SetText(query);page=a.page
    render()
end
local function changePage(by)
    if not win then return end
    page=math.max(1,math.min(win.pages or 1,page+by))
    render()
end
local function entryMode() return (tab==70 or tab==73) and P.mode==3 or tab==83 and P.mode==4 or tab==106 and (P.mode==2 or P.mode==4) or tab==114 and P.mode==1 end
local function setQuery(s)
    local value=(entryMode() or tab==11 or (tab==18 and P.mode>1) or (tab==41 and P.mode==3)) and "" or string.lower(s or "")
    if query==value then
        if s=="" then win.placeholder:Show() else win.placeholder:Hide() end
        return
    end
    query=value
    if (tab==90 or tab==95) and P.mode==1 and query~="" then P.mode=2 end
    if tab==14 and query~="" then
        for _,n in ipairs(G.slots) do if G.labels[n]:lower():find(query,1,true) then P.slot=n;break end end
    end
    page=1
    render()
end
local function contains(...)
    if query=="" then return true end
    for i=1,select("#",...) do
        local v=select(i,...)
        if v and string.find(string.lower(tostring(v)),query,1,true) then return true end
    end
    return false
end
local function visible(o,v) if v then o:Show() else o:Hide() end end
local function applyScale()
    local o=options() or {}
    local scale=math.min((o.scale or 1)*(o.compact and .85 or 1),(UIParent:GetWidth()-22)/W,(UIParent:GetHeight()-22)/H)
    if not win or scale<=0 then return end
    if win.SetAlpha then win:SetAlpha(o.opacity or 1) end
    win:SetScale(scale)
    win:ClearAllPoints()
    win:SetPoint("CENTER",UIParent,"CENTER",o.x or 0,o.y or 0)
end
goChar=function(key,keep)
    I.detail=nil;stack={}
    chosen=key
    if tab==83 then return showPage(83) end
    if tab==35 then return showPage(26) end
    if tab>=14 then P.reset(tab) end
    if not keep then showPage(1) else page=1; render() end
end
local function cycle(n)
    local list=roster()
    for i,a in ipairs(list) do
        if a.key==chosen then goChar(list[(i+n-1)%#list+1].key,true); return end
    end
end
local function rowTip(self)
    local r=self.record
    if r then tip(self,r.name,(r.kind or "").."\n"..(r.note or "").."\n"..fmt(r.value)..(r.extra and ("\n"..r.extra) or ""),r.link) end
end
function ns.ModifiedRow(r,mouse)
    local item=r.raw or r
    local isItem=tab>=14 and r.id and not r.goal and r.link and r.link:find("item:",1,true)
    if r.questKey and not isItem and ns.QuestMap and ns.QuestMap.modified(mouse) then
        hideTip();ns.QuestMap.showQuest(current(),r.questKey);return true
    end
    if isItem and IsAltKeyDown and IsAltKeyDown() then I.track(current(),item);render();return true end
    if isItem and IsModifiedClick and IsModifiedClick("DRESSUP") and DressUpItemLink then DressUpItemLink(r.link);return true end
    if isItem and IsModifiedClick and IsModifiedClick("CHATLINK") then
        local insertLink=(ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
        local _,link=G.read((C_Item or {}).GetItemInfo or GetItemInfo,r.link)
        if insertLink and link then insertLink(link) end
        return true
    end
end
local function makeRow(parent,i)
    local b=button(parent,222,230+(i-1)*49,784,46,"",function(self,mouse)
        local r=self.record
        if not r then return end
        if ns.ModifiedRow(r,mouse) then return end
        local item=r.raw or r
        local isItem=tab>=14 and r.id and not r.goal and r.link and r.link:find("item:",1,true)
        if isItem and mouse=="RightButton" and (tab==16 or tab==31 or (tab==25 and not G.sources()[r.id])) then
            ns.ItemMenu(current(),item);return
        end
        if r.action then
            if tab==16 or tab==15 or tab==19 then remember() end
            P.message=nil
            local reset=r.action(mouse)
            hideTip()
            if reset then page=1;query="";win.edit:SetText("") end
            render()
            return
        end
        if r.goal and mouse=="RightButton" then
            I.unpin(current(),r.goal)
            hideTip(); render(); return
        end
        if r.key then goChar(r.key) elseif r.tab then showPage(r.tab,r.area) end
    end)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    color(b.bg,i%2==0 and alt or panel)
    b.side=box(b,0,8,3,30,line)
    b.icon=icon(b,8,6,34)
    b.icon:SetTexCoord(.06,.94,.06,.94)
    b.name=label(b,14,2,347,22,14,ink)
    b.note=label(b,14,23,610,18,12,ash)
    b.iconName=label(b,51,2,312,22,14,ink)
    b.iconNote=label(b,51,23,568,18,12,ash)
    b.kind=label(b,368,3,216,20,12,ash,nil,"RIGHT")
    b.levelTag=box(b,376,5,62,19,"214650")
    b.levelLabel=label(b,376,4,62,21,12,jade,nil,"CENTER")
    b.value=label(b,598,4,170,22,14,gold,nil,"RIGHT")
    b.progress=bar(b,628,31,140,4)
    b.swatches={}
    for j=1,4 do b.swatches[j]=box(b,374+26*(j-1),7,23,12,line);b.swatches[j]:Hide() end
    b:SetScript("OnEnter",rowTip)
    b:SetScript("OnLeave",hideTip)
    return b
end
local function graph(parent)
    local g=at(CreateFrame("Frame",nil,parent),parent,222,230,784,141)
    box(g,0,0,784,141,deep)
    g.head=label(g,14,8,480,19,13,ink)
    g.last=label(g,500,8,269,19,13,gold,nil,"RIGHT")
    g.empty=label(g,16,50,752,38,13,ash,"","CENTER")
    g.left=label(g,14,116,240,19,11,ash)
    g.right=label(g,522,116,248,19,11,ash,nil,"RIGHT")
    box(g,14,112,756,1,line)
    g.bars={}
    for i=1,30 do
        local b=at(CreateFrame("Button",nil,g),g,16+(i-1)*25,31,23,81)
        b.t=box(b,0,0,20,1,jade)
        b:SetScript("OnEnter",function(self)
            color(self.t,ink)
            tip(self,self.title,self.note)
        end)
        b:SetScript("OnLeave",function(self) hideTip(); color(self.t,self.tint or jade) end)
        g.bars[i]=b
    end
    return g
end
local function plot(g,c)
    local days=c.history and c.history.days or {}
    local key=metricKeys[metric]
    local high,seen,last=0,0,nil
    local function amount(n) return key=="money" and coins(n) or fmt(n) end
    for _,d in ipairs(days) do
        local v=d.last[key]
        if v then high=math.max(high,v); seen=seen+1; last=v end
    end
    g.head:SetText(metricNames[metric].."   •   "..seen.." recorded day"..(seen==1 and "" or "s"))
    g.last:SetText(last and ("Last   "..amount(last)) or "Awaiting data")
    g.left:SetText(days[1] and days[1].date or "")
    g.right:SetText(#days>1 and days[#days].date or "")
    g.empty:SetText(seen==0 and "No readings for this metric yet." or (seen==1 and "A new bar appears each day you play." or ""))
    for i,b in ipairs(g.bars) do
        local d=days[i]
        local value=d and d.last[key]
        if value then
            local height=math.max(2,math.floor(80*value/math.max(high,1)))
            b.t:ClearAllPoints()
            at(b.t,b,0,81-height,20,height)
            b.tint=i==#days and gold or jade
            color(b.t,b.tint)
            b.title=d.date.."   •   "..metricNames[metric]
            b.note="Start   "..amount(d.opening[key]).."     Last   "..amount(value)
            b:Show()
        else b:Hide() end
    end
end
local function ownersText(id)
    local notes={}
    for _,o in ipairs(roster()) do
        local a=o.c
        local n={}
        for _,v in ipairs(areas) do
            local sum=0
            for _,item in ipairs(a[v[1]] or {}) do
                if item.id==id then sum=sum+item.count end
            end
            if sum>0 then n[#n+1]=v[2].." ×"..sum end
        end
        if #n>0 then notes[#notes+1]=a.name.."   "..table.concat(n,"   ") end
    end
    local more=#notes-8
    if more>0 then
        return table.concat(notes,"\n",1,8).."\n+"..more.." more characters"
    end
    return table.concat(notes,"\n")
end
local function shortCoords()
    if chosen~=ns.key then return current().zone or "Map" end
    local here=N.here()
    return here and string.format("%.1f, %.1f",here.x,here.y) or T("Zone map")
end
local function makeTile(parent,i)
    local n=i-1
    local b=button(parent,222+n%10*79,232+math.floor(n/10)*77,72,71,"",function(self,mouse)
        local r=self.record
        if r and mouse=="RightButton" then
            allOwners=false
            if chosen~=r.key then goChar(r.key,true) else render() end
            hideTip()
            if area==3 then
                local item=r.item
                ns.ItemMenu(current(),{id=item.id,slot=item.slot,name=item.name,quality=item.quality,icon=item.icon,link=item.link})
            else ns.Pack.open(current(),r.item.id,area) end
            return
        end
        local insertLink=(ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
        if r and IsAltKeyDown and IsAltKeyDown() then
            local ok,err=ns.AddGoal(current(),tostring(r.item.id))
            if not ok then print(err) else hideTip(); showPage(11) end
        elseif r and r.item.link and IsModifiedClick and IsModifiedClick("CHATLINK") and insertLink then
            insertLink(r.item.link)
        elseif r and allOwners then
            allOwners=false
            goChar(r.key,true)
        end
    end)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b.image=icon(b,2,2,68)
    b.image:SetTexCoord(.06,.94,.06,.94)
    local shade=at(b:CreateTexture(nil,"ARTWORK",nil,2),b,2,50,68,19)
    shade:SetColorTexture(.02,.06,.10,.88)
    b.quantity=label(b,4,49,62,20,13,ink,nil,"RIGHT")
    b.owner=label(b,5,50,38,18,11,jade)
    b:SetScript("OnEnter",function(self)
        local r=self.record
        if r then
            local a=r.item
            tip(self,a.name or ("Item "..fmt(a.id)),r.owner.."   •   "..r.where.."\nSlot "..fmt(a.slot).."   ·   ID "..fmt(a.id).."   ·   ×"..fmt(a.count).."\n\n"..ownersText(a.id).."\nRight-click to inspect.",a.link)
        end
    end)
    b:SetScript("OnLeave",hideTip)
    return b
end
ensureWindow=function()
    if win and win.ready then return end
    if win then error("Window setup was interrupted. Use /faberrors for details.") end
    local f=CreateFrame("Frame","ForeverAccountBookWindow",UIParent)
    win=f
    f:Hide()
    f:SetSize(W,H)
    -- Keep the gallery and Quick jump dialogs above every dashboard child.
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,d) changePage(d>0 and -1 or 1) end)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) if not J.opts().lock then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local x,y=self:GetCenter()
        local a,b=UIParent:GetCenter()
        local o=options()
        if o and x and a then o.x=x-a/self:GetScale(); o.y=y-b/self:GetScale() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverAccountBookWindow") end
    box(f,0,0,W,H,navy)
    box(f,0,0,204,H,deep)
    box(f,0,0,W,2,gold)
    box(f,204,2,1,H-2,line)
    box(f,0,H-2,W,2,line)
    if ns.Art then
        f.crest=ns.Art.crest(f)
    else
        icon(f,14,6,42,MARK)
        label(f,65,3,137,23,14,gold,"Forever")
        label(f,65,24,135,23,17,ink,"AccountBook")
    end
    f.hub=button(f,10,56,44,26,"Hub",function(_,mouse) ns.Navigate(mouse=="RightButton" and 81 or 112,1) end)
    f.coach=button(f,57,56,61,26,"Coach",function(_,mouse) ns.Navigate(mouse=="RightButton" and 126 or 120,1) end)
    f.coach:SetScript("OnEnter",function(self) tip(self,"Coach","Open Smart leveling for quest guidance, dungeon errands and XP/hour. Right-click for the mini dashboard.") end)
    f.inbox=button(f,121,56,73,26,"",function(_,mouse) ns.Navigate(116,mouse=="RightButton" and 2 or 1) end)
    for _,b in ipairs({f.hub,f.coach,f.inbox}) do
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnLeave",hideTip)
    end
    f.hub:SetScript("OnEnter",function(self) tip(self,"Hub","Activity map, score details, shopping and the run companion. Right-click for Home layouts.") end)
    f.inbox:SetScript("OnEnter",function(self) tip(self,"Inbox","Open unread notifications for this character. Right-click for history.") end)
    f.picker=button(f,12,88,180,60,"",function() showPage(2) end)
    f.player=label(f.picker,9,6,162,23,14,ink)
    f.class=label(f.picker,9,29,162,22,12,jade)
    button(f,12,153,42,26,"<",function() cycle(-1) end)
    button(f,58,153,88,26,"Current",function() goChar(ns.key,true) end)
    button(f,150,153,42,26,">",function() cycle(1) end)
    f.nav={};f.extra={};f.more={};f.guideNav={};f.toolNav={};f.playNav={};f.discoverNav={};f.focusNav={};f.kitNav={};f.trackNav={};f.hubNav={}
    f.account=button(f,10,183,90,26,"Account",function() showPage(1) end)
    f.planner=button(f,104,183,90,26,"Planner",function() showPage(14) end)
    f.guides=button(f,10,212,90,26,"Guide",function() showPage(38) end)
    f.explore=button(f,104,212,90,26,"More",function() showPage(36) end)
    f.toolsTab=button(f,10,241,90,26,"Tools",function() showPage(50) end)
    f.playTab=button(f,104,241,90,26,"Play",function() showPage(68) end)
    f.home=button(f,10,270,90,26,"Home",function(_,mouse) showPage(mouse=="RightButton" and 107 or 81) end)
    f.home:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.home:SetScript("OnEnter",function(self) tip(self,"Home","Right-click for Next up, a personal activity list.") end)
    f.home:SetScript("OnLeave",hideTip)
    f.discover=button(f,104,270,90,26,"Explore",function() showPage(78) end)
    paint(f.playTab.cap,jade);paint(f.home.cap,gold);paint(f.discover.cap,jade)
    f.global=button(f,10,601,81,24,"Search",function(_,mouse)
        if mouse=="RightButton" then ns.QuickJump.open() else showPage(60);f.edit:SetFocus() end
    end)
    f.global:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.global:SetScript("OnEnter",function(self) tip(self,"Search","Click for pages, items and quests. Right-click for Quick jump or type /fabgo.") end)
    f.global:SetScript("OnLeave",hideTip)
    paint(f.guides.cap,gold);paint(f.toolsTab.cap,jade)
    local function nav(key,index)
        local def=pages[key]
        local b=button(f,10,300+(index-1)*24.5,184,23.5,"",function() showPage(key) end)
        b.icon=icon(b,11,3,18)
        b.icon:SetTexCoord(.08,.92,.08,.92)
        ns.PaintIcon(b.icon,def[2])
        b.title=label(b,38,0,144,23,13,ash,def[1])
        b.on=box(b,0,0,3,23,jade)
        b.key=key
        return b
    end
    for i=1,12 do f.nav[i]=nav(i,i) end
    for i=14,24 do f.extra[i-13]=nav(i,i-13) end
    f.extra[12]=nav(25,12)
    for i,n in ipairs({36,26,27,28,29,30,31,32,33,37,35,34}) do f.more[i]=nav(n,i) end
    for i,n in ipairs({38,39,40,47,49,46,41,48,42,43,44,45}) do f.guideNav[i]=nav(n,i) end
    for i,n in ipairs({50,51,52,55,56,53,54,57,58,59,60,61}) do f.toolNav[i]=nav(n,i) end
    for i,n in ipairs({68,62,63,69,70,64,65,66,67,71,72,73}) do f.playNav[i]=nav(n,i) end
    for i,n in ipairs({81,79,80,78,74,75,82,76,77,83}) do f.discoverNav[i]=nav(n,i) end
    for i,n in ipairs({84,90,87,85,89,86,88}) do f.focusNav[i]=nav(n,i) end
    for i,n in ipairs({95,91,101,96,92,98,93,100,94,99,97}) do f.kitNav[i]=nav(n,i) end
    for i,n in ipairs({105,106,102,103,104,107,108,109,110,111}) do f.trackNav[i]=nav(n,i) end
    for i=1,#ns.Hub.sections do f.hubNav[i]=nav(111+i,i) end
    f.coachNav={}
    for i=1,#ns.Coach.sections do f.coachNav[i]=nav(118+i,i) end
    f.windows=at(CreateFrame("Frame",nil,f),f,10,484,184,106)
    box(f.windows,0,0,184,106,deep)
    label(f.windows,9,3,166,20,11,ash,"QUICK PLAN   /   MIN")
    f.windows.choices={}
    for i,n in ipairs({15,30,60,120}) do
        local b=button(f.windows,6+(i-1)*44,27,40,32,tostring(n),function()
            Focus.budget(current(),n);ns.Navigate(84)
        end)
        f.windows.choices[i]=b;b.minutes=n
    end
    f.windows.timer=button(f.windows,6,65,172,35,"",function() ns.Navigate(90) end)
    f.quick=button(f,94,601,100,24,"",function() showPage(48) end)
    f.quick.coords=label(f.quick,2,0,96,24,11,jade,nil,"CENTER")
    f.quick:SetScript("OnEnter",function(self) tip(self,T("Zone map"),chosen==ns.key and N.format(N.here()) or current().zone) end)
    f.quick:SetScript("OnLeave",hideTip)
    box(f,14,598,176,1,line)
    button(f,10,628,109,26,"Scan current",function() if ns.Capture then ns.Capture();render() end end)
    f.check=button(f,122,628,72,26,"Check",function() ns.CheckUI() end)
    f.head=label(f,222,13,216,30,20,ink)
    f.back=button(f,442,14,60,34,"Go back",back)
    f.star=button(f,506,14,30,34,"+",function(self,mouse)
        if G.read(IsShiftKeyDown) then E.pin(current(),tab);render();return end
        if mouse=="RightButton" then ns.Play.add(current(),ns.PageName(tab),tab);render();return end
        local o=options()
        o.stars=o.stars or {};o.stars[tab]=not o.stars[tab]
        render()
    end)
    f.star:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.star:SetScript("OnEnter",function(self) tip(self,"Save page","Click for Favorites. Shift-click to pin or unpin on My home. Right-click for My agenda.") end)
    f.star:SetScript("OnLeave",hideTip)
    f.upgrades=button(f,540,14,87,34,"Upgrades",function() showPage(26) end)
    f.kit=button(f,631,14,55,34,"Kit",function(_,mouse)
        if mouse=="RightButton" then ns.FieldBar.toggle() else showPage(95) end
    end)
    f.kit:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.kit:SetScript("OnEnter",function(self) tip(self,"Field kit","Find gear, rewards, bags, deadlines and maps. Right-click to toggle the field bar for the current player.") end)
    f.kit:SetScript("OnLeave",hideTip)
    color(f.upgrades.bg,"216355")
    paint(f.upgrades.cap,"ecfff6")
    f.track=button(f,690,14,66,34,"Track",function(_,mouse)
        showPage(mouse=="RightButton" and 106 or 105)
    end)
    f.track:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.track:SetScript("OnEnter",function(self) tip(self,"Track","Quest paths, trails, splits, Next up, dungeon and level planning, farms, gear and storage. Right-click for Trails.") end)
    f.track:SetScript("OnLeave",hideTip)
    f.focus=button(f,760,14,81,34,"",function(_,mouse)
        showPage(mouse~="RightButton" and current().focusClock and 90 or 84)
    end)
    f.focus:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.focus:SetScript("OnEnter",function(self) tip(self,"Focus","Plan the next 15, 30, 60 or 120 minutes. While timing, click for the timer or right-click for Quick plan.") end)
    f.focus:SetScript("OnLeave",hideTip)
    f.sub=label(f,222,48,331,24,12,ash)
    f.analyze=button(f,559,51,142,23,"Analyze quests",function() ns.QuestAnalysis.open() end)
    color(f.analyze.bg,"216355");paint(f.analyze.cap,"ecfff6")
    f.analyze:SetScript("OnEnter",function(self)
        tip(self,"Analyze quests","Find quests, order your next stops and compare dungeons for your current character. Preview only until you start.")
    end)
    f.miniGuide=button(f,705,51,110,23,"",function() ns.MinimapRoute.toggle(J.player()) end)
    f.miniGuide:SetScript("OnEnter",function(self)
        local c=J.player()
        local status=not ns.MinimapRoute.enabled(c) and "Click to turn on minimap guidance." or
            c.fabPoint and ns.MinimapRoute.status or "Start a route or follow a quest to see the trail."
        tip(self,"Minimap route",status.."\nFollow the gold dots. The rim arrow points toward a distant stop. Gold 1 marks your task. Teal numbers show what comes next.")
    end)
    f.arrow=button(f,819,51,103,23,"",function(self,mouse)
        if mouse=="RightButton" then N.arrowSettings(self) else N.toggleArrow() end
    end)
    f.arrow:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.arrow:SetScript("OnEnter",function(self)
        tip(self,"Direction arrow","Toggle the compass for your current character. Start guidance or follow a destination to see it.")
    end)
    f.opacity=button(f,926,51,80,23,"Opacity",function(self) N.arrowSettings(self) end)
    f.opacity:SetScript("OnEnter",function(self) tip(self,"Arrow opacity","Adjust the background behind the arrow and text.") end)
    for _,b in ipairs({f.analyze,f.miniGuide,f.arrow,f.opacity}) do b:SetScript("OnLeave",hideTip) end
    local function scale(d)
        local o=options()
        if o then o.scale=math.max(.65,math.min(1.4,(o.scale or 1)+d)); applyScale() end
    end
    button(f,850,18,32,30,"?",function() showPage(13) end)
    button(f,888,18,32,30,"−",function() scale(-.05) end)
    button(f,926,18,32,30,"+",function() scale(.05) end)
    button(f,972,18,34,30,"×",function() f:Hide() end)
    f.cards={}
    local cardNames={"GOLD","REALS","BAG SLOTS","BANK SLOTS"}
    for i=1,4 do
        local x=222+(i-1)*198
        box(f,x,77,190,88,panel)
        local c={}
        if ns.Art then ns.Art.decorate(f,c,x,i) end
        c.title=label(f,x+11,84,167,17,11,i==1 and gold or jade,cardNames[i])
        c.value=label(f,x+11,102,168,28,18,ink)
        c.note=label(f,x+11,132,171,19,11,ash)
        c.bar=bar(f,x,161,190,4)
        f.cards[i]=c
    end
    f.section=label(f,222,180,472,36,14,gold)
    f.filters={}
    for i=1,4 do
        local k=i
        local b=button(f,222+(i-1)*106,181,101,32,"",function()
            if tab>=14 then
                if tab==16 and P.dungeon then remember() end
                if tab==81 or tab==83 then E.recent(current(),tab,k) end
                if tab==118 then ns.GatherRoutes.selectView(current(),k) end
                P.choose(current(),tab,k)
                if tab==26 and not ns.checking then I.set(current(),"mode",k) end
                page=1
                if tab~=60 and tab~=69 then query="";f.edit:SetText("") end
                if tab>=102 then page=Track.landing(current(),tab,k) end
                if entryMode() or tab==18 and k>1 or tab==41 and k==3 or tab==60 then f.edit:SetFocus() end
                render();return
            end
            if tab==11 then
                if k==1 then addInput()
                elseif k==2 then options().hideDone=not options().hideDone;render()
                elseif k==3 then I.undo(current());render() end
                return
            end
            if tab==12 then metric=k; render(); return end
            if tab==3 then
                if k==4 then allOwners=not allOwners else area=k end
            elseif tab==5 then
                if k==3 then return ns.Navigate(36,4) elseif k==4 then return ns.Navigate(29,3) end
                finished=k==2
            elseif tab==2 then options().rosterSort=k end
            page=1; render()
        end)
        f.filters[i]=b
    end
    box(f,714,181,292,32,deep)
    box(f,714,212,292,1,line)
    local edit=at(CreateFrame("EditBox",nil,f),f,725,181,242,32)
    edit:SetFontObject(GameFontHighlight)
    edit:SetMaxLetters(512)
    edit:SetAutoFocus(false)
    f.placeholder=label(f,725,181,243,32,13,ash,"Search name or ID")
    edit:SetScript("OnTextChanged",function(self) setQuery(self:GetText()) end)
    edit:SetScript("OnEscapePressed",function(self) self:SetText(""); self:ClearFocus() end)
    edit:SetScript("OnEnterPressed",function(self)
        if entryMode() then
            local input=tab==114 and function(c,_,text) return ns.Shopping.input(c,text) end or tab==106 and ns.Trails.input or tab==83 and E.input or ns.Play.input
            if input(current(),tab==106 and P.mode or tab,self:GetText()) then
                self:SetText("");page=1
                if tab==73 or tab==83 then P.mode=1 end
            end
            render()
        elseif tab==11 then addInput()
        elseif tab==41 and P.mode==3 then
            ns.SetDestination(current(),self:GetText())
        elseif tab==60 and self:GetText()~="" and f.rows[1].record and f.rows[1].record.action then
            ns.Trap("Search result",f.rows[1].record.action,"LeftButton")
        elseif tab==18 and P.mode>1 then
            if P.submit(current(),self:GetText()) then self:SetText("");page=1 end
            render()
        end
        self:ClearFocus()
    end)
    f.edit=edit
    button(f,974,181,32,32,"×",function() edit:SetText(""); edit:ClearFocus() end)
    f.rows={}; f.tiles={}
    f.graph=graph(f)
    f.doll=ns.NewDoll(f,{at=at,box=box,button=button,icon=icon,label=label,bar=bar,tip=tip,hideTip=hideTip,
        visible=visible,paint=paint,color=color,quality=quality,mark=MARK,redraw=function() render() end})
    f.doll:Hide()
    f.zoneMap=ns.ZoneMap.make(f,{box=box,label=label,button=button,at=at,color=color,paint=paint,tip=tip,hideTip=hideTip,visible=visible})
    local viewUI={modified=ns.ModifiedRow,at=at,box=box,label=label,icon=icon,button=button,bar=bar,color=color,paint=paint,quality=quality,
        visible=visible,tip=tip,hideTip=hideTip,draw=function() render() end,first=function() page=1;render() end}
    ns.PlayViews(f,viewUI)
    ns.FocusViews(f,viewUI)
    ns.KitViews(f,viewUI)
    ns.TrackViews(f,viewUI)
    ns.CoachViews(f,viewUI)
    ns.ExploreViews(f,viewUI)
    f.dungeonMap=ns.DungeonMap.make(f,viewUI)
    for i=1,8 do f.rows[i]=makeRow(f,i) end
    for i=1,50 do f.tiles[i]=makeTile(f,i) end
    f.empty=label(f,248,335,732,56,16,ash,"","CENTER")
    f.footer=label(f,222,620,548,31,12,ash)
    button(f,820,620,40,30,"<",function() changePage(-1) end)
    f.pager=label(f,864,620,98,30,13,ink,"","CENTER")
    button(f,966,620,40,30,">",function() changePage(1) end)
    ns.Workbench(f,{at=at,box=box,icon=icon,label=label,button=button,bar=bar,
        visible=visible,color=color,paint=paint,tip=tip,hideTip=hideTip,draw=function() render() end,page=function() return tab end,
        reset=function() page=1;query="";P.message=nil;edit:SetText("");render() end})
    f:SetScript("OnHide",function() edit:ClearFocus();hideTip();f.overlay:Hide();ns.MiniDash.refresh() end)
    f:SetScript("OnShow",function() ns.MiniDash.refresh() end)
    local refreshAt=0
    local tick=0
    f:SetScript("OnUpdate",function(_,elapsed)
        tick=tick+elapsed
        if tick<1 then return end
        tick=0
        if ns.checking or G.read(InCombatLockdown) then return end
        local c=current()
        if c and (tab==50 or tab==53 or tab==54 or tab==99 or tab==101 or tab==107 or tab==112 or tab==115 or tab==116 or tab==119 or tab==120 or tab==123 or tab==124 or tab==126) and J.clock()>=refreshAt then
            refreshAt=J.clock()+((tab==99 or tab==112 or tab==115) and 5 or 15)
            ns.Trap("Time-sensitive views",render)
        end
        if c and c==J.player() then
            f.quick.coords:SetText(shortCoords())
            if c.focusClock then
                f.focus.cap:SetText(Focus.caption(c))
                if tab>=84 then f.windows.timer.cap:SetText(T("Timer").."   •   "..Focus.caption(c)) end
            end
            if tab==95 and P.mode==1 and f.kitPreview then ns.Trap("Bar preview",f.kitPreview.update,f.kitPreview,c) end
            if tab==90 and P.mode==1 then ns.Trap("Session timer",f.timer.tick,f.timer,c) end
            if tab==122 and P.mode==1 or tab==102 and P.mode==1 or tab==106 and P.mode==1 or tab==91 or tab==72 and P.mode==1 or tab==51 and P.mode<=3 or tab==48 or tab==41 and P.mode==1 or tab==43 and P.mode<=2 and ns.Farming.active(c) then
                ns.Trap("Guide refresh",render)
            end
        end
    end)
    applyScale()
    f.ready=true
end

addInput=function()
    local s=win.edit:GetText()
    if s=="" then win.edit:SetFocus(); return end
    local ok,err=ns.AddGoal(current(),s)
    if ok then showPage(11) else win.footer:SetText(err) end
end
local titles={}
local function questName(id)
    if titles[id] then return titles[id] end
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local v=G.read(C_QuestLog.GetTitleForQuestID,id)
        if v and v~="" then titles[id]=v; return v end
    end
    local q=ns.QuestIndex[id]
    return q and q.name or "Quest #"..id
end
local function ranges(a,b)
    if b and b>0 then return fmt(a).." / "..b end
    return fmt(a)
end
local function listing(c,owners,context)
    if tab>=14 then
        local rows,info,empty
        if tab>=102 then
            rows,info,empty=Track.rows(c,tab,P.mode,query,context)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab>=91 then
            rows,info,empty=Kit.rows(c,tab,P.mode)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab>=84 then
            rows,info,empty=Focus.rows(c,tab,P.mode)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab>=74 then
            rows,info,empty=E.rows(c,tab,P.mode)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab>=62 then
            rows,info,empty=ns.Play.rows(c,tab,P.mode)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab>=50 then
            rows,info,empty=ns.Toolkit.rows(c,tab,P.mode,query)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab==48 then
            rows,info,empty=ns.ZoneMap.rows(c,P.mode)
        elseif tab>=38 then
            rows,info,empty=Q.rows(c,tab,P.mode,query)
            rows=rows or {};empty=empty or "No entries for this selection."
        elseif tab>=26 then
            rows,info,empty=I.rows(c,tab,P.mode)
            rows=rows or {};empty=empty or "Nothing recorded for this selection."
        else rows,info,empty=P.list(c,tab,query) end
        if tab==16 and P.mode==3 then
            local o=options()
            if o.hideOwned or o.onlyMine or o.onlyTracked then
                local shown={}
                for _,r in ipairs(rows) do
                    local id=r.drop.id
                    if (not o.hideOwned or not G.inventory(c).quantities[id]) and
                        (not o.onlyMine or P.matches[id]) and
                        (not o.onlyTracked or J.tracked(c,id) or (c.bookFav and c.bookFav[id])) then shown[#shown+1]=r end
                end
                info=#shown.." of "..#rows.." drops   •   Change Filters to see more."
                rows=shown
            end
        end
        if query~="" and tab~=16 and tab~=14 and tab~=39 and tab~=60 and not (tab==105 and P.mode==1 or tab==111 and P.mode<=2 or tab==112 and P.mode<=2) then
            local filtered={}
            local exact=(tab==69 or tab==31) and tonumber(query:match("^%s*#?(%d+)%s*$") or "")
            for _,r in ipairs(rows) do
                if (exact and r.id==exact) or (not exact and contains(r.name,r.kind,r.value,r.note,r.extra,r.keywords,r.id)) then
                    filtered[#filtered+1]=r
                end
            end
            rows=filtered;empty="No matches. Try a different search."
        end
        return rows,"",P.message or info,empty
    end
    local rows={}
    local empty="No saved entries here yet."
    local info="Scroll to turn pages. Hover a row for details."
    local section=pages[tab] and pages[tab][1] or "Getting started"
    local function insert(r)
        if contains(r.name,r.note,r.kind,r.value) then rows[#rows+1]=r end
    end
    local function row(name,note,kind,value,progress,jump,which)
        insert({name=name,note=note,kind=kind,value=value,progress=progress,tab=jump,area=which})
    end
    local totals,known=0,0
    for _,o in ipairs(owners) do
        if o.c.money then totals=totals+o.c.money; known=known+1 end
    end
    if tab==1 then
        section="At a glance"
        info=#owners==1 and "Log in on each alt to add it here. Open each bank once to record its contents." or
             "Select any entry to inspect it. Character totals use last recorded values."
        local xp=ratio(c.xp,c.xpMax)
        row(c.name,"Level "..fmt(c.level).."  •  "..fmt(c.race).."  •  "..fmt(c.zone),"Experience",ranges(c.xp,c.xpMax),xp,9)
        row("Account wealth",known.." of "..#owners.." characters with saved balances","All characters",coins(known>0 and totals or nil),nil,2)
        local capacityNow=c.bagTotal and c.bagTotal-(c.keySlots or 0)
        local freeNow=c.bagFree and c.bagFree-(c.keySlots or 0)+(c.keysUsed or 0)
        insert({name="What should I do next?",note="Choose a goal and time window. Right-click for Game plan.",kind="Personal guide",value="Next up",action=function(mouse) ns.Navigate(mouse=="RightButton" and 68 or 107) end,icon=134269})
        row("Storage",c.bankAt and "Bank last seen "..stamp(c.bankAt) or "Visit a banker to capture your personal bank.","Free bag slots",fmt(freeNow),fill(freeNow,capacityNow),3,c.bankAt and 1 or 2)
        local done=0
        for _,q in ipairs(c.active or {}) do if q.done then done=done+1 end end
        insert({name="Quest log",note=fmt(count(c.completed)).." completed quest IDs recorded",kind="Ready to turn in",value=c.active and ranges(done,#c.active) or "—",progress=ratio(done,count(c.active)),action=function() if done>0 then ns.Navigate(36,4) else ns.Navigate(5) end end})
        row("Keys and attunements","Review personal quest steps and required items.","Checks",fmt(count(c.access)),nil,6)
        local goals=ns.Goals(c,chars())
        local met=0
        for _,g in ipairs(goals) do if g.progress==1 then met=met+1 end end
        row("My goals",goals[1] and goals[1].name or "Pin gear, quest turn-ins and currency targets.","Tracked",ranges(met,#goals),ratio(met,#goals),11)
        local reset,locked=nil,0
        for _,v in ipairs(c.lockouts or {}) do
            if v.reset>time() then reset=math.min(reset or v.reset,v.reset); locked=locked+1 end
        end
        row("Saved instances",reset and "Next reset "..stamp(reset) or "View your latest instance records.","Unexpired",c.lockouts and locked or "—",nil,10)
        row("Quest guide","Local quests, equipment rewards and entry chains.","Guide","Open",nil,38)
        row("Immediate upgrades","Owned items, nearby drops and equipment in the next five levels.","Level "..fmt(c.level),"Open",nil,25)
    elseif tab==2 then
        section=#owners.." characters   •   "..coins(known>0 and totals or nil)
        info="Select a character to browse its saved records. Log in once on each alt."
        local order=options().rosterSort or 1
        table.sort(owners,function(a,b)
            local x,y=a.c,b.c
            local field=({"name","level","money","updated"})[order]
            if not not x.favorite~=not not y.favorite then return x.favorite==true end
            if order~=1 and (x[field] or 0)~=(y[field] or 0) then return (x[field] or 0)>(y[field] or 0) end
            return (x.name or "")<(y.name or "")
        end)
        for _,o in ipairs(owners) do
            local a=o.c
            insert({key=o.key,name=a.name..(o.key==ns.key and "  •  Playing" or ""),
                note=(a.favorite and "Favorite  •  " or "")..fmt(a.zone).."  •  "..fmt(J.free(a)).." free  •  Bank "..stamp(a.bankAt).."  •  Rested "..fmt(a.stats and a.stats["Rested XP"]),
                kind=fmt(a.level).."  "..fmt(a.class).."   •   "..fmt(a.reals).." Reals",value=coins(a.money),progress=ratio(a.xp,a.xpMax)})
        end
    elseif tab==3 then
        local key=areas[area][1]
        local seen,sum=0,0
        for _,o in ipairs(owners) do
            if allOwners or o.key==chosen then
                local a=o.c
                if a[key] then seen=seen+1 end
                for _,v in ipairs(a[key] or {}) do
                    if contains(v.name,v.id,a.name,a.realm) and (not options().minGear or area==3 or G.read((C_Item or {}).IsEquippableItem or IsEquippableItem,v.id)) then
                        sum=sum+v.count
                        rows[#rows+1]={item=v,owner=a.name,key=o.key,
                            where=areas[area][2].." "..fmt(v.bag).."  •  "..stamp(({a.bagAt,a.bankAt,a.gearAt})[area])}
                    end
                end
            end
        end
        if not allOwners and area==2 and not c.bankAt then empty="Open your personal bank once on this character." end
        info=sum.." items   •   "..seen.." scanned   •   Alt-click to pin   •   Hover for location"
    elseif tab==4 then
        row("Money","Recorded on this character","Gold",coins(c.money))
        row("Tarnished Undermine Real",c.realSource or "Waiting for the currency API","Currency 3469",fmt(c.reals))
        for _,v in ipairs(c.currencies or {}) do
            if v.id~=3469 and ("Currency "..v.id)~=c.realSource then
                row(v.name,"ID "..v.id,"Currency",ranges(v.count,v.max),ratio(v.count,v.max))
            end
        end
        info="A missing currency is unknown. Account totals never combine personal Reals."
    elseif tab==5 then
        if finished then
            empty="No completed quest IDs recorded on this character."
            info=fmt(count(c.completed)).." completed   •   "..stamp(c.completedAt).."   •   Uncached titles show IDs"
            local byName=query~="" and not tonumber(query)
            for _,id in ipairs(c.completed or {}) do
                local title=byName and questName(id) or nil
                if contains(id,title) then rows[#rows+1]={id=id,name=title,note="Quest ID "..id,kind="Turned in",value="Complete",progress=1,action=function() Q.open(c,id) end} end
            end
        else
            for _,q in ipairs(c.active or {}) do
                local location=context and context[q.id]
                local summary=(location and location.."   •   " or "").."Quest ID "..q.id
                if q.objectives and #q.objectives>0 then summary=summary.."   •   "..table.concat(q.objectives,"   •   ") end
                insert({name=q.title,note=summary,questKey=q.id,extra="Ctrl-click for World Map. Right-click toggles My route.",
                    kind="Level "..fmt(q.level),value=q.done and "Turn in" or (q.done==false and "In progress" or "Logged"),progress=q.done and 1 or nil,
                    action=function(mouse) if mouse=="RightButton" then Q.queue(c,q.id) else Q.open(c,q.id) end end})
            end
            info="Ctrl-click a quest for World Map   •   Right-click for My route   •   "..stamp(c.questAt)
        end
    elseif tab==6 then
        local chains={}
        for _,g in ipairs(ns.Chains(c)) do if g.item then chains[g.name]=g end end
        for _,a in ipairs(c.access or {}) do
            local g=chains[a.name]
            local jump
            if g then
                local ctx=Q.context(c)
                local id=g.steps[#g.steps][1]
                for _,s in ipairs(g.steps) do if not ctx.done[s[1]] then id=s[1];break end end
                jump=function() Q.open(c,id,2) end
            end
            insert({name=a.name,note=a.detail,kind=a.kind,value=a.status,progress=a.progress,action=jump})
        end
        info="Personal evidence only. A key held by a party member may grant access."
    elseif tab==7 or tab==8 then
        local rep=tab==7
        local records=c[rep and "reps" or "skills"]
        for _,v in ipairs(records or {}) do
            local n=rep and v.value or v.rank
            if rep then
                insert({name=v.name,note=v.standing or "Standing unavailable",kind="Standing",value=ranges(n,v.max),
                    progress=ratio(n,v.max),action=function() ns.Renown.open(c,v.id or v.name) end})
            else row(v.name,"Learned skill","Rank",ranges(n,v.max),ratio(n,v.max),58) end
        end
        info="Last scan   •   "..stamp(rep and c.repAt or c.skillAt)
    elseif tab==9 then
        row("Talent points",G.talentDetails(c),chosen==ns.key and "Active group" or "Saved group",fmt(c.talents and c.talents.group))
        local names={}
        for k in pairs(c.stats or {}) do names[#names+1]=k end
        table.sort(names)
        for _,k in ipairs(names) do
            local v=c.stats[k]
            row(k,stamp(c.updated),"Character",v==math.floor(v) and v or string.format("%.2f",v))
        end
        info="Last observed character values can include gear and active effects."
    elseif tab==10 then
        for _,v in ipairs(c.lockouts or {}) do
            local active=v.reset>time()
            row(v.name,(active and "Resets " or "Expired ")..stamp(v.reset),active and "Saved" or "Past reset",ranges(v.progress,v.total),ratio(v.progress,v.total))
        end
        empty=c.lockoutAt and "No saved instances at last scan." or "Waiting for saved instance information."
        info="Instance records   •   "..stamp(c.lockoutAt)
    elseif tab==11 then
        for _,r in ipairs(ns.Goals(c,chars())) do
            if not options().hideDone or (r.progress or 0)<1 then insert(r) end
        end
        empty="Add an item ID, quest:ID or currency:3469 75 in the field above."
        info="Add a target with Enter. Right-click a row to remove it. Alt items stay separate."
    elseif tab==12 then
        for _,r in ipairs(ns.History(c)) do insert(r) end
        info="Last 30 recorded days and up to 60 recent changes for this character."
    elseif tab==13 then
        section="Getting started"
        row("Find upgrades","Choose a slot, source, sorting and enchants. Right-click for actions.","Equipment","Open",nil,26)
        row("Guide","Open quests, directions, gold farms, friends and the group finder.","Adventure","Open",nil,38)
        row("Account records","Log in on every character. Use the arrows under the character name to switch.","Characters","View",nil,2)
        row("Bank visits","Open your personal bank once per character. Return to refresh the snapshot.","Inventory","Bank",nil,3,2)
        row("Find an item","Choose a storage type and All alts, then search for a name or item ID.","Inventory","Bags",nil,3,1)
        row("Track an upgrade","Alt-click an item or enter an item ID on My goals. Add a quantity after a space.","Goals","Items",nil,11)
        row("Plan a purchase","Enter currency:3469 75 on My goals to track 75 Reals.","Goals","Reals",nil,11)
        row("Track a turn-in","Enter quest:123 on My goals. Completion requires a recorded turn-in.","Goals","Quests",nil,11)
        row("My home","Shift-click + to pin pages. Right-click a card to reorder or replace it.","Personalize","/fabook home",nil,81)
        row("Compare alts","Select a saved character above the left column. Swap sides to inspect gear.","Account","/fabook compare",nil,79)
        row("Gear timeline","Choose a horizon and slot. See projected levels and compare each item.","Upgrades","/fabook timeline",nil,80)
        row("Quest steps","Follow a quest from its objectives to its hand-in. Check your log for changes.","Guide","/fabook steps",nil,82)
        row("Dungeon maps","Open a dungeon to see boss references. Shift-click a floor to mark a spot.","Instances","/fabook maps",nil,78)
        row("Boss journal","Review encounters and follow gear targets to a boss in the atlas.","History","/fabook bosses",nil,74)
        row("Training costs","Open your profession. Compare one craft against bag stock and saved prices.","Professions","/fabook training",nil,76)
        row("Field notes","Write private notes or link one to a location, item, quest or dungeon.","Personal","/fabook notes",nil,83)
        row("Focus","Choose time and activity. Open a suggestion or save it to your agenda.","Plan","/fabook focus",nil,84)
        row("Time budget","Start and pause a personal timer. Review XP, money and task changes.","Session","/fabook timer",nil,90)
        row("Quest circuit","Combine nearby quest stops and follow the next waypoint.","Guide","/fabook circuit",nil,87)
        row("Compare gear","Select two candidates for one slot and inspect stat differences.","Upgrades","/fabook pair",nil,89)
        row("Dungeon hunts","Review personal attempts, missing targets and timed visits.","Bosses","/fabook hunts",nil,85)
        row("Alt supplies","Find potential spares for packing and crafting, then check each stack.","Inventory","/fabook spares",nil,86)
        row("Farm results","Inspect timed wallet changes and recorded material quantities.","Gold","/fabook yields",nil,88)
        row("Quick jump","Type /fabgo or right-click Search. Use @name to find a character.","Keyboard","/fabgo",nil,60)
        row("Slot board","Compare gains in all 17 slots. Right-click a slot to watch it.","Kit","/fabook board",nil,101)
        row("Quest rewards","Inspect the rewards offered when you turn in a quest.","Kit","/fabook choices",nil,98)
        row("Calendar","Review deadlines, profession cooldowns and personal timers.","Kit","/fabook calendar",nil,99)
        row("Bag review","Find possible stacks, protect your supplies and check vendor values.","Kit","/fabook cleanup",nil,100)
        row("Activity map","Find quest steps, upgrade leads and saved places.","Hub","/fabook hub",nil,112)
        row("Upgrade details","Compare weighted stats with equipped gear.","Hub","/fabook why",nil,113)
        row("Shopping list","Combine supplies, prices and personal extras.","Hub","/fabook shop",nil,114)
        row("Run companion","Review bosses, objectives and observed loot.","Hub","/fabook companion",nil,115)
        row("Raid Night","Open the journal anywhere. Use /fabook party for a party.","Hub","/fabook raidnight",nil,115)
        row("Group games","Lobby and standings. Use /fabook pulls for a recap.","Hub","/fabook social",nil,115)
        row("Inbox","Review alerts and set quiet hours.","Hub","/fabook notices",nil,116)
        row("Quest session","Plan your next hour, compare rewards and edit the order.","Hub","/fabook hour",nil,117)
        row("Gather routes","Level a gathering profession or compare routes at skill 300.","Hub","/fabook gatherroute",nil,118)
        for i,v in ipairs(ns.Coach.sections) do row(v[1],v[5],"Coach","/fabook "..v[4],nil,118+i) end
        row("Next up","Prioritize activities by goal and time. Right-click Home for quick access.","Track","/fabook nextup",nil,107)
        row("Dungeon board","Compare instance goals, shortlist wings and check what to bring.","Track","/fabook dungeons",nil,108)
        row("Leveling path","Plan upcoming levels with quests, dungeons and saved goals.","Track","/fabook levelingpath",nil,109)
        row("Farm analysis","Compare XP, items and wallet changes per hour.","Track","/fabook farmstats",nil,110)
        row("Bag atlas","Inspect recorded container slots, owners and watched items.","Track","/fabook bagatlas",nil,111)
        row("Quest paths","Inspect linked steps, planned rewards and saved chains.","Track","/fabook path",nil,105)
        row("Trails","Record a single-zone path, rearrange stops and use the compass.","Track","/fabook trails",nil,106)
        row("Run splits","Review time to each boss and compare matching runs.","Track","/fabook splits",nil,102)
        row("Enhancements","Review enchant coverage on worn or proposed gear.","Track","/fabook enhance",nil,103)
        row("Gold ledger","Inspect recorded wallet changes and a savings goal.","Track","/fabook ledger",nil,104)
        row("Field kit","Use Kit for maps, equipment, training and wealth. Right-click Kit for the bar.","Kit","/fabook kit",nil,95)
        row("Map layers","Choose which native maps and types of marker to enable.","Kit","/fabook pins",nil,91)
        row("Quest map","Ctrl-click an active quest for a temporary World Map marker. Use /fabook questpins on for your log.","Questing","/fabook questmap",nil,5)
        row("Loadout lab","Draft several equipment changes, check stats and save a set.","Kit","/fabook loadout",nil,92)
        row("Skill route","Plan the next milestone using learned recipes and saved prices.","Kit","/fabook skillroute",nil,93)
        row("Account wealth","Review gold, Reals and the value of eligible supplies on your alts.","Kit","/fabook wealth",nil,94)
        row("Upgrade inbox","Review bag or bank upgrades. Right-click to dismiss or restore.","Kit","/fabook inbox",nil,96)
        row("Milestones","Review progress and the first time a goal was observed.","Kit","/fabook milestones",nil,97)
        row("Window controls","Drag the background. Use + and − to scale. /fabook reset restores the window.","Commands","/accountbook")
        row("Local storage","WoW saves on logout or /reload. Use /fabook minimap to toggle the icon.","Storage","This account")
        row("Planner","Choose Planner for equipment, loot, crafting and raid prep.","Equipment","Open",nil,14)
        row("Gear sets","Select Copy plan or Save gear. Enter a name, then use the slot number and item ID to edit.","Gear sets","Open",nil,18)
        row("BiS plans","Click a slot to see alternatives. Right-click a target to track it.","Plans","Open",nil,15)
        info="Forever AccountBook     •     "..ns.build.."     •     WoW Forever"
    end
    return rows,section,info,query~="" and #rows==0 and "No matches. Try a different search." or empty
end

local function filter(i)
    if tab==120 and P.analysis then return ns.QuestAnalysis.tabs[i],i==P.mode end
    if tab==120 and ns.LevelingViews.enabled(current()) then return ns.LevelingViews.tabs[i],i==P.mode end
    if tab>=14 then return P.groups[tab][i],i==P.mode end
    if tab==12 then return metricNames[i],i==metric end
    if tab==2 then return ({"Name","Level","Gold","Recent"})[i],i==(options().rosterSort or 1) end
    if tab==3 then
        return i==4 and (allOwners and "All alts  +" or "All alts") or areas[i][2], i==area or (i==4 and allOwners)
    elseif tab==5 then
        return ({"Active","Completed","Turn-ins","Dungeon"})[i],i<3 and finished==(i==2)
    elseif tab==11 then
        return ({"+ Add goal",options().hideDone and "Show all" or "Hide done","Undo"})[i],i==1
    end
end
render=function()
    if not win or not win:IsShown() then return end
    local c=current()
    if not c then return end
    local started=ns.StartTimer()
    local f=win
    if f.crest then ns.Art.dismiss();ns.Art.updateCrest(f.crest,c);ns.Art.panorama(f) end
    f.player:SetText(c.name)
    f.class:SetText("Lv "..fmt(c.level).."   •   "..fmt(c.class))
    f.head:SetText(tab==13 and "Forever AccountBook" or T(pages[tab][1]))
    local arrow=J.setting("showCompass",true)
    f.arrow.cap:SetText(arrow and "Arrow on" or "Arrow off")
    paint(f.arrow.cap,arrow and jade or gold)
    local trail=ns.MinimapRoute.enabled(J.player())
    f.miniGuide.cap:SetText(trail and "Map trail on" or "Map trail off")
    paint(f.miniGuide.cap,trail and jade or gold)
    f.sub:SetText(c.name..(c.realm and "   /   "..c.realm or "").."   /   "..fmt(c.faction).."      •      "..(chosen==ns.key and "Current" or "Saved").."   "..stamp(c.updated))
    if tab==120 and P.analysis then
        f.head:SetText(P.mode==7 and "How to do this step" or P.mode>=5 and "Road to 60" or "Quest analysis")
        f.sub:SetText("Level "..fmt(c.level)..(P.analysis.plan.progression and " to 60" or "")..
            "  •  "..P.analysis.plan.budget.." min  •  "..(c.zone or "Check map"))
    end
    if tab==25 or tab==26 or tab==28 or tab==35 then f.sub:SetText(G.talentLabel(c,chosen==ns.key)) end
    if tab==14 or tab==15 then
        f.sub:SetText(G.talentLabel(c,chosen==ns.key).."    •    Planning  "..G.plan(c).name)
    end
    local planner=tab>=13 and tab<=25
    local groupNow=tab>=119 and f.coachNav or tab>=112 and f.hubNav or tab>=102 and f.trackNav or tab>=91 and f.kitNav or tab>=84 and f.focusNav or tab>=74 and f.discoverNav or tab>=62 and f.playNav or tab>=50 and f.toolNav or tab>=38 and f.guideNav or tab>25 and f.more or planner and f.extra or f.nav
    color(f.account.bg,tab<13 and hot or panel);color(f.planner.bg,planner and hot or panel)
    color(f.explore.bg,groupNow==f.more and hot or panel);color(f.guides.bg,groupNow==f.guideNav and "584626" or panel)
    color(f.toolsTab.bg,groupNow==f.toolNav and tab~=60 and hot or panel)
    color(f.global.bg,tab==60 and hot or panel)
    color(f.playTab.bg,groupNow==f.playNav and "21594f" or panel)
    color(f.home.bg,tab==81 and "584626" or panel)
    color(f.discover.bg,groupNow==f.discoverNav and tab~=81 and "21594f" or panel)
    color(f.focus.bg,groupNow==f.focusNav and "584626" or "19354a")
    paint(f.focus.cap,gold);f.focus.cap:SetText(Focus.caption(c))
    color(f.kit.bg,groupNow==f.kitNav and "21594f" or panel)
    paint(f.kit.cap,jade)
    color(f.track.bg,groupNow==f.trackNav and "285070" or panel)
    paint(f.track.cap,"91cafe")
    visible(f.trackLinks,groupNow==f.trackNav)
    visible(f.hubLinks,groupNow==f.hubNav)
    color(f.coach.bg,groupNow==f.coachNav and "245755" or panel)
    paint(f.coach.cap,jade)
    color(f.hub.bg,groupNow==f.hubNav and "1c4250" or panel)
    paint(f.hub.cap,jade)
    local unread=c and ns.Inbox.summary(c).unread or 0
    f.inbox.cap:SetText(T("Inbox")..(unread>0 and "  "..unread or ""))
    color(f.inbox.bg,tab==116 and "285070" or panel)
    paint(f.inbox.cap,unread>0 and gold or ash)
    visible(f.windows,groupNow==f.focusNav)
    visible(f.kitLinks,groupNow==f.kitNav)
    if tab>=84 then
        for _,b in ipairs(f.windows.choices) do
            local on=b.minutes==Focus.minutes(c)
            color(b.bg,on and "216355" or panel);paint(b.cap,on and jade or ink)
        end
        f.windows.timer.cap:SetText(c.focusClock and T("Timer").."   •   "..Focus.caption(c) or T("Time budget").."   ›")
    end
    f.quick.coords:SetText(shortCoords())
    if tab>=38 then
        if tab==71 then f.sub:SetText((c.name or "Character").."   •   "..ns.Play.scopes[ns.Play.scope[c] or 1].."   •   Change with Filter") end
        if tab==68 or tab==62 or tab==63 or tab==80 or tab==81 or tab==84 or tab==89 or tab==92 or tab==96 or tab==98 or tab==101 or tab==103 or tab==105 or tab==107 or tab==108 or tab==109 or tab==113 then
            f.sub:SetText((c.name or "Character").."   •   Level "..(c.level or "?").."   •   "..G.talentLabel(c,c==J.player()))
        end
        if tab==40 or tab==82 then
            local id=Q.selected[c] or c.guideWatch or (c.active and c.active[1] and c.active[1].id)
            if id then f.sub:SetText("#"..id.."   •   "..Q.quest(Q.context(c),id).name) end
        elseif tab==38 then f.sub:SetText("Level "..fmt(c.level).."   •   "..(c.zone or "Unknown zone").."   •   "..G.talentLabel(c,chosen==ns.key)) end
    end
    f.star.cap:SetText(options().stars and options().stars[tab] and "On" or "+")
    if not ns.checking and tab~=35 then options().lastPage=tab end
    for _,group in ipairs({f.nav,f.extra,f.more,f.guideNav,f.toolNav,f.playNav,f.discoverNav,f.focusNav,f.kitNav,f.trackNav,f.hubNav,f.coachNav}) do
        for _,b in ipairs(group) do
            visible(b,group==groupNow)
            color(b.bg,b.key==tab and hot or deep)
            paint(b.title,b.key==tab and ink or ash)
            visible(b.on,b.key==tab)
        end
    end
    local function card(i,num,note,p)
        local k=f.cards[i]
        k.value:SetText(num)
        k.note:SetText(T(note))
        k.bar(p,p and p>.9 and gold or jade)
    end
    card(1,coins(c.money),fmt(c.zone))
    card(2,fmt(c.reals),c.realSource or "Awaiting data")
    local excluded=c.keySlots or 0
    local space=c.bagTotal and c.bagTotal-excluded
    local free=c.bagFree and c.bagFree-excluded+(c.keysUsed or 0)
    card(3,capacity(free,space),free and free.." free" or "Awaiting data",fill(free,space))
    card(4,capacity(c.bankFree,c.bankTotal),c.bankAt and stamp(c.bankAt) or "Visit a banker",fill(c.bankFree,c.bankTotal))
    local context=f:toolbar(c,tab)
    local rows,section,info,empty=listing(c,roster(),context)
    for i,b in ipairs(f.filters) do
        local name,on=filter(i)
        if name then b:Show(); b.cap:SetText(T(name)); color(b.bg,on and hot or panel); paint(b.cap,on and jade or ink)
        else b:Hide() end
    end
    f.section:SetText(T(section))
    visible(f.section,not f.filters[1]:IsShown())
    local hint=tab==11 and "Item ID, quest:ID, currency:ID" or tab==14 and "Find a slot" or "Search name or ID"
    if tab==18 and P.mode>1 then hint=P.mode==4 and "Slot and item ID" or "Set name" end
    if tab==41 and P.mode==3 then hint="Map ID and X Y or just X Y" end
    if entryMode() then hint=tab==83 and "Type a note and press Enter" or tab==70 and "Item ID or link and quantity" or "Enter a task and press Enter" end
    if tab==95 and P.mode==1 then hint="Search modules" end
    if (tab==92 or tab==101) and P.mode==1 then hint="Find a slot or item" end
    if tab==99 and P.mode==1 then hint="Character or activity" end
    if tab==111 and P.mode<3 then hint="Filter stacks by name or #ID" end
    if tab==114 and P.mode==1 then hint="Item ID or link and extra qty" end
    if tab==112 and P.mode<=2 then hint="Filter locations" end
    if tab==121 then hint=P.mode==1 and "Find pins in this zone" or P.mode==3 and "Filter linked quests" or "Search quests or filters" end
    if tab==124 and P.mode==1 then hint="Wing, zone or shortlist" end
    if tab==126 and P.mode==2 then hint="Find a panel" end
    if tab==107 then hint="Search activities" end
    if tab==105 then hint="Quest name, zone or ID" end
    if tab==106 and P.mode==2 then hint="[Map ID] X Y and label" end
    if tab==106 and P.mode==4 then hint="Enter a new trail name" end
    if tab==84 then hint="Find an activity" end
    if tab==89 and P.mode==1 then hint="Find a stat" end
    if tab==90 and P.mode==1 then hint="Search tasks in Checklist" end
    if tab==60 then hint="Page, quest, item or ID" end
    if tab==39 then hint="Quest, ID, zone or giver" end
    f.placeholder:SetText(T(hint))
    visible(f.doll,tab==14)
    if tab==14 then f.doll:update(c,chosen==ns.key) end
    visible(f.placeholder,f.edit:GetText()=="")
    local grid=tab==3
    local points,title,last
    if tab==53 and P.mode==4 then points,title,last=ns.MarketChart(c) end
    local chart=tab==12 or tab==51 and P.mode<=2 or points~=nil
    visible(f.graph,chart)
    if tab==12 then plot(f.graph,c)
    elseif chart then ns.Toolkit.plot(f.graph,c,P.mode,at,color,points,title,last) end
    local cards=tab==68 or tab==81 and P.mode==1
    local map=tab==78 and P.mode==2
    local walk=tab==82 and P.mode==2
    local circuit=tab==87 and P.mode==2 or tab==106 and P.mode==1 and "trail" or tab==112 and P.mode==1 and "activity" or tab==118 and P.mode==3 and "gather"
    local pairsView=tab==89 and P.mode==1
    local clock=tab==90 and P.mode==1
    local kitSize=tab>=119 and ns.Coach.size(tab,P.mode) or Track.pageSize(tab,P.mode) or Kit.pageSize(tab,P.mode)
    local custom=cards or tab==69 or map or tab==79 or walk or tab==84 or pairsView or circuit or clock or kitSize
    local size=kitSize or tab==84 and 5 or pairsView and 6 or circuit and 6 or tab==69 and 35 or tab==79 and 7 or (tab==48 or cards or map or walk) and 6 or grid and 50 or (chart and 5 or 8)
    if circuit=="trail" and c then
        local index=ns.Trails.summary(c).index
        if f.trailStop and f.trailStop~=index and query=="" then page=Track.landing(c,tab,P.mode) end
        f.trailStop=index
    else f.trailStop=nil end
    f.pages=math.max(1,math.ceil(#rows/size))
    page=math.min(page,f.pages)
    local offset=(page-1)*size
    visible(f.deck,cards);visible(f.browse,tab==69)
    visible(f.dungeonMap,map);visible(f.dual,tab==79);visible(f.walk,walk)
    if map then f.dungeonMap:update(c,rows,offset,empty) end
    if tab==79 then f.dual:update(c,rows,offset,empty) end
    if walk then f.walk:update(c,rows,offset,empty) end
    if cards then f.deck:update(c,rows,offset) end
    if tab==69 then f.browse:update(c,rows,offset,empty) end
    visible(f.zoneMap,tab==48 or circuit)
    if tab==48 or circuit then f.zoneMap:update(c,rows,offset,empty,circuit) end
    visible(f.recommend,tab==84);visible(f.compareGear,pairsView);visible(f.timer,clock)
    if tab==84 then f.recommend:update(c,rows,offset,empty) end
    if pairsView then f.compareGear:update(c,rows,offset,empty) end
    if clock then f.timer:update(c) end
    f:updateKit(c,tab,P.mode,rows,offset,empty)
    f:updateTrack(c,tab,P.mode,rows,offset,empty,context)
    f:updateCoach(c,tab,P.mode,rows,offset,empty,context,page,f.pages,query)
    -- Scrolling can reuse the hovered button without firing another OnEnter.
    local owner=not ns.checking and GameTooltip:IsShown() and G.read(GameTooltip.GetOwner,GameTooltip)
    for i,b in ipairs(f.rows) do
        local pos=chart and i-3 or i
        local r=tab~=48 and not custom and not grid and pos>0 and rows[offset+pos]
        if r and r.drop then r=P.dropRow(c,r) end
        if r and r.bookQuest then r=Q.materialize(c,r.bookQuest) end
        b.record=r
        if r then
            r.name=r.name or questName(r.id)
            b:Show()
            local art=r.icon or (r.id and tab>=14 and G.icon(r.id))
            visible(b.icon,art);visible(b.iconName,art);visible(b.iconNote,art)
            visible(b.name,not art);visible(b.note,not art)
            if art then
                local itemID=type(r.link)=="string" and tonumber(r.link:match("item:(%d+)")) or r.itemID
                ns.PaintIcon(b.icon,art,itemID)
                local tracked=r.id and J.tracked(c,r.id)
                local favorite=r.id and c.bookFav and c.bookFav[r.id]
                b.iconName:SetText((tracked and "[T] " or favorite and "[F] " or "")..r.name)
                paint(b.iconName,quality[r.quality] or ink)
                b.iconNote:SetText(r.note or "")
            else
                b.name:SetText(T(r.name))
                b.note:SetText(T(r.note or ""))
            end
            local milestone=tab==40 and P.mode==2 or tab==47 or tab==49
            local selected=milestone and (r.kind=="Selected" or r.questKey and Q.selected[c]==r.questKey)
            color(b.bg,selected and "214650" or (milestone and r.value=="Turned in" and "142e31") or (i%2==0 and alt or panel))
            local forecast=tab==80 and r.level
            visible(b.levelTag,forecast);visible(b.levelLabel,forecast)
            if forecast then b.levelLabel:SetText("Lv "..r.level) end
            b.kind:SetText(T(r.kind or ""))
            b.value:SetText(T(fmt(r.value)))
            local good=r.progress and r.progress>=1
            local tint=({Upgrade=jade,Sidegrade="a6c5ef",Downgrade="ff9c87",Compare="adc7e8",Future="caa5ff",Target="e5bcff"})[r.verdict]
            paint(b.value,tint or good and jade or gold)
            color(b.side,tint or good and jade or (r.tab or r.key or r.action) and gold or line)
            b.progress(r.progress,forecast and "caa5ff" or tab==88 and tint or good and jade or gold)
            for j,swatch in ipairs(b.swatches) do
                visible(swatch,r.swatches)
                if r.swatches then
                    local h=r.swatches[j]
                    surfaces[swatch]=nil
                    swatch:SetColorTexture(rgb(h,true))
                end
            end
        else b:Hide() end
        if owner==b then
            if r then rowTip(b) else hideTip() end
        end
    end
    for i,b in ipairs(f.tiles) do
        local r=grid and rows[offset+i]
        b.record=r
        if r then
            local v=r.item
            b:Show()
            color(b.bg,quality[v.quality] or line)
            ns.PaintIcon(b.image,v.icon,v.id)
            b.quantity:SetText(fmt(v.count))
            b.owner:SetText(allOwners and r.owner or "")
        else b:Hide() end
    end
    f.empty:SetText(T(#rows==0 and tab~=48 and (not custom or cards) and not chart and empty or ""))
    if #rows==0 and chart then info=empty end
    f.pager:SetText(page.." / "..f.pages)
    f.footer:SetText(T(info or ""))
    ns.EndTimer("render",started)
end
showPage=function(n,which,mode,d,boss,analysis)
    if ns.RaidNight then ns.RaidNight.hide() end
    ensureWindow()
    remember()
    win.overlay:Hide()
    P.reset(n)
    P.analysis=analysis
    local c=current()
    if c then E.recent(c,n,mode) end
    if (n==40 or n==82) and c and not Q.selected[c] and not c.guideWatch and c.active and c.active[1] then Q.selected[c]=c.active[1].id end
    if n==17 and c and (c.level or 60)<60 then P.mode=3 end
    if n==26 and c then P.mode=I.pref(c,"mode",1) end
    if n==25 and c and ns.UpgradeRows then
        if chosen==ns.key and ns.ScanTalents and not G.read(InCombatLockdown) then
            ns.Trap("Active talents",ns.ScanTalents,c,time())
        end
        local rows=ns.UpgradeRows(c,1)
        if #rows==0 then
            P.mode=2
            if #ns.UpgradeRows(c,2)==0 then
                P.mode=(c.level or 0)<60 and 3 or 4
            end
        end
    end
    if mode then P.mode=mode;P.dungeon=d;P.boss=boss end
    tab,page,area,allOwners,finished,query=n,1,which or 1,false,false,""
    win.edit:ClearFocus()
    win.edit:SetText("")
    if n>=102 then page=Track.landing(c,n,P.mode) end
    win:Show()
    render()
end
function ns.SetDestination(c,line)
    local pt,err=N.parse(line,N.here())
    if pt then
        local ok,why=N.set(c,pt)
        if ok then showPage(41,1,1);return end
        err=why
    end
    if win and win:IsShown() then P.message=err;render() else print("AccountBook  •  "..err) end
end
function ns.Navigate(n,mode,d,boss)
    showPage(n,n==3 and mode or 1,mode,d,boss)
end
function ns.VisitCharacter(key,n,m,d,boss)
    I.detail=nil
    chosen=key;ns.Navigate(n,m,d,boss)
    stack={}
end
function ns.ShowQuestAnalysis(a,m)
    if current()~=a.c then chosen=ns.key;I.detail=nil;stack={} end
    showPage(120,1,m or 1,nil,nil,a)
end
function ns.ApplyOptions()
    local o=options()
    for t,h in pairs(surfaces) do t:SetColorTexture(rgb(h)) end
    for t,h in pairs(letters) do t:SetTextColor(rgb(h)) end
    for t,p in pairs(fonts) do
        t:SetFont(STANDARD_TEXT_FONT,p[1]+(o.large and 1 or 0),"")
        if p[2]==ash then paint(t,o.contrast and "e0ebf4" or ash) end
    end
    applyScale()
    ns.RefreshCompanion()
    ns.QuestTracker.refresh()
    ns.FieldBar.refresh()
    ns.MiniDash.refresh()
    if ns.Art then
        ns.Art.refresh()
        ns.RaidNight.refresh()
        ns.RaidSocial.refresh()
        if ns.PullSummary.refreshArt then ns.PullSummary.refreshArt() end
    end
    render()
end
-- Render every screen and filter in one non-yielding pass. No row action,
-- chat input, item interaction or equipment change is part of the check.
function ns.CheckUI()
    local c=current()
    if not c or not options() then
        print("Forever AccountBook  "..ns.build.."   •   No current character. Use /faberrors.")
        return
    end
    if G.read(InCombatLockdown) then
        print("Forever AccountBook   •   Run the interface check after combat.")
        return
    end
    ensureWindow()
    local d={passed=0,total=0}
    ns.check=d;ns.checking=true
    tab=1
    win.edit:ClearFocus()
    win.edit:SetText("")
    query="";page=1;finished=false;area=1;allOwners=false
    win:Show()
    local function exercise(i,k)
        tab=i;page=1
        P.reset(i);P.mode=k
        if i==3 then area=(k-1)%3+1;allOwners=k>3 else allOwners=false end
        if i==5 then finished=k==2 end
        if i==12 then metric=k end
        d.total=d.total+1
        local ok=ns.Trap(pages[i][1].." / "..k,function()
            if i==25 and not ns.UpgradeRows then error("Upgrade module missing. Restart WoW.",0) end
            render()
        end)
        if ok then d.passed=d.passed+1 end
    end
    local priorMetric=metric
    for i=1,#pages do
        local n=({[3]=6,[5]=2,[12]=4})[i] or (P.groups[i] and #P.groups[i]) or 1
        for k=1,n do exercise(i,k) end
    end
    metric=priorMetric;area=1;finished=false;allOwners=false;ns.checking=nil
    d.note="Tested UI rendering. Service data still requires an in-game visit."
    ns.Navigate(24,4)
end
function ns.FillInput(s) win.edit:SetText(s);win.edit:SetFocus() end
-- A route can finish computing after the event that originally repainted
-- the window. Refresh just the visible coach without navigating away.
local paintingLevel
function ns.RefreshLevelPage()
    if tab~=120 or paintingLevel or ns.checking or not win or not win:IsShown() or
        current()~=ns.Journey.player() then return end
    paintingLevel=true
    ns.Trap("Quest coach display",render)
    paintingLevel=nil
end
function ns.Changed()
    if ns.RaidNight then ns.RaidNight.refresh() end
    if win and win:IsShown() then render() end
end
local function open()
    if win and win:IsShown() then win:Hide(); return end
    if not current() then ns.Capture() end
    if current() then
        local o=options()
        if not win then tab=E.start(current()) or (o.remember and pages[o.lastPage] and o.lastPage) or tab end
        showPage(tab,area)
    end
end

local function place()
    local o=options()
    if not mini or not o then return end
    local angle=o.angle or 3.7
    local radius=Minimap:GetWidth()/2+6
    mini:ClearAllPoints()
    mini:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*radius,math.sin(angle)*radius)
    visible(mini,not o.hidden)
end
local function moveIcon()
    local x,y=Minimap:GetCenter()
    local a,b=GetCursorPosition()
    local s=Minimap:GetEffectiveScale()
    if x and s>0 then options().angle=math.atan2(b/s-y,a/s-x); place() end
end
local function minimap()
    if mini or not Minimap or not options() then return end
    mini=CreateFrame("Button","ForeverAccountBookLauncher",Minimap)
    mini:SetSize(34,34)
    mini:SetFrameStrata("MEDIUM")
    mini:SetFrameLevel(Minimap:GetFrameLevel()+10)
    icon(mini,0,0,34,MARK)
    mini:RegisterForClicks("LeftButtonUp","RightButtonUp")
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnDragStart",function(self) self:SetScript("OnUpdate",moveIcon) end)
    mini:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
    mini:SetScript("OnClick",function(_,mouse)
        if mouse=="RightButton" then showPage(3); allOwners=true; render() else open() end
    end)
    mini:SetScript("OnEnter",function(self) tip(self,"Forever AccountBook","Click to open   •   Right-click for all bags\nDrag to move   •   /fabook help") end)
    mini:SetScript("OnLeave",hideTip)
    place()
end
N.install({box=box,label=label,color=color,paint=paint,visible=visible})
ns.QuestTracker.install({box=box,label=label,button=button,bar=bar,icon=icon,visible=visible,paint=paint,color=color,tip=tip,hideTip=hideTip})
local fieldUI={at=at,box=box,label=label,button=button,bar=bar,icon=icon,visible=visible,paint=paint,color=color,tip=tip,hideTip=hideTip,quality=quality}
ns.FieldBar.install(fieldUI)
ns.MiniDash.install(fieldUI,function() return win and win:IsShown() end)
ns.Splits.install(fieldUI)
ns.RunCompanion.install(fieldUI)
if ns.PullSummary then ns.PullSummary.install(fieldUI) end
if ns.RaidSocial then ns.RaidSocial.install(fieldUI,function() if win then win:Hide() end;ns.RaidNight.hide() end) end
if ns.RaidNight then
    ns.RaidNight.install(fieldUI,function()
        if win then win:Hide() end
        if chosen~=ns.key then chosen=ns.key;stack={} end
    end)
end
ns.QuickJump.install(fieldUI,open)
ns.RewardChoices.install(fieldUI)
if ns.Art then ns.Art.install({at=at,box=box,label=label,button=button,tip=tip,hideTip=hideTip}) end
ns.InstallCompanion({at=at,box=box,label=label,button=button,paint=paint,visible=visible})
local watcher=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
    ns.Trap("Display event",watcher.RegisterEvent,watcher,event)
end
watcher:SetScript("OnEvent",function() minimap(); place(); applyScale() end)
-- Defer navigation only. Never replay a note, a game action or a start command.
local deferred=CreateFrame("Frame")
local function openGroup(cmd,line)
    local arg=line:lower()
    if cmd=="social" or cmd=="games" or cmd=="raidsocial" then ns.RaidSocial.open(arg)
    elseif cmd=="pulls" or arg=="pulls" then ns.PullSummary.open()
    elseif arg=="social" or arg=="games" or arg=="table" then ns.RaidSocial.open(arg=="table" and "table" or "")
    else ns.RaidNight.command(J.player(),line,cmd=="party") end
end
local function groupCommand(cmd,line)
    deferred:SetScript("OnUpdate",nil)
    if not ns.RaidNight.paused() and not ns.RaidSocial.paused() then openGroup(cmd,line);return end
    if line~="" and line~="social" and line~="games" and line~="table" and line~="pulls" then
        print("Forever AccountBook   •   Try that command again after combat.");return
    end
    local who=J.player()
    print("Forever AccountBook   •   Opening after combat.")
    local elapsed=0
    deferred:SetScript("OnUpdate",function(self,dt)
        elapsed=elapsed+dt
        if elapsed<.25 then return end
        elapsed=0
        if J.player()~=who then self:SetScript("OnUpdate",nil);return end
        if ns.RaidNight.paused() or ns.RaidSocial.paused() then return end
        self:SetScript("OnUpdate",nil);ns.Trap("Open group",openGroup,cmd,line)
    end)
end
SLASH_FOREVERACCOUNTBOOK1="/accountbook"
SLASH_FOREVERACCOUNTBOOK2="/fabook"
SlashCmdList.FOREVERACCOUNTBOOK=ns.Guard("Slash command",function(msg)
    if msg:lower():match("^%s*check%s*$") then ns.CheckUI();return end
    if not options() or not current() then ns.Capture() end
    if not options() or not current() then print("Forever AccountBook is waiting for character data."); return end
    local cmd,arg=msg:lower():match("^%s*(%S*)%s*(.-)%s*$")
    local o=options()
    if cmd=="gallery" or cmd=="art" or cmd=="portrait" then ns.Art.open(current())
    elseif cmd=="reset" then
        o.x,o.y,o.scale,o.angle,o.hidden=nil,nil,nil,nil,nil
        applyScale(); place(); showPage(1)
    elseif cmd=="minimap" then o.hidden=not o.hidden; minimap(); place()
    elseif cmd=="social" or cmd=="games" or cmd=="raidsocial" or cmd=="pulls" or cmd=="party" or
        cmd=="raidnight" or (cmd=="raid" and arg~="") then
        groupCommand(cmd,msg:match("^%s*%S+%s*(.-)%s*$") or "")
    elseif cmd=="harvest" then ns.Harvest.command(current(),arg)
    elseif cmd=="mini" and arg=="toggle" then ns.MiniDash.toggle(ns.Journey.player())
    elseif cmd=="analyze" or cmd=="analyse" then ns.QuestAnalysis.open()
    elseif cmd=="level" or cmd=="leveling" or cmd=="pace" then
        ns.LevelingViews.command(current(),cmd=="pace" and "pace" or arg)
    elseif ns.Coach.commands[cmd] then ns.Navigate(ns.Coach.commands[cmd],1)
    elseif cmd=="gatherroute" or cmd=="farmroutes" or cmd=="maxgold" then ns.GatherRoutes.command(current(),cmd,arg)
    elseif cmd=="questmap" or cmd=="worldmap" or cmd=="questpins" then ns.QuestMap.command(current(),cmd,arg)
    elseif cmd=="scan" then ns.Capture(); goChar(ns.key)
    elseif cmd=="find" then showPage(3); allOwners=true; win.edit:SetText(arg); render()
    elseif cmd=="everywhere" then showPage(31);win.edit:SetText(arg);render()
    elseif cmd=="slot" or cmd=="enchants" then
        local slot
        if arg~="" then for _,k in ipairs(G.slots) do if tostring(k)==arg or G.labels[k]:lower():find(arg,1,true) then slot=k;break end end end
        I.find(current(),slot,nil,cmd=="enchants" and 3 or 2)
    elseif cmd=="quest" or cmd=="book" then
        local id=tonumber(arg)
        if id and id>0 and id==math.floor(id) and id<=2147483647 then Q.open(current(),id)
        else ns.Navigate(39,1);win.edit:SetText(arg) end
    elseif cmd=="shop" and arg~="" then
        ns.Navigate(114,1)
        ns.Shopping.input(current(),msg:match("^%s*%S+%s*(.-)%s*$"))
        render()
    elseif cmd=="way" then ns.SetDestination(current(),msg:match("^%s*%S+%s*(.-)%s*$"))
    elseif cmd=="clear" then N.clear(current());render()
    elseif cmd=="here" then
        local c=J.player()
        local ok,err=N.save(c,N.here(),msg:match("^%s*%S+%s*(.-)%s*$"))
        ns.VisitCharacter(ns.key,41,2)
        if not ok then P.message=err;render() end
    elseif cmd=="pack" or cmd=="todo" then
        local t=cmd=="pack" and 70 or 73
        if arg=="" then ns.Navigate(t,1)
        else
            ns.Navigate(t,3)
            if ns.Play.input(current(),t,msg:match("^%s*%S+%s*(.-)%s*$")) then P.mode=1 end
            render()
        end
    elseif cmd=="bar" then ns.FieldBar.toggle();ns.Changed()
    elseif cmd=="pair" and arg~="" then
        for _,n in ipairs(G.slots) do
            if tostring(n)==arg or G.labels[n]:lower():find(arg,1,true) then ns.GearCompare.slot(current(),n);return end
        end
        ns.Navigate(89);P.message="Choose a slot from the first card.";render()
    elseif cmd=="focus" or cmd=="timer" then
        local mins=tonumber(arg)
        if Focus.valid(mins) then Focus.budget(current(),mins) end
        ns.Navigate(cmd=="focus" and 84 or 90)
        if arg~="" and not Focus.valid(mins) then P.message="Choose 15, 30, 60 or 120 minutes.";render() end
    elseif cmd=="path" or cmd=="questpath" or cmd=="paths" and arg~="" and tonumber(arg) then ns.QuestPaths.open(current(),tonumber(arg))
    elseif cmd=="trails" or cmd=="trail" or cmd=="trailadd" or cmd=="nextstop" or cmd=="prevstop" then
        ns.Trails.command(current(),cmd,msg:match("^%s*%S+%s*(.-)%s*$"))
    elseif cmd=="circuit" then ns.Circuits.open(current())
    elseif cmd=="note" then
        E.write(current())
        if arg~="" and E.input(current(),83,msg:match("^%s*%S+%s*(.-)%s*$")) then ns.Navigate(83) end
        render()
    elseif cmd=="walk" then
        local id=tonumber(arg)
        if id and id>0 and id==math.floor(id) and id<=2147483647 then Q.selected[current()]=id end
        ns.Navigate(82,id and 2 or 1)
    elseif cmd=="browse" then ns.Navigate(69);if arg~="" then ns.FillInput(arg) end
    elseif cmd=="go" then ns.QuickJump.open(arg)
    elseif cmd=="search" then showPage(60);ns.FillInput(arg)
    elseif cmd=="hud" then ns.QuestTracker.toggle()
    elseif cmd=="mark" then
        if arg=="" then ns.VisitCharacter(ns.key,57,1);return end
        local ok,why=ns.Field.mark(J.player(),msg:match("^%s*%S+%s*(.-)%s*$"))
        ns.VisitCharacter(ns.key,57,ok and 2 or 1);P.message=why;render()
    elseif cmd=="watch" then
        local id=tonumber(arg)
        ns.Navigate(53,2)
        if id and id>=1 and id<=2147483647 and math.floor(id)==id then ns.MarketWatch(current(),id)
        elseif arg~="" then P.message="Enter an item ID, for example /fabook watch 2447" end
        render()
    elseif cmd=="tracker" then o.companion=not J.setting("companion",true);ns.RefreshCompanion()
    elseif cmd=="back" and win then back()
    elseif cmd=="bis" and arg~="" then
        ns.Navigate(15)
        P.browse=ns.BisData[arg:upper()] and arg:upper() or "*";render()
    elseif cmd=="loot" or cmd=="atlas" then
        ns.Navigate(16,arg~="" and 3 or 1);win.edit:SetText(arg)
    elseif cmd=="goal" then
        local ok,err=ns.AddGoal(current(),arg)
        if not ok then print(err) end
        showPage(11)
    elseif cmd=="" then open()
    else
        local shortcuts={help=13,alts=2,bags=3,bank=3,gear=3,money=4,quests=5,keys=6,rep=7,skills=8,stats=9,locks=10,goals=11,history=12,
          upgrade=25,upgrades=25,now=25,doll=14,equipment=14,planner=14,bis=15,route=17,farm=17,sets=18,chains=19,rewards=20,
          craft=21,trade=22,raid=23,settings=24,finder=26,sources=27,weights=28,run=29,runs=30,
          alerts=32,reals=33,prefs=34,next=36,favorites=37,guide=38,library=39,nav=41,coords=41,gold=42,
          farms=42,farmlog=43,people=44,friends=44,lfg=45,zones=46,itinerary=47,map=48,loop=49,
          today=50,tasks=50,xp=51,leveling=51,track=52,questtracker=52,market=53,margins=54,craftprofit=54,
          prep=55,review=56,gather=57,paths=58,theme=59,start=61,
          trips=62,trip=63,supplies=64,production=65,factions=66,faction=67,play=68,inspectbags=69,packing=70,
          rankings=71,session=72,agenda=73,bosses=74,drops=75,training=76,study=77,maps=78,
          compare=79,timeline=80,home=81,steps=82,notes=83,hunts=85,spares=86,yields=88,pair=89,pins=91,loadout=92,skillroute=93,wealth=94,kit=95,fieldbar=95,inbox=96,milestones=97,
          choices=98,calendar=99,cleanup=100,board=101,splits=102,enhance=103,ledger=104,questpaths=105,
          nextup=107,dungeons=108,levelingpath=109,farmstats=110,bagatlas=111,
          hub=112,activitymap=112,why=113,shop=114,companion=115,notices=116,hour=117,questsession=117}
        local sub={recipes={21,1},materials={21,2},shopping={21,3},mail={22,1},auctions={22,2},storage={22,3},economy={22,4}}
        local guide={nearby={38,2},questgear={38,3},attune={38,4},places={41,2},compass={41,4},members={44,2},groupmembers={44,2},
            recent={44,3},listings={45,2},groupplan={45,3},privacy={45,4},goldrank={43,4},nextstop={47,2}}
        if guide[cmd] then ns.Navigate(guide[cmd][1],guide[cmd][2]);return end
        if sub[cmd] then ns.Navigate(sub[cmd][1],sub[cmd][2]);return end
        showPage(shortcuts[cmd] or 13,cmd=="bank" and 2 or cmd=="gear" and 3 or 1)
    end
end)
