-- Pixel artwork only changes the texture on our own UI widgets. Item records,
-- game tooltips, item links, native maps and portraits keep their original data.
local _,ns=...
local J,D=ns.Journey,ns.IconData
local path="Interface\\AddOns\\ForeverAccountBook\\Icons"
local bound=setmetatable({},{__mode="k"})
local unpack=unpack or table.unpack
local function enabled() return J.setting("pixelIcons",true)~=false end
local function cell(file,item,slot,kind)
    if kind==false or not D then return end
    if kind and D.kinds[kind] then return D.kinds[kind] end
    if item or slot then
        local i=D.items[item]
        if i then return i end
        local key=ns.IconKind(item,slot)
        if key=="quest" then return D.quest[item%24] end
        -- Leave unfamiliar items identifiable by their original icon.
        return D.kinds[key] or D.files[file]
    end
    return D.files[file]
end
local function restore(t,s)
    t:SetTexture(s.file)
    if t.SetTexCoord then
        if s.original then t:SetTexCoord(unpack(s.original)) else t:SetTexCoord(0,1,0,1) end
    end
    s.pixel=nil
end
local function draw(t,s,on)
    local index=on and s.index
    if not index or not t.SetTexCoord then restore(t,s);return end
    if not s.pixel then
        local ok,accepted=pcall(t.SetTexture,t,path,"CLAMP","CLAMP","NEAREST")
        if not ok then ok,accepted=pcall(t.SetTexture,t,path) end
        if not ok or accepted==false then restore(t,s);return end
        s.pixel=true
    end
    -- 13 pixels within each 16-pixel cell, sampled inside the gutter.
    local x,y=index%16*16+1,math.floor(index/16)*16+1
    t:SetTexCoord((x+.5)/256,(x+12.5)/256,(y+.5)/256,(y+12.5)/256)
end
function ns.PaintIcon(t,file,item,slot,kind)
    if issecretvalue and (issecretvalue(file) or issecretvalue(item) or issecretvalue(slot)) then
        file,item,slot,kind=134400,nil,nil,false
    end
    file=file or 134400
    local s=bound[t]
    if not s then
        s={}
        if t.GetTexCoord then
            local uv={t:GetTexCoord()}
            if #uv==8 or #uv==4 then s.original=uv end
        end
        bound[t]=s
    end
    -- Re-resolve unclassified records as the client's item cache fills.
    if not s.index or s.file~=file or s.item~=item or s.slot~=slot or s.kind~=kind then
        s.index=cell(file,item,slot,kind)
        s.file,s.item,s.slot,s.kind=file,item,slot,kind
    end
    draw(t,s,enabled())
end
function ns.SetPixelIcons(on)
    J.opts().pixelIcons=not not on
    -- Include the fixed navigation buttons and hidden, pooled windows.
    for t,s in pairs(bound) do draw(t,s,on) end
    if ns.Art then ns.Art.refresh() end
end
