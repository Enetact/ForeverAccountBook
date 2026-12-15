-- Uses an actual PlayerModel only for the logged-in unit. Alts have their own saved gear.
local _,ns=...
local G,P=ns.Gear,ns.Planner
local relicClass={DRUID=true,PALADIN=true,SHAMAN=true}
local function stateColor(r)
    if r.state=="Equipped" then return "6ee0c6" end
    if r.owned then return "f0c989" end
    return "42566a"
end
function ns.NewDoll(parent,ui)
    local at,box,icon,label,button,bar=ui.at,ui.box,ui.icon,ui.label,ui.button,ui.bar
    local ink,jade,gold,ash="ecf4f7","6ee0c6","f0c989","9fb9c7"
    local f=at(CreateFrame("Frame",nil,parent),parent,222,230,784,386)
    box(f,0,0,784,386,"0d1e2c")
    box(f,240,0,304,318,"0a1926")
    f.plan=label(f,246,3,292,22,14,gold,"","CENTER")
    f.status=label(f,245,25,294,18,12,ash,"","CENTER")
    f.bar=bar(f,252,47,280,3)
    f.fallback=at(CreateFrame("Frame",nil,f),f,246,54,292,200)
    if ns.Art then f.sky=at(f.fallback:CreateTexture(nil,"BACKGROUND"),f.fallback,0,35,292,73) end
    f.portrait=icon(f.fallback,82,7,128,ui.mark)
    f.caption=label(f.fallback,0,141,292,24,13,ash,"","CENTER")
    local function rotate(dir)
        if f.model and f.model.SetFacing then
            f.facing=(f.facing or 0)+dir
            pcall(f.model.SetFacing,f.model,f.facing)
        end
    end
    f.left=button(f,250,204,32,30,"<",function() rotate(-.45) end)
    f.right=button(f,502,204,32,30,">",function() rotate(.45) end)
    local function setModel(live,c)
        local can=live and not G.read(InCombatLockdown)
        if can and not f.tried then
            f.tried=true
            local ok,m=ns.Trap("Player model",CreateFrame,"PlayerModel",nil,f)
            if ok and m and m.SetUnit then
                f.model=at(m,f,286,54,212,195)
                m:EnableMouse(false)
            end
        end
        local m=f.model
        if m and can and (not f.ready or f.modelChar~=c) then
            local ok,result=ns.Trap("Player model unit",m.SetUnit,m,"player")
            f.ready=ok and result~=false
            ns.modelStatus=f.ready and "Game accepted the active unit." or "Using class portrait fallback."
            f.modelChar=c
            if f.ready then
                if m.SetPortraitZoom then pcall(m.SetPortraitZoom,m,0) end
                f.facing=0;rotate(0)
            end
        end
        local shown=can and f.ready and m
        if m then ui.visible(m,shown) end
        ui.visible(f.left,shown);ui.visible(f.right,shown)
        ui.visible(f.fallback,not shown)
        if not shown then
            local tc=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[c.class]
            if f.sky then
                ns.Art.banner(f.sky);ns.Art.hero(f.portrait,c)
            elseif tc then
                f.portrait:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes")
                f.portrait:SetTexCoord(tc[1],tc[2],tc[3],tc[4])
            else
                f.portrait:SetTexture(ui.mark);f.portrait:SetTexCoord(0,1,0,1)
            end
            f.caption:SetText((c.class or "").."    •    "..(live and "Equipment" or "Saved equipment"))
        end
    end
    f.cells={}
    for i,slot in ipairs(G.slots) do
        local wide=i<=14
        local x=i<=7 and 0 or (i<=14 and 548 or 244+(i-15)*100)
        local y=wide and ((i-1)%7)*46 or 254
        local w=wide and 236 or 96
        local b=button(f,x,y,w,wide and 43 or 65,"",function(self,mouse)
            if ns.RaidNight and f.char==ns.Journey.player() and G.read(IsAltKeyDown) and self.r.worn then
                return ns.RaidNight.itemStory(f.char,ns.RaidNight.active(f.char),self.r.worn.id)
            end
            P.slot=self.slot
            if IsShiftKeyDown and IsShiftKeyDown() then return ns.Insights.find(f.char,self.slot) end
            if mouse=="RightButton" and self.r.target then P.pin(f.char,self.r.target) end
            ui.redraw()
        end)
        b.slot=slot
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.edge=box(b,0,0,3,wide and 43 or 65,"42566a")
        b.art=icon(b,wide and 7 or 31,4,35)
        b.art:SetTexCoord(.06,.94,.06,.94)
        b.where=label(b,wide and 49 or 6,wide and 1 or 41,wide and 174 or 84,19,11,ash,G.labels[slot],wide and "LEFT" or "CENTER")
        b.name=label(b,49,19,179,21,13,ink)
        if not wide then b.name:Hide() end
        b:SetScript("OnEnter",function(self)
            local r=self.r
            if not r then return end
            local v=self.view
            local pick=self.best
            local body="Equipped    "..G.title(r.worn).."\nTarget    "..G.title(r.target)
            if r.target then body=body.."  •  "..r.state.."\n"..G.source(r.target).."\n"..G.delta(r.worn,r.target) end
            if pick then body=body.."\nSuggested  •  "..pick.name.."  ("..G.formatGain(pick.gain)..")" end
            body=body.."\nShift-click for all sources in this slot."
            if ns.RaidNight and f.char==ns.Journey.player() and r.worn then
                body=body.."\nAlt-click for personal raid memories of this item."
            end
            ui.tip(self,G.labels[self.slot],body,v and (v.link or "item:"..v.id))
        end)
        b:SetScript("OnLeave",ui.hideTip)
        f.cells[slot]=b
    end
    box(f,0,323,784,1,"274658")
    f.detail=label(f,10,327,764,19,13,gold)
    f.note=label(f,10,347,764,18,12,ink)
    f.delta=label(f,10,366,764,18,12,ash)
    function f:update(c,live)
        self.char=c
        local p=G.plan(c)
        local m=G.compare(c,p)
        local best=ns.Insights and ns.Insights.best(c) or {}
        setModel(live,c)
        self.plan:SetText("Plan  •  "..p.name.."  /  "..p.phase)
        self.status:SetText("Targets    "..m.equipped.." equipped    •    "..m.owned.." of "..m.total.." owned")
        self.bar(m.total>0 and m.owned/m.total or 0,jade)
        for slot,b in pairs(self.cells) do
            local r=m.slots[slot]
            local v=r.worn
            if P.mode==2 or (P.mode==3 and r.target) then v=r.target end
            b.r=r;b.view=v;b.best=best[slot]
            local showGain=P.mode==1 and b.best
            ui.color(b.bg,slot==P.slot and "205061" or "122a39")
            ui.color(b.edge,showGain and jade or stateColor(r))
            ns.PaintIcon(b.art,v and (v.icon or G.icon(v.id)) or "Interface\\Buttons\\UI-EmptySlot",v and v.id,v and slot)
            b.name:SetText(v and G.title(v) or (P.mode==2 and "No target" or (c.gear and "Empty" or "Unseen")))
            ui.paint(b.name,v and (ui.quality[v.quality] or ink) or ash)
            -- Ownership describes the plan target, never the item in the Worn view.
            local title=G.labels[slot]
            if slot==18 then title=relicClass[c.class] and "Relic" or "Ranged" end
            if slot<16 then
                if showGain then title=title.."   "..G.formatGain(b.best.gain)
                elseif P.mode~=1 and r.state then title=title.."   •   "..r.state end
            end
            b.where:SetText(title)
            ui.paint(b.where,showGain and jade or ash)
            if P.mode==3 and slot<16 and r.target and r.state~="Equipped" then
                b.name:SetText(">  "..G.title(r.target));ui.paint(b.name,gold)
            end
        end
        local r=m.slots[P.slot] or m.slots[1]
        f.detail:SetText(G.labels[r.slot].."    •    "..G.title(r.worn).. "    to    "..G.title(r.target))
        f.note:SetText(r.target and G.source(r.target) or "Choose a profile or edit a custom set.")
        f.delta:SetText(G.delta(r.worn,r.target,true))
    end
    return f
end

