-- Shared seven-card pool. The map, branch chart and compact display have
-- separate, lazy frames. Off-screen cards release their callbacks on reuse.
local _,ns=...
local mint,gold,blue,violet,red,ink,dim="6ee0c6","f0c989","91cafe","d8b2ff","ff9382","ecf4f7","a8bfcb"
local function make(u,f,narrow)
    local width=narrow and 478 or 784
    local pool=u.at(CreateFrame("Frame",nil,f),f,222,230,784,386)
    pool.cards={}
    pool.empty=u.label(pool,12,140,width-24,62,14,dim,nil,"CENTER")
    pool.empty:SetWordWrap(true)
    if narrow then
        u.box(pool,488,0,296,382,"0d202d")
        u.label(pool,508,10,256,22,12,mint,"MINI DASHBOARD   /   PREVIEW")
        pool.preview=ns.MiniDash.preview(u,pool)
        pool.preview:SetPoint("TOPLEFT",pool,"TOPLEFT",507,-47)
        u.label(pool,508,323,258,22,12,ink,"Drag the live header to reposition.")
        u.label(pool,508,345,258,22,12,dim,"Close AccountBook to see it in play.")
    end
    local function hover(self)
        local r=self.record
        if not r then return end
        local detail=tostring(r.kind or "").."   •   "..tostring(r.value or "")
        local note=tostring(r.note or "")
        local extra=tostring(r.extra or "")
        if note~="" and not extra:find(note,1,true) then detail=detail.."\n"..note end
        if extra~="" then detail=detail.."\n"..extra end
        u.tip(self,r.name,detail,type(r.link)=="string" and r.link or nil)
    end
    for i=1,7 do
        local b=u.button(pool,0,(i-1)*55,width,52,"",function(self,mouse)
            local r=self.record
            if r and r.action then
                if u.modified(r,mouse) then return end
                ns.Planner.message=nil;u.hideTip();r.action(mouse);u.draw()
            end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnEnter",hover);b:SetScript("OnLeave",u.hideTip)
        u.color(b.bg,i%2==1 and "122a39" or "102433")
        b.rail=u.box(b,0,0,4,52,mint)
        b.iconBack=u.box(b,13,7,38,38,mint)
        b.art=u.icon(b,15,9,34)
        local span=narrow and 294 or 526
        b.title=u.label(b,64,2,span,24,14,ink)
        b.note=u.label(b,64,23,span,22,12,dim)
        b.kind=u.label(b,596,4,172,19,12,dim,nil,"RIGHT")
        b.value=u.label(b,narrow and 362 or 596,22,narrow and 102 or 172,23,14,ink,nil,"RIGHT")
        if narrow then b.kind:Hide();b.value:ClearAllPoints();u.at(b.value,b,362,12,102,28) end
        b.meter=u.bar(b,64,46,span,3)
        b.left=u.bar(b,64,43,span,3)
        b.right=u.bar(b,64,48,span,3)
        b.track=u.box(b,64,46,span,3,"284252","BORDER")
        b.mid=u.box(b,63+span/2,43,2,8,dim,"ARTWORK")
        b.delta=u.box(b,64,46,1,3,mint,"ARTWORK")
        b.delta:ClearAllPoints()
        b.checks={}
        for k=1,10 do b.checks[k]=u.box(b,64+(k-1)*21,46,18,3,mint) end
        pool.cards[i]=b
    end
    function pool:update(c,t,m,rows,offset,empty)
        if self.preview then self.preview:update(c) end
        u.visible(self.empty,#rows==0);self.empty:SetText(empty or "")
        local over=not ns.checking and GameTooltip:IsShown() and ns.Gear.read(GameTooltip.GetOwner,GameTooltip)
        for i,b in ipairs(self.cards) do
            local r=rows[offset+i]
            b.record=r;u.visible(b,r)
            if r then
                local tint=r.accent or (r.gain and r.gain>0 and mint) or blue
                u.color(b.rail,tint);u.color(b.iconBack,tint)
                -- Rewards can refer to a quest and its item on the same row.
                local item=r.upgrade or r.raw
                ns.PaintIcon(b.art,r.icon or ns.PageIcon(t),item and item.id or r.id,item and item.slot or r.slot)
                local prefix=r.step and string.format("%02d   ",r.step) or ""
                b.title:SetText(prefix..(r.name or ""));b.note:SetText(r.note or "")
                b.kind:SetText(r.kind or "");b.value:SetText(r.value or "");u.paint(b.value,tint)
                local pair=r.leftRatio~=nil or r.rightRatio~=nil
                local signed=type(r.signedRatio)=="number"
                local segments=t==124 and m==2 and type(r.progress)=="number"
                b.meter(not pair and not signed and not segments and r.progress or nil,tint)
                b.left(pair and (r.leftRatio or 0) or nil,blue)
                b.right(pair and (r.rightRatio or 0) or nil,violet)
                u.visible(b.track,signed);u.visible(b.mid,signed);u.visible(b.delta,signed and r.signedRatio~=0)
                if signed then
                    local length=math.max(1,math.min(1,math.abs(r.signedRatio))*263)
                    b.delta:ClearAllPoints()
                    u.at(b.delta,b,327-(r.signedRatio<0 and length or 0),46,length,3)
                    u.color(b.delta,r.signedRatio<0 and red or mint)
                end
                for j,v in ipairs(b.checks) do
                    u.visible(v,segments)
                    if segments then u.color(v,j<=math.floor(r.progress*10+.5) and tint or "284252") end
                end
                if b==over then hover(b) end
            elseif over==b then u.hideTip() end
        end
    end
    return pool
end
function ns.CoachViews(f,u)
    ns.QuestLens.attach(f,u)
    local side=u.at(CreateFrame("Frame",nil,f),f,10,500,184,92)
    f.coachLinks=side
    u.box(side,0,0,184,92,"091521")
    side.level=u.label(side,10,3,164,21,12,mint)
    side.build=u.label(side,10,23,164,20,12,ink)
    side.progress=u.bar(side,10,45,164,3)
    side.mini=u.button(side,6,55,172,31,"",function(_,mouse)
        local c=ns.SelectedCharacter()
        if mouse=="RightButton" and c==ns.Journey.player() then ns.MiniDash.toggle(c) else ns.Navigate(126,1) end
    end)
    side.mini:RegisterForClicks("LeftButtonUp","RightButtonUp")
    side.mini:SetScript("OnEnter",function(self) u.tip(self,"Mini dashboard","Open the editor. Right-click to toggle for the current player.") end)
    side.mini:SetScript("OnLeave",u.hideTip)
    function f:updateCoach(c,t,m,rows,offset,empty,context,page,pages,query)
        local active=t>=119 and c
        u.visible(side,active)
        if active then
            local xp=ns.FieldBar.info(c,"xp")
            local p,auto=ns.Gear.upgradeProfile(c)
            side.level:SetText((c.level or 0)>=60 and "Level 60   •   Endgame" or "Level "..(c.level or "?").."   •   "..xp.value)
            side.build:SetText(p and ((auto and (c==ns.Journey.player() and "Active" or "Saved") or "Plan").."   •   "..p.name) or "Talents unavailable")
            side.progress(xp.progress,mint)
            side.mini.cap:SetText("Mini display   •   "..(c.miniOn and "On" or "Off"))
            u.paint(side.mini.cap,c.miniOn and mint or gold)
        end
        local custom=ns.QuestLens.draw(f,c,t,m,rows,page,pages,query,context and context.data)
        local key=t==126 and m==1 and "miniEditor" or "coachList"
        for _,name in ipairs({"coachList","miniEditor"}) do
            if f[name] and (not active or custom or key~=name) then f[name]:Hide() end
        end
        if not active or custom then return end
        self[key]=self[key] or make(u,self,key=="miniEditor")
        self[key]:Show();self[key]:update(c,t,m,rows,offset,empty)
    end
end
