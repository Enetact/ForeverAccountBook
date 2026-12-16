"""Run the Dashboard, compass and opacity controls against WoW-like slider events."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime


base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((base / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:IsVisible() return self:visible() end
function m:IsMouseOver() return self.over or false end
function m:GetTexture() return self.texture end
function m:SetTexCoord(...) self.uv={...} end
function m:SetVertexColor(...) self.vertex={...} end
function m:SetShadowColor(...) self.shadowColor={...} end
function m:SetShadowOffset(x,y) self.dx,self.dy=x,y end
function m:SetAlpha(n) self.alpha=n end
function m:GetFont() return "mock",self.size end
function m:SetFont(font,size,flags) self.size,self.flags=size,flags end
function m:GetUnboundedStringWidth() return self.testWidth end
function GameTooltip:SetOwner(owner) self.lines={};self.owner=owner end
function GameTooltip:AddLine(text) self.lines[#self.lines+1]=text end
function m:RegisterForClicks(...) self.clicks={...} end
function m:SetMinMaxValues(lo,hi) self.lo,self.hi=lo,hi end
function m:SetOrientation(orientation) self.orientation=orientation end
function m:SetThumbTexture(thumb) self.thumb=thumb end
function m:SetValueStep(n) self.step=n end
function m:SetObeyStepOnDrag(on) self.obey=on end
function m:SetValue(n)
    n=math.max(self.lo,math.min(self.hi,n))
    if self.value~=n then self.value=n;self:run("OnValueChanged",n,false) end
end
function IsMouseButtonDown() return pressed or false end
function InCombatLockdown() return combat or false end
function IsInInstance() return false,"none" end
function GetPlayerFacing() return facing end
facing=0;map=1444;x=.5;y=.5
C_Map={GetBestMapForUnit=function() return map end,
    GetPlayerMapPosition=function() return {x=x,y=y} end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function(id) return {mapID=id,name=id==1444 and "Feralas" or "Tanaris"} end}
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={schema=1,ui={},characters={}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,N=ns.Journey,ns.Nav
local c,o=J.player(),J.opts()
SlashCmdList.FOREVERACCOUNTBOOK("")
local w=ForeverAccountBookWindow
local function click(button,mouse)
    assert(button:visible())
    button:run("OnEnter");button:run("OnClick",mouse or "LeftButton");button:run("OnLeave")
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
assert(w.arrow.cap.txt=="Arrow on" and not c.fabPoint)
click(w.arrow);assert(w.arrow.cap.txt=="Arrow off" and not o.showCompass)
assert(N.set(c,{map=1444,x=70,y=50,label="East"}))
local dest=c.fabPoint
assert(not ForeverAccountBookCompass or not ForeverAccountBookCompass:visible())
click(w.opacity)
local p=ForeverAccountBookArrowSettings
local slider=p.slider
assert(p:visible() and p.anchor==w.opacity and slider.value==20 and not o.compassOpacity)
assert(slider.orientation=="HORIZONTAL" and slider.thumb and slider.lo==0 and slider.hi==100)
assert(slider.obey and slider.step==1 and p.percent.txt=="20%")
click(w.arrow)
local f=ForeverAccountBookCompass
assert(f:visible() and not p:visible() and f.cell==8 and c.fabPoint==dest)
assert(f.bg.alpha==.2 and f.face.alpha==.2 and f.rail.alpha==.2)
assert(f.shadow:visible() and f.shadow.uv[3]==f.arrow.uv[3] and f.shadow.vertex[1]==0)
assert(f.dial.w==64 and f.tip:visible() and f.tip.x==31 and f.tip.y==0)
assert(f.info.flags=="OUTLINE" and f.nameText.shadowColor[4]==1 and f.text.dy==-1)
assert(f.info.txt=="Turn right • 200 yd • Pin 70.0, 50.0" and f.text.txt=="Destination • Feralas")
local function tooltip()
    f:run("OnEnter")
    local lines=table.concat(GameTooltip.lines," / ")
    f:run("OnLeave")
    return lines
end
local tip=tooltip()
assert(tip:find("Destination • Feralas  70.0, 50.0",1,true))
assert(tip:find("You • Feralas  50.0, 50.0",1,true))
assert(tip:find("arrow points up") and tip:find("straight%-line"))
assert(f.clicks[2]=="RightButtonUp")
click(f,"RightButton")
assert(p:visible() and p.anchor==f and not c.guideWatch)
pressed=true;slider:run("OnMouseDown","LeftButton")
for i=100,0,-1 do
    slider:run("OnValueChanged",i,true)
    assert(f.bg.alpha==i/100 and f.face.alpha==i/100 and f.rail.alpha==i/100)
    assert(not f.alpha and not f.arrow.alpha and not f.nameText.alpha and not f.text.alpha and not f.info.alpha)
    assert(p.percent.txt==i.."%" and p.fill:IsShown()==(i>0))
    assert(o.compassOpacity==i and f:visible() and c.fabPoint==dest)
end
p:run("OnUpdate",3);assert(p:visible())
pressed=false;slider:run("OnMouseUp","LeftButton")
p.over=true;p:run("OnUpdate",2);assert(p:visible());p.over=false
p:run("OnUpdate",2);assert(not p:visible())
N.refresh();assert(f.bg.alpha==0 and f.arrow:visible())
click(w.arrow,"RightButton");assert(p.anchor==w.arrow and slider.value==0)
slider:run("OnMouseWheel",1);assert(o.compassOpacity==5 and f.bg.alpha==.05)
click(p.reset);assert(slider.value==20 and f.bg.alpha==.2)
slider:SetValue(100);assert(f.bg.alpha==1 and p.percent.txt=="100%")
click(w.opacity);assert(p.anchor==w.opacity and p:visible())
click(w.opacity);assert(not p:visible())
click(w.opacity);click(p.close);assert(not p:visible())
click(w.opacity);w:Hide();p:run("OnUpdate",.1);assert(not p:visible())
click(f,"RightButton")
combat=true;emit("PLAYER_REGEN_DISABLED")
assert(not p:visible() and not f:visible() and not N.arrowSettings(f))
combat=false;emit("PLAYER_REGEN_ENABLED");assert(f:visible() and f.bg.alpha==1)
local function expected(i)
    if i==0 then return "Straight ahead" end
    if i<=14 then return "Turn right" end
    if i<=17 then return "Turn around" end
    return "Turn left"
end
for i=0,31 do
    facing=((i-8)%32)*math.pi/16
    f:run("OnUpdate",.16)
    assert(f.cell==i and f.shadow:visible() and f.tip:visible() and f.arrow:visible())
    assert(f.info.txt:find(expected(i).." • 200 yd",1,true)==1)
    assert(math.abs(f.tip.x-31*math.sin(i*math.pi/16))<=.51)
    assert(math.abs(f.tip.y+31*math.cos(i*math.pi/16))<=.51)
end
o.stillCompass=true;N.refresh()
assert(f.letter:visible() and not f.tip:visible() and not f.shadow:visible())
assert(f.info.txt:find("Head east") and tooltip():find("map north"))
o.stillCompass=false;o.contrastCompass=true;o.compassOpacity="corrupt";N.refresh()
assert(f.cell==63 and f.tip:visible() and f.face.alpha==.2)
facing=nil;N.refresh()
assert(f.letter.txt=="E" and not f.arrow:visible() and not f.tip:visible() and not f.shadow:visible())
assert(f.info.txt:find("Head east") and not f.info.txt:find("Turn"))
-- Hold facing north, then point the destination in every direction. Check
-- reversed left and right when the same character turns to face south.
o.contrastCompass=false
for i=0,31 do
    local angle=i*math.pi/16
    dest.x=50+20*math.sin(angle);dest.y=50-20*math.cos(angle)
    facing=0;f:run("OnUpdate",.16)
    assert(f.cell==i and f.info.txt:find(expected(i).." • 200 yd",1,true)==1)
    facing=math.pi;f:run("OnUpdate",.16)
    local reverse=(i+16)%32
    assert(f.cell==reverse and f.info.txt:find(expected(reverse).." • 200 yd",1,true)==1)
end
dest.x=70;dest.y=50;facing=0
f.info.testWidth=310;N.refresh()
assert(f.info.txt=="Turn right • 200 yd" and tooltip():find("70.0, 50.0",1,true))
f.info.testWidth=nil
map=1446;N.refresh()
assert(f.info.txt=="Review travel • Go to Feralas" and not f.arrow:visible())
assert(tooltip():find("resumes on that map"))
map=1444
local old=ns.LevelRoute
local step={title="Rescue",p=dest,id=101,goal=101}
local plan={steps={step}}
ns.LevelRoute=setmetatable({current=function() return plan end,owns=function() return true end},{__index=old})
for _,spec in ipairs({
    {"Objective","Find objective","Search here","Q"}, {"Turn in","Turn in quest","Hand in","?"},
    {"Pick up","Pick up quest","Talk to giver","!"},{"Entrance","Go to dungeon entrance","Check entrance","D"},
    {"Patrol","Look for nodes","Look around","P"}
}) do
    step.stage=spec[1];x=.5;N.refresh()
    assert(f.nameText.txt=="Stop 1 • Rescue" and f.text.txt==spec[2] and f.badge.symbol.txt==spec[4])
    x=.695;N.refresh()
    assert(f.info.txt:find("Arrived • "..spec[3],1,true)==1 and not f.arrow:visible())
    assert(c.fabPoint==dest and plan.steps[1]==step and tooltip():find("near the pin"))
end
step.stage="Objective";step.goal=103;step.progress="3/7";x=.5
step.q={objectives={{name="Unrelated",map=1444,x=90,y=50},{name="Orbs",map=1444,x=70,y=50}}}
N.refresh()
assert(f.text.txt=="Chain • Find Orbs • 3/7" and f.badge.link:visible())
step.q.objectives[2].x=69;N.refresh()
assert(f.text.txt=="Chain • Find objective • 3/7")
ns.LevelRoute=old
click(f,"RightButton");N.clear(c);assert(not p:visible() and not f:visible())
assert(#ns.issues==0)
""")
print("Arrow controls passed • 32 bearings, travel, tasks, arrival, opacity, toggles, combat and focus")
