-- Summarise the existing dungeon board's checks, preserving the evidence
-- and actions on each underlying record. No score implies guaranteed entry.
local _,ns=...
local D,J=ns.DungeonPrep,ns.Journey
local R={};ns.Readiness=R
local mint,blue,red,gold,dim="6ee0c6","91cafe","ff9382","f0c989","a8bfcb"
local colors={Alert=red,Unknown=dim,Check=gold,Ready=mint,Info=blue}
local priority={Alert=1,Unknown=2,Check=3,Ready=4,Info=5}
local function go(n) return function() ns.Navigate(124,n) end end
function R.open(c,d)
    c.dungeonChoice=d.name
    ns.Navigate(124,2)
end
function R.describe(c)
    return c.dungeonChoice or "Compare wings","Keys, lockouts, quests and gear"
end
local function access(c,d)
    for _,a in ipairs(c.access or {}) do
        if ns.Expeditions.prep.applicable(d,a.name) and a.status~="No attune" and a.status~="Attuned" and a.status~="Carried" then
            return (a.kind or a.name).." • "..(a.status or "Check")
        end
    end
end
function R.recommend(c,directory)
    local best,score
    for _,x in ipairs(directory) do
        if not x.d.raid and not x.locked and x.fit=="Level fit" then
            x.accessNote=access(c,x.d)
            local n=x.rank+(x.saved and 85 or 0)+(x.here and 500 or 0)-(x.accessNote and 125 or 0)
            if not best or n>score then best,score=x,n end
        end
    end
    return best
end
function R.snapshot(c,m)
    local s,b=D.summary(c,m)
    s.context=b
    s.best=b.directory and R.recommend(c,b.directory)
    -- Reuse the exact selected wing and its inspected quest/loot records.
    local checks=D.rows(c,2,{owner=c,mode=2,pick=b.pick})
    s.checks={};s.counts={Alert=0,Unknown=0,Check=0,Ready=0,Info=0}
    for i,r in ipairs(checks) do
        if r.section~="Visit" and r.name~="Boss loot" then
            r.index=i;r.accent=colors[r.status];r.kind=r.status.."  /  "..r.section
            s.counts[r.status]=s.counts[r.status]+1
            if r.name=="Quest paths" then r.action=go(3) end
            if r.name=="Lowest durability" then r.progress=c.durability end
            s.checks[#s.checks+1]=r
        end
    end
    table.sort(s.checks,function(x,y)
        if x.status==y.status then return x.index<y.index end
        return priority[x.status]<priority[y.status]
    end)
    s.review=s.counts.Alert+s.counts.Unknown+s.counts.Check
    return s
end
local function wings(c,s)
    local out={}
    for _,x in ipairs(s.context.directory) do
        local d=x.d
        local key=x.accessNote or access(c,d)
        local level=d.min and ("Lv "..d.min..(d.max and d.max>d.min and "–"..d.max or "")) or "Check level"
        local lead=x.locked and "Saved instance" or x.fit~="Level fit" and x.fit or key or x.chain>0 and (x.chain.." earlier steps")
            or not c.access and "Check access" or "Inspect checks"
        local count=x.gains+x.rewardGains
        local best=s.best==x
        local r=ns.Guide.row((x.saved and "* " or "")..x.name,
            level.."   •   "..d.zone.."   •   "..(x.logged and x.logged.." logged" or "Log unknown").."   •   "..lead,
            best and "Suggested" or d.raid and "Raid" or x.fit,c.gear and count.." gains" or "Scan gear",
            function(mouse) if mouse=="RightButton" then D.pin(c,d) else R.open(c,d) end end,d.raid and 134376 or 133739)
        r.accent=x.locked and red or key and gold or best and mint or x.fit=="Level fit" and blue or dim
        r.keywords=d.zone.." "..(x.saved and "shortlist" or "").." "..lead
        r.extra=r.note.."\n"..x.gains.." boss upgrades   •   "..x.rewardGains.." quest upgrades   •   "..x.quests.." linked quests"..
            (x.top and "\nBest scored drop • "..x.top or "").."\nCheck entry with your group. Right-click to toggle shortlist."
        if best then table.insert(out,1,r) else out[#out+1]=r end
    end
    return out,"Suggested by level, location, goals and gains. Right-click to shortlist."
end
function R.rows(c,m,s)
    s=s or R.snapshot(c,m)
    if m==1 then return wings(c,s) end
    if m==2 then
        return s.checks,s.name.."  •  Check with your group. Entry is never guaranteed."
    end
    local rows,info,empty=D.rows(c,m,s.context)
    for _,r in ipairs(rows) do
        if m==3 then
            local id=r.questKey
            r.accent=r.order==3 and gold or r.gain and mint or r.outside and dim or blue
            if id then
                local original=r.action
                r.action=function(mouse)
                    if mouse=="RightButton" or ns.Gear.read(IsShiftKeyDown) then original(mouse)
                    else ns.QuestLens.open(c,id) end
                end
                r.extra=(r.extra or r.note):gsub("Click for Quest paths","Click for Quest lens"):gsub("Click for quest details","Click for Quest lens")
            end
        elseif r.gain and r.gain>0 then
            r.accent=mint;r.progress=s.gain and r.gain/s.gain
            r.value=string.format("+%.1f pts",r.gain)
        end
    end
    if m==3 then info=s.name.."  •  Open branches or right-click for rewards." end
    return rows,info,empty
end
function R.toolbar(c,t,m,tile,action)
    local s=R.snapshot(c,m)
    local n=s.counts
    tile(1,"SELECTED WING",s.name,"Change wing   •   "..s.fit,133739,go(1),blue)
    tile(2,"REVIEW",s.review.." checks",n.Alert..(n.Alert==1 and " alert" or " alerts").."   •   "..n.Unknown.." unknown",134344,go(2),n.Alert>0 and red or gold)
    tile(3,"QUESTS",s.logged and s.logged.." in log" or "Unscanned",s.chain.." earlier   •   "..s.turn.." ready",134332,go(3),blue)
    tile(4,"GEAR GAINS",c.gear and s.gains+s.rewardGains.." leads" or "Scan gear",s.gains.." drops   •   "..s.rewardGains.." quests",132637,go(4),mint)
    action("Run",function() ns.RunCompanion.open(c,s.d) end)
    return s
end
