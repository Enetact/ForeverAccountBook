-- Forever AccountBook. Read-only view over the account's last observations.
local _, ns = ...
local W,H = 1024,664
local MARK = "Interface\\AddOns\\ForeverAccountBook\\Mark"
local navy,deep,panel,alt,line = "091521","0d1e2c","122a39","102433","274658"
local ash,ink,gold,jade,hot = "9fb9c7","ecf4f7","f0c989","6ee0c6","1c4250"
local quality = {[0]="a4a09b",[1]="dae8ee",[2]="59e988",[3]="55b4ff",[4]="c78bff",[5]="ffaf42",[6]="ffd686",[7]="b8dfed"}
local function rgb(h) return tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255 end
local function color(t,c) t:SetColorTexture(rgb(c)) end
local function paint(s,c) s:SetTextColor(rgb(c)) end
local function at(o,p,x,y,w,h)
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    o:SetSize(w,h)
    return o
end
local function box(p,x,y,w,h,c)
    local t=at(p:CreateTexture(nil,"BACKGROUND"),p,x,y,w,h)
    color(t,c)
    return t
end
local function icon(p,x,y,n,id)
    local t=at(p:CreateTexture(nil,"ARTWORK"),p,x,y,n,n)
    t:SetTexture(id or 134400)
    return t
end
local function label(p,x,y,w,h,size,c,str,align)
    local t=at(p:CreateFontString(nil,"OVERLAY","GameFontNormal"),p,x,y,w,h)
    t:SetFont(STANDARD_TEXT_FONT,size,"")
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    paint(t,c)
    t:SetText(str or "")
    return t
end
local function button(p,x,y,w,h,caption,fn)
    local b=at(CreateFrame("Button",nil,p),p,x,y,w,h)
    b.bg=box(b,0,0,w,h,panel)
    local light=b:CreateTexture(nil,"HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(.36,.85,.76,.12)
    b.cap=label(b,3,0,w-6,h,13,ink,caption,"CENTER")
    b:SetScript("OnClick",fn)
    return b
end
local function bar(p,x,y,w,h)
    local back=box(p,x,y,w,h,line)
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
    GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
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
    {"My goals",132620},{"History",134939}
}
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
local function changePage(by)
    if not win then return end
    page=math.max(1,math.min(win.pages or 1,page+by))
    render()
end
local function setQuery(s)
    query=tab==11 and "" or string.lower(s or "")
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
    local scale=math.min(o.scale or 1,(UIParent:GetWidth()-22)/W,(UIParent:GetHeight()-22)/H)
    if not win or scale<=0 then return end
    win:SetScale(scale)
    win:ClearAllPoints()
    win:SetPoint("CENTER",UIParent,"CENTER",o.x or 0,o.y or 0)
end
goChar=function(key,keep)
    chosen=key
    if not keep then showPage(1) else page=1; render() end
end
local function cycle(n)
    local list=roster()
    for i,a in ipairs(list) do
        if a.key==chosen then goChar(list[(i+n-1)%#list+1].key,true); return end
    end
end
local function makeRow(parent,i)
    local b=button(parent,222,230+(i-1)*49,784,46,"",function(self,mouse)
        local r=self.record
        if not r then return end
        if r.goal and mouse=="RightButton" then
            table.remove(current().goals,r.goal)
            hideTip(); render(); return
        end
        if r.key then goChar(r.key) elseif r.tab then showPage(r.tab,r.area) end
    end)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    color(b.bg,i%2==0 and alt or panel)
    b.side=box(b,0,8,3,30,line)
    b.name=label(b,14,2,347,22,14,ink)
    b.note=label(b,14,23,610,18,12,ash)
    b.kind=label(b,368,3,216,20,12,ash,nil,"RIGHT")
    b.value=label(b,598,4,170,22,14,gold,nil,"RIGHT")
    b.progress=bar(b,628,31,140,4)
    b:SetScript("OnEnter",function(self)
        local r=self.record
        if r then tip(self,r.name,(r.kind or "").."\n"..(r.note or "").."\n"..fmt(r.value),r.link) end
    end)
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
local function makeTile(parent,i)
    local n=i-1
    local b=button(parent,222+n%10*79,232+math.floor(n/10)*77,72,71,"",function(self)
        local r=self.record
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
            tip(self,a.name or ("Item "..fmt(a.id)),r.owner.."   •   "..r.where.."\nSlot "..fmt(a.slot).."   ·   ID "..fmt(a.id).."   ·   ×"..fmt(a.count).."\n\n"..ownersText(a.id),a.link)
        end
    end)
    b:SetScript("OnLeave",hideTip)
    return b
end
ensureWindow=function()
    if win then return end
    local f=CreateFrame("Frame","ForeverAccountBookWindow",UIParent)
    win=f
    f:Hide()
    f:SetSize(W,H)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,d) changePage(d>0 and -1 or 1) end)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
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
    icon(f,14,15,45,MARK)
    label(f,66,13,137,27,14,gold,"Forever")
    label(f,66,35,135,23,17,ink,"AccountBook")
    box(f,14,74,176,1,line)
    f.picker=button(f,12,88,180,60,"",function() showPage(2) end)
    f.player=label(f.picker,9,6,162,23,14,ink)
    f.class=label(f.picker,9,29,162,22,12,jade)
    button(f,12,153,42,26,"<",function() cycle(-1) end)
    button(f,58,153,88,26,"Current",function() goChar(ns.key,true) end)
    button(f,150,153,42,26,">",function() cycle(1) end)
    f.nav={}
    for i,def in ipairs(pages) do
        local key=i
        local b=button(f,10,191+(i-1)*33,184,31,"",function() showPage(key) end)
        icon(b,11,6,20,def[2]):SetTexCoord(.08,.92,.08,.92)
        b.title=label(b,42,0,139,31,14,ash,def[1])
        b.on=box(b,0,0,3,31,jade)
        f.nav[i]=b
    end
    box(f,14,598,176,1,line)
    button(f,12,611,180,34,"Scan current character",function() if ns.Capture then ns.Capture(); render() end end)
    f.head=label(f,222,13,405,30,22,ink)
    f.sub=label(f,222,43,615,22,12,ash)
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
            if tab==11 then addInput(); return end
            if tab==12 then metric=k; render(); return end
            if tab==3 then
                if k==4 then allOwners=not allOwners else area=k end
            elseif tab==5 then finished=k==2 end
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
    edit:SetScript("OnEnterPressed",function(self) if tab==11 then addInput() end; self:ClearFocus() end)
    f.edit=edit
    button(f,974,181,32,32,"×",function() edit:SetText(""); edit:ClearFocus() end)
    f.rows={}; f.tiles={}
    f.graph=graph(f)
    for i=1,8 do f.rows[i]=makeRow(f,i) end
    for i=1,50 do f.tiles[i]=makeTile(f,i) end
    f.empty=label(f,248,335,732,56,16,ash,"","CENTER")
    f.footer=label(f,222,620,548,31,12,ash)
    button(f,820,620,40,30,"<",function() changePage(-1) end)
    f.pager=label(f,864,620,98,30,13,ink,"","CENTER")
    button(f,966,620,40,30,">",function() changePage(1) end)
    f:SetScript("OnHide",function() edit:ClearFocus(); hideTip() end)
    applyScale()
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
        local ok,v=pcall(C_QuestLog.GetTitleForQuestID,id)
        if ok and v and v~="" then titles[id]=v; return v end
    end
    return "Quest #"..id
end
local function ranges(a,b)
    if b and b>0 then return fmt(a).." / "..b end
    return fmt(a)
end
local function listing(c,owners)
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
        info="Select any entry to inspect it. Character totals use last recorded values."
        local xp=ratio(c.xp,c.xpMax)
        row(c.name,"Level "..fmt(c.level).."  •  "..fmt(c.race).."  •  "..fmt(c.zone),"Experience",ranges(c.xp,c.xpMax),xp,9)
        row("Account wealth",known.." of "..#owners.." characters with saved balances","All characters",coins(known>0 and totals or nil),nil,2)
        row("Storage",c.bankAt and "Bank last seen "..stamp(c.bankAt) or "Visit a banker to capture your personal bank.","Free bag slots",fmt(c.bagFree),fill(c.bagFree,c.bagTotal),3,c.bankAt and 1 or 2)
        local done=0
        for _,q in ipairs(c.active or {}) do if q.done then done=done+1 end end
        row("Quest log",fmt(count(c.completed)).." completed quest IDs recorded","Ready to turn in",c.active and ranges(done,#c.active) or "—",ratio(done,count(c.active)),5)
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
        row("Progress history","Level, gear, reputation and profession changes.","Last record",stamp(c.updated),nil,12)
    elseif tab==2 then
        section=#owners.." characters   •   "..coins(known>0 and totals or nil)
        info="Select a character to browse its saved records. Log in once on each alt."
        for _,o in ipairs(owners) do
            local a=o.c
            insert({key=o.key,name=a.name..(o.key==ns.key and "  •  Playing" or ""),
                note=fmt(a.realm).."   •   "..fmt(a.zone).."   •   "..stamp(a.updated),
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
                    if contains(v.name,v.id,a.name,a.realm) then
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
                if contains(id,title) then rows[#rows+1]={id=id,name=title,note="Quest ID "..id,kind="Turned in",value="Complete",progress=1} end
            end
        else
            for _,q in ipairs(c.active or {}) do
                local summary="Quest ID "..q.id
                if q.objectives and #q.objectives>0 then summary=summary.."   •   "..table.concat(q.objectives,"   •   ") end
                row(q.title,summary,"Level "..fmt(q.level),q.done and "Turn in" or (q.done==false and "In progress" or "Logged"),q.done and 1 or nil)
            end
            info="Quest log   •   "..stamp(c.questAt).."   •   Completed includes recorded quest IDs."
        end
    elseif tab==6 then
        for _,a in ipairs(c.access or {}) do row(a.name,a.detail,a.kind,a.status,a.progress) end
        info="Personal evidence only. A key held by a party member may grant access."
    elseif tab==7 or tab==8 then
        local rep=tab==7
        local records=c[rep and "reps" or "skills"]
        for _,v in ipairs(records or {}) do
            local n=rep and v.value or v.rank
            row(v.name,rep and (v.standing or "Standing unavailable") or "Learned skill",rep and "Standing" or "Rank",ranges(n,v.max),ratio(n,v.max))
        end
        info="Last scan   •   "..stamp(rep and c.repAt or c.skillAt)
    elseif tab==9 then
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
        for _,r in ipairs(ns.Goals(c,chars())) do insert(r) end
        empty="Add an item ID, quest:ID or currency:3469 75 in the field above."
        info="Add a target with Enter. Right-click a row to remove it. Alt items stay separate."
    elseif tab==12 then
        for _,r in ipairs(ns.History(c)) do insert(r) end
        info="Last 30 recorded days and up to 60 recent changes for this character."
    elseif tab==13 then
        section="Getting started"
        row("Account records","Log in on every character. Use the arrows under the character name to switch.","Characters","View",nil,2)
        row("Bank visits","Open your personal bank once per character. Return to refresh the snapshot.","Inventory","Bank",nil,3,2)
        row("Find an item","Choose a storage type and All alts, then search for a name or item ID.","Inventory","Bags",nil,3,1)
        row("Track an upgrade","Alt-click an item or enter an item ID on My goals. Add a quantity after a space.","Goals","Items",nil,11)
        row("Plan a purchase","Enter currency:3469 75 on My goals to track 75 Reals.","Goals","Reals",nil,11)
        row("Track a turn-in","Enter quest:123 on My goals. Completion requires a recorded turn-in.","Goals","Quests",nil,11)
        row("Window controls","Drag the background. Use + and − to scale. /fabook reset restores the window.","Commands","/accountbook")
        row("Local storage","WoW saves on logout or /reload. Use /fabook minimap to toggle the icon.","Storage","This account")
        info="Forever AccountBook     •     0.1.0-beta.1     •     WoW Forever"
    end
    return rows,section,info,query~="" and #rows==0 and "No matches. Try a different search." or empty
end

local function filter(i)
    if tab==12 then return metricNames[i],i==metric end
    if tab==3 then
        return i==4 and (allOwners and "All alts  +" or "All alts") or areas[i][2], i==area or (i==4 and allOwners)
    elseif tab==5 and i<3 then
        return i==1 and "Active" or "Completed",finished==(i==2)
    elseif tab==11 and i==1 then return "+ Add goal",true end
end
render=function()
    if not win or not win:IsShown() then return end
    local c=current()
    if not c then return end
    local f=win
    f.player:SetText(c.name)
    f.class:SetText("Lv "..fmt(c.level).."   •   "..fmt(c.class))
    f.head:SetText(tab==13 and "Forever AccountBook" or pages[tab][1])
    f.sub:SetText(c.name.."   /   "..fmt(c.realm).."   /   "..fmt(c.faction).."      •      "..(chosen==ns.key and "Current" or "Saved").."   "..stamp(c.updated))
    for i,b in ipairs(f.nav) do
        color(b.bg,i==tab and hot or deep)
        paint(b.title,i==tab and ink or ash)
        visible(b.on,i==tab)
    end
    local function card(i,num,note,p)
        local k=f.cards[i]
        k.value:SetText(num)
        k.note:SetText(note)
        k.bar(p,p and p>.9 and gold or jade)
    end
    card(1,coins(c.money),fmt(c.zone))
    card(2,fmt(c.reals),c.realSource or "Awaiting data")
    card(3,capacity(c.bagFree,c.bagTotal),c.bagFree and c.bagFree.." free" or "Awaiting data",fill(c.bagFree,c.bagTotal))
    card(4,capacity(c.bankFree,c.bankTotal),c.bankAt and stamp(c.bankAt) or "Visit a banker",fill(c.bankFree,c.bankTotal))
    local rows,section,info,empty=listing(c,roster())
    for i,b in ipairs(f.filters) do
        local name,on=filter(i)
        if name then b:Show(); b.cap:SetText(name); color(b.bg,on and hot or panel); paint(b.cap,on and jade or ink)
        else b:Hide() end
    end
    f.section:SetText(section)
    visible(f.section,not f.filters[1]:IsShown())
    f.placeholder:SetText(tab==11 and "Item ID, quest:ID, currency:ID" or "Search name or ID")
    visible(f.placeholder,f.edit:GetText()=="")
    local grid=tab==3
    visible(f.graph,tab==12)
    if tab==12 then plot(f.graph,c) end
    local size=grid and 50 or (tab==12 and 5 or 8)
    f.pages=math.max(1,math.ceil(#rows/size))
    page=math.min(page,f.pages)
    local offset=(page-1)*size
    for i,b in ipairs(f.rows) do
        local pos=tab==12 and i-3 or i
        local r=not grid and pos>0 and rows[offset+pos]
        b.record=r
        if r then
            r.name=r.name or questName(r.id)
            b:Show()
            b.name:SetText(r.name)
            b.note:SetText(r.note or "")
            b.kind:SetText(r.kind or "")
            b.value:SetText(fmt(r.value))
            local good=r.progress and r.progress>=1
            paint(b.value,good and jade or gold)
            color(b.side,good and jade or (r.tab or r.key) and gold or line)
            b.progress(r.progress,good and jade or gold)
        else b:Hide() end
    end
    for i,b in ipairs(f.tiles) do
        local r=grid and rows[offset+i]
        b.record=r
        if r then
            local v=r.item
            b:Show()
            color(b.bg,quality[v.quality] or line)
            b.image:SetTexture(v.icon or 134400)
            b.quantity:SetText(fmt(v.count))
            b.owner:SetText(allOwners and r.owner or "")
        else b:Hide() end
    end
    f.empty:SetText(#rows==0 and tab~=12 and empty or "")
    if #rows==0 and tab==12 then info=empty end
    f.pager:SetText(page.." / "..f.pages)
    f.footer:SetText(info)
end
showPage=function(n,which)
    ensureWindow()
    tab,page,area,allOwners,finished,query=n,1,which or 1,false,false,""
    win.edit:ClearFocus()
    win.edit:SetText("")
    win:Show()
    render()
end
function ns.Changed() render() end
local function open()
    if win and win:IsShown() then win:Hide(); return end
    if not current() then ns.Capture() end
    if current() then showPage(tab,area) end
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
local watcher=CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:RegisterEvent("UI_SCALE_CHANGED")
watcher:RegisterEvent("DISPLAY_SIZE_CHANGED")
watcher:SetScript("OnEvent",function() minimap(); place(); applyScale() end)
SLASH_FOREVERACCOUNTBOOK1="/accountbook"
SLASH_FOREVERACCOUNTBOOK2="/fabook"
SlashCmdList.FOREVERACCOUNTBOOK=function(msg)
    if not options() or not current() then ns.Capture() end
    if not options() or not current() then print("Forever AccountBook is waiting for character data."); return end
    local cmd,arg=msg:lower():match("^%s*(%S*)%s*(.-)%s*$")
    local o=options()
    if cmd=="reset" then
        o.x,o.y,o.scale,o.angle,o.hidden=nil,nil,nil,nil,nil
        applyScale(); place(); showPage(1)
    elseif cmd=="minimap" then o.hidden=not o.hidden; minimap(); place()
    elseif cmd=="scan" then ns.Capture(); goChar(ns.key)
    elseif cmd=="find" then showPage(3); allOwners=true; win.edit:SetText(arg); render()
    elseif cmd=="goal" then
        local ok,err=ns.AddGoal(current(),arg)
        if not ok then print(err) end
        showPage(11)
    elseif cmd=="" then open()
    else
        local shortcuts={help=13,alts=2,bags=3,bank=3,gear=3,money=4,quests=5,keys=6,rep=7,skills=8,stats=9,locks=10,goals=11,history=12}
        showPage(shortcuts[cmd] or 13,cmd=="bank" and 2 or cmd=="gear" and 3 or 1)
    end
end

