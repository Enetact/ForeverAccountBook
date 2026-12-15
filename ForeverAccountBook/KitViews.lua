-- Fixed-size pools for dashboard cards. Texture and font colors follow the dashboard theme.
local _,ns=...
local G,B=ns.Gear,ns.FieldBar
local ink,ash,mint,gold,blue,purple,red="ecf4f7","adbfcb","6ee0c6","f0c989","91cafe","d8b2ff","ff9382"
local palette={mint,gold,blue,purple}
local function screen(f,u)
    local p=u.at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    p.cards={}
    p.empty=u.label(p,0,160,784,48,16,ash,nil,"CENTER")
    p:Hide()
    return p
end
local function fill(p,rows,offset,empty,paint)
    for i,b in ipairs(p.cards) do
        local r=rows[i+offset]
        b.record=r
        if r then b:Show();paint(b,r,i) else b:Hide() end
    end
    p.empty:SetText(#rows==0 and (empty or "No matches. Try another search.") or "")
end
local function card(p,u,x,y,w,h)
    local b=u.button(p,x,y,w,h,"",function(self,mouse)
        u.hideTip()
        if self.record and self.record.action then self.record.action(mouse);u.draw() end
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
local function outfit(f,u)
    local p=screen(f,u);f.outfit=p
    local function portrait(b,x)
        local back=u.box(b,x,4,32,32,"274658")
        local art=u.icon(b,x+2,6,28)
        art:SetTexCoord(.07,.93,.07,.93)
        return function(v,slot)
            u.color(back,v and u.quality[v.quality] or "274658")
            u.visible(art,v~=nil)
            if v then ns.PaintIcon(art,v.icon or G.icon(v.id),v.id,slot) end
        end
    end
    for i=1,17 do
        local b=card(p,u,i>9 and 395 or 0,((i-1)%9)*43,389,40)
        b.old=portrait(b,5);b.new=portrait(b,58)
        b.arrow=u.label(b,37,0,21,40,13,ash,">","CENTER")
        b.slot=u.label(b,100,1,152,18,11,ash)
        b.score=u.label(b,247,1,131,18,12,mint,nil,"RIGHT")
        b.item=u.label(b,100,17,278,22,14,ink)
    end
    local legend=u.button(p,395,344,389,40,"",function() ns.Navigate(92,3) end)
    u.color(legend.bg,"153947")
    u.label(legend,9,2,369,18,12,mint,"WORN    >    DRAFT       •       Review stat changes","CENTER")
    u.label(legend,9,20,369,17,11,ash,"Click a slot to edit. Right-click to revert.","CENTER")
    function p:update(c,rows,offset,empty)
        fill(self,rows,offset,empty,function(b,r,i)
            local tint=(r.status=="Blocked" or r.gain and r.gain<0) and red or r.unresolved and gold or r.changed and mint or ash
            u.color(b.bg,r.selected and "21594f" or r.changed and "153947" or i%2==0 and "132c3d" or "102433")
            b.old(r.worn,r.slot);b.new(r.proposed,r.slot)
            u.paint(b.arrow,tint);b.slot:SetText(G.labels[r.slot])
            b.score:SetText((r.status=="Future" and "Future   " or "")..r.value);u.paint(b.score,tint)
            b.item:SetText(r.proposed and G.title(r.proposed) or r.locked and "Two-handed" or c.gear and "Empty slot" or "Unknown")
            u.paint(b.item,r.proposed and (u.quality[r.proposed.quality] or ink) or ash)
        end)
    end
end
local function balances(f,u)
    local p=screen(f,u);f.balances=p
    for i=1,6 do
        local b=card(p,u,0,(i-1)*65,784,60)
        b.level=u.label(b,6,6,48,46,17,blue,nil,"CENTER")
        b.name=u.label(b,58,6,224,23,16,ink)
        b.realm=u.label(b,58,31,224,20,12,ash)
        b.amount=u.label(b,294,6,187,25,16,gold)
        b.share=u.label(b,488,6,78,25,13,mint,nil,"RIGHT")
        b.meter=u.bar(b,294,39,272,7)
        b.reals=u.label(b,578,6,188,23,15,blue,nil,"RIGHT")
        b.age=u.label(b,578,31,188,20,12,ash,nil,"RIGHT")
    end
    function p:update(c,rows,offset,empty)
        fill(self,rows,offset,empty,function(b,r,i)
            local tint=palette[(i-1)%4+1]
            b.level:SetText(r.level and tostring(r.level) or "—")
            b.name:SetText(r.name);b.realm:SetText(r.note)
            b.amount:SetText(r.value);b.meter(r.progress,tint);u.paint(b.share,tint);b.share:SetText(r.share)
            b.age:SetText(r.at and date("%d %b   %H:%M",r.at)..(r.old and "   •   Old" or "") or "Wallet date unknown")
            u.paint(b.age,r.old and gold or ash);b.reals:SetText(r.kind)
        end)
    end
end
local function preview(f,u)
    local p=screen(f,u);f.kitPreview=p
    for i=1,6 do
        local b=card(p,u,((i-1)%3)*264,math.floor((i-1)/3)*168,256,158)
        b.side=u.box(b,0,0,256,3,mint)
        b.art=u.icon(b,17,17,32)
        b.title=u.label(b,61,13,152,35,15,mint)
        u.label(b,216,13,27,35,13,ash,"0"..i,"RIGHT")
        b.value=u.label(b,16,54,226,40,25,ink)
        b.meter=u.bar(b,17,96,222,5)
        b.note=u.label(b,17,104,225,25,12,ash)
        b.dest=u.label(b,17,128,225,22,12,blue)
    end
    local more=u.button(p,0,337,784,47,"",function() ns.Navigate(95,2) end)
    u.color(more.bg,"153947")
    more.text=u.label(more,12,0,760,47,14,mint,nil,"CENTER")
    function p:update(c)
        local rows=B.rows(c,1)
        fill(self,rows,0,nil,function(b,r)
            ns.PaintIcon(b.art,r.icon);b.title:SetText(r.name);u.paint(b.title,r.tint)
            u.color(b.side,r.tint);b.meter(r.progress,r.tint)
            b.value:SetText(r.value);b.note:SetText(r.note);b.dest:SetText("Open   >   "..r.kind)
        end)
        more.text:SetText((c==ns.Journey.player() and (c.fieldOn and "Bar enabled" or "Bar hidden") or "Saved preview")
            .."     •     "..#rows.." / 6 modules     •     Choose and arrange readouts")
    end
end
local function awards(f,u)
    local p=screen(f,u);f.milestones=p
    for i=1,9 do
        local b=card(p,u,((i-1)%3)*264,math.floor((i-1)/3)*131,256,122)
        b.rim=u.box(b,12,12,38,38,"274658")
        b.art=u.icon(b,14,14,34)
        b.title=u.label(b,61,8,189,23,14,ink)
        b.earned=u.label(b,61,30,184,20,12,gold)
        b.value=u.label(b,13,56,160,23,17,ink)
        b.target=u.label(b,175,56,68,23,11,mint,nil,"RIGHT")
        b.meter=u.bar(b,14,84,228,5)
        b.note=u.label(b,13,94,235,22,11,ash)
    end
    function p:update(c,rows,offset,empty)
        fill(self,rows,offset,empty,function(b,r,i)
            local tint=r.cap and gold or palette[(i-1)%4+1]
            u.color(b.rim,r.earned>0 and tint or "274658");ns.PaintIcon(b.art,r.icon);b.title:SetText(r.name)
            b.earned:SetText(r.earned.." / "..r.possible.." reached");u.paint(b.earned,tint)
            b.value:SetText(r.value);b.meter(r.progress,tint);b.note:SetText(r.note)
            b.target:SetText(r.cap and "MAX" or "NEXT");u.paint(b.target,tint)
        end)
    end
end
function ns.KitViews(f,u)
    local k=u.at(CreateFrame("Frame",nil,f),f,10,570,184,28)
    f.kitLinks=k
    k.jump=u.button(k,0,1,184,25,"Quick jump",function() ns.QuickJump.open() end)
    u.paint(k.jump.cap,mint)
    ns.FieldViews(f,u)
    local init={[92]=outfit,[94]=balances,[95]=preview,[97]=awards}
    local screens={}
    function f:updateKit(c,t,m,rows,offset,empty)
        for _,p in pairs(screens) do p:Hide() end
        self:updateFieldViews(c,t,m,rows,offset,empty)
        if m==1 and init[t] then
            if not screens[t] then
                init[t](f,u)
                screens[t]=t==92 and f.outfit or t==94 and f.balances or t==95 and f.kitPreview or f.milestones
            end
            local p=screens[t];p:Show();p:update(c,rows,offset,empty)
        end
    end
end
