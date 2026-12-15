-- One reusable page per host, with an optional floating copy between pulls.
local _,ns=...
local J,P,G=ns.Journey,ns.PullSummary,ns.Gear
local u,window
local panels={}
local ink,dim,gold,sky,mint,rose="ecf4f7","b1c6d0","f1c985","93cfff","77dfc7","ff9d89"
local navy,panel,blue,line="0a1621","122b3a","18394b","285163"
local function duration(s)
    if not s then return "Untimed" end
    return string.format("%d:%02d",math.floor(s/60),s%60)
end
local function delta(n) return n and string.format("%+d",n) or "Unknown" end
local function stamp(at) return at and date("%d %b %H:%M",at) or "Date unknown" end
local function hue(v)
    return v.result=="Kill" and mint or v.result=="Failed" and rose or dim
end
local function theme()
    local room=ns.RaidSocial and ns.RaidSocial.room
    local themes=ns.SocialCards and ns.SocialCards.themes
    if room and not room.closed and themes then return themes[room.theme] end
end
local function palette()
    return ns.Art and ns.Art.palette and ns.Art.palette()
end
local function context(v)
    return v.t.name.."   •   "..stamp(v.at)..(v.e.size and "   •   "..v.e.size.." players" or "")
end
local function compare(w)
    if not w then return "No match" end
    return w.result.."  "..duration(w.seconds)
end
local function supplies(a)
    local text="Net change in matched counts for "..(a.counted or 0).." supplies.\nTrading and loot may also change counts."
    for _,v in ipairs(a.changes or {}) do
        text=text.."\n"..G.title({id=v.id}).."   "..delta(v.n)
    end
    return text..(a.more and "\n+"..a.more.." other changes" or "")
end
local function tip(b)
    b:SetScript("OnEnter",function(self)
        if self.info then u.tip(self,self.heading,self.info) end
    end)
    b:SetScript("OnLeave",u.hideTip)
end
local function point(b,heading,info)
    b.heading,b.info=heading,info
end
local function showMetric(b,value,c,desc)
    b.number:SetText(value)
    u.paint(b.number,c)
    point(b,b.title,desc)
end
local function showChart(f,a)
    local longest=1
    for _,w in ipairs(a.history) do longest=math.max(longest,w.seconds or 0) end
    for i,b in ipairs(f.bars) do
        local v=a.history[i]
        b.record=v
        u.visible(b,v)
        if v then
            b.ordinal:SetText("#"..(a.attempt-i+1))
            b.result:SetText(v.result)
            b.time:SetText(duration(v.seconds))
            b.meter(v.seconds and v.seconds/longest,hue(v))
            u.color(b.bg,i==1 and blue or f.palette and f.palette.base or navy)
            u.paint(b.result,hue(v))
            point(b,v.e.name,context(v).."\n"..compare(v).."\nClick to review this pull.")
        end
    end
    local p=a.current.e.personal or {}
    local function stat(i,value,desc)
        local row=f.stats[i]
        row.value:SetText(value)
        u.paint(row.value,value=="Unknown" and dim or ink)
        point(row,row.title,desc)
    end
    stat(1,p.deaths or "Unknown","Personal death events observed between the start and finish.")
    stat(2,p.after and (p.before.."% > "..p.after.."%") or "Unknown",
        "Lowest durability across "..(p.slots or 0).." slots with matching item IDs at both snapshots.")
    stat(3,delta(p.net),supplies(p))
    stat(4,p.quote and J.money(p.quote) or "Unknown",
        p.quote and ("All repairs quoted before entry, "..stamp(p.quotedAt)..". This is not the cost of the pull.")
            or "A repair vendor quote within one hour before entering is needed.")
end
local draw
local function valid(f)
    return f.owner and f.owner==J.player() and not P.locked()
end
local function save(f)
    if not valid(f) then return end
    if f.current and f.current.e.pullNote~=f.saved then
        f.saved=f.current.e.pullNote
        f.hint:SetText("Note changed in another window. Esc reloads it. Save to replace.")
        return false
    end
    if not P.note(f.current,f.edit:GetText()) then return end
    f.edit:SetText(f.current.e.pullNote or "");f.edit:ClearFocus()
    f.saved=f.current.e.pullNote
    f.hint:SetText(f.saved and "Note saved privately." or "Note removed.")
    return true
end
local function choose(f,i)
    if not valid(f) or not f.list[i] then return end
    if f.current and f.edit:GetText()~=(f.saved or "") and not save(f) then return end
    draw(f,i)
end
local function latest(f)
    f.filter=nil
    f.list=P.list(f.owner)
    f.current=nil
    draw(f,1)
end
draw=function(f,index)
    local a=P.detail(f.list,index)
    f.index=index
    f.theme=theme()
    local style,p=f.theme,palette()
    f.palette=p
    if p then u.color(f.base,p.base) end
    local accent=style and string.format("%02x%02x%02x",math.floor(style.r*255),math.floor(style.g*255),math.floor(style.b*255)) or p and p.light or gold
    u.color(f.rail,accent)
    u.paint(f.chart,accent)
    u.paint(f.observed,accent)
    f.toggle.cap:SetText(f.owner and f.owner.pullAuto and "Auto recap on" or "Auto recap off")
    u.color(f.toggle.bg,f.owner and f.owner.pullAuto and "1c5148" or p and p.panel or panel)
    u.visible(f.body,a);u.visible(f.blank,not a)
    u.visible(f.older,f.list[index+1]);u.visible(f.newer,index>1)
    u.visible(f.filterButton,a);u.visible(f.latest,index>1 or f.filter)
    f.filterButton.cap:SetText(f.filter and "All bosses" or "This boss")
    -- The illustration gives way to the chart once a pull is observed.
    if not a and ns.Art and ns.Art.banner then
        f.landscape=f.landscape or u.at(f:CreateTexture(nil,"BORDER"),f,7,8,512,128)
        f.scene=ns.Art.scene and ns.Art.scene()
        ns.Art.banner(f.landscape,f.scene);f.landscape:Show()
    elseif f.landscape then f.landscape:Hide() end
    if not a then
        f.hint:SetText("Optional window after combat. Notes are private.")
        return
    end
    if p then
        u.color(f.header.bg,p.panel);u.color(f.input,p.panel)
        for _,b in ipairs(f.metrics) do u.color(b.bg,p.panel) end
        for i,b in ipairs(f.stats) do u.color(b.bg,i%2==0 and p.base or p.panel) end
    end
    local v=a.current
    local e=v.e
    if not f.current or f.current.e~=e or (f.saved~=e.pullNote and f.edit:GetText()==(f.saved or "")) then
        f.saved=e.pullNote
        f.edit:SetText(f.saved or "");f.edit:ClearFocus()
    end
    f.current=v
    -- Keep a host's emblem identical to the one on the shared game card.
    if style then ns.PaintIcon(f.icon,style.icon,nil,nil,false)
    else ns.PaintIcon(f.icon,v.result=="Kill" and 132272 or 133739) end
    f.title:SetText(e.name)
    f.subtitle:SetText(context(v))
    point(f.header,e.name,context(v).."\n"..compare(v)..(e.difficulty and "  •  Difficulty "..e.difficulty or "")..
        "\nVisit  •  "..a.total.kills.." kills, "..a.total.failed.." failed, "..a.total.unknown.." unresolved."..
        (a.total.limited and "\nAttempt limit reached. Some events are missing." or ""))
    f.badge:SetText("#"..a.attempt.."  "..v.result)
    u.paint(f.badge,hue(v))
    showMetric(f.metrics[1],duration(v.seconds),hue(v),"Matched encounter duration. Missing results remain unresolved.")
    showMetric(f.metrics[2],a.change and (a.change>=0 and "+" or "-")..duration(math.abs(a.change)) or "—",
        sky,"Duration difference from the prior attempt on this boss during this visit.")
    showMetric(f.metrics[3],a.best and duration(a.best) or "—",mint,
        "Fastest recorded kill up to this pull, matching boss, instance and difficulty."..
            (a.priorBest and "\nPrior best   "..duration(a.priorBest) or ""))
    showMetric(f.metrics[4],a.gap and duration(a.gap) or "—",gold,
        "Time from this boss's previous observed finish to this start in the same visit.")
    f.metrics[3].caption:SetText(a.record and "NEW RECORD" or "BEST KILL")
    f.chart:SetText("This visit   •   "..a.bossTimed.." timed   •   "..duration(a.bossSeconds))
    showChart(f,a)
    f.previous.cap:SetText("Prior visit   "..compare(a.lastVisit))
    point(f.previous,"Last comparable visit",a.lastVisit and context(a.lastVisit) or "No earlier matching attempt.")
    f.prevWeek.cap:SetText("7–14d ago   "..compare(a.priorWeek))
    point(f.prevWeek,"Prior week",a.priorWeek and context(a.priorWeek) or "No matching observation 7 to 14 days earlier.")
    f.previous.record=a.lastVisit;f.prevWeek.record=a.priorWeek
    f.hint:SetText(index.." / "..#f.list.."   •   "..(a.total.limited and "Partial history" or
        a.record and "New personal best!" or "Click a bar to revisit a pull."))
end
local function make(parent)
    local f=u.at(CreateFrame("Frame",nil,parent),parent,0,0,526,335)
    panels[parent]=f
    f.base=u.box(f,0,0,526,335,navy)
    f.rail=u.box(f,0,0,526,2,gold)
    f.blank=u.label(f,26,ns.Art and ns.Art.banner and 140 or 62,474,127,15,dim,"Waiting for an encounter\n\nYour recorded boss pulls, personal observations and private notes appear here after combat. You can review prior visits on this character.","CENTER")
    f.blank:SetWordWrap(true)
    local body=u.at(CreateFrame("Frame",nil,f),f,0,3,526,296)
    f.body=body
    local function jump(self)
        if not self.record or not valid(f) then return end
        for i,v in ipairs(f.list) do if v.e==self.record.e then choose(f,i);return end end
    end
    f.header=u.button(body,0,0,526,43,"",function() end)
    tip(f.header)
    f.icon=u.icon(f.header,6,5,33)
    f.title=u.label(f.header,47,0,316,24,16,ink)
    f.subtitle=u.label(f.header,47,22,316,20,11,dim)
    f.badge=u.label(f.header,365,0,153,24,14,mint,nil,"RIGHT")
    f.metrics={}
    for i,title in ipairs({"DURATION","VS PRIOR","BEST KILL","PULL GAP"}) do
        local b=u.button(body,3+(i-1)*131,47,127,44,"",function() end)
        b.title=title
        b.caption=u.label(b,0,2,127,17,11,dim,title,"CENTER")
        b.number=u.label(b,0,18,127,24,16,ink,nil,"CENTER")
        tip(b);f.metrics[i]=b
    end
    f.chart=u.label(body,7,94,284,19,12,gold)
    f.bars={}
    for i=1,5 do
        local b=u.button(body,3,114+(i-1)*19,286,19,"",jump)
        b.ordinal=u.label(b,3,0,34,19,11,dim)
        b.result=u.label(b,37,0,81,19,11,ink)
        b.meter=u.bar(b,120,7,101,5)
        b.time=u.label(b,223,0,60,19,11,ink,nil,"RIGHT")
        tip(b);f.bars[i]=b
    end
    u.box(body,293,96,1,113,line)
    f.observed=u.label(body,302,94,219,19,12,gold,"Personal observations")
    f.stats={}
    for i,title in ipairs({"Deaths","Durability","Supply net","Prior quote"}) do
        local b=u.button(body,299,114+(i-1)*24,224,23,"",function() end)
        b.title=title
        u.color(b.bg,i%2==0 and navy or panel)
        u.label(b,4,0,93,23,12,dim,title)
        b.value=u.label(b,98,0,121,23,12,ink,nil,"RIGHT")
        f.stats[i]=b;tip(b)
    end
    f.previous=u.button(body,3,213,258,25,"",jump);tip(f.previous)
    f.prevWeek=u.button(body,265,213,258,25,"",jump);tip(f.prevWeek)
    f.input=u.box(body,3,242,427,25,panel)
    f.placeholder=u.label(body,10,242,410,25,12,dim,"Private note for this pull")
    f.edit=u.at(CreateFrame("EditBox",nil,body),body,10,242,410,25)
    f.edit:SetFontObject(GameFontHighlight);f.edit:SetAutoFocus(false);f.edit:SetMaxLetters(160)
    f.edit:SetScript("OnTextChanged",function(self) u.visible(f.placeholder,self:GetText()=="") end)
    f.edit:SetScript("OnEnterPressed",ns.Guard("Pull note",function() save(f) end))
    f.edit:SetScript("OnEscapePressed",function(self) self:SetText(f.saved or "");self:ClearFocus() end)
    f.save=u.button(body,434,242,89,25,"Save note",function() save(f) end)
    f.hint=u.label(f,6,273,516,23,12,dim)
    f.toggle=u.button(f,3,300,137,31,"",function()
        if not valid(f) then return end
        f.owner.pullAuto=not f.owner.pullAuto
        draw(f,f.index)
        f.hint:SetText(f.owner.pullAuto and "Window opens after each fight when combat ends." or "Automatic window disabled.")
    end)
    tip(f.toggle);point(f.toggle,"Automatic recap","Open a movable recap after combat on this character. Disabled by default.")
    f.older=u.button(f,144,300,78,31,"< Older",function() choose(f,f.index+1) end)
    f.newer=u.button(f,226,300,84,31,"Newer >",function() choose(f,f.index-1) end)
    f.latest=u.button(f,314,300,84,31,"Latest",function()
        if not valid(f) then return end
        if f.current and f.edit:GetText()~=(f.saved or "") and not save(f) then return end
        latest(f)
    end)
    f.filterButton=u.button(f,402,300,121,31,"",function()
        if not valid(f) or not f.current then return end
        if f.filter then f.filter=nil else f.filter=f.current end
        f.list=P.list(f.owner,f.filter);jump({record=f.current})
    end)
    f:SetScript("OnHide",function() f.edit:ClearFocus();u.hideTip() end)
    return f
end
function P.render(parent,showLatest)
    if not u or P.locked() then return end
    local f=panels[parent] or make(parent)
    local c=J.player()
    local current=c and J.sessions[c] and J.sessions[c].run
    local first=c and c.visits and c.visits[1]
    local p=palette()
    -- Network changes can redraw the host frequently. History only needs
    -- rebuilding after an observed encounter, visit or character change.
    if showLatest or f.owner~=c or not f.list or f.visitKey~=current or f.first~=first or f.revision~=P.revision then
        if f.owner~=c then f.edit:SetText("");f.saved=nil end
        f.owner,f.visitKey,f.first,f.revision=c,current,first,P.revision
        latest(f)
    elseif (f.palette and f.palette.index)~=(p and p.index) or f.theme~=theme() or f.auto~=(c and c.pullAuto)
        or not f.current and ns.Art and ns.Art.scene and f.scene~=ns.Art.scene()
        or f.current and f.current.e.pullNote~=f.saved then
        draw(f,f.index)
    end
    f.auto=c and c.pullAuto
    f:Show()
    return f
end
local function scale()
    if not window then return end
    window:SetScale(math.min(1.2,J.opts().scale or 1,(UIParent:GetWidth()-12)/538,(UIParent:GetHeight()-12)/379))
end
function P.close()
    if window then window:Hide() end
    for _,f in pairs(panels) do f:Hide() end
end
local function decorate()
    local p=palette()
    if p then u.color(window.base,p.panel);u.paint(window.title,p.light) end
    if ns.Art and ns.Art.hero then ns.Art.hero(window.hero,J.player()) end
    scale()
end
function P.refreshArt()
    if not window or not window:IsShown() or P.locked() then return end
    decorate()
    -- Keep the active pull and any draft note through appearance changes.
    P.render(window.host)
end
function P.open()
    if not u or P.locked() or not J.player() then return end
    if not window then
        window=CreateFrame("Frame","ForeverAccountBookPullRecap",UIParent)
        window:SetSize(538,379);window:SetMovable(true);window:SetClampedToScreen(true)
        window:SetPoint("CENTER",UIParent,"CENTER",0,0);window:SetFrameStrata("HIGH");window:EnableMouse(true)
        window:RegisterForDrag("LeftButton")
        window:SetScript("OnDragStart",function(f) f:StartMoving() end)
        window:SetScript("OnDragStop",function(f) f:StopMovingOrSizing() end)
        window:SetScript("OnHide",function(f) f:StopMovingOrSizing() end)
        if UISpecialFrames then table.insert(UISpecialFrames,"ForeverAccountBookPullRecap") end
        window.base=u.box(window,0,0,538,379,navy)
        window.hero=u.icon(window,7,3,30,"Interface\\AddOns\\ForeverAccountBook\\Mark")
        window.title=u.label(window,44,3,436,30,15,gold,"AccountBook    /    Pull recap")
        window.close=u.button(window,492,4,40,27,"×",function() window:Hide() end)
        window.host=u.at(CreateFrame("Frame",nil,window),window,6,37,526,335)
    end
    decorate()
    window:Show()
    return P.render(window.host,true)
end
function P.changed(_,auto)
    for p,f in pairs(panels) do
        if p~=(window and window.host) and f.owner==J.player() and (f:IsShown() or p.IsVisible and p:IsVisible()) then
            P.render(p)
        end
    end
    if auto or window and window:IsShown() then P.open() end
end
function P.install(ui)
    u=ui
    local driver=CreateFrame("Frame")
    for _,event in ipairs({"DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
        pcall(driver.RegisterEvent,driver,event)
    end
    driver:SetScript("OnEvent",scale)
end
