-- Tracking screens use the same fixed frame pool and typography as the dashboard.
local _,ns=...
local G,B=ns.Gear,ns.BagAtlas
local ink,dim,mint,blue,gold,purple,red="ecf4f7","a8bfcb","6ee0c6","91cafe","f0c989","d8b2ff","ff9382"
local function nextUp(p,u,card)
    local hero=card(p,u,0,0,784,119)
    hero.line=u.box(hero,0,0,4,119,mint)
    hero.art=u.icon(hero,21,28,62)
    hero.group=u.label(hero,104,9,495,24,13,mint)
    hero.title=u.label(hero,104,32,498,34,21,ink)
    hero.note=u.label(hero,104,65,497,21,13,dim)
    hero.context=u.label(hero,104,87,498,23,12,gold)
    hero.time=u.label(hero,609,6,154,34,18,ink,nil,"RIGHT")
    local function change(pin)
        return function()
            local r=hero.record
            if not r then return end
            if pin then ns.NextUp.pin(p.c,r.key) else ns.NextUp.later(p.c,r.key,not r.due) end
            u.draw()
        end
    end
    hero.pin=u.button(hero,611,52,70,39,"",change(true))
    hero.later=u.button(hero,685,52,80,39,"",change(false))
    u.color(hero.pin.bg,"255460");u.color(hero.later.bg,"26394d")
    for i=2,5 do
        local b=card(p,u,0,127+(i-2)*66,784,60)
        b.line=u.box(b,0,0,3,60,mint)
        b.art=u.icon(b,14,11,38)
        b.title=u.label(b,66,4,455,25,15,ink)
        b.note=u.label(b,66,29,500,21,12,dim)
        b.group=u.label(b,525,4,242,25,13,mint,nil,"RIGHT")
        b.time=u.label(b,573,29,194,21,13,dim,nil,"RIGHT")
    end
    function p:header(c) self.c=c end
    return function(b,r,i)
        local col=r.due and dim or r.tint
        u.color(b.bg,i==1 and "153947" or i%2==0 and "132c3d" or "102433")
        u.color(b.line,col);u.paint(b.group,col)
        ns.PaintIcon(b.art,r.icon or 134414)
        b.title:SetText(r.name);b.note:SetText(r.note);b.time:SetText(r.value)
        if i==1 then
            b.group:SetText((r.due and "SNOOZED" or r.pin and "PRIORITY" or "NEXT UP").."   /   "..r.kind)
            b.context:SetText(r.why.."   •   "..(r.due and "Restore to Now" or r.page==96 and "Compare equipment" or "Open "..ns.PageName(r.page)))
            b.pin.cap:SetText(r.pin and "Unpin" or "Pin")
            b.later.cap:SetText(r.due and "Restore" or "Snooze")
        else b.group:SetText((r.pin and "* " or "")..r.kind) end
    end
end
local function board(p,u,card)
    for i=1,6 do
        local b=card(p,u,(i-1)%2*395,math.floor((i-1)/2)*130,389,123)
        b.line=u.box(b,0,0,389,3,blue)
        b.art=u.icon(b,11,15,31)
        b.title=u.label(b,53,7,327,25,15,ink)
        b.fit=u.label(b,53,30,326,22,12,mint)
        b.quests=u.label(b,13,55,132,24,13,blue)
        b.gains=u.label(b,146,55,102,24,13,mint)
        b.log=u.label(b,252,55,122,24,13,purple,nil,"RIGHT")
        u.box(b,13,83,363,1,"29495b")
        b.pick=u.label(b,13,89,364,25,13,gold)
    end
    return function(b,r,i)
        local col=r.locked and red or r.here and mint or r.saved and gold or r.fit=="Level fit" and mint or dim
        u.color(b.bg,r.here and "153947" or r.saved and "322f2b" or "11293a")
        u.color(b.line,col);u.paint(b.fit,col)
        ns.PaintIcon(b.art,r.icon or 133739)
        b.title:SetText(r.name)
        b.fit:SetText((r.saved and "* " or "")..r.kind.."   •   "..(r.locked and "Check lockout" or r.here and "Inside" or r.fit))
        b.quests:SetText(r.quests..(r.quests==1 and " quest" or " quests"))
        b.gains:SetText(r.gains..(r.gains==1 and " gain" or " gains"));u.paint(b.gains,r.gains>0 and mint or dim)
        b.log:SetText(r.logged and r.logged.." in log" or "Log unknown")
        b.pick:SetText(r.top and string.format("+%.1f   ",r.gain)..r.top or r.rewardGains>0 and r.rewardGains.." quest upgrades" or r.note)
        u.paint(b.pick,(r.top or r.rewardGains>0) and gold or dim)
    end
end
local function road(p,u,card)
    for i=1,6 do
        local b=card(p,u,0,(i-1)*65,784,60)
        b.flag=u.box(b,0,0,134,60,"173747")
        b.level=u.label(b,3,5,128,25,15,ink,nil,"CENTER")
        b.status=u.label(b,3,29,128,21,12,mint,nil,"CENTER")
        b.title=u.label(b,151,4,329,24,15,ink)
        b.note=u.label(b,151,28,335,23,12,gold)
        b.quests=u.label(b,491,4,135,24,13,blue)
        b.goals=u.label(b,491,28,135,23,12,dim)
        b.runs=u.label(b,625,4,142,24,13,purple,nil,"RIGHT")
        b.gains=u.label(b,625,28,142,23,12,mint,nil,"RIGHT")
        b.progress=u.bar(b,0,56,784,4)
    end
    return function(b,r,i)
        local col=r.current and mint or r.selected and gold or dim
        u.color(b.bg,r.selected and "153947" or "102433")
        u.color(b.flag,r.current and "185253" or r.selected and "44392a" or "183447")
        b.level:SetText(r.title);b.status:SetText(r.current and "Current" or r.selected and "Selected" or "Ahead");u.paint(b.status,col)
        b.title:SetText(r.zone);b.note:SetText(r.highlight)
        b.quests:SetText(r.kind);b.runs:SetText(r.value)
        b.goals:SetText(r.pins>0 and r.done.." / "..r.pins.." goals" or r.live.." in log")
        b.gains:SetText(r.gains.." gains")
        b.progress(r.progress or 0,col)
    end
end
local function farm(p,u,card)
    for i=1,6 do
        local b=card(p,u,0,(i-1)*65,784,60)
        b.line=u.box(b,0,0,3,60,mint)
        b.title=u.label(b,15,5,347,24,15,ink)
        b.note=u.label(b,15,29,363,21,12,dim)
        b.status=u.label(b,379,5,164,24,13,gold)
        b.delta=u.label(b,379,29,176,21,12,dim)
        b.value=u.label(b,544,4,224,26,15,mint,nil,"RIGHT")
        b.meter=u.bar(b,559,37,208,6)
    end
    return function(b,r,i)
        local col=not r.rate and dim or r.rate<0 and red or mint
        u.color(b.bg,i%2==0 and "132c3d" or "102433")
        u.color(b.line,col);u.paint(b.value,col)
        b.title:SetText(r.name);b.note:SetText(r.note);b.status:SetText(r.status or r.kind)
        b.value:SetText(r.value);b.delta:SetText(r.delta or (r.partial and "Limited data" or ""))
        b.meter(r.rate and r.progress or nil,col)
    end
end
local function atlas(p,u,card)
    local side=u.at(CreateFrame("Frame",nil,p),p,557,0,227,386)
    u.box(side,0,0,227,386,"11293a")
    local title=u.label(p,4,0,545,25,13,blue)
    local hint=u.label(p,4,360,545,26,12,dim)
    local icon=u.icon(side,14,15,39)
    local label=u.label(side,62,12,154,25,14,ink)
    local id=u.label(side,62,35,154,20,12,dim)
    local value=u.label(side,14,64,199,33,21,mint)
    local owners=u.label(side,14,97,199,23,13,blue)
    local lines={}
    for i,name in ipairs({"In bags","In bank","Equipped"}) do
        local y=132+(i-1)*25
        u.label(side,14,y,125,23,13,dim,name)
        lines[i]=u.label(side,138,y,74,23,14,ink,nil,"RIGHT")
    end
    u.box(side,14,215,199,1,"315364")
    local missing=u.label(side,14,221,199,24,12,dim)
    local old=u.label(side,14,244,199,24,12,dim)
    local locate=u.button(side,14,277,199,42,"Owners",function() ns.Navigate(111,3) end)
    local mark=u.button(side,14,325,199,42,"",function() B.mark(p.c,p.item);u.draw() end)
    u.color(locate.bg,"185253");u.color(mark.bg,"253d52")
    local prompt=u.label(side,14,277,199,65,13,mint,"Click a stack for details","CENTER")
    for i=1,60 do
        local b=card(p,u,(i-1)%10*55,30+math.floor((i-1)/10)*55,51,51)
        b.art=u.icon(b,3,3,45)
        b.badge=u.box(b,2,2,33,15,"0c1d29")
        if b.badge.SetDrawLayer then b.badge:SetDrawLayer("ARTWORK",3) end
        b.num=u.label(b,2,2,33,15,10,dim,nil,"CENTER")
        b.count=u.label(b,4,28,44,21,13,ink,nil,"RIGHT")
        b.star=u.label(b,31,0,18,25,17,gold,"*","CENTER")
        b.edge=u.box(b,0,0,3,51,mint)
        if b.count.SetShadowOffset then b.count:SetShadowOffset(1,-1) end
    end
    function p:header(c,rows,offset,m)
        self.c=c
        local a=B.summary(c,m);self.item=a.item
        local first,last=rows[offset+1],rows[math.min(#rows,offset+60)]
        local section=first and first.kind..(last.kind~=first.kind and "   –   "..last.kind or "") or ""
        title:SetText(section..(first and "   /   "..#rows.." positions" or ""))
        hint:SetText((m==2 and "Tab / slot" or "Bag / slot").."   •   Stars mark watched items. Click to see owners.")
        ns.PaintIcon(icon,a.item and (a.item.icon or G.icon(a.item.id)) or 133633,a.item and a.item.id)
        label:SetText(a.name);u.paint(label,a.item and u.quality[a.item.quality] or ink)
        id:SetText(a.item and "Item #"..a.item.id or "Saved inventory")
        value:SetText(a.item and a.total.." recorded" or "Account stock")
        owners:SetText(a.item and a.owners..(a.owners==1 and " character" or " characters") or "Select an item")
        lines[1]:SetText(a.item and c.bags and a.bags or "—");lines[2]:SetText(a.item and c.bank and a.bank or "—")
        lines[3]:SetText(a.item and c.gear and a.gear or "—")
        missing:SetText(a.unknown.." incomplete scans");old:SetText(a.stale.." older than 7 days")
        u.visible(locate,a.item);u.visible(mark,a.item);u.visible(prompt,not a.item)
        mark.cap:SetText(a.marked and "Remove watch" or "Watch item")
    end
    return function(b,r)
        local col=r.selected and mint or u.quality[r.quality] or (r.empty and "203847" or dim)
        u.color(b.bg,col)
        ns.PaintIcon(b.art,r.icon,r.id);u.visible(b.art,r.item)
        b.num:SetText(r.tag.."/"..r.number);b.count:SetText(r.item and (r.item.count or 1)>1 and r.item.count or "")
        u.visible(b.star,r.watched);u.visible(b.edge,r.first or r.selected)
        u.color(b.edge,r.selected and mint or gold)
    end
end
ns.PlanViews={[107]=nextUp,[108]=board,[109]=road,[110]=farm,[111]=atlas}
