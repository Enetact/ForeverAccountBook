-- Pool the map, linked quest cards and numbered pins independently. Returning
-- to another page hides both surfaces and their click targets.
local _,ns=...
local L,Q,J,M,W,G,N=ns.QuestLens,ns.Guide,ns.Journey,ns.MapPins,ns.QuestMap,ns.Gear,ns.Nav
local ink,dim,mint,blue,gold,purple="ecf4f7","a8bfcb","6ee0c6","91cafe","f0c989","d8b2ff"
local dark,slate,panel="0a1b28","173448","102433"
local function card(u,parent,x,y,w,h)
    local b=u.button(parent,x,y,w,h,"",function(self,mouse)
        if ns.checking or not self.record then return end
        u.hideTip()
        self.record.action(mouse)
    end)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnEnter",function(self)
        local r=self.record
        if not r then return end
        u.tip(self,r.name,r.extra)
        if self.twin then u.color(self.twin.bg,"315870") end
    end)
    b:SetScript("OnLeave",function(self)
        u.hideTip()
        if self.twin then u.color(self.twin.bg,self.twin.rest) end
    end)
    return b
end
local function base(f,u)
    local p=u.at(CreateFrame("Frame",nil,f),f,222,229,784,388)
    u.box(p,0,0,784,388,dark)
    p.cards={}
    return p
end
local function makeMap(f,u)
    local p=base(f,u)
    p.title=u.label(p,10,2,315,26,14,ink)
    p.source=u.label(p,328,2,165,26,12,dim,nil,"RIGHT")
    p.count=u.label(p,504,2,268,26,12,gold)
    local s=u.at(CreateFrame("Frame",nil,p),p,8,30,486,324)
    p.tiles={};p.surface=s
    u.box(s,0,0,486,324,panel)
    for i=1,9 do
        u.box(s,48.6*i,0,1,324,"24445a")
        u.box(s,0,32.4*i,486,1,"24445a")
    end
    p.player=u.label(s,0,0,24,24,20,mint,"+","CENTER")
    for i=1,6 do
        local b=card(u,p,502,30+(i-1)*55,274,49)
        p.cards[i]=b
        b.rail=u.box(b,0,0,3,49,blue)
        b.n=u.label(b,4,0,27,49,16,blue,i,"CENTER")
        b.title=u.label(b,32,2,234,23,13,ink)
        b.sub=u.label(b,32,24,234,22,12,dim)
        local pin=card(u,s,0,0,24,24)
        b.pin=pin;pin.twin=b;b.twin=pin
        b.rest=i%2==1 and panel or slate
        pin.rest=dark
        pin.cap:SetText(i)
        pin.topBar=u.box(pin,0,0,24,2,blue)
        pin.bottomBar=u.box(pin,0,22,24,2,blue)
        b.anchor=u.box(s,0,0,5,5,blue)
        if b.anchor.SetDrawLayer then b.anchor:SetDrawLayer("ARTWORK",5) end
    end
    p.empty=u.label(p,519,45,240,180,14,dim)
    p.empty:SetWordWrap(true)
    p.filters=u.button(p,518,238,120,28,"Edit filters",function() ns.Navigate(121,4) end)
    u.label(p,10,358,51,26,12,gold,"Ready")
    u.label(p,64,358,45,26,12,blue,"Log")
    u.label(p,106,358,59,26,12,mint,"Gear")
    u.label(p,155,358,64,26,12,purple,"Earlier")
    u.label(p,220,358,62,26,12,ink,"Pickup")
    u.label(p,285,358,90,26,12,mint,"+  You")
    p.legend=u.label(p,504,358,270,26,12,dim,"Hover a pin for its exact position")
    p.world=u.button(p,367,358,127,26,"World Map",function()
        if ns.checking then return end
        u.hideTip()
        W.showLens(p.c,p.map,p.records)
    end)
    u.color(p.world.bg,"20534e")
    return p
end
local function move(item,s,x,y)
    item:ClearAllPoints();item:SetPoint("TOPLEFT",s,"TOPLEFT",x,-y)
end
-- Search the nearest free cell for coincident numbers. Keep the actual point
-- as a colored dot and preserve exact coordinates on hover and World Map.
local function place(s,button,p,used)
    local x,y=486*p.x/100,324*p.y/100
    local px,py=math.min(462,math.max(0,x-12)),math.min(300,math.max(0,y-12))
    local function free(a,b)
        if a<0 or b<0 or a>462 or b>300 then return false end
        for _,v in ipairs(used) do
            if math.abs(a-v.x)<25 and math.abs(b-v.y)<25 then return false end
        end
        return true
    end
    local best=math.huge
    local xx,yy=px,py
    if not free(px,py) then
        for i=-3,3 do
            for j=-3,3 do
                local d=i*i+j*j
                local a,b=px+i*26,py+j*26
                if d<best and free(a,b) then xx,yy,best=a,b,d end
            end
        end
    end
    used[#used+1]={x=xx,y=yy}
    move(button.pin,s,xx,yy)
    button.ax=math.min(481,math.max(0,x-2.5))
    button.ay=math.min(319,math.max(0,y-2.5))
end
-- A later number can land on an earlier dot. Resolve all glyphs before
-- deciding which true-position dots have space, including the player cross.
local function drawAnchors(p,used)
    local dots={}
    for _,b in ipairs(p.cards) do
        b.anchor:Hide()
        if b.record then
            local clear=true
            for _,cell in ipairs(used) do
                if b.ax+6>cell.x and b.ay+6>cell.y and b.ax<cell.x+25 and b.ay<cell.y+25 then clear=false;break end
            end
            for _,v in ipairs(dots) do
                if math.abs(b.ax-v.ax)<6 and math.abs(b.ay-v.ay)<6 then clear=false;break end
            end
            if clear then
                dots[#dots+1]=b
                move(b.anchor,p.surface,b.ax,b.ay)
                b.anchor:Show()
            end
        end
    end
end
local function position(p,u,here)
    p.here=here
    u.visible(p.player,here)
    local used={}
    if here then
        local x=math.min(462,math.max(0,486*here.x/100-12))
        local y=math.min(300,math.max(0,324*here.y/100-12))
        move(p.player,p.surface,x,y)
        used[1]={x=x,y=y}
    end
    for _,b in ipairs(p.cards) do
        if b.record then place(p.surface,b,b.record.loc,used) end
    end
    drawAnchors(p,used)
end
local function trackPlayer(p,u)
    local elapsed=0
    p:SetScript("OnUpdate",ns.Guard("Quest lens position",function(_,dt)
        elapsed=elapsed+dt
        if elapsed<.5 then return end
        elapsed=0
        if ns.checking or not p.map or p.c~=J.player() then return end
        local here=M.outdoors() and N.here() or nil
        if here and here.map~=p.map then here=nil end
        if not here and not p.here then return end
        if here and p.here and math.abs(here.x-p.here.x)<.25 and math.abs(here.y-p.here.y)<.25 then return end
        -- Keep list order stable while moving. Only the player's cross and
        -- overlapping pins need to move, with no guide scan or art request.
        position(p,u,here)
    end))
end
local function drawMap(p,u,c,rows,offset,query,s)
    local id=s.zone and s.zone.id
    local art=ns.ZoneMap.art(p,id)
    p.c=c;p.records={}
    p.title:SetText(s.zone and s.zone.name or "Quest map")
    p.source:SetText(id and (art and "Game map" or "Coordinate grid") or "No zone")
    p.count:SetText(#rows.." matching pins  •  "..#s.zones.." zones")
    for i,b in ipairs(p.cards) do
        local r=rows[offset+i]
        b.record=r;b.pin.record=r
        u.visible(b,r);u.visible(b.pin,r)
        if r then
            p.records[i]=r
            b.title:SetText(r.name);b.sub:SetText(r.note)
            u.color(b.bg,b.rest);u.color(b.pin.bg,dark)
            u.paint(b.n,r.accent);u.paint(b.pin.cap,r.accent)
            u.paint(b.sub,r.upgrade and mint or dim)
            u.color(b.rail,r.accent);u.color(b.anchor,r.accent)
            u.color(b.pin.topBar,r.accent);u.color(b.pin.bottomBar,r.accent)
        end
    end
    position(p,u,s.here)
    local travel=c==J.player() and M.outdoors()
    u.visible(p.world,travel and #p.records>0)
    p.legend:SetText(travel and "Hover for exact coordinates" or "World Map requires Current outdoors")
    u.visible(p.filters,#rows==0)
    p.empty:SetText(#rows==0 and (query and query~="" and "No matches in this zone. Clear search or choose another zone." or s.empty) or "")
end
local function makeBranches(f,u)
    local p=base(f,u)
    u.label(p,12,3,280,25,12,gold,"FOCUSED QUEST")
    p.back=u.button(p,211,3,107,24,"Last quest",function() L.open(p.c,p.previous) end)
    p.count=u.label(p,376,3,396,25,12,dim)
    local b=card(u,p,10,32,308,259)
    p.focus=b
    b.rail=u.box(b,0,0,308,3,purple)
    b.art=u.icon(b,12,19,36)
    b.title=u.label(b,59,6,241,60,15,ink)
    b.title:SetWordWrap(true)
    b.meta=u.label(b,13,65,285,22,12,dim)
    b.state=u.label(b,13,90,284,25,15,gold)
    u.box(b,12,124,284,1,"305166")
    b.hint=u.label(b,13,130,284,28,13,blue)
    b.detail=u.label(b,13,158,284,32,12,dim)
    b.detail:SetWordWrap(true)
    b.reward=u.label(b,13,196,284,26,13,mint)
    b.help=u.label(b,13,224,284,25,12,dim,"Click for quest details")
    p.guide=u.button(p,10,300,150,30,"View chain",function() Q.open(p.c,p.id,2) end)
    p.rewards=u.button(p,168,300,150,30,"Rewards",function() Q.open(p.c,p.id,3) end)
    p.preview=u.button(p,10,337,150,30,"World Map",function() W.showQuest(p.c,p.id) end)
    p.map=u.button(p,168,337,150,30,"Map pins",function() ns.Navigate(121,1) end)
    p.center=u.box(p,318,155,26,2,"416a7b")
    p.trunk=u.box(p,342,58,2,288,"416a7b")
    for i=1,6 do
        local y=32+(i-1)*58
        local a=card(u,p,371,y,402,52)
        p.cards[i]=a
        a.link=u.box(p,344,y+25,27,2,"416a7b")
        a.dot=u.box(p,339,y+22,8,8,purple)
        a.edge=u.label(a,4,3,54,45,12,purple,nil,"CENTER")
        a.title=u.label(a,61,3,330,23,14,ink)
        a.note=u.label(a,61,26,211,21,12,dim)
        a.state=u.label(a,274,26,119,21,12,blue,nil,"RIGHT")
        u.color(a.bg,i%2==1 and panel or slate)
    end
    p.empty=u.label(p,375,50,377,215,15,dim)
    p.empty:SetWordWrap(true)
    return p
end
local function drawBranches(p,u,c,rows,offset,query,s)
    local r=s.focus
    local b=p.focus
    b.record=r
    p.c=c;p.id=r and r.questKey;p.previous=s.view.previous
    u.visible(p.back,p.previous and p.previous~=p.id)
    u.visible(b,r);u.visible(p.guide,r);u.visible(p.rewards,r)
    u.visible(p.preview,r and c==J.player() and M.outdoors() and r.loc)
    if r then
        local v=r.upgrade
        ns.PaintIcon(b.art,r.icon,v and v.id,v and v.slot)
        b.title:SetText(r.name);b.meta:SetText(r.note);b.state:SetText(r.value)
        u.color(b.rail,r.accent);u.paint(b.state,r.accent)
        b.hint:SetText(r.hint);b.detail:SetText(r.detail)
        b.reward:SetText(v and (G.formatGain(v.gain).." pts  •  "..v.name) or "Check all quest rewards")
    end
    local count=math.min(6,#rows-offset)
    p.count:SetText(r and (s.prior.." prior   /   "..s.after.." next    •    Linked quests") or "Select a quest")
    u.visible(p.center,count>0);u.visible(p.trunk,count>0)
    p.trunk:SetHeight(math.max(99,58*(count-1)+2))
    for i,a in ipairs(p.cards) do
        local v=rows[offset+i]
        a.record=v
        u.visible(a,v);u.visible(a.link,v);u.visible(a.dot,v)
        if v then
            a.edge:SetText(v.kind=="Prior" and "Prior" or "Next")
            a.title:SetText(v.name);a.note:SetText(v.note);a.state:SetText(v.value)
            u.paint(a.edge,v.kind=="Prior" and purple or blue)
            u.paint(a.state,v.accent);u.color(a.dot,v.accent)
        end
    end
    p.empty:SetText(#rows==0 and (query and query~="" and "No links match your search." or s.empty) or "")
end
function L.attach(f,u)
    f.lensUI=u
end
function L.draw(f,c,t,m,rows,page,pages,query,s)
    if f.lensMap then f.lensMap:Hide() end
    if f.lensBranches then f.lensBranches:Hide() end
    if t~=121 or not c or m~=1 and m~=3 then return false end
    s=s and (s.data or s)
    if not s or s.mode~=m or s.ctx.c~=c then s=L.snapshot(c,m) end
    local u=f.lensUI
    local start=(page-1)*6
    if m==1 then
        if not f.lensMap then
            f.lensMap=makeMap(f,u)
            trackPlayer(f.lensMap,u)
        end
        drawMap(f.lensMap,u,c,rows,start,query,s)
        f.lensMap:Show()
    else
        f.lensBranches=f.lensBranches or makeBranches(f,u)
        drawBranches(f.lensBranches,u,c,rows,start,query,s)
        f.lensBranches:Show()
    end
    return true
end
