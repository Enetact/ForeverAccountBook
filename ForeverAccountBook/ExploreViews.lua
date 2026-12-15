-- Fixed pools of visible controls. All saved state stays in character records.
local _,ns=...
local E,J,G,P,Q,N=ns.Explore,ns.Journey,ns.Gear,ns.Planner,ns.Guide,ns.Nav
local ink,ash,jade,gold,blue,panel,line="ecf4f7","9fb9c7","6ee0c6","f0c989","91cafe","122a39","274658"
local function when(t) return t and date("%d %b %H:%M",t) or "Unscanned" end
local function makePair(f,u)
    local at,box,label,icon,button=u.at,u.box,u.label,u.icon,u.button
    local frame=at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    f.dual=frame;frame:Hide()
    local function cycle(by)
        return function() E.cycle(frame.c,by);u.hideTip();u.first() end
    end
    frame.prev=button(frame,0,0,34,48,"<",cycle(-1))
    frame.next=button(frame,118,0,34,48,">",cycle(1))
    frame.picker=button(frame,37,0,78,48,"",function() E.choosePeer(frame.c,1,u.first) end)
    frame.index=frame.picker.cap;u.paint(frame.index,gold)
    frame.picker:SetScript("OnEnter",function(self) u.tip(self,"Select an alt","Choose the right-hand column from your saved characters.") end)
    frame.picker:SetScript("OnLeave",u.hideTip)
    frame.headers={};frame.rows={}
    frame.empty=label(frame,22,161,740,54,15,ash,nil,"CENTER")
    for j=1,2 do
        local x=157+(j-1)*316
        local tint=j==1 and jade or blue
        box(frame,x,0,311,48,j==1 and "153947" or "19354a")
        box(frame,x,0,3,48,tint)
        frame.headers[j]={name=label(frame,x+14,3,286,22,15,tint),detail=label(frame,x+14,24,286,20,11,ash)}
    end
    for i=1,7 do
        local y=53+(i-1)*48
        local l=button(frame,0,y,152,44,"",function(self)
            if self.record and P.mode==1 then ns.Insights.find(frame.c,self.record.rawSlot) end
        end)
        l.name=label(l,9,0,137,44,13,gold)
        l:SetScript("OnEnter",function(self)
            if self.record then u.tip(self,self.record.name,P.mode==1 and "Find upgrades for this slot." or "Missing values have not been observed.") end
        end)
        l:SetScript("OnLeave",u.hideTip)
        local cells={left=l}
        frame.rows[i]=cells
        for j=1,2 do
            local b=button(frame,157+(j-1)*316,y,311,44,"",function(self)
                local value=self.value
                if not value then return end
                u.hideTip()
                local ch=value.owner
                if ch==frame.c and value.item then ns.ItemMenu(ch,value.item);return end
                local n=({14,8,7,4})[P.mode]
                for key,v in pairs(ForeverAccountBookDB.characters) do
                    if v==ch then ns.VisitCharacter(key,n);return end
                end
            end)
            b.icon=icon(b,8,6,32)
            b.name=label(b,49,2,253,21,14,ink)
            b.detail=label(b,49,22,253,17,11,ash)
            b.progress=u.bar(b,49,40,250,2)
            b:SetScript("OnEnter",function(self)
                local v=self.value
                local item=v and v.item
                if v then u.tip(self,v.text,(v.owner.name or "").."   •   "..self.heading.."\n"..v.text.."\n"..(v.detail or "")..
                    (v.owner==frame.c and item and "\nOpen item actions." or "\nView character."),item and (item.link or "item:"..item.id)) end
            end)
            b:SetScript("OnLeave",u.hideTip)
            cells[j]=b
        end
    end
    function frame:update(c,rows,offset,empty)
        self.c=c
        local keys,i,alt=E.others(c)
        self.index:SetText(alt and (i.." / "..#keys.."  +") or "Alts")
        for j=1,2 do
            local header=self.headers[j];local ch=j==1 and c or alt
            header.name:SetText(ch and ((ch.name or "?").."   •   "..(ch.realm or "Saved")) or "No saved alt")
            header.detail:SetText(ch and ("Level "..(ch.level or "?").."   •   "..(ch.class or "?").."   •   "..when(ch.updated)) or "Scan another character to begin")
        end
        for n,cells in ipairs(self.rows) do
            local r=rows[n+offset]
            cells.left.record=r;u.visible(cells.left,r)
            cells.left.name:SetText(r and r.name or "")
            for j=1,2 do
                local b,v=cells[j],r and r[j]
                b.value=v;b.heading=r and r.name
                u.visible(b,r)
                if r then
                    local item=v and v.item
                    b.name:SetText(v and v.text or "Unknown");b.detail:SetText(v and v.detail or "No matching record")
                    u.paint(b.name,item and u.quality[item.quality] or v and ink or ash)
                    ns.PaintIcon(b.icon,v and v.icon or 134400,item and item.id,item and r.rawSlot)
                    u.visible(b.icon,v and v.icon)
                    b.progress(v and v.progress,j==1 and jade or blue)
                    u.color(b.bg,n%2==1 and panel or "102433")
                end
            end
        end
        self.empty:SetText(#rows==0 and empty or "")
    end
end

local function makeWalk(f,u)
    local at,box,label,button=u.at,u.box,u.label,u.button
    local p=at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    f.walk=p;p:Hide()
    box(p,0,0,258,386,"102433");box(p,0,0,258,4,jade)
    p.stage=label(p,15,13,229,21,12,jade)
    p.title=label(p,15,38,228,52,17,ink)
    p.status=label(p,15,101,227,21,12,gold)
    p.next=label(p,15,127,227,55,14,ink)
    p.source=label(p,15,183,227,23,12,ash)
    p.progress=u.bar(p,15,216,226,4)
    for _,text in ipairs({p.title,p.next}) do text:SetWordWrap(true) end
    p.follow=button(p,14,234,230,39,"",function()
        if not p.q then return end
        local _,_,current=E.quest(p.c)
        if p.c.guideWatch==p.q.id then N.clear(p.c)
        elseif G.read(InCombatLockdown) then P.message="Set a destination after combat."
        elseif current then Q.follow(p.c,p.q.id)
        else Q.open(p.c,p.q.id,4) end
        u.draw()
    end)
    u.color(p.follow.bg,"216355")
    p.rewards=button(p,14,281,112,36,"Rewards",function() if p.q then Q.open(p.c,p.q.id,3) end end)
    p.route=button(p,132,281,112,36,"Route",function() if p.q then Q.queue(p.c,p.q.id);u.draw() end end)
    p.inspect=button(p,14,325,230,40,"",function()
        if p.q then Q.open(p.c,p.actual and p.actual.id or p.q.id) else ns.Navigate(38) end
    end)
    p.inspect:SetScript("OnEnter",function(self)
        if p.actual then u.tip(self,p.actual.name,"Review prerequisites, rewards and the complete quest record.") end
    end)
    p.inspect:SetScript("OnLeave",u.hideTip)
    p.empty=label(p,282,158,490,46,14,ash,nil,"CENTER")
    p.rows={}
    for i=1,6 do
        local b=button(p,268,(i-1)*65,516,61,"",function(self)
            u.hideTip();P.message=nil
            if self.record then self.record.action();u.draw() end
        end)
        b.accent=box(b,0,0,3,61,line)
        b.n=label(b,6,7,47,42,15,gold,nil,"CENTER")
        b.name=label(b,55,4,359,27,14,ink)
        b.detail=label(b,55,30,355,22,12,ash)
        b.status=label(b,414,5,89,24,13,jade,nil,"RIGHT")
        b.kind=label(b,414,29,89,22,11,ash,nil,"RIGHT")
        b.progress=u.bar(b,55,55,447,3)
        b:SetScript("OnEnter",function(self)
            local r=self.record
            if r then u.tip(self,r.name,r.note.."\n"..r.extra.."\n"..r.value) end
        end)
        b:SetScript("OnLeave",u.hideTip)
        p.rows[i]=b
    end
    function p:update(c,rows,offset,empty)
        local q,a,pt,status,target=E.quest(c)
        self.c=c;self.q=q;self.point=pt;self.actual=target
        local done,total=0,#(a and a.objectives or {})
        for _,s in ipairs(a and a.objectives or {}) do if s:sub(1,3)=="[+]" then done=done+1 end end
        self.stage:SetText(q and ("QUEST  #"..q.id.."   /   "..Q.lv(q)) or "QUEST GUIDE")
        self.title:SetText(a and a.title or q and q.name or "Choose a quest")
        self.status:SetText(status or "My quests")
        local nextStep
        for _,s in ipairs(a and a.objectives or {}) do if s:sub(1,3)~="[+]" then nextStep=s:sub(5);break end end
        self.next:SetText(pt and pt.map and N.format(pt) or target and target~=q and target.name or nextStep or q and q.zone or "Open the guide")
        self.source:SetText(pt and pt.legacy and "Classic reference" or total>0 and (done.." / "..total.." objectives done") or "Check live quest text")
        self.progress(a and (a.done and 1 or total>0 and done/total or nil) or nil,jade)
        self.follow.cap:SetText(q and c.guideWatch==q.id and "Stop following" or pt and "Follow next step" or "Review map points")
        self.inspect.cap:SetText(target and q and target.id~=q.id and "Earlier quest" or "Full quest guide")
        u.visible(self.follow,q);u.visible(self.route,q);u.visible(self.rewards,q)
        self.empty:SetText(#rows==0 and empty or "")
        for i,b in ipairs(self.rows) do
            local r=rows[offset+i];b.record=r;u.visible(b,r)
            if r then
                local tint=r.done and jade or gold
                u.color(b.bg,r.done and "142e31" or panel);u.color(b.accent,tint);u.paint(b.n,tint);u.paint(b.status,tint)
                b.n:SetText(r.done and "+" or string.format("%02d",offset+i))
                b.name:SetText(r.name);b.detail:SetText(r.note);b.status:SetText(r.value);b.kind:SetText(r.kind)
                b.progress(r.progress,tint)
            end
        end
    end
end

function ns.ExploreViews(f,u) makePair(f,u);makeWalk(f,u) end
