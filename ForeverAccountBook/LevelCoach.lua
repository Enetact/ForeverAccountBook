-- Reserve explicit time blocks. Only quest legs use a distance-based estimate.
-- Recommendations never mutate tracked quests, routes or equipment.
local _,ns=...
local L={};ns.LevelCoach=L
local J,G,Q=ns.Journey,ns.Gear,ns.Guide
local budgets={15,30,45,60,90,120}
local goals={"Leveling","Balanced","Gear","Gathering","Dungeons"}
local mint,blue,gold,purple,red="6ee0c6","91cafe","f0c989","d8b2ff","ff9382"
local function jump(t,m) return function() ns.Navigate(t,m or 1) end end
local function pick(list,v,default)
    for _,x in ipairs(list) do if v==x then return x end end
    return default
end
local function prefs(c)
    local cap=(c.level or 0)>=60
    local goal=pick(goals,c.coachGoal,cap and "Gear" or "Leveling")
    if cap and goal=="Leveling" then goal="Balanced" end
    return {minutes=pick(budgets,c.coachMinutes,60),goal=goal,groups=c.coachGroup==true,
        localOnly=c.coachLocal==true,cap=cap,used=0,steps={},options={}}
end
function L.describe(c)
    local s=prefs(c)
    return s.goal,s.minutes.." min   •   "..(s.groups and "Group" or "Solo")
end
local function reserve(s,r,cost,blocked)
    if blocked or s.used+cost>s.minutes then
        local why=blocked or "Time budget"
        r.extra=why.."\n"..r.note.."\nAllow ~"..cost.." min. Click to inspect."
        r.note=why.."   •   "..r.note
        r.value="Deferred"
        s.options[#s.options+1]=r
        return
    end
    s.used=s.used+cost
    r.cost=cost;r.eta=s.used;r.progress=s.used/s.minutes
    r.value=cost>0 and ("~"..cost.." min") or "Review"
    r.step=#s.steps+1
    r.extra=r.note.."\n"..(r.extra or "").."\nBudget used • "..s.used.." of "..s.minutes.." min"
    s.steps[r.step]=r
end
local function gear(c,s)
    local top=ns.Advisor.summary(c,not s.groups).top
    if top then
        local r=Q.row(top.name,string.format("+%.1f points   •   %s   •   Review source and cost",top.gain,top.source or "Upgrade"),
            "Gear review","",function() ns.Insights.open(c,top) end,top.icon or G.icon(top.id))
        r.accent=purple;r.link=top.link;r.id=top.id;r.raw=top
        r.extra="Comparison time only. Acquisition can require travel, a group or gold."
        reserve(s,r,2,c.coachNoGear and "Gear review off")
    else
        s.options[#s.options+1]=Q.row("Upgrade advisor",c.gear and "No ranked gains. Review slot and source filters." or "Scan equipment first.",
            "Gear","Filters",jump(119,4),132637)
    end
end
local function gather(c,s)
    local a=ns.GatherRoutes.snapshot(c)
    local x=a.now
    if x then
        local r=Q.row(x.r.title,a.name.."   •   "..x.r.zone.."   •   "..(a.fallback and "Skill-ups uncertain" or x.ready or "View route"),
            "Gather","",function() ns.GatherRoutes.review(c,x.r.key) end,134566)
        r.accent=mint;r.extra="Timed gathering block. Start in this zone or allow extra travel time."
        local here=x.near or not a.here and c.zone==x.r.zone
        local block=c.coachNoGather and "Gathering off" or s.full and "Bags full" or
            not here and (s.localOnly or s.goal~="Gathering") and "Travel required"
        reserve(s,r,s.goal=="Gathering" and math.min(30,s.minutes) or 10,block)
    else
        s.options[#s.options+1]=Q.row(a.name,a.tip or "Check skill, level and training before starting a route.",
            "Gather","Review",jump(118),134566)
    end
end
local function dungeon(c,s)
    local _,b=ns.DungeonPrep.summary(c,1)
    local d=ns.Readiness.recommend(c,b.directory)
    if not d then
        s.options[#s.options+1]=Q.row("Compare dungeons","No unsaved, level-fit dungeon found. Review wings and lockouts.",
            "Dungeon","Review",jump(124),133739)
        return
    end
    local r=Q.row(d.name,d.d.zone.."   •   "..(d.logged and d.logged.." logged" or "Log unknown").."   •   "..(d.gains+d.rewardGains).." gains",
        "Dungeon","",function() ns.Readiness.open(c,d.d) end,133739)
    r.accent=gold;r.extra="Planning allowance only. Confirm keys, group, travel and actual run length."
    local block=not s.groups and "Solo plan" or d.accessNote or s.localOnly and not d.here and c.zone~=d.d.zone and "Outside zone"
        or s.full and "Bags full" or s.repair and "Check repairs"
    reserve(s,r,45,block)
end
function L.snapshot(c)
    local s=prefs(c)
    local free=c.bags and J.free(c)
    s.full=free and free<=0;s.repair=c.durability and c.durability<=.25
    if s.full or s.repair then
        local r=Q.row(s.full and "Make room for loot" or "Check repairs",s.full and "Bags full. Review stacks before leaving." or "Lowest durability is at or below 25%.",
            "Before leaving","",jump(s.full and 100 or 14),s.full and 133633 or 132637)
        r.accent=red;reserve(s,r,0)
    end
    local tasks={Gear=gear,Gathering=gather,Dungeons=dungeon}
    local first=tasks[s.goal]
    if first then first(c,s) end
    if s.goal=="Balanced" then gear(c,s);gather(c,s) end
    local questGoal=s.goal=="Gathering" and "Balanced" or s.goal=="Dungeons" and not s.groups and "Leveling" or s.goal
    local plan=ns.SessionPlan.snapshot(c,{minutes=s.minutes-s.used,goal=questGoal,groups=s.groups,localOnly=s.localOnly})
    for _,v in ipairs(plan.steps) do
        local id=v.q.id
        local note=v.why.."   •   "..v.route
        if v.gain and v.gain>0 then note=note..string.format("   •   %s+%.1f",v.future and "Later " or "",v.gain) end
        local r=Q.row(v.title,note,v.stage,"",function(mouse)
            if mouse=="RightButton" then ns.QuestLens.open(c,id) else Q.open(c,id) end
        end,v.reward and v.reward.icon or 134332)
        r.questKey=id;r.upgrade=v.reward;r.accent=v.turn and mint or v.gain and v.gain>0 and purple or blue
        r.extra=ns.Nav.format(v.p).."\nClick for details. Right-click for branches."
        reserve(s,r,v.cost)
    end
    if s.goal~="Balanced" then
        if first~=gear then gear(c,s) end
        if first~=gather then gather(c,s) end
    end
    if first~=dungeon then dungeon(c,s) end
    for _,v in ipairs(plan.wait) do
        local id=v.q.id
        s.options[#s.options+1]=Q.row(v.q.name,v.reason or "Inspect requirements","Quest","Branches",function() ns.QuestLens.open(c,id) end,134332)
    end
    if #plan.steps==0 then
        s.options[#s.options+1]=Q.row("Find quest leads","No mapped quest step fits the remaining time. Inspect quests or save a path.",
            "Quest lens","Map",jump(121),134269)
    end
    if #s.steps==0 then
        s.steps[1]=Q.row("Choose a starting point","No matching steps. Review options or change the time and play style.",
            "Plan","Options",jump(120,2),134269)
    end
    return s
end
function L.rows(c,m,s)
    if ns.LevelingViews and ns.LevelingViews.enabled(c) then return ns.LevelingViews.rows(c,m,s) end
    s=s or L.snapshot(c)
    if m==1 then return s.steps,"Time estimates   •   Click for details. Right-click a quest for branches." end
    if m==2 then return s.options,"Outside the current plan   •   Click to inspect.","Everything fits. Adjust your plan in Settings." end
    if m==3 then
        local out=ns.LevelRoad.rows(c,1)
        return out,"Click a level range for quests. Right-click for dungeons."
    end
    local out={}
    local function option(key,label,note,icon,inverse)
        local on=c[key] or false
        if inverse then on=not on end
        local r=Q.row(label,note,"Plan",on and "On" or "Off",function() c[key]=not c[key] end,icon)
        r.accent=on and mint or "a8bfcb";out[#out+1]=r
    end
    option("coachGroup","Include group activities","Allow group quests and reserve 45 minutes for an eligible dungeon.",133739)
    option("coachLocal","Stay nearby","Limit travel to the current quest map and local runs or gathering.",134269)
    option("coachNoGear","Review gear","Allow two minutes to compare one ranked upgrade.",132637,true)
    option("coachNoGather","Gathering breaks","Include a local route when skill, level and bag space allow.",134566,true)
    out[#out+1]=Q.row("Quest preferences","Uses your saved paths, exclusions and quest session lead setting.","Session","Edit",jump(117,3),134332)
    out[#out+1]=Q.row("Profession","Select the profession for route recommendations.","Routes","Choose",jump(118),134566)
    out[#out+1]=Q.row("Reset this plan","Keep saved quests, goals, routes and other characters.","Settings","Reset",function()
        c.coachMinutes,c.coachGoal,c.coachGroup,c.coachLocal,c.coachNoGather,c.coachNoGear=nil,nil,nil,nil,nil,nil
    end,134400)
    return out,"Changes apply to this character. Select the goal or time above to change it."
end
function L.toolbar(c,t,m,tile,action,menu,entry)
    if ns.LevelingViews and ns.LevelingViews.enabled(c) then
        return ns.LevelingViews.toolbar(c,m,tile,action,menu,entry)
    end
    local s=L.snapshot(c)
    local function picker(key,title,list,value)
        return function()
            local items={}
            if key=="coachGoal" and ns.LevelingViews then
                items[1]=entry("Smart leveling",function() ns.LevelingViews.command(c,"") end,134269)
            end
            for _,x in ipairs(list) do
                if not (s.cap and x=="Leveling") then
                    items[#items+1]=entry(type(x)=="number" and x.." minutes" or x,function()
                        c[key]=x;ns.Navigate(120,1)
                    end,134376,x==value)
                end
            end
            menu(title,items)
        end
    end
    tile(1,"PRIORITY",s.goal,"Choose activity",133743,picker("coachGoal","Activity priority",goals,s.goal),mint)
    tile(2,"TIME BUDGET",s.minutes.." min",s.used.." planned   •   "..(s.minutes-s.used).." left",134376,
        picker("coachMinutes","Time available",budgets,s.minutes),gold)
    tile(3,"PLAY STYLE",s.groups and "Group" or "Solo",s.goal=="Dungeons" and not s.groups and "Enable group runs" or s.localOnly and "Nearby only" or "Review preferences",132485,jump(120,4),blue)
    local xp=ns.FieldBar.info(c,"xp")
    tile(4,"LEVEL "..(c.level or "?"),s.cap and "Endgame" or xp.value,"See upcoming goals",133743,jump(120,3),purple)
    if ns.LevelingViews then action("Level",function() ns.LevelingViews.command(c,"") end)
    else action("Map",jump(121)) end
    return s
end
