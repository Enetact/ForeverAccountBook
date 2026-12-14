-- Slot geometry is committed by Collector alongside a successful container scan.
-- Legacy character snapshots remain browsable as occupied positions only.
local _,ns=...
local G,J,P=ns.Gear,ns.Journey,ns.Planner
local B={};ns.BagAtlas=B
local state=setmetatable({},{__mode="k"})
local function cursor(c)
    if not state[c] then state[c]={} end
    return state[c]
end
local function when(t) return t and date("%d %b %H:%M",t) or "Unscanned" end
local function stamp(c,m) return when(m==2 and c.bankAt or m==1 and c.bagAt) end
local function bagName(m,i,b)
    if m==2 then return "Tab "..i end
    if b.keyring then return "Keyring" end
    return b.id==0 and "Backpack" or "Bag "..b.id
end
local function star(c,id)
    for i,v in ipairs(c.atlasStars or {}) do if v.id==id then return i end end
end
function B.mark(c,v)
    if not v or not v.id then return end
    local a=c.atlasStars or {}
    local i=star(c,v.id)
    if i then table.remove(a,i);P.message="Removed from watch."
    elseif #a>=36 then P.message="36 items watched. Right-click to remove one.";return
    else table.insert(a,1,{id=v.id,name=v.name});P.message="Watching "..G.title(v) end
    c.atlasStars=a
end
local function layout(c,m)
    local bank=m==2
    local items=c[bank and "bank" or "bags"]
    local blocks=c[bank and "bankLayout" or "bagLayout"]
    if not items then return {},false end
    local by,all={},{}
    local full=blocks and #blocks>0
    if full then
        local total=0
        for i,b in ipairs(blocks) do
            if not b.id or by[b.id] or type(b.size)~="number" or b.size<1 or b.size>256 or b.size%1~=0 then full=false;break end
            local a={id=b.id,size=b.size,name=bagName(m,i,b),slots={},used=0}
            by[b.id]=a;all[i]=a;total=total+b.size
        end
        if total~=c[bank and "bankTotal" or "bagTotal"] then full=false end
        for _,v in ipairs(items) do
            local a=by[v.bag]
            if not a or type(v.slot)~="number" or v.slot%1~=0 or v.slot<1 or v.slot>a.size or a.slots[v.slot] then full=false;break end
            a.used=a.used+1;a.slots[v.slot]=v
        end
    end
    if not full then
        by={};all={}
        for _,v in ipairs(items) do
            local key=v.bag or "?"
            local a=by[key]
            if not a then
                a={id=key,name=(bank and "Bank " or "Bag ")..key,slots={},used=0}
                all[#all+1]=a;by[key]=a
            end
            a.used=a.used+1;a.slots[a.used]=v
        end
    end
    return all,full==true
end
function B.bins(c,m) return layout(c,m) end
function B.filter(c,m,id)
    cursor(c)[m]=id
    ns.Navigate(111,m)
end
function B.pick(c,v)
    if v and v.id then cursor(c).item={id=v.id,name=G.title(v),icon=v.icon,quality=v.quality} end
end
function B.show(c,id,name)
    B.pick(c,{id=id,name=name});ns.Navigate(111,3)
end
local function amounts(c,id)
    local q=id and G.inventory(c).quantities[id]
    return q and q.bags or 0,q and q.bank or 0,q and q.gear or 0
end
local function lookup(id)
    local total,owners,unknown,stale=0,0,0,0
    for _,a in pairs(ForeverAccountBookDB.characters or {}) do
        local x,y,z=amounts(a,id)
        if x+y+z>0 then total=total+x+y+z;owners=owners+1 end
        if not a.bankAt or not a.bagAt or not a.gear then unknown=unknown+1
        elseif J.clock()-math.min(a.bankAt,a.bagAt)>=604800 then stale=stale+1 end
    end
    return total,owners,unknown,stale
end
function B.summary(c,m)
    local s=cursor(c)
    local v=s.item or (c.atlasStars or {})[1]
    local x,y,z=amounts(c,v and v.id)
    local total,owners,unknown,stale=lookup(v and v.id)
    return {item=v,name=v and G.title(v) or "Pick an item",total=total,owners=owners,unknown=unknown,stale=stale,
        bags=x,bank=y,gear=z,marked=v and star(c,v.id),count=#(c.atlasStars or {}),filter=s[m or 1],
        bagAt=stamp(c,1),bankAt=stamp(c,2),bagFree=J.free(c),bankFree=c.bankFree}
end
local function locations(c,m,query)
    local bins,full=layout(c,m)
    local s=cursor(c)
    local needle=(query or ""):lower():match("^%s*(.-)%s*$")
    local id=tonumber(needle:match("^#?(%d+)$") or "")
    local focused=s[m]
    local found=false
    for _,b in ipairs(bins) do if b.id==focused then found=true end end
    if not found then focused=nil;s[m]=nil end
    local out={}
    for ordinal,b in ipairs(bins) do
        if not focused or b.id==focused then
            for i=1,b.size or b.used do
                local v=b.slots[i]
                local name=v and G.title(v) or "Empty slot"
                local pos=full and i or v.slot or "?"
                if needle=="" or v and (id and id==v.id or not id and name:lower():find(needle,1,true)) then
                    local where=b.name.."   •   Slot "..pos
                    local r={name=name,note=where,kind=b.name,value=v and (v.count or 1) or "",item=v,number=pos,bag=b.id,
                        tag=m==2 and full and tostring(ordinal) or b.name=="Keyring" and "K" or tostring(b.id),first=i==1,empty=not v,link=v and v.link,quality=v and v.quality,id=v and v.id,
                        watched=v and star(c,v.id),selected=v and s.item and s.item.id==v.id,
                        icon=v and (v.icon or G.icon(v.id)),extra=where.."   •   "..stamp(c,m)}
                    if v then
                        r.extra=r.extra.."\n#"..v.id.."   •   "..(v.count or 1)..(v.isBound and "   •   Bound" or "")..
                            "\nClick for owner totals. Right-click to watch or remove."
                        r.action=function(mouse)
                            B.pick(c,v)
                            if mouse=="RightButton" then B.mark(c,v) end
                        end
                    end
                    out[#out+1]=r
                end
            end
        end
    end
    local empty=needle~="" and "No items found in these containers." or m==2 and (c.bankAt and "No bank items recorded." or "Visit the personal bank on this character.") or "Scan this character's bags."
    local note=full and (needle=="" and "Click an item for totals. Right-click to watch. " or "Search results   •   ") or "Occupied records only. Rescan to include empty slots. "
    return out,note..stamp(c,m),empty
end
local function owners(c)
    local s=B.summary(c)
    local out={}
    if not s.item then return out,"Pick a stack in Bags or Bank.","Select an item to locate it across characters." end
    local id=s.item.id
    for key,a in pairs(ForeverAccountBookDB.characters or {}) do
        local x,y,z=amounts(a,id)
        local n=x+y+z
        if n>0 then
            local function open(mouse)
                local mode=mouse=="RightButton" and y>0 and 2 or x>0 and 1 or y>0 and 2
                if mode then
                    local v=cursor(a);v[mode]=nil
                    B.pick(a,s.item);ns.VisitCharacter(key,111,mode);ns.FillInput("#"..id)
                else ns.VisitCharacter(key,3,3) end
            end
            local note="Bags "..(a.bags and x or "?").."   •   Bank "..(a.bank and y or "?").."   •   Worn "..(a.gear and z or "?")
            out[#out+1]={name=(a.name or "Unknown").."   •   "..(a.realm or ""),note=note,kind=a==c and "Selected" or "Character",
                icon=s.item.icon or G.icon(id),value=n,action=open,keywords=s.name.." "..id,extra=note.."\nBags  "..stamp(a,1).."\nBank  "..stamp(a,2)..
                "\nClick for saved slots. Right-click for bank if present. Check binding before planning transfers."}
        end
    end
    table.sort(out,function(a,b) if a.value~=b.value then return a.value>b.value end;return a.name<b.name end)
    return out,s.name.."   •   "..s.unknown.." incomplete scans   •   "..s.stale.." older than 7 days.","No stored copies in the available scans."
end
function B.rows(c,m,q)
    if m<3 then return locations(c,m,q) elseif m==3 then return owners(c) end
    local out={}
    for _,v in ipairs(c.atlasStars or {}) do
        local total,n,unknown,stale=lookup(v.id)
        out[#out+1]={id=v.id,name=G.title(v),note="#"..v.id.."   •   "..unknown.." incomplete scans   •   "..stale.." older than 7 days",
            kind=n.." owners",value=total,icon=G.icon(v.id),link="item:"..v.id,action=function(mouse)
                if mouse=="RightButton" then B.mark(c,v) else B.show(c,v.id,v.name) end
            end}
    end
    return out,"Recorded quantities including worn items. Right-click to remove.","Right-click stacks to watch up to 36 items on this character."
end
