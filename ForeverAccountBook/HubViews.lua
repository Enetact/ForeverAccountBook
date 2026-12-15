-- The frame pool is created on first visit. Every field is refreshed on reuse.
local _,ns=...
local ink,dim,mint,blue,gold,purple,red="ecf4f7","a8bfcb","6ee0c6","91cafe","f0c989","d8b2ff","ff9382"
local function band(u,b,i,shade)
    u.color(b.bg,i%2==0 and "132c3d" or "102433")
    u.color(b.rail,shade)
end
local function score(n) return n and string.format("%.2f",n) or "?" end
local function breakdown(p,u,card)
    u.box(p,0,0,784,61,"153947")
    p.art=u.icon(p,11,10,41)
    p.title=u.label(p,65,4,348,27,16,ink)
    p.before=u.label(p,65,31,348,22,12,dim)
    p.score=u.label(p,418,5,190,25,16,ink,nil,"CENTER")
    u.label(p,418,30,190,23,11,dim,"WORN     /     CANDIDATE","CENTER")
    p.gain=u.label(p,608,4,158,26,18,mint,nil,"RIGHT")
    p.verdict=u.label(p,608,30,158,23,12,gold,nil,"RIGHT")
    function p:header(c,_,offset,m,context)
        local s=context and context.data or ns.GearReasons.summary(c)
        ns.PaintIcon(self.art,s.item and s.item.icon or 132637,s.item and s.item.id,s.item and s.item.slot)
        self.title:SetText(s.name)
        self.before:SetText("Replaces   "..s.replaces)
        self.score:SetText(score(s.old).."    /    "..score(s.new))
        self.verdict:SetText(s.verdict)
        local n=s.gain
        self.gain:SetText(n and (n>0 and "+" or "")..score(n).." pts" or "Review")
        u.paint(self.gain,n and n>0 and mint or n and n<0 and red or gold)
    end
    for i=1,6 do
        local b=card(p,u,0,68+(i-1)*53,784,49)
        b.rail=u.box(b,0,0,3,49,blue)
        b.title=u.label(b,15,1,335,24,14,ink)
        b.note=u.label(b,15,23,365,22,12,dim)
        u.box(b,397,21,250,7,"274658","BORDER")
        u.box(b,521,16,2,17,dim,"ARTWORK")
        b.positive=u.box(b,523,21,124,7,mint,"ARTWORK")
        b.negative=u.box(b,397,21,124,7,red,"ARTWORK")
        b.value=u.label(b,650,0,116,49,16,ink,nil,"RIGHT")
    end
    return function(b,r,i)
        local v=r.ratio or 0
        local tint=v<0 and red or v>0 and mint or dim
        band(u,b,i,tint)
        b.title:SetText(r.name);b.note:SetText(r.note)
        u.visible(b.negative,v<0);u.visible(b.positive,v>0)
        local width=math.max(1,124*math.abs(v))
        if v<0 then
            b.negative:ClearAllPoints()
            b.negative:SetPoint("TOPLEFT",b,"TOPLEFT",521-width,-21)
            b.negative:SetWidth(width)
        elseif v>0 then b.positive:SetWidth(width) end
        u.paint(b.value,tint);b.value:SetText(r.value)
    end
end
local function shopping(p,u,card)
    for i=1,6 do
        local b=card(p,u,(i-1)%2*396,math.floor((i-1)/2)*130,388,123)
        b.rail=u.box(b,0,0,4,123,mint)
        b.art=u.icon(b,16,14,39)
        b.title=u.label(b,66,6,305,26,15,ink)
        b.stock=u.label(b,66,31,305,23,12,dim)
        b.status=u.label(b,16,57,155,25,15,ink)
        b.price=u.label(b,172,57,199,25,14,gold,nil,"RIGHT")
        b.meter=u.bar(b,16,87,355,5)
        b.foot=u.label(b,16,94,355,23,12,dim)
    end
    return function(b,r,i)
        local tint=not r.need and purple or r.need>0 and gold or mint
        band(u,b,math.floor((i-1)/2)+i,tint)
        ns.PaintIcon(b.art,r.icon,r.id);b.title:SetText(r.name)
        b.stock:SetText((r.held or "?").." / "..r.qty.." covered   •   "..(r.bags or "?").." bags   •   "..(r.bank or "?").." bank")
        b.status:SetText(r.status);u.paint(b.status,tint)
        b.price:SetText(not r.need and "Check stock" or r.need==0 and "Covered" or r.cost and ns.Journey.money(r.cost) or "No current price")
        u.paint(b.price,r.need==0 and mint or r.cost and gold or dim)
        b.meter(r.progress or 0,tint)
        b.foot:SetText((r.reserved>0 and r.reserved.." reserved   •   " or "")..
            (r.alt>0 and r.alt.." seen on alts   •   " or "")..(r.manual>0 and r.manual.." extra   •   " or "").."View sources")
    end
end
local function bosses(p,u,card)
    for i=1,6 do
        local b=card(p,u,0,(i-1)*65,784,60)
        b.rail=u.box(b,0,0,3,60,blue)
        b.badge=u.box(b,15,13,34,34,"274658")
        b.index=u.label(b,15,13,34,34,14,ink,nil,"CENTER")
        b.title=u.label(b,62,4,361,26,15,ink)
        b.note=u.label(b,62,29,362,22,12,dim)
        b.status=u.label(b,430,4,139,26,14,mint,nil,"RIGHT")
        b.time=u.label(b,430,29,139,22,12,dim,nil,"RIGHT")
        b.needs=u.label(b,577,4,189,26,15,ink,nil,"RIGHT")
        b.extraLine=u.label(b,577,29,189,22,12,dim,nil,"RIGHT")
    end
    return function(b,r,i)
        local tint=r.killed and mint or r.needed>0 and gold or r.uncertain>0 and purple or blue
        band(u,b,i,tint);u.color(b.badge,r.killed and "1c4250" or "274658")
        b.index:SetText(r.number);u.paint(b.index,tint)
        b.title:SetText(r.name);b.note:SetText(r.note)
        b.status:SetText(r.kind);u.paint(b.status,r.killed and mint or blue)
        b.time:SetText(r.atSeconds and ns.Splits.format(r.atSeconds) or r.attempts>0 and r.attempts..(r.attempts==1 and " attempt" or " attempts") or "Atlas order")
        b.needs:SetText(r.needed>0 and r.needed.." needed" or r.uncertain>0 and "Check stock" or "View loot")
        u.paint(b.needs,r.needed>0 and gold or r.uncertain>0 and purple or ink)
        b.extraLine:SetText(r.owned.." owned   •   "..r.uncertain.." uncertain")
    end
end
local function notices(p,u,card)
    for i=1,6 do
        local b=card(p,u,0,(i-1)*65,784,60)
        b.rail=u.box(b,0,0,4,60,mint)
        b.art=u.icon(b,15,12,36)
        b.title=u.label(b,65,4,515,26,14,ink)
        b.note=u.label(b,65,29,515,22,12,dim)
        b.flag=u.label(b,586,4,180,24,13,mint,nil,"RIGHT")
        b.dest=u.label(b,586,29,180,23,12,blue,nil,"RIGHT")
    end
    return function(b,r,i)
        local tint=r.unread and gold or dim
        band(u,b,i,r.unread and gold or "274658")
        ns.PaintIcon(b.art,r.icon);b.title:SetText(r.name);u.paint(b.title,r.unread and ink or dim)
        b.note:SetText(r.note);b.dest:SetText(ns.T(r.target))
        b.flag:SetText(r.value);u.paint(b.flag,tint)
    end
end
ns.HubViews={[113]=breakdown,[114]=shopping,[115]=bosses,[116]=notices}
