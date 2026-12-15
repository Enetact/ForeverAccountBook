-- One reusable, on-demand window. No recurring timer or hidden row work.
local _,ns=...
local R,J=ns.RaidNight,ns.Journey
local navy,sea,panel,line,mint,ink,dim,gold,sky,violet="091521","0d1e2c","122a39","274658","6ee0c6","ecf4f7","adbfcb","f0c989","91cafe","d8b2ff"
local W,H=900,636
local u,frame,selectPlayer
local hints={
    start="Raid name",group="Group 1 to 8",duty="Private assignment",meet="Meeting point or landmark",
    task="Before leaving",loan="Borrowed items",town="In town",next="Next time",supply="ID, target and reserve",
    item="Item ID or link",quote="Highlight of the night",story="Memory for open pin",thanks="Private thank-you",bingo="Card code",plan="Hours and title"
}
local commands={"task","loan","town","next","item","supply","duty","group","meet","quote","story","thanks","bingo","plan","start"}
local defaults={[1]="task",[2]="duty",[3]="item",[4]="item",[5]="item",[6]="supply",[7]="supply",[8]="town",
    [9]="next",[10]="quote",[11]="story",[12]="bingo",[13]="plan",[14]="thanks",[15]="task",[16]="meet",[17]="plan"}
local icons={133739,134414,133741,134344,132637,133639,133785,132485,132337,134939,133741,134400,134376,134269,132272,134269,134376}
local function tint(i) return i<=2 and mint or i<=5 and violet or i<=9 and gold or i<=14 and sky or mint end
local function valid(f)
    return f.owner==J.player() and f:IsShown() and not R.paused()
end
local function setCommand(f,key)
    f.cmd=key
    f.choice.cap:SetText(key=="start" and R.party(f.owner) and "Dungeon name" or hints[key])
    f.placeholder:SetText(key=="supply" and "Example: 17028 12 2" or key=="plan" and "Example: 48 Hyjal" or
        key=="bingo" and "Example: GUILD-42" or key=="item" and "Example: 278210" or "Enter a private note")
end
function R.edit(key)
    if not frame or not valid(frame) or not hints[key] then return end
    setCommand(frame,key);frame.edit:SetFocus()
end
local function save(f)
    if not valid(f) then return end
    local ok,msg,page=R.input(f.owner,f.cmd,f.edit:GetText())
    if ok then
        f.edit:SetText("");f.edit:ClearFocus()
        R.go(f.owner,page or R.commands[f.cmd])
    end
    R.message=msg or (ok and "Saved." or "Check your entry.")
    R.changed()
end
local function flip(f,step)
    if not valid(f) then return end
    f.page=math.max(1,math.min(f.pages,f.page+step));R.message=nil;R.changed()
end
local function click(b,mouse)
    local f=frame
    if not valid(f) or f.night~=R.active(f.owner) then return end
    local r=b.record
    if not r or not r.action then return end
    u.hideTip()
    R.message=nil
    local rev=f.rev
    r.action(mouse)
    if valid(f) and rev==f.rev then R.refresh() end
end
local function hover(self)
    local r=self.record
    if not r then return end
    local body=(r.kind or "").."    "..(r.value or "").."\n"..(r.extra or r.note or "")
    if r.note and r.extra and r.note~=r.extra then body=r.note.."\n"..body end
    u.tip(self,r.name,body,r.link)
end
local function wire(b)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnEnter",hover);b:SetScript("OnLeave",u.hideTip)
end
local function create()
    local f=CreateFrame("Frame","ForeverAccountBookRaidNight",UIParent)
    f:Hide();f:SetSize(W,H);f:SetClampedToScreen(true);f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton");f:EnableMouseWheel(true)
    f:SetFrameStrata("HIGH")
    f:SetScript("OnDragStart",function() if valid(f) then f:StartMoving() end end)
    f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f:SetScript("OnMouseWheel",ns.Guard("Raid pages",function(_,delta) flip(f,delta>0 and -1 or 1) end))
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverAccountBookRaidNight") end
    f.base=u.box(f,0,0,W,H,navy);f.sidebar=u.box(f,0,0,174,H,sea);f.trim=u.box(f,0,0,W,3,gold)
    f.hero=u.icon(f,8,11,40,"Interface\\AddOns\\ForeverAccountBook\\Mark")
    f.brand=u.label(f,53,9,119,21,12,gold,"AccountBook")
    f.heading=u.label(f,53,29,118,23,16,ink,"Raid Night")
    f.nav={}
    for i,name in ipairs(R.tabs) do
        local b=u.button(f,8,61+31*(i-1),158,29,"",function() if valid(f) then R.go(f.owner,i) end end)
        b.rail=u.box(b,0,0,3,29,tint(i))
        u.icon(b,9,5,19,icons[i])
        b.title=u.label(b,36,0,117,29,13,ink,name)
        f.nav[i]=b
    end
    f.back=u.button(f,8,595,158,31,"Run companion",function() ns.VisitCharacter(ns.key,115,4) end)
    f.zone=u.label(f,191,9,412,29,20,ink)
    f.state=u.label(f,191,38,421,21,12,dim)
    if ns.RaidSocial then
        f.social=u.button(f,617,14,142,31,"Raid Social",function() ns.RaidSocial.open() end)
    end
    f.sync=u.button(f,767,14,74,31,"Refresh",function()
        if not valid(f) then return end
        R.observe(f.owner);R.scanGroup(f.owner);R.message=nil;R.changed()
    end)
    f.exit=u.button(f,849,14,36,31,"×",function() f:Hide() end)
    f.banner=u.box(f,190,67,694,57,panel)
    f.emblem=u.icon(f,200,75,40,133739)
    f.title=u.label(f,252,70,188,27,16,mint)
    f.context=u.label(f,252,96,188,22,12,ink)
    f.stat=u.label(f,636,72,233,24,14,gold,nil,"RIGHT")
    f.info=u.label(f,636,96,233,22,12,dim,nil,"RIGHT")
    f.seats={}
    for i=1,8 do
        local x=476+(i-1)*50
        local seat=u.at(CreateFrame("Frame",nil,f),f,x,74,46,43)
        seat.bg=u.box(seat,0,0,46,43,navy)
        seat.top=u.label(seat,0,1,46,20,12,sky,nil,"CENTER")
        seat.qty=u.label(seat,0,20,46,20,12,ink,nil,"CENTER")
        f.seats[i]=seat
    end
    f.entries={}
    for i=1,7 do
        local b=u.button(f,190,132+(i-1)*53,694,50,"",click)
        wire(b)
        b.rail=u.box(b,0,0,3,50,sky)
        b.icon=u.icon(b,11,8,34,134269)
        b.title=u.label(b,55,2,443,23,14,ink)
        b.note=u.label(b,55,24,474,22,12,dim)
        b.kind=u.label(b,504,2,176,21,12,dim,nil,"RIGHT")
        b.value=u.label(b,535,23,145,23,13,mint,nil,"RIGHT")
        b.meter=u.bar(b,55,46,467,3)
        f.entries[i]=b
    end
    f.blank=u.label(f,205,196,655,90,15,dim,nil,"CENTER")
    f.grid={}
    for i=1,9 do
        local b=u.button(f,190+233*((i-1)%3),136+107*math.floor((i-1)/3),228,101,"",click)
        wire(b)
        b.badge=u.label(b,6,8,216,21,12,gold,nil,"CENTER")
        b.caption=u.label(b,8,30,212,61,14,ink,nil,"CENTER");b.caption:SetWordWrap(true)
        f.grid[i]=b
    end
    f.theme=u.button(f,190,461,495,36,"",click);wire(f.theme)
    f.cancel=u.button(f,690,461,194,36,"Keep current card",click);wire(f.cancel)
    f.hint=u.label(f,192,504,536,40,12,dim);f.hint:SetWordWrap(true)
    f.prev=u.button(f,734,509,37,29,"<",function() flip(f,-1) end)
    f.count=u.label(f,774,509,70,29,12,ink,nil,"CENTER")
    f.next=u.button(f,847,509,37,29,">",function() flip(f,1) end)
    u.box(f,190,550,694,1,line)
    f.choice=u.button(f,190,561,193,33,"",function(_,mouse)
        for i,k in ipairs(commands) do
            if k==f.cmd then setCommand(f,commands[(i-1+(mouse=="RightButton" and -1 or 1))%#commands+1]);return end
        end
    end)
    f.choice:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.choice:SetScript("OnEnter",function(self) u.tip(self,"Note type","Click to cycle forward. Right-click for the previous type.") end)
    f.choice:SetScript("OnLeave",u.hideTip)
    u.box(f,389,561,409,33,sea)
    f.placeholder=u.label(f,399,562,389,31,13,dim)
    f.edit=u.at(CreateFrame("EditBox",nil,f),f,399,562,389,31)
    f.edit:SetFontObject(GameFontHighlight);f.edit:SetMaxLetters(512);f.edit:SetAutoFocus(false)
    f.edit:SetScript("OnTextChanged",function(self) u.visible(f.placeholder,self:GetText()=="") end)
    f.edit:SetScript("OnEscapePressed",function(self) self:SetText("");self:ClearFocus() end)
    f.edit:SetScript("OnEnterPressed",ns.Guard("Raid note",function() save(f) end))
    f.save=u.button(f,805,561,79,33,"Save",function() save(f) end)
    f.footer=u.label(f,192,597,690,32,12,dim);f.footer:SetWordWrap(true)
    f:SetScript("OnHide",function() f.edit:ClearFocus();f:StopMovingOrSizing();u.hideTip() end)
    return f
end
-- A tiny hand-drawn skyline in the journal header. Only allocated when opened.
local function mountain(f)
    local sky=u.at(CreateFrame("Frame",nil,f),f,442,70,166,54)
    local heights={4,7,10,12,15,18,13,16,21,24,28,32,28,24,21,19,17,21,19,16,
        13,10,11,15,20,23,26,20,17,19,16,11,8,5}
    local sun={8,12,14,16,16,16,14,12,8}
    for i,h in ipairs(sun) do u.box(sky,96+i*2,15-h/2,2,h,"f0c989") end
    for i,h in ipairs(heights) do
        local x=(i-1)*5
        u.box(sky,x,54-h,5,h,i<19 and "476882" or "3b6575")
        if h>=24 then u.box(sky,x,54-h,5,2+(h-24)/2,"c4e3ed") end
        local near=math.min(h,math.ceil(5+3*math.cos(i/4)+math.abs(18-i)*.45))
        u.box(sky,x,54-near,5,near,"102433")
    end
    for _,p in ipairs({{9,14},{30,9},{51,12},{77,5},{139,12},{149,16},{26,24}}) do
        u.box(sky,p[1],p[2],2,2,"f5dfa5")
    end
    return sky
end
local function banner(f,c,n,rows,palette)
    local art=ns.Art
    if art and art.hero then art.hero(f.hero,c) end
    if palette then
        u.color(f.base,palette.base);u.color(f.sidebar,palette.panel);u.color(f.trim,palette.accent)
        u.paint(f.brand,palette.light);u.paint(f.stat,palette.light)
    end
    local m=f.mode
    local archive=m==10 and R.archiveView(c)
    n=archive or n
    local live=n and R.linked(c,n)
    local seats=m==2 and R.seats(c)
    local left=n and R.allowance(n)
    local title=R.title(c)
    f.heading:SetText(title)
    if f.social then f.social.cap:SetText(R.party(c) and "Party Social" or "Raid Social") end
    f.zone:SetText(n and n.zone or R.party(c) and "Plan a party night" or "Plan a raid night")
    f.state:SetText((c.name or "Current character").."   /   "..(archive and "Archived postcard" or live and "Linked visit" or n and "Private notebook" or "No active night")..
        (n and n.partial and "   /   Partial" or ""))
    local card=m==12 and n and R.bingo(n)
    f.title:SetText(card and card.theme or R.tabs[m])
    f.context:SetText(card and card.code or n and date("%d %b   •   %H:%M",n.started) or "Private to this character")
    f.emblem:SetTexture(m==10 and rows[1] and rows[1].icon or icons[m])
    u.paint(f.title,tint(m))
    u.color(f.banner,palette and palette.panel or (m==10 or m==11) and "293049" or "123040")
    -- Keep the subgroup counts clear and reserve the art's own column elsewhere.
    if not seats and art and art.banner then
        f.landscape=f.landscape or u.at(f:CreateTexture(nil,"BORDER"),f,448,73,180,45)
        art.banner(f.landscape);f.landscape:Show()
    elseif m==10 or m==11 then
        f.landscape=f.landscape or mountain(f);f.landscape:Show()
    elseif f.landscape then f.landscape:Hide() end
    u.visible(f.stat,not seats);u.visible(f.info,not seats)
    f.stat:SetText(card and card.lines.." lines" or n and (R.winCount(n).." wins recorded"..(left and "    /    "..left.." left" or "")) or title)
    f.info:SetText(card and card.marked.." of 8 marked" or n and (R.openTasks(n).." open errands") or "Local history")
    for i,v in ipairs(f.seats) do
        u.visible(v,seats and (not seats.party or i<=5))
        if seats and seats.party and i<=5 then
            v.top:SetText(i==1 and "You" or i<=seats[1] and "In" or "Open")
            v.qty:SetText(i<=seats[1] and "●" or "—")
            u.color(v.bg,i<=seats[1] and "245755" or navy);u.paint(v.top,i<=seats[1] and mint or dim)
        elseif seats and not seats.party then
            local me=i==seats.mine
            v.top:SetText(me and "You" or "G"..i);v.qty:SetText(me and "G"..i or (seats[i] or 0).." / 5")
            u.color(v.bg,me and "245755" or navy);u.paint(v.top,me and mint or sky)
        end
    end
end
function R.refresh()
    local f=frame
    if not f or not f:IsShown() then return end
    if not valid(f) then f:Hide();return end
    f.rev=(f.rev or 0)+1
    local c,m=f.owner,f.mode
    local n=R.active(c)
    if f.night~=n and f.edit:GetText()=="" and m==1 then setCommand(f,n and "task" or "start") end
    f.night=n
    local rows,hint=R.rows(c,m)
    local card=m==12 and n
    f.pages=card and 1 or math.max(1,math.ceil(#rows/7))
    f.page=math.min(f.page,f.pages)
    f.count:SetText(f.page.." / "..f.pages)
    f.hint:SetText(hint or "")
    f.footer:SetText(R.message or n and n.limited and "Visit history limit reached. Some entries may be missing." or
        "Click note type to cycle   •   Private notes are saved on this device   •   Esc closes")
    u.paint(f.footer,R.message and gold or dim)
    local palette=ns.Art and ns.Art.palette and ns.Art.palette()
    banner(f,c,n,rows,palette)
    for i,v in ipairs(f.nav) do
        u.color(v.bg,i==m and "214554" or palette and palette.panel or sea)
        u.paint(v.title,i==m and tint(i) or ink)
        u.visible(v.rail,i==m)
    end
    for i,b in ipairs(f.entries) do
        local r=not card and rows[(f.page-1)*7+i]
        b.record=r;u.visible(b,r)
        if r then
            local color=r.accent or tint(m)
            u.color(b.bg,i%2==1 and (palette and palette.panel or panel) or sea);u.color(b.rail,color)
            b.title:SetText(r.name or "");b.note:SetText(r.note or "")
            b.kind:SetText(r.kind or "");b.value:SetText(r.value or "")
            b.icon:SetTexture(r.icon or icons[m]);u.paint(b.value,color)
            b.meter(r.progress,color)
        end
    end
    u.visible(f.blank,#rows==0)
    f.blank:SetText(#rows==0 and "No entries yet. Choose Tonight to begin." or "")
    u.visible(f.theme,card);u.visible(f.cancel,card and rows[2] and not rows[2].square)
    for _,b in ipairs(f.grid) do b:Hide();b.record=nil end
    if card then
        f.theme.record=rows[1];f.theme.cap:SetText(rows[1].value.."   •   "..rows[1].name)
        f.cancel.record=rows[2] and not rows[2].square and rows[2] or nil
        for _,r in ipairs(rows) do
            if r.square then
                local b=f.grid[r.square]
                b.record=r;b:Show()
                b.badge:SetText(r.kind.."   /   "..r.value)
                b.caption:SetText(r.name)
                u.paint(b.badge,r.accent);u.color(b.bg,r.square==5 and "453828" or r.value=="Marked" and "1b4947" or panel)
            end
        end
    end
end
function R.changed()
    R.refresh()
    if ns.RunCompanion.refresh then ns.RunCompanion.refresh() end
end
function R.hide() if frame then frame:Hide() end end
local function scale(f)
    f:SetScale(math.min(1.2,J.opts().scale or 1,(UIParent:GetWidth()-14)/W,(UIParent:GetHeight()-14)/H))
end
function R.go(c,m)
    if not c or c~=J.player() or R.paused() then return end
    selectPlayer()
    frame=frame or create()
    local f=frame
    local last=f.owner==c and f.mode or 1
    if R.active(c) and (not f:IsShown() or f.owner~=c) then R.observe(c);R.scanGroup(c) end
    if f.owner~=c or f.night~=R.active(c) then f.edit:SetText("");R.message=nil end
    f.owner=c;f.mode=R.tabs[m] and m or last;f.page=1;R.message=nil
    if f.edit:GetText()=="" then setCommand(f,not R.active(c) and f.mode==1 and "start" or defaults[f.mode]) end
    scale(f);f:Show();R.refresh()
end
function R.install(ui,choose)
    u=ui;selectPlayer=choose
    local driver=CreateFrame("Frame")
    local function roster()
        local c=J.player()
        if c and not R.paused() then
            if R.active(c) then R.observe(c);R.scanGroup(c);R.changed()
            else R.refresh() end
        end
    end
    local function update(self,dt)
        self.delay=self.delay-dt
        if self.delay<=0 then self:SetScript("OnUpdate",nil);ns.Trap("Raid roster",roster) end
    end
    for _,event in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LEAVING_WORLD",
            "PLAYER_ENTERING_WORLD","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
        pcall(driver.RegisterEvent,driver,event)
    end
    driver:SetScript("OnEvent",function(self,event)
        if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then
            self:SetScript("OnUpdate",nil);R.hide()
        elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
            if frame then scale(frame) end
        elseif R.active(J.player()) or frame and frame:IsShown() then
            self.delay=.35;self:SetScript("OnUpdate",update)
        end
    end)
end
