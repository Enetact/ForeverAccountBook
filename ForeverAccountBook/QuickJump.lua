-- Keyboard navigation only. No macros, automatic bindings or changes to gameplay.
local _,ns=...
local J,G,P=ns.Journey,ns.Gear,ns.Planner
local Q={};ns.QuickJump=Q
local aliases={
    [2]="alts characters account", [3]="bags bank worn", [4]="wallet money", [6]="attune attunement keys",
    [9]="stats", [14]="gear paper doll", [15]="best in slot bis pre raid", [16]="drops bosses",
    [21]="recipes profession", [22]="mail mailbox auctions ah cod", [25]="improvements", [26]="items gear",
    [28]="talents spec weights", [29]="dungeon run", [31]="item storage everywhere",
    [33]="coins tokens", [34]="options settings", [38]="leveling quests", [41]="coordinates compass waypoint arrow",
    [42]="gold routes", [44]="friends recent players", [45]="lfg groups", [47]="queue", [51]="xp leveling",
    [52]="hud", [53]="ah auction prices", [59]="color ui theme settings", [61]="help tutorial",
    [64]="materials alts", [66]="rep reputation", [69]="inventory", [73]="tasks todo",
    [78]="maps bosses", [81]="home favorites", [82]="chains", [84]="focus now", [85]="loot",
    [87]="quest route", [88]="gold per hour", [89]="pair compare", [90]="timer focus",
    [91]="pins minimap world", [92]="outfit sets simulation", [93]="professions crafts", [94]="money gold alts",
    [95]="hud position bar", [96]="owned improvements", [97]="achievements progress",
    [98]="quest turn in rewards payout", [99]="expiry cooldown resets deadlines mail", [100]="junk vendor cleanup bags stacks",
    [101]="slots upgrades gear watch", [102]="dungeon splits speed record timer pace", [103]="gear enchants kit enchantments",
    [104]="spending income cash gold costs savings", [105]="chain branches requirements reward quest path", [106]="route waypoints custom map walk farm trail",
    [107]="nextup priorities activities reminders goals snooze", [108]="dungeons shortlist group preparation wings",
    [109]="levelingpath progression level route planning", [110]="farmstats farming xp gold yield routes",
    [111]="bagatlas inventory slots storage owners locations bank",
    [112]="hub activitymap points markers layers coordinates quest rewards", [113]="why points weights compare stats gain upgrades",
    [114]="shop basket buy cost supplies materials bills prices reagents", [115]="companion bosses loot objectives dungeon run hud raid night bingo museum",
    [116]="notices alerts history messages quiet snooze mute",
    [117]="quest session plan my next hour route leveling rewards reputation attunement",
    [118]="gather routes mining herbalism skinning fishing farm max skill gold hourly materials",
    [119]="advisor picks gear upgrades cost difficulty distance access",
    [120]="coach quest leveling itinerary time budget group",
    [121]="lens map markers rewards branches prerequisites filters",
    [122]="harvest gathering observations spots mining herbs circuit history",
    [123]="profits farming gold per hour analytics materials trends trials",
    [124]="ready dungeon readiness quests access keys lockouts loot",
    [125]="builds talents spec outlook future upgrades targets comparison",
    [126]="mini dashboard compact panels overlay hud layout"
}
local function group(n)
    return n>=119 and "Coach" or n>=112 and "Hub" or n>=102 and "Track" or n>=91 and "Kit" or n>=84 and "Focus" or n>=74 and "Explore" or n>=62 and "Play" or n>=50 and "Tools"
        or n>=38 and "Guide" or n>=26 and "More" or n>=14 and "Planner" or "Account"
end
local function lower(s) return (strlower or string.lower)(s or "") end
local function normalize(s)
    return lower(s):gsub("[%s%p]+"," "):match("^%s*(.-)%s*$")
end
local function contains(a,b) return a:find(b,1,true) end
local function score(title,sub,rest,q)
    if title==q then return 120 end
    if sub==q then return 105 end
    local bag=title.." "..sub.." "..rest
    local n=0
    for w in q:gmatch("%S+") do
        if not contains(bag,w) then return end
        n=n+(contains(title,w) and 7 or contains(sub,w) and 5 or 1)
    end
    return n+(contains(title,q)==1 and 32 or contains(title,q) and 23 or contains(sub,q) and 16 or 0)
end
local function mark(c,n,m)
    for i,v in ipairs(c.jumpPins or {}) do if v.page==n and v.mode==m then return i end end
end
local function favorite(c,r)
    if not r or not r.page then return "Choose a character with a left click or Enter." end
    if r.page==35 then return "A comparison needs a selected item. Pin Slot board instead." end
    local i=mark(c,r.page,r.mode)
    local list=c.jumpPins or {}
    if i then table.remove(list,i)
    elseif #list<10 then list[#list+1]={page=r.page,mode=r.mode}
    else return "Ten pins saved. Right-click a pinned entry to free a slot." end
    c.jumpPins=list
end
function Q.results(c,query)
    local list,seen={},{}
    local chars=query:match("^%s*@")
    local q=normalize(query)
    if chars then
        for key,a in pairs(ForeverAccountBookDB.characters or {}) do
            local name=a.name or "Character"
            local sub=(a.realm or "").."   •   "..(a.class or "?").."   •   Lv "..(a.level or "?")
            local n=score(normalize(name),normalize(sub),normalize(a.faction),q)
            if n then list[#list+1]={key=key,title=name,note=sub,icon=132328,group=a==J.player() and "Current" or "Character",rank=n} end
        end
    else
        local function add(n,m,points)
            local name=ns.PageName(n)
            if not name or n==35 and (not ns.Insights.detail or c~=ns.SelectedCharacter()) then return end
            local mode=m and (n==3 and ({"Bags","Bank","Worn"})[m] or P.groups[n] and P.groups[n][m])
            if m and not mode then return end
            local id=n..":"..(m or 0)
            if seen[id] then return end
            local pinned=mark(c,n,m)
            local title,sub=ns.T(name),ns.T(mode)
            local area=ns.T(group(n))
            local function match(m)
                local rest=normalize(area.." "..(aliases[n] or ""))
                local en=score(normalize(name),normalize(m),rest,q)
                local localized=score(normalize(title),normalize(ns.T(m)),rest,q)
                if en or localized then return math.max(en or 0,localized or 0) end
            end
            local rank=points or match(mode)
            if not rank then return end
            -- Keep the generic Bags / Bank shortcuts on the inventory screen.
            if not points and n==3 and m and rank==105 then rank=rank+1 end
            if not points and m then
                -- A filter needs to add a match. A plain page search shouldn't produce four copies.
                local plain=match()
                if plain and rank<=plain then return end
            end
            seen[id]=true
            list[#list+1]={page=n,mode=m,title=title,note=sub or ns.T("Open page"),icon=ns.PageIcon(n),group=area,
                rank=rank+(not points and pinned and 4 or 0),pin=pinned}
        end
        if q=="" then
            for i,v in ipairs(c.jumpPins or {}) do add(v.page,v.mode,200-i) end
            for i,n in ipairs(c.accountRecent or {}) do add(n,nil,160-i) end
            for i,n in ipairs({101,98,99,100,96,95,84,60,81}) do add(n,nil,100-i) end
        else
            for n=1,ns.PageCount() do
                add(n)
                for m in ipairs(n==3 and {"Bags","Bank","Worn"} or P.groups[n] or {}) do add(n,m) end
            end
        end
    end
    table.sort(list,function(a,b)
        if a.rank~=b.rank then return a.rank>b.rank end
        if a.title~=b.title then return a.title<b.title end
        if a.note~=b.note then return a.note<b.note end
        return tostring(a.key or a.page)<tostring(b.key or b.page)
    end)
    return list
end

local ink,mint,gold,dim="ecf4f7","6ee0c6","f0c989","adbfcb"
function Q.install(u,toggleBook)
    local f
    local function paint()
        local top=f.top
        f.output:SetText(#f.list>0 and (f.pick.." / "..#f.list) or "0 results")
        f.hint:SetText(f.message or (#f.list==0 and "No matches. Try a page, a filter or @name for a character."
            or "Up / Down or Tab to browse     •     Enter to open     •     Right-click to pin"))
        for i,b in ipairs(f.rows) do
            local index=top+i-1
            local r=f.list[index]
            b.record=r
            u.visible(b,r)
            if r then
                ns.PaintIcon(b.icon,r.icon);b.title:SetText(r.title);b.note:SetText(r.note)
                b.group:SetText(r.pin and "Pinned "..r.pin or r.group)
                u.paint(b.group,r.pin and gold or mint);u.color(b.bg,index==f.pick and "21594f" or "132c3d")
                u.visible(b.line,index==f.pick)
            end
        end
    end
    local function filter()
        f.message=nil;f.pick=1;f.top=1
        local q=f.edit:GetText()
        f.list=Q.results(f.c,q)
        u.visible(f.holder,q=="")
        paint()
    end
    local function move(delta)
        if #f.list<2 then return end
        f.pick=1+(f.pick-1+delta)%#f.list
        f.top=math.max(1,math.min(f.pick,math.max(f.top,f.pick-6)))
        paint()
    end
    local function choose(r,mouse)
        if not r or G.read(InCombatLockdown) then return end
        if mouse=="RightButton" then
            local msg=favorite(f.c,r)
            filter();f.message=msg;paint();f.edit:SetFocus()
        else
            local owner,key=f.c,f.ownerKey
            f:Hide()
            if r.key then ns.VisitCharacter(r.key,1);return end
            local n,m=r.page,r.mode
            if n==14 and m==4 then n,m=15,1 end
            if owner~=ns.SelectedCharacter() then
                if not key or ForeverAccountBookDB.characters[key]~=owner or n==35 then return end
                ns.VisitCharacter(key,n,m)
            else ns.Navigate(n,m) end
            if n==60 or n==18 and m and m>1 or (n==41 or n==70 or n==73) and m==3 or n==83 and m==4 or n==106 and (m==2 or m==4) or n==114 and (not m or m==1) then
                ForeverAccountBookWindow.edit:SetFocus()
            end
        end
    end
    local function make()
        f=CreateFrame("Frame","ForeverAccountBookJump",UIParent)
        f:Hide();f:SetSize(528,431);f:SetPoint("CENTER",UIParent,"CENTER",0,34)
        f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true);f:EnableMouse(true)
        u.box(f,0,0,528,431,"091521");u.box(f,0,0,528,3,mint)
        u.label(f,17,8,304,24,14,gold,"Quick jump")
        f.output=u.label(f,321,8,146,24,12,dim,nil,"RIGHT")
        u.button(f,478,7,37,26,"×",function() f:Hide() end)
        u.box(f,14,39,500,39,"19354a")
        f.holder=u.label(f,24,39,480,39,14,dim,"Page, filter, topic or @character")
        local edit=u.at(CreateFrame("EditBox",nil,f),f,24,39,478,39);f.edit=edit
        edit:SetAutoFocus(false);edit:SetFontObject(GameFontHighlight);edit:SetMaxLetters(64)
        f.rows={}
        for i=1,7 do
            local b=u.button(f,14,86+44*(i-1),500,41,"",function(self,mouse) choose(self.record,mouse) end)
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b.line=u.box(b,0,0,3,41,mint);b.icon=u.icon(b,11,7,27)
            b.title=u.label(b,50,0,180,41,14,ink);b.note=u.label(b,232,0,168,41,12,dim)
            b.group=u.label(b,400,0,90,41,12,mint,nil,"RIGHT")
            f.rows[i]=b
        end
        f.hint=u.label(f,13,397,502,28,12,dim,nil,"CENTER")
        edit:SetScript("OnTextChanged",ns.Guard("Jump results",filter))
        edit:SetScript("OnEscapePressed",function() f:Hide() end)
        edit:SetScript("OnEnterPressed",function() choose(f.list[f.pick]) end)
        edit:SetScript("OnArrowPressed",function(_,key)
            if key=="UP" or key=="DOWN" then move(key=="UP" and -1 or 1) end
        end)
        edit:SetScript("OnTabPressed",function() move(G.read(IsShiftKeyDown) and -1 or 1) end)
        f:EnableMouseWheel(true);f:SetScript("OnMouseWheel",function(_,v) move(v>0 and -1 or 1) end)
        f:SetScript("OnHide",function() edit:ClearFocus();f.list={};f.c=nil;f.ownerKey=nil end)
        f:RegisterEvent("PLAYER_REGEN_DISABLED");f:SetScript("OnEvent",function() f:Hide() end)
    end
    function Q.open(q)
        if not J.player() or G.read(InCombatLockdown) then return end
        if not f then make() end
        if f:IsShown() and (not q or q=="") then f:Hide();return end
        local win=ForeverAccountBookWindow
        if win and win:IsShown() then
            win.edit:ClearFocus();win.overlay:Hide()
            f.c=ns.SelectedCharacter()
        else f.c=J.player() end
        for key,a in pairs(ForeverAccountBookDB.characters) do if a==f.c then f.ownerKey=key;break end end
        f:SetScale(math.min(1,UIParent:GetWidth()/550,UIParent:GetHeight()/460))
        f:Show();f.edit:SetText(q or "");filter();f.edit:SetFocus()
    end
    BINDING_HEADER_FOREVERACCOUNTBOOK="Forever AccountBook"
    function Q.labels()
        BINDING_NAME_FABOOK_JUMP=ns.T("Quick jump")
        BINDING_NAME_FABOOK_BOARD=ns.T("Slot board")
    end
    Q.labels()
    BINDING_NAME_FABOOK_BOOK="Forever AccountBook"
    function ForeverAccountBookBinding(action)
        if not J.player() or G.read(InCombatLockdown) then return end
        if action=="JUMP" then Q.open();return end
        if f then f:Hide() end
        if action=="BOOK" then toggleBook()
        elseif action=="BOARD" then
            if ForeverAccountBookWindow and ForeverAccountBookWindow:IsShown() then ns.Navigate(101)
            else ns.VisitCharacter(ns.key,101,1) end
        end
    end
    SLASH_FOREVERACCOUNTBOOKJUMP1="/fabgo"
    SlashCmdList.FOREVERACCOUNTBOOKJUMP=ns.Guard("Quick jump",Q.open)
end
