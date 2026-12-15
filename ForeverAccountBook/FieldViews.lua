-- Fixed frame pools for the gear board, reward choices, timeline and bag capacity.
local _,ns=...
local G,J=ns.Gear,ns.Journey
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
        if r then u.tip(self,r.name,r.extra or r.note,r.link or r.proposed and r.proposed.link) end
    end)
    b:SetScript("OnLeave",u.hideTip)
    p.cards[#p.cards+1]=b
    return b
end
local function rewards(p,u)
    for i=1,6 do
        local b=card(p,u,((i-1)%2)*395,math.floor((i-1)/2)*130,389,122)
        b.line=u.box(b,0,0,389,3,mint)
        b.rim=u.box(b,13,13,50,50,mint)
        b.art=u.icon(b,15,15,46)
        b.title=u.label(b,76,9,298,26,16,ink)
        b.slot=u.label(b,76,35,128,24,13,dim)
        b.value=u.label(b,203,35,172,24,14,mint,nil,"RIGHT")
        b.note=u.label(b,14,62,205,22,13,gold)
        b.hint=u.label(b,216,62,158,22,12,dim,nil,"RIGHT")
        b.owned=u.label(b,14,87,358,23,13,dim)
    end
    return function(b,r,i)
        local color=u.quality[r.quality] or ink
        ns.PaintIcon(b.art,r.icon or r.id and G.icon(r.id) or 134400,r.id,r.slot)
        u.color(b.rim,color);u.color(b.line,r.verdict and mint or "274658")
        b.title:SetText(r.name);u.paint(b.title,color);b.slot:SetText(r.kind)
        u.paint(b.value,r.verdict and mint or dim);b.value:SetText(r.value)
        b.note:SetText(r.vendor or r.note);u.paint(b.note,r.bestSale and gold or ink)
        b.owned:SetText(r.ownership or "")
        b.hint:SetText(r.verdict and "Right-click to try" or "View details")
    end
end
local function calendar(p,u)
    local colors={Ready=mint,Check=gold,Soon=purple,Later=blue}
    u.box(p,17,11,2,352,"274658")
    for i=1,6 do
        local y=(i-1)*65
        local b=card(p,u,36,y,748,60)
        b.dot=u.box(p,12,y+23,12,12,mint)
        b.time=u.label(b,14,6,118,22,14,mint)
        b.state=u.label(b,14,30,118,21,12,dim)
        b.art=u.icon(b,137,11,36)
        b.title=u.label(b,186,5,366,25,15,ink)
        b.note=u.label(b,186,29,366,22,12,dim)
        b.owner=u.label(b,558,5,174,25,14,blue,nil,"RIGHT")
        b.value=u.label(b,558,29,174,22,13,mint,nil,"RIGHT")
        b.meter=u.bar(b,186,54,546,3)
    end
    return function(b,r,i)
        local color=colors[r.state] or dim
        u.color(b.dot,color);u.paint(b.time,color);u.paint(b.value,color)
        ns.PaintIcon(b.art,r.icon or 134376)
        b.state:SetText(r.state.."   •   "..r.kind)
        b.time:SetText(date("%d %b  %H:%M",r.at))
        b.title:SetText(r.name);b.note:SetText(r.note)
        b.owner:SetText(r.owner);b.value:SetText(r.value)
        b.meter(r.duration and r.duration>0 and math.min(1,math.max(0,1-(r.at-J.clock())/r.duration)) or nil,color)
    end
end
local function bags(p,u)
    u.box(p,0,0,784,64,"153947")
    p.title=u.label(p,14,5,378,25,15,ink)
    p.caption=u.label(p,400,5,368,25,13,mint,nil,"RIGHT")
    p.segments={}
    for i=1,40 do p.segments[i]=u.box(p,15+19*(i-1),37,16,13,"274658") end
    function p:header(c)
        local a=ns.BagReview.summary(c)
        local known=a.free and a.total and a.total>0
        self.title:SetText(known and (a.total-a.free).." used   •   "..a.free.." free   /   "..a.total or "Bag capacity unavailable")
        self.caption:SetText(a.stale and "Check your bag scan" or a.combine>0 and "Gold segments   •   Potential stack savings" or "Open a row to inspect your bags")
        for i,seg in ipairs(self.segments) do
            local n=known and (i-.5)*a.total/40
            u.color(seg,not known and "274658" or n>a.total-a.free and "254353" or n>a.total-a.free-a.combine and gold or mint)
        end
    end
    for i=1,6 do
        local b=card(p,u,0,71+(i-1)*53,784,49)
        b.art=u.icon(b,9,7,35)
        b.title=u.label(b,55,2,443,22,14,ink)
        b.note=u.label(b,55,23,497,22,12,dim)
        b.kind=u.label(b,504,3,137,21,12,dim,nil,"RIGHT")
        b.value=u.label(b,558,21,210,23,14,mint,nil,"RIGHT")
    end
    return function(b,r,i)
        ns.PaintIcon(b.art,r.icon or 133633,r.id);b.title:SetText(r.name);b.note:SetText(r.note)
        b.kind:SetText(r.kind);b.value:SetText(r.value)
    end
end
local function board(p,u)
    local tints={Owned=mint,Quest=blue,Dungeon=gold,Craft=purple,Auction="ffbc86",Reputation="98d68b"}
    for i=1,17 do
        local b=card(p,u,i>9 and 395 or 0,((i-1)%9)*43,389,40)
        b.line=u.box(b,0,0,3,40,mint)
        b.art=u.icon(b,9,5,30)
        b.slot=u.label(b,49,1,117,18,12,dim)
        b.source=u.label(b,167,1,108,18,11,blue)
        b.score=u.label(b,274,1,103,18,12,mint,nil,"RIGHT")
        b.item=u.label(b,49,17,328,22,14,ink)
    end
    local link=u.button(p,395,344,389,40,"",function() ns.Navigate(101,3) end)
    u.color(link.bg,"153947")
    u.label(link,7,1,375,20,13,mint,"Watch list   >","CENTER")
    u.label(link,7,19,375,18,11,dim,"Click to compare. Right-click a slot to watch.","CENTER")
    p.footer=link
    return function(b,r,i)
        local v=r.proposed
        local update=r.watched and r.watchState~="Watching"
        local col=v and (tints[v.source] or blue) or dim
        u.color(b.line,update and gold or r.watched and mint or "274658")
        u.color(b.bg,update and "4b3828" or r.watched and "153947" or i%2==0 and "132c3d" or "102433")
        ns.PaintIcon(b.art,r.icon or 132637,v and v.id,r.slot)
        b.slot:SetText((update and "! " or r.watched and "* " or "")..r.name)
        b.source:SetText(r.either and "Either slot" or v and v.source or "");u.paint(b.source,col)
        b.score:SetText(r.value);u.paint(b.score,v and mint or dim)
        b.item:SetText((r.either and v.source.."   •   " or "")..(v and v.name or r.worn))
        u.paint(b.item,v and (u.quality[v.quality] or ink) or dim)
    end
end
local setup={[98]=rewards,[99]=calendar,[100]=bags,[101]=board}
function ns.FieldViews(f,u)
    f.fieldPages={}
    function f:updateFieldViews(c,t,m,rows,offset,empty)
        for _,p in pairs(f.fieldPages) do p:Hide() end
        if m~=1 or not setup[t] then return end
        local p=f.fieldPages[t]
        if not p then
            p=u.at(CreateFrame("Frame",nil,f),f,222,230,784,386)
            f.fieldPages[t]=p;p.cards={}
            p.empty=u.label(p,26,154,732,60,15,dim,nil,"CENTER")
            p.paint=setup[t](p,u)
        end
        p:Show()
        if p.header then p:header(c) end
        if p.footer then u.visible(p.footer,#rows>0) end
        p.empty:SetText(#rows==0 and (empty or "No matches.") or "")
        for i,b in ipairs(p.cards) do
            local r=rows[offset+i];b.record=r
            u.visible(b,r)
            if b.dot then u.visible(b.dot,r) end
            if r then p.paint(b,r,i) end
        end
    end
end
