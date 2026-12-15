-- Reusable native WoW controls. The journal and the network lobby remain separate opt-ins.
local _,ns=...
local S,C,G,J,P=ns.RaidSocial,ns.SocialCards,ns.RollGames,ns.Journey,ns.PullSummary
local u,f,focus
local ink,muted,gold,jade,coral,blue="f3f6f8","b1c6d2","f5cb85","77e1c3","ffab99","94ceff"
local dark,panel,accent="091522","132c3c","214453"
local pages={"Lobby","Games","Table","Themes","Standings","My luck","Rivals","Round history","Awards","Yearbook","Pull recap","Privacy"}
local icons={134269,134400,133741,134939,132485,133785,132272,133739,134344,134376,134414,132637}
local period={"night","week","month","season","all"}
local periods={"Tonight","Week","Month","Season","Lifetime"}
local bounds={10,20,50,100,500,1000,10000}
local days={"Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"}
local function valid() return f and f.owner==J.player() and f:IsShown() and not S.paused() end
local function cycle(list,i,mouse) return (i-1+(mouse=="RightButton" and -1 or 1))%#list+1 end
local function rgb(t)
    return string.format("%02x%02x%02x",math.floor(t.r*255),math.floor(t.g*255),math.floor(t.b*255))
end
local function names(t)
    local list={}
    for i,n in ipairs(t or {}) do list[i]=S.short(n) end
    return #list>0 and table.concat(list,", ") or "No winner"
end
local function move(i)
    f.page=i;f.index=1;f.sideIndex=1;f.details=nil;f.confirm=nil;S.info=nil
    f.edit:SetText("");f.edit:ClearFocus()
end
local function prevNext(list,key,step)
    f[key]=math.max(1,math.min(math.ceil(#list/6),f[key]+step))
end
local function notify(ok,msg)
    S.info=msg or (ok==false and "That action is unavailable." or nil)
    S.refresh()
end
local function click(b,mouse)
    if not valid() or not b.fn then return end
    u.hideTip()
    S.info=nil
    notify(b.fn(mouse,f.edit:GetText()))
end
local function button(p,x,y,w,h)
    local b=u.button(p,x,y,w,h,"",click)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnEnter",function(self) if self.tip then u.tip(self,self.head or self.cap:GetText(),self.tip) end end)
    b:SetScript("OnLeave",u.hideTip)
    return b
end
local function config(b,caption,fn,info,color)
    b:Show();b.cap:SetText(caption);b.fn=fn;b.tip=info;b.head=nil
    u.color(b.bg,color or f and f.palette and f.palette.panel or panel);u.paint(b.cap,fn and ink or muted)
end
local function wire(b,title,subtitle,tag,ico,color,fn,tip,ratio)
    b:Show();b.fn=fn;b.tip=tip or (subtitle.."    "..(tag or ""));b.head=title
    b.title:SetText(title);b.note:SetText(subtitle);b.value:SetText(tag or "")
    -- A shared theme owns its native emblem. Other rows use dashboard icons.
    if type(ico)=="table" then ns.PaintIcon(b.icon,ico.icon,nil,nil,false)
    else ns.PaintIcon(b.icon,ico or 134400) end
    if color==f.tint then b.title:SetTextColor(f.style.r,f.style.g,f.style.b)
    else u.paint(b.title,color or ink) end
    u.color(b.bg,fn and (f.palette and f.palette.panel or panel) or "102535")
    if b.meter then b.meter(ratio,f.tint) end
end
local function makeRow(p,x,y,w,small)
    local b=button(p,x,y,w,51)
    b.icon=u.icon(b,8,10,30)
    b.title=u.label(b,46,3,w-(small and 111 or 184),22,small and 13 or 14,ink)
    b.note=u.label(b,46,24,w-53,22,12,muted)
    b.value=u.label(b,w-(small and 67 or 139),3,small and 60 or 132,22,12,gold,nil,"RIGHT")
    if not small then b.meter=u.bar(b,46,48,w-50,2) end
    return b
end
local function create()
    local a=CreateFrame("Frame","ForeverAccountBookRaidSocial",UIParent)
    a:Hide();a:SetSize(988,636);a:SetPoint("CENTER",UIParent,"CENTER",0,0)
    a:SetClampedToScreen(true);a:SetMovable(true);a:EnableMouse(true);a:SetFrameStrata("HIGH")
    a:RegisterForDrag("LeftButton");a:SetScript("OnDragStart",function() if valid() then a:StartMoving() end end)
    a:SetScript("OnDragStop",function() a:StopMovingOrSizing() end)
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverAccountBookRaidSocial") end
    a.base=u.box(a,0,0,988,636,dark);a.sidebar=u.box(a,0,0,179,636,"0c2030")
    a.trim=u.box(a,0,0,988,3,gold)
    a.hero=u.icon(a,10,13,40,"Interface\\AddOns\\ForeverAccountBook\\Mark")
    a.wordmark=u.label(a,56,9,116,20,12,gold,"AccountBook")
    a.brand=u.label(a,56,28,117,28,17,ink)
    a.nav={}
    for i,v in ipairs(pages) do
        local y=72+(i-1)*39+(i>4 and 7 or 0)+(i>8 and 7 or 0)
        local b=button(a,9,y,161,35)
        b.fn=function() move(i) end
        b.line=u.box(b,0,0,3,35,jade)
        u.icon(b,10,7,21,icons[i]);b.title=u.label(b,39,0,119,35,13,ink,v)
        a.nav[i]=b
    end
    a.back=button(a,9,578,161,39)
    config(a.back,"Raid Night",function() a:Hide();ns.RaidNight.go(J.player()) end,"Open the private raid journal.")
    a.title=u.label(a,195,10,456,30,20,ink)
    a.detail=u.label(a,195,42,548,23,13,muted)
    a.net=u.label(a,655,11,257,28,13,jade,nil,"RIGHT")
    a.exit=button(a,933,12,39,32);config(a.exit,"×",function() a:Hide() end)
    a.banner=u.box(a,195,74,777,61,panel)
    if ns.Art and ns.Art.banner and ns.Art.paint then
        a.landscape=u.at(a:CreateTexture(nil,"BORDER"),a,728,74,240,60)
        a.shade=u.at(a:CreateTexture(nil,"BORDER",nil,1),a,728,74,240,60)
    end
    a.mark=u.icon(a,206,83,43)
    a.subtitle=u.label(a,261,78,445,26,15,gold)
    a.hint=u.label(a,261,104,455,24,12,ink)
    a.score=u.label(a,733,80,227,23,15,jade,nil,"RIGHT")
    a.time=u.label(a,733,104,227,22,12,muted,nil,"RIGHT")
    a.rows={};a.side={}
    for i=1,6 do
        a.rows[i]=makeRow(a,195,145+(i-1)*56,526)
        a.side[i]=makeRow(a,732,145+(i-1)*56,240,true)
    end
    a.card=u.at(CreateFrame("Frame",nil,a),a,195,145,526,335)
    a.pulls=u.at(CreateFrame("Frame",nil,a),a,195,145,526,335)
    a.chart=u.at(CreateFrame("Frame",nil,a),a,195,145,526,335)
    local p=a.chart
    u.box(p,0,0,526,335,"0d2232")
    p.bars={}
    for i=1,10 do
        local x=16+50*(i-1)
        local bar={track=u.box(p,x,55,42,135,"1b3547")}
        bar.fill=p:CreateTexture(nil,"ARTWORK");bar.fill:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",x,145);bar.fill:SetWidth(42)
        bar.count=u.label(p,x,25,42,26,13,ink,nil,"CENTER")
        u.label(p,x-3,192,48,21,11,muted,(i*10-9).."–"..(i*10), "CENTER")
        p.bars[i]=bar
    end
    p.help=u.label(p,14,1,498,23,12,gold)
    p.text=u.label(p,14,220,499,109,14,ink);p.text:SetWordWrap(true)
    a.art=u.at(CreateFrame("Frame",nil,a),a,195,145,526,335)
    local art=a.art
    u.box(art,0,0,526,335,"112536")
    art.border=u.box(art,5,5,516,325,gold);art.base=u.box(art,7,7,512,321,"0c1c2e")
    art.icon=u.icon(art,238,18,50)
    art.title=u.label(art,13,72,500,31,20,gold,nil,"CENTER")
    art.stamp=u.label(art,17,103,492,27,13,muted,nil,"CENTER")
    art.trophy=u.label(art,17,140,492,97,15,ink,nil,"CENTER");art.trophy:SetWordWrap(true)
    art.quote=u.label(art,19,238,488,53,13,jade,nil,"CENTER");art.quote:SetWordWrap(true)
    a.blank=u.label(a,213,185,490,166,15,muted,nil,"CENTER");a.blank:SetWordWrap(true)
    a.small=u.label(a,738,188,227,170,13,muted,nil,"CENTER");a.small:SetWordWrap(true)
    a.prev=button(a,195,483,33,28);a.next=button(a,688,483,33,28)
    config(a.prev,"<",function() prevNext(a.list,"index",-1) end)
    config(a.next,">",function() prevNext(a.list,"index",1) end)
    a.count=u.label(a,233,483,450,28,12,muted,nil,"CENTER")
    a.sp=button(a,732,483,33,28);a.sn=button(a,939,483,33,28)
    config(a.sp,"<",function() prevNext(a.aside,"sideIndex",-1) end)
    config(a.sn,">",function() prevNext(a.aside,"sideIndex",1) end)
    a.sc=u.label(a,769,483,166,28,12,muted,nil,"CENTER")
    a.actions={}
    for i=1,5 do a.actions[i]=button(a,195+(i-1)*156,519,152,36) end
    a.input=u.box(a,195,565,610,32,"0f2636")
    a.ph=u.label(a,204,565,592,32,13,muted)
    a.edit=u.at(CreateFrame("EditBox",nil,a),a,205,565,590,32)
    a.edit:SetFontObject(GameFontHighlight);a.edit:SetAutoFocus(false);a.edit:SetMaxLetters(96)
    a.edit:SetScript("OnTextChanged",function(self) a.ph:SetShown(self:GetText()=="") end)
    a.edit:SetScript("OnEscapePressed",function(self) self:SetText("");self:ClearFocus() end)
    a.edit:SetScript("OnEnterPressed",function() if a.save:IsShown() then click(a.save) end end)
    a.save=button(a,812,565,160,32)
    a.info=u.label(a,196,600,774,33,12,muted);a.info:SetWordWrap(true)
    a:SetScript("OnHide",function() a:StopMovingOrSizing();a.edit:SetText("");a.edit:ClearFocus();u.hideTip() end)
    a:EnableMouseWheel(true)
    a:SetScript("OnMouseWheel",function(_,d)
        if valid() then prevNext(a.list,"index",d>0 and -1 or 1);S.refresh() end
    end)
    return a
end
local function item(list,...)
    list[#list+1]={...}
end
local function row(...) item(f.list,...) end
local function side(...) item(f.aside,...) end
local function act(i,...)
    config(f.actions[i],...)
end
local function input(hint,caption,fn)
    f.ph:SetText(hint);f.input:Show();f.ph:SetShown(f.edit:GetText()=="");f.edit:Show()
    config(f.save,caption,function(_,text)
        text=text:gsub("^%s+",""):gsub("%s+$","")
        local ok,msg=fn(text)
        if ok then f.edit:SetText("");f.edit:ClearFocus() end
        return ok,msg or (not ok and "Check the entry and try again.")
    end)
end
local function renderList(list,idx,buttons,prev,nextButton,label,tag)
    local count=math.max(1,math.ceil(#list/6))
    f[idx]=math.max(1,math.min(f[idx],count))
    for i,b in ipairs(buttons) do
        local v=list[(f[idx]-1)*6+i]
        if v then wire(b,unpack(v,1,8)) else b:Hide();b.fn=nil end
    end
    prev:SetShown(count>1);nextButton:SetShown(count>1)
    label:SetText(tag..(count>1 and ("    "..f[idx].." / "..count) or ""))
end
local function ranked(r)
    if not r then return end
    for i,n in ipairs(S.ranked(r.scores)) do
        local b=r.scores[n]
        side(i..". "..S.short(n),b.wins.." wins   /   "..b.games.." played",b.points.." pt",132485,n==S.me and jade or ink)
    end
    f.sideTag="Tonight’s leaders"
end
local function gameAction(x)
    if valid() then notify(S.action(x)) end
end
local function check(key,fn)
    if f.confirm~=key then f.confirm=key;return false,"Click again to confirm. Changing pages cancels." end
    f.confirm=nil;return fn()
end
local function onoff(x) return x and "On" or "Off" end
local function role(r)
    return r and r.members[S.me] and r.members[S.me].play
end
local function lobby(r,p)
    f.tag="Party and raid members"
    f.sideTag="Open tables"
    f.head=r and "Hosted by "..r.host or "Plan a game between pulls"
    f.note=r and "The lineup is locked when each game starts." or "Try a local table or enable discovery in your group."
    local list={}
    for n in pairs(S.roster) do list[#list+1]=n end
    table.sort(list)
    for _,n in ipairs(list) do
        local d,peer=S.roster[n],S.peers[n]
        local m=r and r.members[n]
        local myself=n==S.me
        local version=myself and ns.build or peer and peer.version or "Unknown"
        local status=not d.online and "Away" or m and (m.guest and "Guest" or m.play and "Playing" or "Watching")
            or peer and (peer.compatible and peer.role or "Other version") or "Unknown"
        local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[d.class]
        local host=r and r.host==S.me
        local fn
        if host and not myself then fn=function(mouse)
            if m and not m.guest then
                if mouse=="RightButton" then return check("remove"..n,function() return S.publish("L~"..n) end) end
                return check("transfer"..n,function() return S.transfer(n) end)
            end
            return S.guest(n)
        end end
        row((r and n==r.host and "★ " or "")..n,d.class.."   /   G"..d.group.."   /   "..version,status,
            myself and 134269 or 133741,color and rgb(color) or ink,fn,fn and
            (m and not m.guest and "Click twice to transfer hosting. Right-click twice to remove from future rounds."
                or "With permission, click to add or remove a guest for rolls or hosted trivia.") or "Only responding clients are confirmed.")
        if peer and peer.id and peer.compatible then
            side(n,"Join • right-click to watch",r and r.id==peer.id and "Here" or "Join",134400,jade,
                function(mouse) return S.join(n,mouse~="RightButton") end)
        end
    end
    if r then
        for n in pairs(r.members) do if not S.roster[n] then
            row(n,"Absent from group • host can remove from next round","Away",134269,muted,r.host==S.me and function() return S.publish("L~"..n) end or nil)
        end end
        act(1,"Table",function() move(3) end,nil,accent)
        act(2,role(r) and "Watch next" or "Play",function() return S.role(not role(r)) end)
        if r.host==S.me then act(3,"Games",function() move(2) end)
        else act(3,"Resync",function() S.request();return true,"Requested missing events." end) end
        act(4,"Leave",function() return check("leave",S.leave) end,"The host closes the table for everyone.")
    else
        act(1,p.enabled and "Disable sync" or "Enable sync",function() return S.enable(not p.enabled) end,
            "Opt in to group discovery. Group members can see version and game actions. Ballots go to the host.",accent)
        act(2,"Host",function() return S.host(false) end)
        act(3,"Local",function() return S.host(true) end,"Play on your own or record participating guests’ native rolls.")
        act(4,"Refresh",function() S.scan(true) end)
    end
    act(5,"Privacy",function() move(12) end)
    f.emptySide=r and "Use Games to start a round. Your players are shown on the left." or
        "When someone hosts, click their name here to join. Right-click to watch."
    f.help="Sync is optional. An unknown player may be offline, using an older version or keeping discovery off."
end
local function startGame()
    if not S.room then return false,"Choose Host or Local in Lobby first." end
    local ok,why=S.begin()
    if ok then move(3) end
    return ok,why
end
local function games(r,p,o)
    local kind=o.kind
    local mode=S.label(kind,o.mode)
    f.head=S.titles[kind].."   /   "..mode
    f.note=kind=="roll" and G.modes[o.mode].hint or "Select a mode on the right. Settings apply to the next round."
    f.tag="Choose an activity";f.sideTag="Rules"
    for i,k in ipairs(S.kinds) do
        row(S.titles[k],({"Native dice • 15 ways to play","Shared, subgroup or individual boards","Choose a difficulty and answer one question",
            "Identify loot from the atlas","Check off a card of group adventures","Lock guesses before the event","Choose a teammate for an award"})[i],
            k==kind and "Selected" or "Choose",({134400,134939,133739,133741,134269,134376,132485})[i],
            k==kind and f.tint or ink,function() o.kind=k;o.mode=1;f.sideIndex=1;f.edit:SetText("") end)
    end
    for i,v in ipairs(S.modes(kind)) do
        local name=S.label(kind,i)
        side(name,o.mode==i and "Selected" or "Choose rule",tostring(i),f.theme,o.mode==i and f.tint or ink,function() o.mode=i end,
            type(v)=="table" and v.hint or name)
    end
    act(1,"Start round",startGame,"Only the host starts a round. Confirm the lineup on Lobby.",accent)
    if kind=="roll" then
        act(2,o.lo.." – "..o.hi,function(mouse)
            o.lo=1;o.hi=bounds[cycle(bounds,S.has(bounds,o.hi) or 4,mouse)]
        end,"Click for presets. Enter a custom minimum and maximum below.")
        input("Enter a minimum and maximum, e.g. 1 97","Set range",function(value)
            local a,b=value:match("^(%d+) +(%d+)$")
            if not S.integer(a,1,9999) or not S.integer(b,2,10000) or tonumber(a)>=tonumber(b) then return false,"Use two numbers in order from 1 to 10000." end
            o.lo,o.hi=tonumber(a),tonumber(b);return true,"Range saved."
        end)
    elseif kind=="bingo" or kind=="hunt" then
        act(2,o.size.." × "..o.size,function() o.size=8-o.size end)
        if kind=="bingo" then
            input("Add a shared square • 26 bytes max • "..#o.custom.." saved","Add square",function(text)
                local s=C.clean(text)
                if not s or #o.custom>=24 or S.has(o.custom,s) then return false,"Choose another short, unique phrase. Maximum 24." end
                o.custom[#o.custom+1]=s;return true,"Shared when you start Bingo."
            end)
        end
    elseif (kind=="predict" or kind=="vote") and o.mode==#S.modes(kind) then
        input(o.question or "Custom prompt • up to 64 bytes","Set prompt",function(s)
            if not S.safe(s,64) then return false end
            o.question=s;return true,"Prompt saved for the next custom round."
        end)
    else
        act(2,"Next rule",function(mouse) o.mode=cycle(S.modes(kind),o.mode,mouse);f.sideIndex=math.ceil(o.mode/6) end)
    end
    act(3,o.seconds==0 and "No timer" or o.seconds.." seconds",function(mouse)
        local t={0,30,60,120,300,600};o.seconds=t[cycle(t,S.has(t,o.seconds) or 1,mouse)]
    end,"The host clock pauses in combat. Time ends cards, locks predictions or cancels unfinished rolls.")
    act(4,"Points • "..onoff(o.points),function() o.points=not o.points end,"10 per winner, 1 for other players. Voting gives no points.")
    act(5,"Themes",function() move(4) end)
    f.help=kind=="roll" and "Wait for loot rolls to end. A matching /roll by a participant counts, even if meant for something else." or
        "Only include text you want to share with your group. Custom Bingo clues are managed on Themes."
end
local function tablePage(r,p)
    local g=r and r.game
    if not g then
        f.empty="No game is running.\n\nUse Lobby to host, play locally or join friends. Hosts choose a round in Games."
        act(1,"Lobby",function() move(1) end);act(2,"Games",function() move(2) end)
        return
    end
    local t=g.t
    local host=r.host==S.me
    f.head=g.label.."    /    "..(g.cancelled and "Cancelled" or t.done and "Complete" or r.replaying and "Restoring" or g.meta[S.me] and "Playing" or "Watching")
    f.note=t.done and not g.cancelled and names(t.winners) or S.prompt(g)
    f.sideTag="Round lineup"
    for i,n in ipairs(g.players) do
        local won=S.has(t.winners,n)
        local status=S.status(g,n)
        side(n,status,won and "Won" or n==S.me and "You" or "#" .. i,won and 132485 or 133741,won and gold or ink)
    end
    if g.kind=="roll" then
        local lo,hi=G.range(t,S.me)
        f.tag="Latest rolls first";f.empty="Waiting for a native /roll. Check the prompt above.\nOnly the host records system results."
        for i=#g.rolls,1,-1 do
            local v=g.rolls[i]
            row(v.name,"Roll "..i.."    /    "..v.lo.." – "..v.hi,tostring(v.roll),134400,v.roll==v.hi and gold or ink,nil,nil,(v.roll-v.lo)/(v.hi-v.lo))
        end
        if lo and not t.done then
            act(1,"Roll "..lo.." – "..hi,function()
                local a,b=G.range(t,S.me)
                if a==lo and b==hi and S.room==r and r.game==g and not t.done then return G.roll(a,b) end
                return false,"Range changed. Review before rolling."
            end,"Ask WoW to roll the displayed range.",accent)
            if t.mode==6 and not t.playoff then act(2,"Stand",function() return S.action("stand") end) end
        end
        f.help=G.modes[t.mode].hint
    elseif g.kind=="vote" then
        f.tag=S.voted==g.id and "Ballot submitted" or "Choose a nominee"
        for i,n in ipairs(g.players) do
            row(n,t.done and "Ballot closed" or "One vote • visible to host only",S.status(g,n),132485,ink,
                not t.done and function() return S.action(i) end or nil)
        end
    elseif g.kind=="predict" then
        f.tag="Closest prediction wins"
        for _,n in ipairs(g.players) do row(n,g.label,S.status(g,n),134376) end
        if not t.done and not t.locked then
            input("One public whole-number prediction • 0 to 999999","Lock my guess",function(v) return S.action(v) end)
        elseif not t.done and host then
            input("Enter the observed result to close the round","Score guesses",function(v) return S.finish(v) end)
        end
    else
        f.card:Show()
        C.render(f.card,t,S.me,function(i) if S.room==r and r.game==g then gameAction(i) end end)
        f.tag=S.prompt(g)
        if host and g.kind=="trivia" and p.guestQuiz then f.help="Read the prompt and A–D choices to guests. The first single-letter group reply counts." end
    end
    if t.done then
        if host then act(1,"Play again",startGame,"Start with your current Games settings.",accent) end
        act(2,"Games",function() move(2) end)
    elseif host then
        if g.kind~="roll" and not (g.kind=="predict" and t.locked) then
            act(3,g.kind=="predict" and "Lock entries" or "Finish round",function() return S.finish() end)
        end
        act(4,"Cancel round",function() return check("cancel"..g.id,function() return S.publish("X") end) end)
    end
    act(5,"Standings",function() move(5) end)
end
local function themes(r,p,o)
    f.head=o.themeName or C.themes[o.theme].name;f.note=C.themes[o.theme].hint
    f.tag="Theme for your next game";f.sideTag="Custom squares"
    for i,t in ipairs(C.themes) do
        row(t.name,t.hint,t.title,t,rgb(t),function() o.theme=i;o.themeName=nil;o.color=nil end,
            "Choose "..t.name.." • "..t[1].." / "..t[2])
    end
    for i,v in ipairs(o.custom) do side(v,"Click to remove",tostring(i),134939,ink,function() table.remove(o.custom,i) end) end
    input("Theme name and optional color, e.g. Guild Friday #85CCFF","Save style",function(v)
        local name,color=v:match("^(.+)%s+#(%x%x%x%x%x%x)$")
        if not S.safe(name or v,30) then return false end
        o.themeName=name or v;o.color=color;return true,"Host style saved."
    end)
    act(1,"Back to Games",function() move(2) end,nil,accent)
    act(2,"Reset styling",function() o.themeName=nil;o.color=nil end)
    act(3,"Add squares",function() o.kind="bingo";o.mode=1;move(2) end)
    act(4,"Clear squares",function() return check("clear",function() o.custom={};return true end) end)
    f.emptySide="Choose Bingo in Games to add your own objectives. Click a saved clue here to remove it."
end
local function standings(r,p)
    local board=S.board(period[f.period])
    local list=S.ranked(board)
    f.head=periods[f.period].." standings";f.note="Sorted by points, wins and name. Your saved boards reflect games you played."
    f.tag="Standings";f.sideTag="Hall of fame"
    for i,n in ipairs(list) do
        local v=board[n]
        row(i..".   "..n,v.wins.." wins   /   "..v.games.." games   /   "..v.best.." best streak",v.points.." points",i==1 and 132485 or 134400,
            n==S.me and jade or ink,nil,nil,v.wins/math.max(1,v.games))
    end
    for i,name in ipairs(periods) do act(i,name,function() f.period=i;f.index=1 end,nil,i==f.period and accent or panel) end
    for i=#(p.hall or {}),1,-1 do
        local v=p.hall[i]
        side(v.name,v.period.."  •  "..date("%d %b",v.at),v.points.." pts",132485,gold)
    end
    f.empty="Complete a game for points.\n\nTo keep standings between sessions, enable Save stats in Privacy."
    f.emptySide="Season, week and month champions will appear after a period changes."
end
local function luck(r,p)
    local b=S.board(period[f.period])[S.me] or S.blank()
    local chart=f.chart;chart:Show()
    local hist={0,0,0,0,0,0,0,0,0,0};local top=1;local win
    for i=1,100 do
        local j=math.ceil(i/10)
        hist[j]=hist[j]+(b.freq[i] or 0);top=math.max(top,hist[j])
        if b.winning and b.winning[i] and (not win or b.winning[i]>b.winning[win]) then win=i end
    end
    for i,a in ipairs(chart.bars) do
        a.fill:SetHeight(math.max(1,hist[i]/top*135));a.fill:SetShown(hist[i]>0)
        if i==10 then u.color(a.fill,gold) else a.fill:SetColorTexture(f.style.r,f.style.g,f.style.b) end
        a.count:SetText(hist[i])
    end
    chart.help:SetText("1–100 rolls   •   "..b.n100.." results   /   Low "..(b.min100 or "—").."   /   High "..(b.max100 or "—"))
    chart.text:SetText(("Wins  %d / %d     Best streak  %d     Longest loss streak  %d\nNormalized last 10  %s     25  %s     50  %s     100  %s\nCommon roll in wins  %s    /    High streak  %d    /    Dry spell  %d\nDeath Roll  %d wins     Bingo  %d wins     Trivia  %d wins"):format(
        b.wins,b.games,b.best,b.worst,S.average(b,10),S.average(b,25),S.average(b,50),S.average(b,100),win or "—",b.highBest,b.dry,b.byMode[3] or 0,b.byKind.bingo or 0,b.byKind.trivia or 0))
    local pct=S.percentile(S.board(period[f.period]),S.me)
    f.tag=pct and ("Percentile vs other rollers   •   "..pct) or "Normalized by each die’s range";f.head=periods[f.period].."   /   "..b.rolls.." rolls   /   "..b.ones.." ones   /   "..b.perfect.." perfect"
    f.note=("1–100 average   %s   •   Expected 50.5   /   Win rate %d%%"):format(b.n100>0 and ("%.1f"):format(b.sum100/b.n100) or "—",b.wins*100/math.max(b.games,1))
    for i,name in ipairs(periods) do act(i,name,function() f.period=i end,nil,i==f.period and accent or panel) end
    local best,worst
    for i=#(p.nights or {}),1,-1 do
        local v=p.nights[i]
        if v.stats.rolls>0 then
            local pct=math.floor(v.stats.sum*100/v.stats.rolls+.5)
            best=math.max(best or 0,pct);worst=math.min(worst or 100,pct)
            side(v.zone,date("%d %b",v.at).."  •  "..v.stats.rolls.." rolls",pct.."%",134376,ink)
        end
    end
    f.sideTag="Saved nights";f.help=best and ("Best night "..best.."%   /   Lowest "..worst.."%   •   Range-adjusted averages. Each roll is independent.") or "Saved nights need Save stats. Each roll is independent."
end
local function rivals(r,p)
    f.head="Friendly rivalries";f.note="Compare shared games with players who allowed saved results."
    local list={}
    for n in pairs(p.rivals or {}) do list[#list+1]=n end
    table.sort(list,function(a,b) return p.rivals[a].games>p.rivals[b].games end)
    for _,n in ipairs(list) do
        local q=p.rivals[n]
        row(n,q.games.." shared games   /   "..q.ties.." shared wins   /   "..date("%d %b",q.last),
            q.mine.." vs "..q.other,132272,q.mine>q.other and jade or ink,nil,nil,q.mine/math.max(1,q.other+q.mine))
    end
    f.tag="Your wins vs theirs";ranked(r)
    f.empty="Keep stats and enable Remember rivals in Privacy.\nOnly opted-in opponents enter this list."
    act(1,"Privacy",function() move(12) end)
end
local function history(r)
    f.head="Round history";f.note="Each result comes from this table’s game record. Ballots do not award points."
    if r then
        for i=#r.history,1,-1 do
            local a=r.history[i]
            row(a.title,names(a.winners),"#"..i,134400,a.kind=="cancel" and muted or ink)
        end
    end
    ranked(r);f.tag="Last 60 results";act(1,"Table",function() move(3) end)
end
local function awards(r)
    f.head="Tonight’s awards";f.note="Select a ballot to prepare a player vote. Personal milestones stay private."
    for _,a in ipairs(S.awards(r)) do
        row(a.title,names(a.winners),a.value and tostring(a.value) or "Players’ pick",132485,gold)
    end
    for _,a in ipairs(S.highlights()) do row(a.title,a.note,"Personal",a.icon,jade) end
    for i,v in ipairs(S.ballots) do
        side(v,"Prepare a vote","Pick",133741,ink,function()
            local o=S.options();o.kind="vote";o.mode=i;move(2);f.sideIndex=math.ceil(i/6)
        end)
    end
    f.sideTag="Ballot categories";f.tag="Shared and personal honors"
    act(1,"Yearbook",function() move(10) end,nil,accent)
    act(2,"Standings",function() move(5) end)
    act(3,"Predictions",function() local o=S.options();o.kind="predict";o.mode=1;move(2) end)
end
local function yearbook(r,p)
    local b=P.summary()
    local v=f.details
    local theme=C.themes[v and v.theme or r and r.theme or S.options().theme] or C.themes[1]
    local art=f.art;art:Show()
    if f.palette then u.color(art.base,f.palette.base) end
    if ns.Art and ns.Art.banner and ns.Art.paint then
        if not art.landscape then
            art.landscape=u.at(art:CreateTexture(nil,"BORDER"),art,7,7,512,128)
            art.shade=u.at(art:CreateTexture(nil,"BORDER",nil,1),art,7,69,512,66)
        end
        ns.Art.banner(art.landscape);ns.Art.paint(art.shade,"base",.85)
    end
    local stats=not v and r and r.shared or b
    local victories=v and v.bosses or stats.kills or 0
    local total=v and v.attempts or stats.attempts or 0
    local rounds=v and v.games or r and r.games or 0
    local quotes=v and v.quote or not v and r and r.quote
    art.title:SetText(v and v.zone or b.active and b.name or theme.name)
    art.stamp:SetText(date("%d %b %Y",v and v.at or J.clock()).."   •   "..victories.." kills   /   "..total.." pulls   /   "..rounds.." games")
    art.icon:SetTexture(theme.icon);u.color(art.border,rgb(theme))
    local lines={}
    if v then lines=v.awards
    else for _,a in ipairs(S.awards(r)) do lines[#lines+1]=a.title.."   •   "..names(a.winners) end end
    local first=(f.awardPage-1)*4+1
    if first>#lines then f.awardPage=1;first=1 end
    art.trophy:SetText(#lines>0 and table.concat(lines,"\n",first,math.min(first+3,#lines)) or "Complete a round to crown your first champion.")
    art.quote:SetText(quotes or theme.hint)
    f.tag=theme.title.."    /    "..J.duration(v and v.elapsed or stats.elapsed or 0)
    f.head=v and (v.fromHost and "Saved postcard • host’s totals" or "Saved postcard") or r and r.shared and "Host’s visit totals" or "Your visit totals"
    f.note="Cards stay local. Share totals and quotes only with your group’s permission."
    for i=#(p.cards or {}),1,-1 do
        local a=p.cards[i]
        side(a.zone,date("%d %b",a.at).."  •  "..a.games.." games","View",C.themes[a.theme],ink,function() f.details=a;f.awardPage=1 end)
    end
    f.sideTag="Saved cards"
    if v then
        act(1,"Tonight",function() f.details=nil end)
        act(2,"Remove",function() return check("remove card",function()
            local i=S.has(p.cards,v);if i then table.remove(p.cards,i) end;f.details=nil;return true
        end) end)
    elseif r then
        act(1,"Save postcard",function() return S.saveCard() end,nil,accent)
        if r.host==S.me and not r.closed then
            act(2,"Share totals",function()
                if not b.active then return false,"Enter an instance before sharing totals." end
                return check("share",function() return S.publish(table.concat({"F",b.kills,b.attempts,b.elapsed},"~")) end)
            end,"Send visit kills, attempts and elapsed time to your group. Private notes stay local.")
            input("Shared quote • visible to the group • up to 96 bytes","Share quote",function(s)
                if not S.safe(s,96) then return false end
                return S.publish("Q~"..s)
            end)
        end
    end
    if #lines>4 then act(4,"More awards",function() f.awardPage=f.awardPage%math.ceil(#lines/4)+1 end) end
    act(5,"Awards",function() move(9) end)
end
local function pulls(r)
    f.pulls:Show();P.render(f.pulls)
    local b=P.summary()
    f.head=b.active and b.name or "Private encounter history";f.note="Your notes, stock and durability stay on this character."
    f.tag="Select a bar for details"
    ranked(r)
    act(1,"Pop out",function() f:Hide();P.open() end)
    act(2,"Yearbook",function() move(10) end)
end
local function privacy(r,p)
    f.head="Choose what to share";f.note="Opt in per character. Disabling discovery closes your table."
    local function toggle(key,title,note,icon)
        row(title,note,onoff(p[key]),icon,p[key] and jade or muted,function()
            if key=="enabled" then
                if r then return false,"Leave your table before changing discovery." end
                return S.enable(not p.enabled)
            end
            p[key]=not p[key]
            if key=="share" and r and not r.closed then S.role(role(r)) end
            return true,"Preference saved."
        end)
    end
    toggle("enabled","Group discovery","Version and room presence. Disable to stop addon messages.",134269)
    toggle("keep","Save stats","Keep your results locally across logins.",133739)
    toggle("names","Remember rivals","Save opted-in names in standings, cards and rivalries.",133741)
    toggle("share","Allow others to remember me","Allow future results to appear in saved boards.",134376)
    toggle("auto","Automatic marks","Mark matching objectives for confirmed events after combat.",134939)
    toggle("guestQuiz","Guest trivia replies","Count A–D replies from invited guests in party or raid chat.",133739)
    toggle("sound","Turn sound","Play a cue when your turn starts.",134400)
    row("Week starts", "UTC midnight. Changing the reset day can change weekly standings.",days[(p.resetDay or 1)+1],134376,ink,
        function(mouse) p.resetDay=cycle(days,(p.resetDay or 1)+1,mouse)-1 end)
    row("Postcards retained","Oldest cards rotate on the next save.",tostring(p.retention or 20),133741,ink,
        function(mouse) local t={5,10,20,30,50};p.retention=t[cycle(t,S.has(t,p.retention) or 3,mouse)] end)
    f.tag="Character settings"
    side("Visible to group","Games, results and clues","Group",134400,gold)
    side("Host only","Individual ballot choices","Vote",133741,jade)
    side("Private","Inventory, gold and alts","Local",133785,blue)
    side("Private","Pull and journal notes","Local",133739,blue)
    f.sideTag="Data sharing"
    act(1,"Clear history",function() return check("erase",function() S.forget();return true,"Social history cleared. Active tables and raid logs remain." end) end,
        "Deletes saved social scores, rivals and postcards for this character. Click twice.")
    act(2,"Lobby",function() move(1) end)
    f.help="Use trusted groups. Others may record what you share. Discovery, history and sharing start off."
end
local views={lobby,games,tablePage,themes,standings,luck,rivals,history,awards,yearbook,pulls,privacy}
function S.refresh()
    if not valid() then return end
    local p,o,r=S.prefs(),S.options(),S.room
    -- The local palette frames the room. The host's colors still identify the game.
    local art=ns.Art
    f.palette=art and art.palette and art.palette()
    if f.palette then
        u.color(f.base,f.palette.base);u.color(f.sidebar,f.palette.panel)
        u.color(f.banner,f.palette.panel);u.paint(f.wordmark,f.palette.light)
    end
    if art and art.hero then art.hero(f.hero,f.owner) end
    if f.landscape and art and art.banner and art.paint then
        art.banner(f.landscape);art.paint(f.shade,"base",.81)
    end
    f:SetScale(math.min(1.2,J.opts().scale or 1,(UIParent:GetWidth()-12)/988,(UIParent:GetHeight()-12)/636))
    local preview=f.page==2 or f.page==4 or not r or not r.game
    f.theme=C.themes[preview and o.theme or r.theme] or C.themes[1]
    local style=C.cardStyle({theme=preview and o.theme or r.theme,color=preview and o.color or not preview and r.color})
    f.style,f.tint=style,rgb(style)
    local themeName=(preview and o.themeName or not preview and r.style) or f.theme.name
    local connected=0;for _ in pairs(S.peers) do connected=connected+1 end
    f.net:SetText(p.enabled and (S.channel and (S.delivery and not S.delivery() and "Sync restricted" or connected.." peers   •   "..S.channel) or "Waiting for a group") or "Local only")
    local party=S.channel=="PARTY" or not S.channel and ns.Gear.read(IsInGroup) and not ns.Gear.read(IsInRaid)
    f.brand:SetText(party and "Party Social" or "Raid Social")
    f.title:SetText(pages[f.page].."    /    "..themeName)
    f.detail:SetText(r and (r.closed and "Closed • leave to start a new table" or r.replaying and "Catching up with the host…" or
        "Host  "..r.host.."    /    "..#S.lineup(r).." playing    /    "..r.games.." games") or "Play solo or join friends in your group.")
    -- A custom color can also be a dashboard swatch. Keep the game ink literal.
    f.mark:SetTexture(f.theme.icon);f.trim:SetColorTexture(style.r,style.g,style.b)
    f.subtitle:SetTextColor(style.r,style.g,style.b)
    for i,b in ipairs(f.nav) do
        b.line:SetShown(i==f.page);b.line:SetColorTexture(style.r,style.g,style.b);u.paint(b.title,i==f.page and ink or muted)
        u.color(b.bg,i==f.page and accent or f.palette and f.palette.panel or "0c2030")
    end
    f.list={};f.aside={};f.tag="";f.sideTag="";f.empty="Start a table and play a game to see results.";f.emptySide="No entries yet."
    f.head=pages[f.page];f.note=f.theme.hint;f.help="Use the mouse wheel or arrows to turn pages. Hover a row for details."
    for _,b in ipairs(f.actions) do b:Hide();b.fn=nil end
    f.save:Hide()
    if f.page~=11 then f.pulls:Hide() end
    f.card:Hide();f.chart:Hide();f.art:Hide()
    views[f.page](r,p,o)
    if not f.save:IsShown() then f.input:Hide();f.ph:Hide();f.edit:Hide() end
    f.subtitle:SetText(f.head);f.hint:SetText(f.note)
    local b=r and r.scores[S.me]
    f.score:SetText(b and (b.points.." points   •   "..b.wins.." wins") or f.theme.title)
    f.time:SetText(S.timeLeft() and ("Clock   "..S.timeLeft().." s") or (r and r.game and (r.game.t.done and "Round complete" or S.titles[r.game.kind])) or "Between pulls")
    f.info:SetText(S.info or f.help)
    renderList(f.list,"index",f.rows,f.prev,f.next,f.count,f.tag)
    renderList(f.aside,"sideIndex",f.side,f.sp,f.sn,f.sc,f.sideTag)
    f.blank:SetShown(#f.list==0 and not (f.card:IsShown() or f.chart:IsShown() or f.art:IsShown() or f.pulls:IsShown()))
    f.blank:SetText(f.empty);f.small:SetShown(#f.aside==0);f.small:SetText(f.emptySide)
end
function S.install(ui,choose) u=ui;focus=choose end
function S.hide() if f then f:Hide() end end
function S.open(arg)
    if not J.player() or S.paused() then return end
    focus();S.scan()
    f=f or create()
    f.owner=J.player();f.period=1;f.awardPage=1
    move(({games=2,table=3,themes=4,stats=5,luck=6,rivals=7,history=8,awards=9,yearbook=10,pulls=11,privacy=12})[arg] or 1)
    f:Show();S.refresh()
end
