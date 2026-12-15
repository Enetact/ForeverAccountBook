-- Each view builds one short-lived snapshot shared by its toolbar and body.
local _,ns=...
local C={commands={}};ns.Coach=C
C.sections={
    {"Upgrade advisor",132637,{"Picks","By slot","Why","Filters"},"advisor","Rank gear by improvement, cost, distance and access."},
    {"Level coach",133743,{"Itinerary","Options","Outlook","Settings"},"coach","Combine quest steps, upgrades, gathering and optional group runs."},
    {"Quest lens",134269,{"Map","Rewards","Branches","Filters"},"lens","Inspect markers, reward leads and prerequisites."},
    {"Gathering journal",134566,{"Record","Spots","My circuit","History"},"harvest","Record personal finds and plan a circuit."},
    {"Farm profits",133785,{"Routes","Trends","Materials","Trials"},"profits","Compare cash and estimated materials by route."},
    {"Run readiness",133739,{"Wings","Checks","Quests","Loot"},"ready","Prepare for each wing and find missing steps."},
    {"Build outlook",132337,{"Builds","Side by side","Next levels","Targets"},"builds","Compare spec choices and plan future gear."},
    {"Mini dashboard",134414,{"Preview","Panels","Layout","Visibility"},"mini","Configure a compact display for the current character."}
}
for i,d in ipairs(C.sections) do
    ns.Planner.groups[118+i]=d[3];C.commands[d[4]]=118+i
end
local modules={ns.Advisor,ns.LevelCoach,ns.QuestLens,ns.Harvest,ns.Profits,ns.Readiness,ns.Builds,ns.MiniDash}
function C.size(t,m)
    return t==121 and (m==1 or m==3) and 6 or 7
end
function C.describe(c,t) return modules[t-118].describe(c) end
function C.toolbar(c,t,m,tile,action,menu,entry)
    if not c then return end
    local s=modules[t-118].toolbar(c,t,m,tile,action,menu,entry)
    if s and s.owner==c and s.tab==t then return s end
    return {owner=c,tab=t,data=s}
end
function C.rows(c,t,m,q,context)
    if not c then return {},"","Choose a character." end
    local s=context and context.owner==c and context.tab==t and context.data or nil
    return modules[t-118].rows(c,m,s)
end
