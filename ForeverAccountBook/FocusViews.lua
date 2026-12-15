-- Native controls. Keep frame counts independent of saved records.
local _,ns=...
local A,B,G,J,T=ns.Focus,ns.GearCompare,ns.Gear,ns.Journey,ns.T
local ink,ash,jade,gold,blue,panel,line,deep="ecf4f7","9fb9c7","6ee0c6","f0c989","91cafe","122a39","274658","102433"
local function surface(f,u)
    local p=u.at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    p:Hide();return p
end
local function plans(f,u)
    local p=surface(f,u);f.recommend=p
    local label,box,button=u.label,u.box,u.button
    p.cards={}
    p.empty=label(p,10,120,764,60,16,ash,nil,"CENTER")
    for i=1,5 do
        local lead=i==1
        local b=button(p,lead and 0 or 342,lead and 0 or (i-2)*98,lead and 333 or 442,lead and 386 or 92,"",function(self,mouse)
            local r=self.record
            if not r then return end
            u.hideTip();ns.Planner.message=nil
            if mouse=="RightButton" then ns.Play.add(p.c,r.name,r.page,r.mode);u.draw()
            else r.action() end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnEnter",function(self)
            local r=self.record
            if r then u.tip(self,r.name,r.note.."\n"..r.extra.."\nRight-click to add this page to My agenda.") end
        end)
        b:SetScript("OnLeave",u.hideTip)
        if lead then
            u.color(b.bg,"153947")
            b.rail=box(b,0,0,333,4,jade)
            b.index=label(b,17,13,183,23,12,jade)
            b.time=label(b,209,12,105,25,13,gold,nil,"RIGHT")
            b.rim=box(b,17,52,62,62,jade)
            b.art=u.icon(b,19,54,58)
            b.category=label(b,92,52,222,26,14,jade)
            b.page=label(b,92,80,222,26,13,ash)
            b.title=label(b,17,126,298,63,20,ink)
            b.why=label(b,17,195,297,70,14,ash)
            b.why:SetWordWrap(true);b.title:SetWordWrap(true)
            b.caption=label(b,17,272,297,22,12,ash)
            b.progress=u.bar(b,17,301,297,4)
            box(b,17,324,298,44,"216355")
            b.link=label(b,23,324,286,44,15,ink,nil,"CENTER")
        else
            b.rail=box(b,0,0,4,92,jade)
            b.art=u.icon(b,16,23,43)
            b.category=label(b,73,6,253,21,11,jade)
            b.time=label(b,329,6,97,21,12,gold,nil,"RIGHT")
            b.title=label(b,73,28,352,26,16,ink)
            b.why=label(b,73,55,352,24,12,ash)
        end
        b.art:SetTexCoord(.08,.92,.08,.92)
        p.cards[i]=b
    end
    function p:update(c,rows,offset,empty)
        self.c=c
        self.empty:SetText(#rows==0 and empty or "")
        for i,b in ipairs(self.cards) do
            local r=rows[offset+i];b.record=r;u.visible(b,r)
            if r then
                u.color(b.rail,r.tint);u.paint(b.category,r.tint)
                ns.PaintIcon(b.art,r.icon);b.time:SetText(r.value)
                b.category:SetText(r.kind:upper());b.title:SetText(r.name);b.why:SetText(r.note)
                if i==1 then
                    u.color(b.rim,r.tint);u.paint(b.index,r.tint)
                    b.index:SetText(offset==0 and "FIRST PICK" or "MORE IDEAS")
                    b.page:SetText(r.kind==ns.PageName(r.page) and (c.zone or "Current plan") or T(ns.PageName(r.page)))
                    b.caption:SetText(r.window.." of "..A.minutes(c).." minutes suggested")
                    b.progress(r.window/A.minutes(c),r.tint)
                    b.link:SetText(T("Open").."   •   "..T(ns.PageName(r.page)).."   ›")
                end
            end
        end
    end
end
local function number(x) return x==math.floor(x) and tostring(x) or string.format("%.2f",x) end
local function pair(f,u)
    local p=surface(f,u);f.compareGear=p
    local label,box,button=u.label,u.box,u.button
    p.sides={};p.stats={}
    for i=1,2 do
        local tint=i==1 and jade or blue
        local b=button(p,(i-1)*397,0,387,105,"",function(self,mouse)
            u.hideTip()
            if self.record and mouse=="RightButton" then ns.ItemMenu(p.c,self.record)
            else ns.Navigate(89,i+1) end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        box(b,0,0,387,3,tint)
        b.art=u.icon(b,12,16,49);b.art:SetTexCoord(.08,.92,.08,.92)
        b.pick=label(b,74,11,171,22,12,tint)
        b.score=label(b,245,11,128,22,13,gold,nil,"RIGHT")
        b.name=label(b,74,36,300,28,16,ink)
        b.where=label(b,12,72,361,23,12,ash)
        b:SetScript("OnEnter",function(self)
            local r=self.record
            if r then u.tip(self,r.name,B.source(p.c,r).."\n"..(r.extra or r.note).."\nClick to replace. Right-click for item actions.",r.link)
            else u.tip(self,T(i==1 and "Choose left" or "Choose right"),"Choose a different item for this slot.") end
        end)
        b:SetScript("OnLeave",u.hideTip)
        p.sides[i]=b
    end
    box(p,0,112,784,35,"153947")
    p.verdict=label(p,10,112,764,35,14,gold,nil,"CENTER")
    p.empty=label(p,5,211,774,48,14,ash,nil,"CENTER")
    for i=1,6 do
        local y=153+39*(i-1)
        box(p,0,y,784,36,i%2==0 and panel or deep)
        local v={name=label(p,14,y,166,36,13,ink),a=label(p,185,y,62,36,13,jade,nil,"RIGHT"),
            b=label(p,619,y,73,36,13,blue),delta=label(p,694,y,74,36,13,gold,nil,"RIGHT")}
        v.bar1=u.bar(p,260,y+14,169,7)
        v.bar2=u.bar(p,437,y+14,169,7)
        p.stats[i]=v
    end
    function p:update(c,rows,offset,empty)
        self.c=c
        local a,b=B.pair(c)
        self.verdict:SetText(B.delta(a,b))
        self.empty:SetText(#rows==0 and empty or "")
        for i,s in ipairs(self.sides) do
            local r=({a,b})[i];s.record=r
            ns.PaintIcon(s.art,r and (r.icon or G.icon(r.id)) or 134400,r and r.id,r and r.slot)
            s.pick:SetText(T(i==1 and "Choose left" or "Choose right").."   +")
            s.score:SetText(r and r.score and string.format("%.2f pts",r.score) or "—")
            s.name:SetText(r and r.name or "Select a candidate")
            u.paint(s.name,r and u.quality[r.quality] or ink)
            s.where:SetText(r and B.source(c,r) or "Click to choose an item")
        end
        for i,v in ipairs(self.stats) do
            local r=rows[i+offset]
            local max=r and math.max(math.abs(r.left),math.abs(r.right),.001)
            v.name:SetText(r and r.name or "")
            v.a:SetText(r and number(r.left) or "");v.b:SetText(r and number(r.right) or "")
            v.delta:SetText(r and ((r.delta>0 and "+" or "")..number(r.delta)) or "")
            u.paint(v.delta,r and r.delta>0 and jade or r and r.delta<0 and "ffaf93" or ash)
            v.bar1(r and math.abs(r.left)/max,jade);v.bar2(r and math.abs(r.right)/max,blue)
        end
    end
end

local function timer(f,u)
    local p=surface(f,u);f.timer=p
    local label,box,button=u.label,u.box,u.button
    box(p,0,0,784,207,"153947");box(p,0,0,784,3,jade)
    p.state=label(p,21,13,392,25,13,jade)
    p.name=label(p,426,13,335,25,13,ash,nil,"RIGHT")
    p.time=label(p,17,44,427,81,49,ink)
    p.note=label(p,21,138,452,25,13,ash)
    p.progress=u.bar(p,21,177,742,9)
    p.toggle=button(p,500,53,260,49,"",function() A.toggle(p.c) end)
    u.color(p.toggle.bg,"216355")
    p.finish=button(p,500,110,127,44,"Finish",function() A.finish(p.c,false) end)
    p.plan=button(p,633,110,127,44,"Quick plan",function() ns.Navigate(84) end)
    p.metrics={}
    for i,name in ipairs({"XP GAINED","TURN-INS","WALLET CHANGE","REALS"}) do
        local x=(i-1)*198
        box(p,x,217,190,91,panel)
        label(p,x+14,225,162,24,11,ash,name)
        p.metrics[i]=label(p,x+14,252,162,38,19,i%2==1 and gold or blue)
    end
    p.tasks=button(p,0,319,784,65,"",function() ns.Navigate(90,2) end)
    p.open=label(p.tasks,15,4,548,29,14,ink)
    p.next=label(p.tasks,15,31,548,27,12,ash)
    p.tasks.bar=u.bar(p.tasks,581,30,182,6)
    function p:tick(c)
        local t=A.clock(c)
        self.state:SetText(T(t.state).."   /   "..math.floor(t.budget/60).." MIN")
        self.time:SetText(t.text);u.paint(self.time,t.remaining<0 and "ffaf93" or ink)
        self.note:SetText(t.active and ("Elapsed   •   "..J.duration(t.seconds).."   /   "..(t.running and "Timing continues with book closed" or "Resume when ready")) or "Starts on click. Only active segments count.")
        self.progress(math.min(1,t.seconds/t.budget),t.remaining<0 and "ffaf93" or jade)
        self.toggle.cap:SetText(T(t.running and "Pause" or t.active and "Resume" or "Start timer"))
        u.visible(self.finish,t.active and c==J.player());u.visible(self.toggle,c==J.player())
        if c~=J.player() then self.note:SetText("Saved character. Return to Current to time a session.") end
        for i,v in ipairs({t.xp or "—",t.quests or "—",t.money and J.money(t.money) or "—",t.reals or "—"}) do self.metrics[i]:SetText(tostring(v)) end
    end
    function p:update(c)
        self.c=c;self:tick(c)
        self.name:SetText((c.name or "Player").."   •   "..(c.zone or "Saved"))
        local done,total,nextName=0,0,nil
        for _,r in ipairs(c.playAgenda or {}) do
            total=total+1
            if r.done then done=done+1 else nextName=nextName or r.name end
        end
        self.open:SetText("My agenda   •   "..done.." / "..total.." completed   ›")
        self.next:SetText(nextName or "Open the checklist or add a task")
        self.tasks.bar(total>0 and done/total or nil,jade)
    end
end
function ns.FocusViews(f,u) plans(f,u);pair(f,u);timer(f,u) end
