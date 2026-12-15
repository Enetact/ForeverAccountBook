-- Navigation, appearance and discovery. No service calls or external dependencies.
local _,ns=...
local G,Q,J,I,P=ns.Gear,ns.Guide,ns.Journey,ns.Insights,ns.Planner
local B={}
ns.Toolkit=B
B.sections={
    {"Today",133741,{"Account","Daily","Weekly","Turn-ins"}},
    {"Leveling",133743,{"Pace","Sessions","Zones","Plan"}},
    {"Quest tracker",134400,{"Smart list","Pinned","My route","Options"}},
    {"Market history",133785,{"Latest","Watchlist","Trends","Details"}},
    {"Craft margins",134708,{"Recipes","Costs","Missing","Assumptions"}},
    {"Dungeon prep",134344,{"Choose","Before going","Quests","Boss loot"}},
    {"Run review",133739,{"Recent","Summary","Loot","Compare"}},
    {"Gathering",134269,{"Mark spot","My spots","Circuit","Manage"}},
    {"Skill paths",134708,{"Skills","Next ranks","Materials","Recipes"}},
    {"Appearance",134063,{"Themes","Display","Overlays","Shortcuts"}},
    {"Search",134939,{"All","Pages","Quests","Items"}},
    {"First steps",132620,{"Welcome","Gear","Adventures","Economy"}}
}
for i,d in ipairs(B.sections) do P.groups[49+i]=d[3] end
local function go(t,m) return function() ns.Navigate(t,m) end end
local row=Q.row
-- Preserve item quality, class colors and status colors. Each swatch maps
-- panel colors, in the same order, on the dashboard and companion frames.
local keys={"091521","0d1e2c","122a39","102433","274658","1c4250","153947","132c3d","13283a","19354a","214650","9fb9c7","6ee0c6","f0c989"}
local themes={
    {"Harbor","Deep blue panels with sea glass and gold.",134269},
    {"Moonwell","Violet panels with lilac and honey.",136096,"161126","211a33","31254a","281e3e","513f71","503878","423161","30264a","302441","41305f","533b70","c1b3da","d1afff","ffda8c"},
    {"Canopy","Dark greens with spring leaves and pale amber.",134185,"091b19","102925","17372e","112f2b","345549","235646","234e3d","173c32","18372e","214b3b","305c41","afcdbb","9ae6ad","ffdc96"},
    {"Hearth","Walnut panels with apricot and pale gold.",135805,"201414","2e1e1b","422c25","38231f","674739","6a4030","573623","442b20","37251f","553627","663f27","d7bba9","ffb993","ffe298"},
    {"Sunspire","Sapphire, amber and the last light over the keep.",135920,"0e162b","172442","21345a","1c2b49","435d85","374f7a","2f436c","223658","1a2d50","2c4063","375382","b5c9eb","83dfff","ffd17c"},
    {"Feywild","Emerald woods, luminous mint and fireflies.",136085,"071d20","0c272b","10373b","102d33","285a60","246057","18524e","163e42","123139","1b4645","235947","b1d9d3","6cf4d0","ffe88f"},
    {"Astral","Midnight indigo, icy blue and amethyst.",136096,"120f28","1b1838","312650","241e45","584380","513889","402d69","342758","2b2354","45367b","574189","c9bbee","88e5ff","ddadff"},
    {"Cinder","Black stone and the glow of a molten forge.",135805,"1b101b","2d1928","412031","321d2a","714056","773345","66283b","4b2435","38202e","54263d","713a44","efb8bd","ffbc72","ff9268"}
}
for _,theme in ipairs(themes) do
    for i,k in ipairs(keys) do theme[k]=theme[i+3] or k end
end
B.defaultTheme=5
local function theme() return themes[J.setting("theme",B.defaultTheme)] or themes[B.defaultTheme] end
function B.shade(h) return theme()[h] or h end
function B.swatch(i)
    local v=themes[i] or theme()
    return v[1],v["091521"],v["122a39"],v["6ee0c6"],v["f0c989"]
end
local function appearance(c,m)
    local list={}
    if m==1 then
        for i,v in ipairs(themes) do
            local r=row(v[1],v[2],"Account",theme()==v and "Selected" or "Apply",function()
                J.opts().theme=i;ns.ApplyOptions()
            end,v[3])
            r.swatches={v["0d1e2c"],v["1c4250"],v["6ee0c6"],v["f0c989"]}
            list[#list+1]=r
        end
        if ns.Art then
            table.insert(list,5,row("Hero gallery","View portraits, choose a landscape and set the login card.","Appearance","Open",function() ns.Art.open(c) end,135996))
        end
        list[#list+1]=row("Text and scale","Adjust readability, panel size and transparency.","Preferences","Open",go(59,2),134063)
        list[#list+1]=row("Floating displays","Control quest, dungeon and navigation overlays.","Preferences","Open",go(59,3),134269)
        list[#list+1]=row("Language","Choose a language for navigation labels.","Settings","Open",go(24),133741)
        return list,"Themes apply immediately across your account. Equipment quality colors stay the same."
    elseif m==2 then return I.rows(c,34,1)
    elseif m==3 then
        list[1]=row("Quest tracker","Show a compact list of objectives and your leveling pace.","Toggle",J.setting("questOverlay",false) and "On" or "Off",ns.QuestTracker.toggle,134400)
        list[2]=row("Quest display","Select pinned quests only, scale, position and number of rows.","Settings","Open",go(52,4),134063)
        list[3]=row("Dungeon companion","Separate display while in an instance.","Toggle",J.setting("companion",true) and "On" or "Off",function()
            J.opts().companion=not J.setting("companion",true);ns.ApplyOptions()
        end,133739)
        list[4]=row("Compass","Adjust visibility and position for known destinations.","Navigation","Options",go(41,4),134269)
        list[5]=row("Notices","Configure reminders and notifications.","Preferences","Open",go(34,2),133741)
        list[6]=row("Lock positions","Prevent moving the dashboard and floating trackers.","Toggle",J.setting("lock",false) and "Locked" or "Unlocked",function()
            J.opts().lock=not J.setting("lock",false);ns.ApplyOptions()
        end,134344)
        return list,"Floating quest objectives hide in combat. The built-in tracker is unchanged."
    end
    for i,cmd in ipairs({"today","xp","track","market","margins","prep","review","gather","paths","theme","search","start"}) do
        local d=B.sections[i]
        list[i]=row(ns.T(d[1]),"/fabook "..cmd,"Shortcut","Open",go(49+i),d[2])
    end
    list[13]=row("Toggle quest display","/fabook hud","Shortcut","Toggle",ns.QuestTracker.toggle,134400)
    list[14]=row("Record a gathering spot","Example   /fabook mark herb Peacebloom","Manual","Gathering",go(57),134269)
    return list,"Use + on any page to save it under More / Favorites / Pages."
end
local function firstSteps(c,m)
    local list={}
    local function add(title,note,tab,mode,done,icon)
        local kind=done==nil and "Explore" or done and "Recorded" or "To do"
        local r=row(title,note,kind,ns.T(ns.PageName(tab)),go(tab,mode),icon)
        if done~=nil then r.progress=done and 1 or 0 end
        list[#list+1]=r
    end
    if m==1 then
        add("Check your character","Log into each character once to include them in this account.",2,1,c.updated~=nil,132328)
        add("Inspect equipped gear","See your worn items and check the detected talent build.",14,1,c.gear~=nil,132637)
        add("Visit your bank","Open the bank in game to save its contents.",3,2,c.bankAt~=nil,133633)
        add("Visit a mailbox","Open your inbox to record attachments and expiration estimates.",22,1,c.trade~=nil and c.trade.mail~=nil,133741)
        add("Choose a quest","Select a quest and right-click to add it to My route.",38,1,#(c.routeQuests or {})>0,134400)
        add("Your game plan","Find upgrades, look over your next trip or write a task.",68,1,nil,134269)
        add("Choose your colors","Set text size, contrast and overlay preferences.",59,1,nil,134063)
        add("Find a feature","Look up any page, quest, item or tracked possession.",60,1,nil,134939)
    elseif m==2 then
        add("Review your build","Check your spec, profile and stat weights.",28,3,nil,132341)
        add("Find upgrades","Select a slot, source and sort order. Right-click items for options.",26,2,nil,132637)
        add("Compare enchants","Pick a slot to see level-appropriate suggestions.",26,3,nil,136244)
        add("Build a shortlist","Alt-click a gear result to track it.",11,1,nil,132620)
        add("Collect a set","Inspect your long-term target list for this build.",15,1,nil,133705)
        add("Find dungeon drops","Prepare a run around the bosses and useful drops.",55,1,nil,133739)
    elseif m==3 then
        add("Choose today's quests","Inspect daily and weekly activity and expiring records.",50,1,nil,133741)
        add("Plan nearby stops","Preview a route using known map points.",49,1,nil,134269)
        add("Pin a quest","Shift-click a Smart list entry. Use /fabook hud to show the panel.",52,1,#(c.questStars or {})>0,134400)
        add("Prepare for an instance","Review access, quests, bosses and goals.",55,1,nil,134344)
        add("Plan a group","Review recent teammates and the group finder.",45,1,nil,132485)
        add("Review the run","Compare recorded visits, gains and drops.",56,1,#(c.visits or {})>0,133739)
        add("Measure your pace","Track XP per hour, session history and zones.",51,1,nil,133743)
    else
        add("Check your profession","Open your profession in game to capture known recipes.",58,1,nil,134708)
        add("Mark a spot","Record your own gathering locations to plan a circuit.",57,1,#(c.fieldSpots or {})>0,134269)
        add("Compare farms","Choose a route and measure your own results.",42,1,nil,133784)
        add("Observe a price","Inspect item listings at the auction house. Watch useful items.",53,1,nil,133785)
        add("Check a recipe","Review materials, unknown prices and the fee assumption.",54,1,nil,134708)
        add("Plan supplies","Check bags and bank snapshots before shopping.",21,3,nil,133633)
    end
    return list,"Open a row to get started. A filled bar means the observation or choice is recorded."
end
local function find(c,mode,query)
    local list={}
    local term=(query or ""):lower():match("^%s*(.-)%s*$")
    local num=tonumber(term:match("^#?(%d+)$") or "")
    local function matches(name) return name and name:lower():find(term,1,true) end
    if mode==1 or mode==2 then
        for i=1,ns.PageCount() do
            local name=ns.PageName(i)
            local title=ns.T(name)
            if matches(title) or matches(name) then
                local group=i>=119 and "Coach" or i>=112 and "Hub" or i>=102 and "Track" or i>=91 and "Kit" or i>=84 and "Focus" or i>=74 and "Explore" or i>=62 and "Play" or i>=50 and "Tools" or i>=38 and "Guide" or i>=26 and "More" or i>=14 and "Planner" or "Account"
                local tabs={}
                for _,v in ipairs(P.groups[i] or {}) do tabs[#tabs+1]=ns.T(v) end
                list[#list+1]=row(title,#tabs>0 and table.concat(tabs,"   •   ") or ns.T(group),ns.T(group),"Open",go(i),133741)
            end
        end
    end
    if mode==2 or #term<2 and not num then
        return list,"Enter a page name, at least two letters for items or quests, or an exact ID.","Type a name or ID above."
    end
    local limit=mode==1 and 24 or 96
    local truncated=false
    if mode==1 or mode==3 then
        local ctx,seen,count=Q.context(c),{},0
        local function include(id,name)
            if seen[id] or not (num and id==num or not num and matches(name)) then return end
            seen[id]=true
            if count>=limit then truncated=true;return end
            local q=Q.quest(ctx,id)
            local r=Q.qrow(ctx,q,nil,"Quest  •  "..id)
            list[#list+1]=r;count=count+1
        end
        for _,a in ipairs(c.active or {}) do include(a.id,a.title) end
        if num then
            if ns.QuestIndex[num] then include(num) end
        else
            for _,id in ipairs(ns.QuestIDs) do
                include(id,ns.QuestIndex[id].name)
                if truncated then break end
            end
        end
    end
    if mode==1 or mode==4 then
        local seen,count={},0
        local function add(id,v,owned)
            if not id or seen[id] then return end
            if count>=limit then truncated=true;return end
            local data=ns.CatalogByID(id) or v
            if not data then return end
            seen[id]=true;count=count+1
            local name=data.name or v and v.name or ("Item #"..id)
            local r=row(name,owned and "Recorded in account storage or equipment" or data.where or G.source(data),
                "Item  •  "..id,owned and "Locate" or "Compare",nil,data.icon or G.icon(id))
            r.id=id;r.quality=data.quality;r.slot=data.slot;r.questID=data.questID;r.link="item:"..id
            r.stats=data.stats;r.source=data.source
            -- Resolve scores only when opening an item, using the same class,
            -- spec and equipment checks as the slot finder.
            local function candidate()
                if data.stats and data.slot then
                    for _,pick in ipairs(I.candidates(c,data.slot)) do
                        if pick.id==id then return pick end
                    end
                end
                return r
            end
            r.action=function(mouse)
                if mouse=="RightButton" then ns.ItemMenu(c,candidate())
                elseif owned then ns.Navigate(31,1);ns.FillInput(tostring(id))
                else I.open(c,candidate()) end
            end
            r.extra="Right-click for sources, goals, market history and more."
            list[#list+1]=r
        end
        for _,a in pairs(ForeverAccountBookDB.characters) do
            for _,key in ipairs({"gear","bags","bank"}) do
                for _,v in ipairs(a[key] or {}) do
                    if num and num==v.id or not num and matches(v.name or (v.link and v.link:match("%[(.-)%]"))) then add(v.id,v,true) end
                end
            end
        end
        if num then add(num)
        else
            for _,id in ipairs(ns.CatalogSearch(term,limit*2+1)) do add(id) end
        end
    end
    return list,truncated and ("Showing up to "..limit.." per category. Narrow the search or choose a tab.")
        or "Open a result. Right-click items for actions or quests to toggle your route.","No results. Try a different spelling or exact ID."
end
function B.rows(c,t,m,query)
    if t==50 then return ns.Activity.today(c,m)
    elseif t==51 then return ns.Activity.leveling(c,m)
    elseif t==52 then return ns.QuestTracker.rows(c,m)
    elseif t==53 or t==54 then return ns.MarketRows(c,t,m)
    elseif t==55 or t==56 then return ns.ExpeditionRows(c,t,m)
    elseif t==57 or t==58 then return ns.FieldRows(c,t,m)
    elseif t==59 then return appearance(c,m)
    elseif t==60 then return find(c,m,query)
    elseif t==61 then return firstSteps(c,m) end
end
function B.plot(g,c,mode,at,color,points,title,last)
    if not points then points,title=ns.Activity.graph(c,mode) end
    local max=0
    for _,v in ipairs(points) do max=math.max(max,v.value) end
    g.head:SetText(title)
    g.last:SetText(last or #points>0 and ("Peak   "..max..(mode==2 and " XP/h" or " XP")) or "")
    g.left:SetText(points[1] and points[1].title or "")
    g.right:SetText(#points>1 and points[#points].title or "")
    g.empty:SetText(#points==0 and "No measured intervals yet." or max==0 and "Earn XP to fill this chart." or "")
    for i,b in ipairs(g.bars) do
        local v=points[i]
        if v then
            local h=math.max(2,math.floor(80*v.value/math.max(max,1)))
            b.t:ClearAllPoints();at(b.t,b,0,81-h,20,h)
            b.tint=v.value==0 and "274658" or i==#points and "f0c989" or "6ee0c6"
            color(b.t,b.tint)
            b.title=v.title;b.note=v.note;b:Show()
        else b:Hide() end
    end
end
local cards={
    [50]={51,52,32,10},[51]={50,52,49,55},[52]={38,47,48,51},
    [53]={54,21,22,42},[54]={53,21,58,57},[55]={16,6,45,56},[56]={55,29,30,51},
    [57]={58,48,41,42},[58]={57,21,54,53},[59]={52,29,41,24},[60]={61,26,39,31},[61]={50,26,38,59}
}
local captions={
    [6]="Keys and attunements",[10]="Instance resets",[16]="Browse drops",[21]="Plan materials",[22]="Mail and auctions",
    [24]="Language and checks",[26]="Gear by slot",[29]="Live companion",[30]="Visit statistics",[31]="Account holdings",
    [32]="Mail and alerts",[38]="Recommended quests",[39]="All known quests",[41]="Compass and pins",
    [42]="Compare routes",[45]="Group planning",[47]="Your next stop",[48]="Locations and pins",[49]="Preview local stops",
    [50]="Resets and turn-ins",[51]="XP and time left",[52]="Pin objectives",[53]="Observed prices",[54]="Estimate costs",
    [55]="Quests and drops",[56]="Compare visits",[57]="Saved locations",[58]="Profession goals",[59]="Themes and displays",[61]="Setup and tips"
}
local hints={
    [6]="Check prerequisites",[10]="Review saved instances",[16]="Find a boss or wing",[21]="Recipes and shopping",
    [22]="Review last scans",[24]="Choose interface labels",[26]="Compare and shortlist",[29]="Bosses and targets",
    [30]="Gold, XP and deaths",[31]="Search across characters",[32]="Review urgent items",[38]="Quests for your level",
    [39]="Steps and rewards",[41]="Destinations and places",[42]="Record your results",[45]="Listings and contacts",
    [47]="Review queued quests",[48]="See nearby locations",[49]="Prioritize gear or XP",[50]="Check daily and weekly",
    [51]="Session and zone pace",[53]="Prices you inspected",[54]="Review fee and yield",[55]="Choose an instance",
    [56]="Loot and comparisons",[57]="Plot a circuit",[58]="Ranks and recipes",[59]="Themes and displays",
    [61]="Explore your account"
}
local function count(n,one,many) return n.." "..(n==1 and one or many) end
function B.toolbar(c,t,m,tile,action)
    local tints={"6ee0c6","f0c989","91cafe","d8b2ff"}
    local function gatheringMap()
        local here=c==J.player() and ns.Nav.here()
        ns.ZoneMap.focus[c]=ns.Field.map(c,here)
        ns.Navigate(48,4)
    end
    for i,n in ipairs(cards[t]) do
        local def=B.sections[n-49] or Q.sections[n-37] or I.sections[n-25]
        local value=captions[n]
        local hint=hints[n]
        local mode=(t==57 and n==48 or t==59 and n==41) and 4 or 1
        if n==51 then
            local rate,eta=ns.Activity.pace(c)
            if rate then value=rate.." XP/h" end
            if eta then hint=J.duration(eta).." to level" end
        elseif n==52 then value=#(c.active or {}).." active";hint=#(c.questStars or {}).." pinned   •   "..(J.setting("questOverlay",false) and "On" or "Off")
        elseif n==59 then value=theme()[1]
        elseif n==56 then value=count(#(c.visits or {}),"visit","visits")
        elseif n==57 then value=count(#(c.fieldSpots or {}),"spot","spots")
        elseif n==47 then value=count(#(c.routeQuests or {}),"stop","stops")
        elseif n==50 then
            local ready=0
            for _,a in ipairs(c.active or {}) do if a.done then ready=ready+1 end end
            if ready>0 then value=ready.." ready to turn in" end
        elseif n==53 and c.market then
            local watched=0
            for _ in pairs(c.market.watch or {}) do watched=watched+1 end
            value=watched.." watched"
        elseif n==39 then value=#ns.QuestIDs.." quests"
        elseif n==16 then value=#ns.LootData.." locations"
        elseif n==42 then value=#ns.Farming.routes.." routes"
        elseif n==55 then hint="Level "..(c.level or "?").."   •   "..#ns.LootData.." locations"
        elseif n==26 then
            local active=G.upgradeProfile(c)
            if active and active.name then hint=active.name end
        elseif n==38 then value=c.zone or "Quest guide"
        end
        tile(i,ns.T(ns.PageName(n)):upper(),value,hint,def and def[2] or 133741,t==57 and n==48 and gatheringMap or go(n,mode),tints[i])
    end
    if t==52 then action(J.setting("questOverlay",false) and "Hide" or "Show",ns.QuestTracker.toggle)
    elseif t==57 then action("Map",gatheringMap)
    elseif t==51 then action("Guide",go(38))
    elseif t==55 then action("Group",go(45,3))
    elseif t==53 then action("Costs",go(54,2))
    elseif t==54 then action("Prices",go(53))
    elseif t==56 then action("Prep",go(55))
    elseif t==60 then action("Clear",function() ns.FillInput("") end)
    elseif t==58 then action("Costs",go(76))
    elseif t==59 then action("Help",go(13))
    else action("Search",go(60)) end
end
