-- Card views use the same typography, theme and tooltips as the main dashboard.
local _,ns=...
local K,J,G=ns.Pack,ns.Journey,ns.Gear
local ink,ash,jade,gold,navy,deep,panel="ecf4f7","9fb9c7","6ee0c6","f0c989","091521","0d1e2c","122a39"
local function when(t) return t and date("%d %b %H:%M",t) or "Unscanned" end
function ns.PlayViews(f,u)
    local at,box,label,icon,button,bar=u.at,u.box,u.label,u.icon,u.button,u.bar
    local color,paint,show=u.color,u.paint,u.visible
    local deck=at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    f.deck=deck;deck:Hide()
    deck.cards={}
    for i=1,6 do
        local b=button(deck,(i-1)%2*397,math.floor((i-1)/2)*131,387,123,"",function(self,mouse)
            local r=self.record
            if not r then return end
            u.hideTip()
            if r.home and mouse=="RightButton" then ns.Explore.homeMenu(deck.c,r)
            elseif mouse=="RightButton" then ns.Play.add(deck.c,r.name,r.page,r.mode)
            else r.action() end
            u.draw()
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.accent=box(b,0,0,4,123,jade)
        b.rim=box(b,15,13,47,47,"274658")
        b.image=icon(b,17,15,43)
        b.image:SetTexCoord(.08,.92,.08,.92)
        b.top=label(b,76,10,196,20,11,jade)
        b.n=label(b,276,10,96,20,12,gold,nil,"RIGHT")
        b.heading=label(b,76,31,296,30,17,ink)
        b.note=label(b,16,65,356,23,13,ash)
        b.action=label(b,16,91,217,21,12,jade)
        b.progress=bar(b,247,99,123,5)
        b.wideProgress=bar(b,593,49,173,4)
        b.wideProgress(nil)
        b:SetScript("OnEnter",function(self)
            local r=self.record
            if r then u.tip(self,r.name,r.note.."\n"..(r.extra or r.caption)..(r.home and "\nRight-click to move, replace or remove this card." or "\nRight-click to save the "..ns.T(ns.PageName(r.page)).." page to My agenda.")) end
        end)
        b:SetScript("OnLeave",u.hideTip)
        deck.cards[i]=b
    end
    -- These six buttons are shared with Play. Restore every anchor, size,
    -- alignment and progress track when leaving the wide home arrangement.
    local function move(o,p,x,y,w,h)
        o:ClearAllPoints()
        at(o,p,x,y,w,h)
    end
    local function arrange(b,i,wide)
        local w,h=wide and 784 or 387,wide and 60 or 123
        move(b,deck,wide and 0 or (i-1)%2*397,wide and (i-1)*65 or math.floor((i-1)/2)*131,w,h)
        move(b.bg,b,0,0,w,h);move(b.cap,b,3,0,w-6,h);move(b.accent,b,0,0,4,h)
        b.action:SetJustifyH(wide and "RIGHT" or "LEFT")
        if wide then
            move(b.rim,b,12,8,44,44);move(b.image,b,14,10,40,40)
            move(b.heading,b,68,4,271,24);move(b.top,b,347,5,140,22)
            move(b.action,b,495,6,271,21);move(b.note,b,68,29,514,22)
            move(b.n,b,593,28,173,20)
            b.progress(nil)
        else
            move(b.rim,b,15,13,47,47);move(b.image,b,17,15,43,43)
            move(b.heading,b,76,31,296,30);move(b.top,b,76,10,196,20)
            move(b.action,b,16,91,217,21);move(b.note,b,16,65,356,23)
            move(b.n,b,276,10,96,20)
            b.wideProgress(nil)
        end
    end
    function deck:update(c,rows,start)
        self.c=c
        local first=rows[start+1]
        local wide=first and first.home and c.homeWide==true or false
        if wide~=(self.wide or false) then
            for i,b in ipairs(self.cards) do arrange(b,i,wide) end
        end
        self.wide=wide
        for i,b in ipairs(self.cards) do
            local r=rows[start+i]
            b.record=r;show(b,r)
            if r then
                local tint=r.tint or jade
                color(b.bg,i==1 and "153947" or panel)
                color(b.accent,tint);color(b.rim,tint);paint(b.top,tint);paint(b.action,tint)
                ns.PaintIcon(b.image,r.icon or 133741)
                b.top:SetText(r.kind:upper());b.n:SetText(r.value or "")
                b.heading:SetText(r.name);b.note:SetText(r.note);b.action:SetText(r.caption.."  ›")
                local draw=wide and b.wideProgress or b.progress
                draw(r.progress,tint)
            end
        end
    end
    local p=at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    f.browse=p;p:Hide()
    box(p,0,0,446,386,deep);box(p,455,0,329,386,deep)
    p.storage={}
    for i,title in ipairs(K.areas) do
        local b=button(p,12+(i-1)*93,11,88,31,title,function()
            local view=K.view(p.c);view.area=i;view.selected=nil;u.first()
        end)
        p.storage[i]=b
    end
    p.order=button(p,307,11,126,31,"",function()
        local v=K.view(p.c)
        v.sort=v.sort%#K.orders+1;u.first()
    end)
    p.order:SetScript("OnEnter",function(self) u.tip(self,"Change sort","Name, quantity, item quality or original bag order.") end)
    p.order:SetScript("OnLeave",u.hideTip)
    p.header=label(p,14,353,419,27,12,ash)
    p.cells={}
    for i=1,35 do
        local b=button(p,13+(i-1)%7*60,54+math.floor((i-1)/7)*60,55,55,"",function(self,mouse)
            local r=self.record
            if not r then return end
            u.hideTip()
            if mouse=="RightButton" then ns.ItemMenu(p.c,r)
            else K.view(p.c).selected=r.id;u.draw() end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.rim=box(b,2,2,51,51,panel)
        b.image=icon(b,4,4,47)
        b.image:SetTexCoord(.07,.93,.07,.93)
        local shade=at(b:CreateTexture(nil,"ARTWORK",nil,2),b,4,33,47,18)
        shade:SetColorTexture(.01,.035,.06,.9)
        b.qty=label(b,5,33,43,18,12,ink,nil,"RIGHT")
        b.badge=label(b,6,3,21,18,12,gold)
        b:SetScript("OnEnter",function(self)
            local r=self.record
            if r then u.tip(self,r.name,r.kind.."   •   "..r.total.." in view\n"..r.extra.."\nClick to inspect. Right-click for actions.",r.link) end
        end)
        b:SetScript("OnLeave",u.hideTip)
        p.cells[i]=b
    end
    p.empty=label(p,14,120,415,48,14,ash,nil,"CENTER")
    p.none=label(p,465,135,307,55,14,ash,"Select a stack to inspect it.","CENTER")
    local details=at(CreateFrame("Frame",nil,p),p,455,0,329,386)
    p.details=details
    p.rail=box(details,0,0,329,3,jade)
    p.rim=box(details,14,15,53,53,jade)
    p.image=icon(details,16,17,49)
    p.title=label(details,78,10,239,25,15,ink)
    p.status=label(details,78,35,239,19,12,ash)
    p.code=label(details,78,54,239,17,11,gold)
    p.amount={}
    for i,name in ipairs({"BAGS","BANK","WORN"}) do
        local x=14+(i-1)*102
        box(details,x,84,96,56,panel)
        label(details,x+3,87,90,19,11,ash,name,"CENTER")
        p.amount[i]=label(details,x+3,106,90,29,17,ink,nil,"CENTER")
    end
    p.owners=label(details,15,146,299,21,12,jade)
    p.loc=label(details,15,169,299,20,12,ink)
    p.info=label(details,15,190,299,20,12,ash)
    box(details,15,220,298,1,"274658")
    p.buttons={}
    local function itemButton(i,fn)
        local b=button(details,14+(i-1)%2*154,232+math.floor((i-1)/2)*40,146,34,"",function()
            if p.selected then fn(p.c,p.selected) end
        end)
        p.buttons[i]=b
    end
    itemButton(1,K.inspect)
    itemButton(2,function(c,r) ns.ItemMenu(c,r) end)
    itemButton(3,function(c,r) ns.MarketOpen(c,r.id) end)
    itemButton(4,function(c,r) ns.Navigate(31);ns.FillInput(tostring(r.id)) end)
    itemButton(5,function(c,r) K.adjust(c,r,1);u.draw() end)
    itemButton(6,function() ns.Navigate(70,1) end)
    p.buttons[2].cap:SetText("Item actions");p.buttons[3].cap:SetText("Price history")
    p.buttons[4].cap:SetText("Find on alts");p.buttons[6].cap:SetText("Packing list")
    color(p.buttons[1].bg,"21594f");color(p.buttons[5].bg,"1c4250")
    p.time=label(details,15,353,303,24,11,ash)
    function p:update(c,rows,start,empty)
        self.c=c
        local v=K.view(c)
        for i,b in ipairs(self.storage) do color(b.bg,i==v.area and "1c4250" or panel);paint(b.cap,i==v.area and jade or ink) end
        self.order.cap:SetText(K.orders[v.sort].."  +")
        local selected=rows[start+1]
        for i=1,#self.cells do
            local r=rows[start+i]
            if r and r.id==v.selected then selected=r end
        end
        self.selected=selected
        self.empty:SetText(selected and "" or empty or "No stacks in this view.")
        show(details,selected);show(self.none,not selected)
        self.header:SetText(#rows.." distinct items   •   "..(J.free(c) or "?").." free bag slots   •   + marked")
        for i,b in ipairs(self.cells) do
            local r=rows[start+i];b.record=r;show(b,r)
            if r then
                color(b.bg,r==selected and ink or navy)
                color(b.rim,u.quality[r.quality] or "274658")
                ns.PaintIcon(b.image,r.icon,r.id,r.slot or nil);b.qty:SetText(r.total);b.badge:SetText(r.keep and "+" or "")
            end
        end
        if not selected then return end
        local a=selected
        local tint=u.quality[a.quality] or jade
        color(self.rail,tint);color(self.rim,tint)
        ns.PaintIcon(self.image,a.icon,a.id,a.slot or nil);self.title:SetText(a.name);paint(self.title,tint)
        self.status:SetText(a.kind.."   •   #"..a.id)
        self.code:SetText(a.variants and "Variants grouped by item ID" or a.stacks..(a.stacks==1 and " stack in view" or " stacks in view"))
        local q=G.inventory(c).quantities[a.id]
        for i,key in ipairs({"bags","bank","gear"}) do self.amount[i]:SetText(c[key] and q[key] or "?") end
        local count,chars=0,0
        for _,alt in pairs(ForeverAccountBookDB.characters) do
            local other=alt~=c and G.inventory(alt).quantities[a.id]
            if other and other.bank+other.bags>0 then count=count+other.bank+other.bags;chars=chars+1 end
        end
        self.owners:SetText(count.." seen in storage on "..chars..(chars==1 and " alt" or " alts"))
        self.loc:SetText(a.locations[1]..(a.locations[2] and "   •   "..a.locations[2] or ""))
        self.info:SetText(a.recipes and (a.recipes.." known recipe uses") or "Hover a stack for locations and variants.")
        self.buttons[1].cap:SetText(a.wearable and a.slot and "Compare" or "Craft routes")
        local target=K.item(c,a.id)
        self.buttons[5].cap:SetText(target and "Pack +1   ("..target.qty..")" or "Pack +1")
        self.time:SetText(K.names[K.index(c)].." list   •   Bank   "..when(c.bankAt))
    end
end
