-- Original pixel art. The gallery controls portraits, scenery and item icons.
-- This module does not read SavedVariables until login and never sends a message.
local _,ns=...
local J,G,B=ns.Journey,ns.Gear,ns.Toolkit
local A={}
ns.Art=A
local path="Interface\\AddOns\\ForeverAccountBook\\Realms"
local realms={"Highkeep","Wispwood","Starfall","Ember Crag"}
local skies={1,3,2,4,1,2,3,4}
local ui,card,gallery,selected
local function index(n,limit)
    if type(n)=="number" and n>=1 and n<=limit and n%1==0 then return n end
end
function A.palette(i)
    local n=index(i,8) or index(J.opts().theme,8) or B.defaultTheme
    local name,base,panel,light,accent=B.swatch(n)
    return {name=name,index=n,base=base,panel=panel,light=light,accent=accent}
end
local function tint(t,h,a)
    t:SetColorTexture(tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255,a or 1)
end
function A.paint(t,k,a) tint(t,A.palette()[k],a) end
function A.scene()
    return index(J.opts().landscape,4) or skies[index(J.opts().theme,8) or B.defaultTheme]
end
function A.banner(t,i)
    local row=(index(i,4) or A.scene())-1
    local ok,res=pcall(t.SetTexture,t,path,"CLAMP","CLAMP","NEAREST")
    if not ok or res==false then t:SetTexture(path) end
    t:SetTexCoord(.5/256,255.5/256,(row*64+.5)/256,(row*64+63.5)/256)
end
function A.hero(t,c) ns.Heroes.draw(t,c or {}) end
local function live(t,c)
    if c==J.player() and SetPortraitTexture and not G.read(InCombatLockdown) then
        local ok,result=pcall(SetPortraitTexture,t,"player")
        if ok and not (issecretvalue and issecretvalue(result)) and result~=false then return true end
    end
    return false
end
local function caption(c)
    return "Lv "..tostring(c.level or "?").."   •   "..(c.race or "").."   "..(c.class or "Adventurer")
end
local function sprite(p,x,y,w,h,layer,sub)
    return ui.at(p:CreateTexture(nil,layer or "ARTWORK",nil,sub or 0),p,x,y,w,h)
end
-- Four summary tiles use adjacent crops so their scenery reads as one horizon.
function A.decorate(f,tile,x,i)
    tile.view=sprite(f,x,77,190,84,"BACKGROUND",1)
    tile.scrim=sprite(f,x,77,190,84,"BACKGROUND",2)
    local edge=sprite(f,x,77,28,2,"BACKGROUND",3)
    tile.edge=edge
    tile.left=(i-1)*198/784
    tile.right=tile.left+190/784
end
function A.panorama(f)
    local p=index(J.opts().theme,8) or B.defaultTheme
    local n=A.scene()
    local contrast=J.setting("contrast",false)
    if f.paletteID==p and f.realmID==n and f.highContrast==contrast then return end
    f.paletteID,f.realmID,f.highContrast=p,n,contrast
    local sw=A.palette(p)
    for i,k in ipairs(f.cards) do
        A.banner(k.view,n)
        local y=(n-1)*64
        k.view:SetTexCoord(math.max(.5/256,k.left),math.min(255.5/256,k.right),(y+18)/256,(y+46)/256)
        tint(k.scrim,sw.base,contrast and 1 or .80)
        tint(k.edge,i==1 and sw.accent or sw.light)
    end
end
local function art(p,x,y,w)
    local h=w/4
    p.sky=sprite(p,x,y,w,h)
    p.hero=sprite(p,x+6,y,h,h,"ARTWORK",2)
    p.live=sprite(p,x+6,y,h,h,"ARTWORK",3)
end
local function draw(p,c)
    A.banner(p.sky)
    A.hero(p.hero,c)
    local native=J.setting("livePortrait",false) and live(p.live,c)
    p.live:SetShown(native);p.hero:SetShown(not native)
    p.player:SetText(c.name or "Adventurer")
    p.class:SetText(caption(c))
end
local function scale(f,w,h)
    local zoom=J.setting("scale",1)
    if type(zoom)~="number" or zoom~=zoom then zoom=1 end
    f:SetScale(math.max(.1,math.min(1.4,math.max(.65,zoom),(UIParent:GetWidth()-20)/w,(UIParent:GetHeight()-24)/h)))
end
function A.install(helpers) ui=helpers end
-- The entire crest is one button. The nameplate retains its original character picker.
function A.crest(parent)
    local b=ui.at(CreateFrame("Button",nil,parent),parent,2,3,200,50)
    b.sky=sprite(b,0,0,200,50)
    local shade=sprite(b,0,0,200,50,"ARTWORK",1)
    shade:SetColorTexture(.012,.025,.06,.56)
    b.hero=sprite(b,4,0,50,50,"ARTWORK",2)
    b.live=sprite(b,4,0,50,50,"ARTWORK",3)
    ui.label(b,60,3,138,20,13,"f0c989","Forever")
    ui.label(b,60,21,138,24,17,"ecf4f7","AccountBook")
    b:SetScript("OnEnter",function(self) ui.tip(self,"Hero gallery","Choose your colors, portrait and login scene.") end)
    b:SetScript("OnLeave",ui.hideTip)
    b:SetScript("OnClick",ns.Guard("Hero gallery",function() A.open(b.owner) end))
    return b
end
function A.updateCrest(b,c)
    local n=ns.Heroes.index(c)
    local i=A.scene()
    local native=J.setting("livePortrait",false) and c==J.player()
    if b.owner==c and b.variant==n and b.scene==i and b.native==native then return end
    b.owner,b.variant,b.scene,b.native=c,n,i,native
    A.banner(b.sky,i);A.hero(b.hero,c)
    local show=native and live(b.live,c)
    b.live:SetShown(show);b.hero:SetShown(not show)
end
local function blocked()
    return G.read(InCombatLockdown) or G.read(IsEncounterInProgress) or G.read(InCinematic)
        or (C_Cinematic and G.read(C_Cinematic.IsInCinematic))
end
local function makeCard()
    local f=CreateFrame("Frame","ForeverAccountBookWelcome",UIParent)
    f:Hide();f:SetSize(392,138);f:SetFrameStrata("MEDIUM");f:EnableMouse(false)
    f:SetPoint("TOP",UIParent,"TOP",0,-58)
    ui.box(f,0,0,392,138,"f0c989")
    f.inset=ui.box(f,1,1,390,136,"091521","BORDER")
    art(f,4,4,384)
    f.player=ui.label(f,11,102,172,30,15,"ecf4f7")
    f.class=ui.label(f,182,102,199,30,12,"6ee0c6",nil,"RIGHT")
    f.age=ui.box(f,4,133,384,2,"6ee0c6","ARTWORK")
    f:SetScript("OnHide",function(self)
        self:SetScript("OnUpdate",nil)
        self.who=nil
        if self.SetAlpha then self:SetAlpha(1) end
    end)
    return f
end
function A.dismiss()
    if card then card:Hide() end
end
local function welcome(c)
    if not ui or not c or blocked() or (gallery and gallery:IsShown()) or
        (ForeverAccountBookWindow and ForeverAccountBookWindow:IsShown()) then return end
    card=card or makeCard()
    local f=card
    draw(f,c);scale(f,392,254)
    f.elapsed=0;f.who=c;f.age:SetWidth(384)
    f:SetScript("OnUpdate",function(self,dt)
        self.elapsed=self.elapsed+dt
        local left=6-self.elapsed
        if left<=0 or self.who~=J.player() or blocked() then self:Hide();return end
        self.age:SetWidth(math.max(1,384*left/6))
        if left<.5 and self.SetAlpha then self:SetAlpha(left*2) end
    end)
    f:Show()
end
local function create()
    local f=CreateFrame("Frame","ForeverAccountBookGallery",UIParent)
    f:Hide();f:SetSize(528,476);f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true)
    f:SetPoint("CENTER",UIParent,"CENTER",0,0);f:EnableMouse(true)
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverAccountBookGallery") end
    f:SetScript("OnHide",function() selected=nil end)
    local box,label,button=ui.box,ui.label,ui.button
    box(f,0,0,528,476,"f0c989")
    f.inset=box(f,2,2,524,472,"091521","BORDER")
    label(f,14,6,200,28,17,"ecf4f7","Hero gallery")
    f.summary=label(f,215,6,264,28,12,"f0c989",nil,"RIGHT")
    f.close=button(f,489,7,30,25,"X",function() f:Hide() end)
    art(f,8,38,512)
    box(f,8,167,512,40,"0d1e2c","ARTWORK")
    f.player=label(f,18,169,228,35,17,"ecf4f7")
    f.class=label(f,247,169,260,35,13,"6ee0c6",nil,"RIGHT")
    f.skies={};f.swatches={}
    for i,name in ipairs(realms) do
        local b=button(f,10+128*(i-1),216,124,59,"",function()
            local o=J.opts()
            o.landscape=o.landscape~=i and i or nil
            A.apply()
        end)
        local img=sprite(b,2,2,120,30);A.banner(img,i)
        b.title=label(b,0,32,124,24,12,"ecf4f7",name,"CENTER")
        b.line=box(b,0,57,124,2,"f0c989","BORDER")
        b:SetScript("OnEnter",function(self) ui.tip(self,name,"Pin this landscape across themes. Click it again to follow the theme.") end)
        b:SetScript("OnLeave",ui.hideTip)
        f.skies[i]=b
    end
    for i=1,8 do
        local p=A.palette(i)
        local x,y=10+128*((i-1)%4),285+math.floor((i-1)/4)*36
        local b=button(f,x,y,124,32,"",function() J.opts().theme=i;A.apply() end)
        tint(sprite(b,0,0,124,30,"BACKGROUND",1),p.panel)
        tint(sprite(b,7,8,7,14),p.light);tint(sprite(b,14,8,7,14),p.accent)
        b.title=label(b,26,0,96,30,12,"ecf4f7",p.name)
        b.line=box(b,0,30,124,2,"6ee0c6","BORDER")
        f.swatches[i]=b
    end
    f.login=button(f,10,365,124,32,"",function() J.opts().loginArt=not J.setting("loginArt",true);A.refresh() end)
    f.mode=button(f,138,365,124,32,"",function() J.opts().livePortrait=not J.setting("livePortrait",false);A.apply() end)
    f.preview=button(f,266,365,124,32,"Preview login",function()
        f:Hide()
        if ForeverAccountBookWindow then ForeverAccountBookWindow:Hide() end
        welcome(J.player())
    end)
    f.doll=button(f,394,365,124,32,"Equipment",function()
        local who=selected
        f:Hide()
        for key,c in pairs(ForeverAccountBookDB.characters) do
            if c==who then ns.VisitCharacter(key,14,1);return end
        end
    end)
    f.icons=button(f,10,406,124,32,"",function()
        ns.SetPixelIcons(not J.setting("pixelIcons",true))
    end)
    f.icons:SetScript("OnEnter",function(self)
        ui.tip(self,"Item and menu icons","Switch between pixel art and WoW icons across AccountBook. Tooltips use the real items.")
    end)
    f.icons:SetScript("OnLeave",ui.hideTip)
    label(f,145,406,155,32,13,"f0c989","Bags, gear and menus")
    f.samples={}
    local examples={[2]=3928,[3]=6149,[4]=8838}
    for i,id in ipairs({133633,134400,134400,134400,132637,133784}) do
        local item=examples[i]
        local texture=sprite(f,302+(i-1)*37,406,32,32)
        ns.PaintIcon(texture,item and G.icon(item) or id,item)
        f.samples[i]=texture
    end
    f.tip=label(f,10,443,508,26,12,"9fb9c7",nil,"CENTER")
    return f
end
function A.refresh()
    local f=gallery
    if not f or not f:IsShown() or not selected then return end
    scale(f,528,476);draw(f,selected)
    f.icons.cap:SetText(J.setting("pixelIcons",true) and "Pixel icons" or "WoW icons")
    local p=A.palette()
    local num=A.scene()
    f.summary:SetText(p.name.."    /    "..realms[num]..(index(J.opts().landscape,4) and "  •  Pinned" or "  •  Auto"))
    for i,b in ipairs(f.skies) do b.line:SetShown(i==num) end
    for i,b in ipairs(f.swatches) do b.line:SetShown(i==p.index) end
    f.login.cap:SetText(J.setting("loginArt",true) and "Login card on" or "Login card off")
    f.mode.cap:SetText(J.setting("livePortrait",false) and "Live portrait" or "Pixel portrait")
    f.tip:SetText(J.setting("livePortrait",false) and not f.live:IsShown() and
        "Live faces require the current character and portrait API. Showing pixel art." or
        "Colors apply to your account. Click a pinned landscape again for automatic skies.")
end
function A.apply()
    ns.ApplyOptions()
end
function A.open(c)
    if not ui or blocked() or not (c or J.player()) then return end
    A.dismiss()
    gallery=gallery or create()
    selected=c or J.player()
    gallery:Show();A.refresh()
end
local watch=CreateFrame("Frame")
local pending=false
for _,e in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT",
    "PLAYER_REGEN_DISABLED","CINEMATIC_START","PLAY_MOVIE","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED","UNIT_PORTRAIT_UPDATE"}) do
    pcall(watch.RegisterEvent,watch,e)
end
watch:SetScript("OnEvent",ns.Guard("Hero gallery",function(_,event,arg,reload)
    if event=="PLAYER_LOGIN" then pending=true
    elseif event=="PLAYER_ENTERING_WORLD" then
        if not pending then return end
        pending=false
        if reload~=true and arg~=false and J.setting("loginArt",true) then welcome(J.player()) end
    elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
        if card and card:IsShown() then scale(card,392,254) end
        A.refresh()
    elseif event=="UNIT_PORTRAIT_UPDATE" then
        if arg~="player" or not J.setting("livePortrait",false) then return end
        local b=ForeverAccountBookWindow and ForeverAccountBookWindow.crest
        if b and b.owner==J.player() then b.variant=nil;A.updateCrest(b,b.owner) end
        if card and card:IsShown() and card.who==J.player() then draw(card,card.who) end
        A.refresh()
    else
        pending=false
        A.dismiss()
        if gallery then gallery:Hide() end
    end
end))
