-- These are illustrated avatars. Never inspect another unit or query the player
-- while drawing an alt. See tools/hero_art.py for the source and atlas order.
local _,ns=...
local H={path="Interface\\AddOns\\ForeverAccountBook\\Heroes",size=64}
ns.Heroes=H
local classes={WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,SHAMAN=6,MAGE=7,WARLOCK=8,DRUID=9}
local races={HUMAN=0,DWARF=1,NIGHTELF=2,GNOME=3,ORC=4,SCOURGE=5,UNDEAD=5,TAUREN=6,
    TROLL=7,BLOODELF=8,DRAENEI=9}
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end
local function token(v)
    if readable(v) and type(v)=="string" and #v<=40 then return (v:upper():gsub("[ _%-]","")) end
end
local function dominant(t)
    if not readable(t) or type(t)~="table" then return end
    local p,i=t.points,t.tree
    if not readable(p) or type(p)~="table" or not readable(i) or (i~=2 and i~=3) then return end
    for k=1,3 do
        if not readable(p[k]) or type(p[k])~="number" or p[k]<0 or p[k]~=math.floor(p[k]) then return end
    end
    if p[i]>0 and p[i]>p[1] and p[i]>p[5-i] then return i end
end
function H.index(c)
    if not readable(c) or type(c)~="table" then return 0 end
    local job=classes[token(c.class)] or 0
    local race=races[token(c.raceToken)] or races[token(c.race)] or 0
    if job==5 and dominant(c.talents)==3 then job=10
    elseif job==7 and dominant(c.talents)==2 then job=11 end
    local variant=readable(c.sex) and c.sex==3 and 1 or 0
    return 20*job+2*race+variant
end
function H.draw(texture,c)
    if not texture or not texture.SetTexture or not texture.SetTexCoord then return false end
    local i=H.index(c)
    local x,y=i%16*64,math.floor(i/16)*64
    -- Leave the transparent outer half-pixel inside the cell on filtered clients.
    local ok,result=pcall(texture.SetTexture,texture,H.path,"CLAMP","CLAMP","NEAREST")
    if not ok or result==false then texture:SetTexture(H.path) end
    texture:SetTexCoord((x+.5)/1024,(x+63.5)/1024,(y+.5)/1024,(y+63.5)/1024)
    return true
end
