-- Inventory inspection and reusable packing lists. Never move or sell an item.
local _,ns=...
local G,P,J,Q,I=ns.Gear,ns.Planner,ns.Journey,ns.Guide,ns.Insights
local K={names={"Dungeon","Raid","Gathering","Custom"},views={},undo={}}
ns.Pack=K
local row=Q.row
local function go(t,m) return function() ns.Navigate(t,m) end end
function K.view(c)
    if not K.views[c] then K.views[c]={area=1,sort=1} end
    return K.views[c]
end
function K.index(c) return K.names[c.packIndex] and c.packIndex or 1 end
function K.list(c,i)
    return c.packingLists and c.packingLists[i or K.index(c)] or {}
end
function K.item(c,id,i)
    for k,v in ipairs(K.list(c,i)) do if v.id==id then return v,k end end
end
local function valid(id)
    return type(id)=="number" and id>=1 and id<=2147483647 and id==math.floor(id)
end
function K.set(c,id,qty,name)
    if not valid(id) or not valid(qty) or qty>99999 then
        P.message="Enter an item ID or link and a quantity from 1 to 99999."
        return false
    end
    local i=K.index(c)
    local item=K.item(c,id)
    if not item then
        if #K.list(c)>=40 then P.message="Each list can hold 40 different items.";return false end
        c.packingLists=c.packingLists or {}
        c.packingLists[i]=c.packingLists[i] or {}
        item={id=id}
        table.insert(c.packingLists[i],1,item)
    end
    item.qty=qty
    if name and name~="" then item.name=name end
    P.message=K.names[i].."  •  "..G.title(item).."  ×"..qty
    return true
end
function K.input(c,s)
    local id,n=s:match("^%s*(%d+)%s+(%d+)%s*$")
    if not id then id=s:match("^%s*(%d+)%s*$") end
    if not id then
        id=s:match("|Hitem:(%d+)")
        if id then
            local rest=s:match("]|h(.*)$")
            rest=rest and rest:gsub("^|r",""):match("^%s*(.-)%s*$")
            if not rest or rest~="" and not rest:match("^%d+$") then id=nil
            elseif rest~="" then n=rest end
        end
    end
    local v=valid(tonumber(id)) and ns.CatalogByID(tonumber(id))
    return K.set(c,tonumber(id),tonumber(n) or 1,v and v.name or s:match("|h%[(.-)%]|h"))
end
function K.adjust(c,r,delta)
    local a=K.item(c,r.id)
    return K.set(c,r.id,math.max(1,math.min(99999,(a and a.qty or 0)+delta)),r.name)
end
local function remove(c,item)
    local _,pos=K.item(c,item.id)
    if pos then
        K.undo[c]={v=item,i=K.index(c)}
        table.remove(K.list(c),pos)
        P.message="Removed. Use Undo in Options."
    end
end
function K.summary(c,index)
    local s={ready=0,total=0,missing=0,bank=0,unknown=not c.bags}
    local inv=G.inventory(c).quantities
    for _,item in ipairs(K.list(c,index)) do
        local a=inv[item.id] or {}
        local left=math.max(0,item.qty-(a.bags or 0))
        s.total=s.total+1
        if c.bags and left==0 then s.ready=s.ready+1 end
        if c.bags then
            s.missing=s.missing+left
            s.bank=s.bank+math.min(a.bank or 0,left)
        end
    end
    return s
end
function K.rows(c,mode)
    local i=K.index(c)
    local list={}
    local kit=K.names[i]
    if mode==4 then
        for j,name in ipairs(K.names) do
            local s=K.summary(c,j)
            local r=row(name,s.unknown and "Bags unscanned" or s.ready.." of "..s.total.." requirements packed",
                j==i and "Selected" or "Choose list",s.total.." items",function()
                    c.packIndex=j;ns.Navigate(70,1)
                end,({133739,134376,134269,133633})[j])
            if c.bags and s.total>0 then r.progress=s.ready/s.total end
            list[#list+1]=r
        end
        local undo=K.undo[c]
        if undo then
            list[#list+1]=row("Undo removal",G.title(undo.v).."  •  "..K.names[undo.i],"Previous","Restore",function()
                if K.item(c,undo.v.id,undo.i) or #K.list(c,undo.i)>=40 then
                    P.message="Already listed or no room. Existing counts kept.";return
                end
                table.insert(K.list(c,undo.i),1,undo.v)
                K.undo[c]=nil;P.message="Restored"
            end,132620)
        end
        list[#list+1]=row("Choose from inventory","Use Pack in the bag inspector or right-click an item.","Browse","Open",go(69),133633)
        return list,"Each character has four independent lists. Selecting one makes it the active list."
    end
    if mode==3 then
        list[1]=row("Add to "..kit,"Enter an item ID or link and total needed above. Example   2447 10","Set quantity","Type here",function() ns.FillInput("") end,132620)
    end
    for _,v in ipairs(K.list(c)) do
        local q=G.inventory(c).quantities[v.id] or {}
        local held=c.bags and (q.bags or 0)
        local left=held and math.max(0,v.qty-held)
        if mode~=2 or left~=0 then
            local bank=c.bank and (q.bank or 0)
            local known,owner=0,nil
            for _,a in pairs(ForeverAccountBookDB.characters) do
                if a~=c then
                    local x=G.inventory(a).quantities[v.id]
                    if x and x.bags+x.bank>0 then
                        known=known+x.bags+x.bank
                        owner=owner or a.name
                    end
                end
            end
            local note="Bags "..(held or "?").."   •   Bank "..(bank or "?").."   •   "..known.." seen on alts"..(owner and " including "..owner or "")
            local status=not left and "Scan bags" or left==0 and "Packed" or (bank or 0)>0 and "At bank" or known>0 and "Check alt" or "To find"
            local r=row(G.title(v),mode==3 and "Click +1, right-click −1, Shift ×5. Alt-click removes this entry." or note,
                mode==3 and "Needed" or status,mode==3 and ("×"..v.qty) or ((held or "?").." / "..v.qty),
                function(mouse)
                    if mode==3 then
                        if G.read(IsAltKeyDown) then remove(c,v)
                        else K.adjust(c,v,(mouse=="RightButton" and -1 or 1)*(G.read(IsShiftKeyDown) and 5 or 1)) end
                    elseif mouse=="RightButton" then ns.Supplies.open(c,v.id)
                    else ns.Navigate(31);ns.FillInput(tostring(v.id)) end
                end,G.icon(v.id))
            r.extra=note.."\nItem #"..v.id..". Only bags count as packed. Check binding and transfers."
            r.keywords=tostring(v.id)
            if mode~=3 then
                r.link="item:"..v.id
                r.progress=held and math.min(1,held/v.qty)
                r.extra=r.extra.."\nClick for owners. Right-click to inspect crafting."
            end
            list[#list+1]=r
        end
    end
    if #list==0 and #K.list(c)==0 then
        list[1]=row("Build a "..kit.." list","Choose an item from your bags or bank, then click Pack.","Inventory","Browse",go(69),133633)
        list[2]=row("Add by item ID","Enter an item ID or paste an item link and a quantity.","Packing list","Edit list",go(70,3),132620)
    end
    return list,kit.."   •   "..(mode==3 and "Enter an ID and quantity to set a requirement." or "Only bags count. Click to locate items. Right-click for craft routes."),
        "Everything on this list is in your recorded bags."
end

K.areas={"Bags","Bank","Both"}
K.orders={"By name","Quantity","Quality","By bag"}
local function sortBag(a,b)
    if a.priority~=b.priority then return a.priority>b.priority end
    if a.name~=b.name then return a.name<b.name end
    return a.id<b.id
end
local function uses(c)
    local recipes={}
    for _,book in pairs(c.trade and c.trade.book or {}) do
        for _,r in ipairs(book.rows or {}) do
            for _,m in ipairs(r.mats or {}) do
                if m.id then recipes[m.id]=(recipes[m.id] or 0)+1 end
            end
        end
    end
    return recipes
end
function K.browse(c,mode)
    local view=K.view(c)
    local area,order=view.area,view.sort
    local byID,list={},{}
    local refs=uses(c)
    local protected={}
    for _,kit in pairs(c.packingLists or {}) do for _,v in ipairs(kit) do protected[v.id]=true end end
    for _,set in pairs(c.bookSets or {}) do for _,v in pairs(set.items or {}) do protected[v.id]=true end end
    local targets=G.compare(c,G.plan(c)).targets
    local seq=0
    local function collect(key,label)
        for _,a in ipairs(c[key] or {}) do
            local id=a.id
            if valid(id) then
                local r=byID[id]
                if not r then
                    local data=ns.CatalogByID(id)
                    local slot=ns.EquipSlot(a.equipLoc) or data and data.slot
                    seq=seq+1
                    r={id=id,name=a.name or data and data.name or ("Item #"..id),icon=a.icon or data and data.icon or G.icon(id),
                        link=a.link or "item:"..id,quality=a.quality or data and data.quality,slot=slot,
                        questID=data and data.questID,total=0,bags=0,bank=0,stacks=0,locations={},seq=seq,
                        wearable=slot~=nil and slot~=false,
                        material=refs[id] or a.itemClass==7,recipes=refs[id],keywords=tostring(id)}
                    byID[id]=r
                end
                local n=a.count or 1
                r.total=r.total+n;r[key]=r[key]+n;r.stacks=r.stacks+1
                r.locations[#r.locations+1]=label.." "..(a.bag or "?").." / "..(a.slot or "?").."  ×"..n
                if a.link and r.link~=a.link then r.variants=true end
            end
        end
    end
    if area~=2 then collect("bags","Bag") end
    if area~=1 then collect("bank","Bank") end
    local reviewCount=0
    for id,r in pairs(byID) do
        r.keep=ns.BagReview and ns.BagReview.kept(c,id) and "Manual keep" or protected[id] and "Kit / saved set" or J.tracked(c,id) and "Goal" or c.bookFav and c.bookFav[id] and "Favorite"
            or targets[id] and "Gear plan" or r.recipes and "Reagent" or nil
        r.reason=r.quality==0 and "Poor quality" or r.stacks>1 and "Multiple stacks" or nil
        local review=r.reason and not r.keep
        if review then reviewCount=reviewCount+1 end
        if mode==1 or mode==2 and r.wearable or mode==3 and r.material or mode==4 and review then
            r.priority=order==2 and r.total or order==3 and (r.quality or -1) or order==4 and -r.seq or 0
            r.kind=r.keep or r.reason or r.wearable and "Equipment" or r.material and "Material" or "Stored"
            r.note=r.stacks.." stacks  •  "..r.bags.." in bags  •  "..r.bank.." in bank"
            r.extra=table.concat(r.locations,"\n",1,math.min(12,#r.locations))..(r.stacks>12 and "\nMore locations recorded" or "")
                ..(r.variants and "\nMultiple variants. Tooltip shows one stack." or "")
            list[#list+1]=r
        end
    end
    table.sort(list,sortBag)
    view.reviewCount=reviewCount
    local partial=area~=2 and not c.bags or area~=1 and not c.bank
    local hint=partial and "Incomplete scans. Visit your bank and check bags." or mode==4 and
        "Review only. Separate stacks can be intentional. Check each item in game." or
        "Click to inspect. Right-click for actions. Counts group item IDs across the selected storage."
    return list,hint,partial and "Visit the bank or scan this character first." or "No items match this filter."
end
function K.open(c,id,area)
    local v=K.view(c)
    v.selected=id;v.area=area or 3
    ns.Navigate(69,1)
    if id then ns.FillInput(tostring(id)) end
end
function K.inspect(c,v)
    if v.slot then
        for _,a in ipairs(I.candidates(c,v.slot)) do
            if a.id==v.id then I.open(c,a);return end
        end
    end
    if v.wearable and v.slot then I.open(c,v)
    else ns.Supplies.open(c,v.id) end
end
