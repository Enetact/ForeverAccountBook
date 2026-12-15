-- Visual summaries are built on demand and reused during live refreshes.
local _,ns=...
local S,C,J=ns.Splits,ns.Cashflow,ns.Journey
local ink,dim,mint,blue,gold,purple,red="ecf4f7","a8bfcb","6ee0c6","91cafe","f0c989","d8b2ff","ff9382"
local function card(p,u,x,y,w,h)
    local b=u.button(p,x,y,w,h,"",function(self,mouse)
        u.hideTip()
        local r=self.record
        if r and r.action then r.action(mouse);u.draw() end
    end)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnEnter",function(self)
        local r=self.record
        if r then u.tip(self,r.name,r.extra or r.note,r.link) end
    end)
    b:SetScript("OnLeave",u.hideTip)
    p.cards[#p.cards+1]=b
    return b
end
local function stripe(u,b,i,accent)
    u.color(b.bg,accent or (i%2==0 and "132c3d" or "102433"))
end
local function pace(p,u)
    for i=1,6 do
        local b=card(p,u,0,(i-1)*65,784,60)
        b.line=u.box(b,0,0,3,60,blue)
        b.num=u.label(b,9,0,35,59,16,blue,nil,"CENTER")
        b.title=u.label(b,55,5,312,25,15,ink)
        b.note=u.label(b,55,28,312,23,12,dim)
        b.time=u.label(b,370,4,112,25,16,ink,nil,"RIGHT")
        b.goal=u.label(b,357,28,125,22,12,gold,nil,"RIGHT")
        b.delta=u.label(b,500,4,266,25,16,mint,nil,"RIGHT")
        b.lane=u.box(b,513,39,252,4,"29485c","BORDER")
        b.center=u.box(b,638,35,2,12,dim,"ARTWORK")
        b.ahead=u.box(b,513,39,125,4,mint,"ARTWORK")
        b.ahead:ClearAllPoints()
        b.behind=u.box(b,640,39,125,4,red,"ARTWORK")
    end
    function p:header(c,rows)
        self.scale=1
        for _,r in ipairs(rows) do self.scale=math.max(self.scale,math.abs(r.delta or 0)) end
    end
    return function(b,r,i)
        local d=r.delta
        local col=not d and dim or d==0 and blue or d<0 and mint or red
        stripe(u,b,i);u.color(b.line,col)
        b.num:SetText(string.format("%02d",r.index))
        b.title:SetText(r.name);b.note:SetText(r.note)
        b.time:SetText(r.kind);b.goal:SetText(r.goal and "Goal "..S.format(r.goal) or "Elapsed")
        b.delta:SetText(r.value..(d and d~=0 and (d<0 and "   faster" or "   slower") or ""));u.paint(b.delta,col)
        u.visible(b.lane,d);u.visible(b.center,d)
        u.visible(b.ahead,d and d<0);u.visible(b.behind,d and d>0)
        if d and d~=0 then
            local fill=d<0 and b.ahead or b.behind
            local width=math.max(2,math.abs(d)*125/p.scale)
            if d<0 then fill:ClearAllPoints();u.at(fill,b,638-width,39,width,4)
            else fill:SetWidth(width) end
        end
    end
end
local function equipment(p,u)
    local colors={Applied=mint,Missing=gold,Compare=purple,["Check link"]=blue,Blocked=red,Future=blue}
    for i=1,17 do
        local b=card(p,u,i>9 and 395 or 0,((i-1)%9)*43,389,40)
        b.line=u.box(b,0,0,3,40,mint)
        b.art=u.icon(b,9,5,30)
        b.slot=u.label(b,49,0,112,19,12,dim)
        b.effect=u.label(b,160,0,128,19,12,mint,nil,"RIGHT")
        b.status=u.label(b,290,0,88,19,12,dim,nil,"RIGHT")
        b.item=u.label(b,49,17,328,22,14,ink)
    end
    p.footer=u.button(p,395,344,389,40,"",function() ns.Navigate(103,3) end)
    u.color(p.footer.bg,"153947")
    u.label(p.footer,4,1,381,19,13,mint,"Shopping list   >","CENTER")
    u.label(p.footer,4,19,381,18,11,dim,"Click a slot for options. Right-click to skip.","CENTER")
    return function(b,r,i)
        local col=colors[r.status] or dim
        u.color(b.line,colors[r.status] or "274658")
        stripe(u,b,i,r.status=="Missing" and "372e26" or r.status=="Applied" and "12363d")
        ns.PaintIcon(b.art,r.icon or 132637,r.id,r.item and r.slot)
        b.slot:SetText(r.name);b.effect:SetText(r.suggestion or "");u.paint(b.effect,col)
        b.status:SetText(r.status);u.paint(b.status,col)
        b.item:SetText(r.note);u.paint(b.item,u.quality[r.quality] or (r.item and ink or dim))
    end
end
local function ledger(p,u)
    u.box(p,0,0,784,177,"102433")
    p.title=u.label(p,15,4,365,27,14,ink)
    p.net=u.label(p,384,4,384,27,15,mint,nil,"RIGHT")
    u.box(p,15,88,754,1,"476075")
    p.bins={}
    for i=1,12 do
        local b=u.at(CreateFrame("Frame",nil,p),p,15,34,60,138)
        b:EnableMouse(true)
        b.up=u.box(b,0,0,34,1,mint)
        b.down=u.box(b,0,0,34,1,red)
        b.caption=u.label(b,0,110,60,24,11,dim,nil,"CENTER")
        b:SetScript("OnEnter",function(self)
            if self.data then u.tip(self,self.data.name,self.data.extra) end
        end)
        b:SetScript("OnLeave",u.hideTip)
        p.bins[i]=b
    end
    function p:header(c)
        local a,bins=C.summary(c),C.series(c)
        self.title:SetText("NET CHANGE   /   "..a.period)
        self.net:SetText(a.known and ((a.net>0 and "+" or "")..J.money(a.net)) or "Awaiting wallet")
        u.paint(self.net,not a.known and dim or a.net<0 and red or mint)
        local peak,w=1,754/math.max(1,#bins)
        for _,v in ipairs(bins) do peak=math.max(peak,math.abs(v.net)) end
        for i,b in ipairs(self.bins) do
            local v=bins[i];b.data=v
            u.visible(b,v and a.known)
            if v and a.known then
                b:ClearAllPoints();u.at(b,p,15+(i-1)*w,34,w,138)
                local width=math.min(64,w*.60)
                local height=math.max(2,math.abs(v.net)/peak*49)
                b.up:ClearAllPoints();b.down:ClearAllPoints()
                u.at(b.up,b,(w-width)/2,54-height,width,height)
                u.at(b.down,b,(w-width)/2,55,width,height)
                u.visible(b.up,v.net>=0 and v.count>0);u.visible(b.down,v.net<0)
                u.color(b.up,v.net==0 and dim or mint)
                b.caption:SetWidth(w);b.caption:SetText(v.name)
            end
        end
    end
    for i=1,4 do
        local b=card(p,u,0,183+(i-1)*51,784,48)
        b.art=u.icon(b,10,9,30)
        b.title=u.label(b,52,2,456,22,14,ink)
        b.note=u.label(b,52,23,510,22,12,dim)
        b.kind=u.label(b,514,3,254,22,12,dim,nil,"RIGHT")
        b.value=u.label(b,567,23,201,22,13,mint,nil,"RIGHT")
    end
    return function(b,r,i)
        stripe(u,b,i);ns.PaintIcon(b.art,r.icon or 133785)
        b.title:SetText(r.name);b.note:SetText(r.note);b.kind:SetText(r.kind)
        b.value:SetText(r.value);u.paint(b.value,tostring(r.value):find("^%-") and red or mint)
    end
end
local function path(p,u)
    for i=1,6 do
        local y=(i-1)*65
        local b=card(p,u,38,y,746,60)
        b.line=u.box(b,0,0,3,60,blue)
        b.stem=u.box(p,16,y+29,2,65,"335263")
        b.dot=u.box(p,9,y+23,16,16,mint)
        b.num=u.label(p,0,y+18,34,26,11,"0c2230",nil,"CENTER")
        b.stage=u.label(b,14,5,92,24,13,mint)
        b.queued=u.label(b,14,29,93,21,12,gold)
        b.title=u.label(b,109,4,452,26,15,ink)
        b.note=u.label(b,109,28,452,24,12,dim)
        b.state=u.label(b,563,4,166,25,14,mint,nil,"RIGHT")
        b.gain=u.label(b,563,28,166,24,13,gold,nil,"RIGHT")
    end
    return function(b,r,i)
        local col=r.state=="Turned in" and mint or r.state=="Turn in" and gold or r.state=="In log" and blue or r.branch and purple or dim
        stripe(u,b,i,r.active and "153947" or r.branch and "27283f")
        u.color(b.line,r.active and gold or col);u.color(b.dot,col)
        b.num:SetText(r.number);b.stage:SetText(r.kind);u.paint(b.stage,r.active and gold or r.branch and purple or dim)
        b.queued:SetText(r.inRoute and "In route" or "")
        b.title:SetText(r.name);b.note:SetText(r.note)
        b.state:SetText(r.state);u.paint(b.state,col);b.gain:SetText(r.gain or "")
    end
end
local setup={[102]=pace,[103]=equipment,[104]=ledger,[105]=path}
function ns.TrackViews(f,u)
    f.trackLinks=u.at(CreateFrame("Frame",nil,f),f,10,549,184,43)
    local more=u.button(f.trackLinks,0,0,184,41,"",function()
        local items={}
        for i,n in ipairs({84,87,91,101,98,95,55,88,100}) do
            items[i]={name=ns.T(ns.PageName(n)),art=ns.PageIcon(n),fn=function() ns.Navigate(n,1) end}
        end
        ns.Explore.menu("Related tools",items)
    end)
    u.color(more.bg,"153947")
    u.label(more,3,0,178,41,13,mint,"Related tools   +","CENTER")
    f.hubLinks=u.at(CreateFrame("Frame",nil,f),f,10,478,184,116)
    u.box(f.hubLinks,4,0,176,1,"274658")
    u.label(f.hubLinks,10,5,162,20,11,dim,"RELATED")
    for i,n in ipairs({81,107,108,101,111}) do
        local b=u.button(f.hubLinks,0,23+(i-1)*18,184,18,"",function() ns.Navigate(n,1) end)
        u.icon(b,12,1,16,ns.PageIcon(n))
        u.label(b,38,0,144,18,12,mint,ns.PageName(n))
    end
    for n,fn in pairs(ns.HubViews) do setup[n]=fn end
    for n,fn in pairs(ns.PlanViews) do setup[n]=fn end
    f.trackPages={}
    function f:updateTrack(c,t,m,rows,offset,empty,context)
        for _,p in pairs(self.trackPages) do p:Hide() end
        if not ns.Track.pageSize(t,m) then return end
        local p=self.trackPages[t]
        if not p then
            p=u.at(CreateFrame("Frame",nil,f),f,222,230,784,386)
            self.trackPages[t]=p;p.cards={}
            p.empty=u.label(p,26,t==104 and 240 or 154,t==111 and 492 or 732,60,15,dim,nil,"CENTER")
            p.paint=setup[t](p,u,card)
        end
        p:Show()
        if p.header then p:header(c,rows,offset,m,context) end
        if p.footer then u.visible(p.footer,#rows>0) end
        p.empty:SetText(#rows==0 and (empty or "No matches.") or "")
        for i,b in ipairs(p.cards) do
            local r=rows[offset+i];b.record=r
            u.visible(b,r)
            if b.dot then
                u.visible(b.dot,r);u.visible(b.num,r)
                u.visible(b.stem,r and i<6 and rows[offset+i+1] and not r.branch and not rows[offset+i+1].branch)
            end
            if r then p.paint(b,r,i) end
        end
    end
end
