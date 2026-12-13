-- The wish list accepts item hyperlinks, plain item IDs and typed goals.
local _,ns=...
local function read(fn,id)
    if not fn then return end
    local ok,v=pcall(fn,id)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
function ns.AddGoal(c,s)
    if not c then return end
    s=s:lower():gsub("^%s+",""):gsub("%s+$","")
    local kind,id,qty=s:match("^(%a+):(%d+)%s*(%d*)$")
    if not id then
        id=s:match("|hitem:(%d+)")
        if id then qty=s:match("%s+(%d+)$")
        else id,qty=s:match("^(%d+)%s*(%d*)$") end
        kind="item"
    end
    id=tonumber(id)
    qty=tonumber(qty) or 1
    if (kind~="item" and kind~="quest" and kind~="currency") or
       not id or id<1 or id>2147483647 or qty<1 or qty>99999999 then
        return nil,"Use an item ID, item link, quest:ID or currency:ID followed by a quantity."
    end
    if kind=="quest" then qty=1 end
    c.goals=c.goals or {}
    for _,g in ipairs(c.goals) do
        if g.id==id and g.kind==kind then g.qty=qty; return true end
    end
    if #c.goals>=150 then return nil,"This character has 150 goals. Remove one first." end
    table.insert(c.goals,1,{kind=kind,id=id,qty=qty})
    return true
end
local function items(c,id)
    local n,worn=0,0
    local name,link
    for _,area in ipairs({"gear","bags","bank"}) do
        for _,i in ipairs(c[area] or {}) do
            if i.id==id then
                name,link=i.name,i.link
                n=n+i.count
                if area=="gear" then worn=worn+i.count end
            end
        end
    end
    return n,name,link,worn
end
function ns.Goals(c,all)
    local list={}
    for index,g in ipairs(c.goals or {}) do
        local id=g.id
        local row={goal=index,kind=g.kind.."  #"..id}
        local n,partial
        if g.kind=="item" then
            local worn
            n,row.name,row.link,worn=items(c,id)
            row.name=row.name or read(C_Item and C_Item.GetItemNameByID,id) or read(GetItemInfo,id)
            local alts={}
            for _,a in pairs(all) do
                if a~=c then
                    local x=items(a,id)
                    if x>0 then alts[#alts+1]=a.name.." ×"..x end
                end
            end
            table.sort(alts)
            partial=not (c.bank and c.bags and c.gear)
            row.note=(worn>0 and "Equipped" or "Bags + gear")..(c.bank and " + bank" or "  •  visit bank")
            if #alts>0 then row.note=row.note.."  •  Also seen on "..table.concat(alts,", ") end
        elseif g.kind=="quest" then
            row.name=read(C_QuestLog and C_QuestLog.GetTitleForQuestID,id)
            row.note="Check quest log"
            if c.completed then
                n=0
                for _,qid in ipairs(c.completed) do if qid==id then n=1; row.note="Turned in"; break end end
            end
            for _,q in ipairs(c.active or {}) do
                if q.id==id then row.name=q.title; row.note=q.done and "Ready to turn in" or "In progress" end
            end
        else
            if id==3469 then n=c.reals; row.name="Tarnished Undermine Real" end
            for _,v in ipairs(c.currencies or {}) do
                if v.id==id then n=v.count; row.name=v.name end
            end
            row.note="Character balance"
        end
        row.name=row.name or (g.kind.." #"..id)
        row.value=n and ((partial and n<g.qty and "≥ " or "")..n.." / "..g.qty) or "Unknown"
        if n then row.progress=math.min(1,n/g.qty) end
        list[#list+1]=row
    end
    return list
end

