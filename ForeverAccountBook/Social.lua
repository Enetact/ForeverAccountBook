-- WoW-character friends and party only. Never query nearby players or Battle.net.
local _,ns=...
local F,L=C_FriendList or {},C_LFGList or {}
local function public(x)
    if issecretvalue and issecretvalue(x) then return nil end
    return x
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a,b end
end
local function num(n)
    if type(public(n))=="number" and n>=0 and n<1e12 then return math.floor(n) end
end
local function title(s)
    if type(public(s))=="string" and s~="" and #s<=160 and not s:find("[|%c]") then return s end
end
local function character(s)
    if title(s) and #s<=96 and not s:find("[#@%d:]") and s~=UNKNOWNOBJECT and s~=UNKNOWN then return s end
end
local function data(x) if type(public(x))=="table" then return x end end
local function player()
    local d=ForeverAccountBookDB
    return d and d.characters and d.characters[ns.key]
end
local function now() return num(read(GetServerTime)) or num(read(time)) or 0 end
local function settings(c)
    c.social=c.social or {}
    return c.social
end
local function row(name,note,kind,value,action)
    return {name=name,note=note,kind=kind,value=value,action=action}
end
local function go(tab,mode) return function() ns.Navigate(tab,mode) end end
local function message(s) if ns.Planner then ns.Planner.message=s end end
local roleName={TANK="Tank",HEALER="Healer",DAMAGER="Damage"}
local function unit(token,c)
    if read(UnitExists,token)==false then return end
    local first,last=read(UnitNameUnmodified or UnitName,token)
    local name=character(first)
    if not name then return end
    if character(last) then name=character(name.." "..last) end
    if not name then return end
    local role=title(read(UnitGroupRolesAssigned,token))
    return {name=name,role=roleName[role],level=num(read(UnitLevel,token)),class=title(read(UnitClass,token)),
        self=token=="player" or read(UnitIsUnit,token,"player")==true or c.name==name,
        leader=read(UnitIsGroupLeader,token)==true,offline=read(UnitIsConnected,token)==false}
end
local function members(c)
    local n=math.min(40,num(read(GetNumGroupMembers)) or 0)
    local raid=read(IsInRaid)==true
    local out={}
    local function add(token)
        local p=unit(token,c)
        if p then out[#out+1]=p end
    end
    if raid then
        for i=1,n do add("raid"..i) end
    else
        add("player")
        for i=1,math.min(4,n-1) do add("party"..i) end
    end
    return out,n,raid
end

-- Only opt-in group snapshots and explicit favorite clicks persist character names.
local function expire(s)
    local list=s.recent
    if not list then return end
    local cutoff=now()-30*86400
    for i=#list,1,-1 do
        if i>60 or list[i].at<=cutoff then table.remove(list,i) end
    end
end
local function observe(c)
    local s=c.social
    if not s or not s.remember then return end
    expire(s)
    local list,n,raid=members(c)
    if n<2 then return end
    local recent,seen={},{}
    local function add(p)
        if not seen[p.name] and #recent<60 then
            seen[p.name]=true
            recent[#recent+1]=p
        end
    end
    for _,p in ipairs(list) do
        if not p.self and not p.offline then
            add({name=p.name,at=now(),role=p.role,group=raid and "Raid" or "Party"})
        end
    end
    for _,v in ipairs(s.recent or {}) do add(v) end
    s.recent=recent
end
local labels={"Favorite","Dungeons","Raid","Quests","Crafting","PvP","Mentor"}
local function indexOf(list,name)
    for i,p in ipairs(list or {}) do if p.name==name then return i,p end end
end
local function person(c,p,note,kind,value)
    if p.self then return row(p.name,note,kind,"You") end
    local _,fav=indexOf(c.social and c.social.favorites,p.name)
    if fav then note=labels[fav.tag].."  •  "..note end
    return row(p.name,note,kind,fav and "★ "..value or value,function(mouse)
        local s=settings(c)
        s.favorites=s.favorites or {}
        local i,v=indexOf(s.favorites,p.name)
        if mouse=="RightButton" then
            if v then v.tag=v.tag%#labels+1 else message("Add a favorite first.") end
        elseif i then table.remove(s.favorites,i)
        elseif #s.favorites<50 then s.favorites[#s.favorites+1]={name=p.name,tag=1}
        else message("50 favorites. Remove one to make room.") end
    end)
end
local function details(p)
    return (p.level and p.level>0 and "Lv "..p.level.."  " or "")..(p.class or "Character")
end
local function people(c,mode)
    local rows,s={},c.social or {}
    local help="Click to star or unstar. Right-click a favorite to change its local tag."
    if mode<=2 and c~=player() then return rows,"Live data only.","Log into this character to view friends and groups." end
    if mode==1 then
        local count=num(read(F.GetNumFriends))
        if not count or not F.GetFriendInfoByIndex then
            return rows,"WoW character friends only.","Friend list unavailable. Open the game’s Social panel."
        end
        for i=1,math.min(count,200) do
            local f=data(read(F.GetFriendInfoByIndex,i))
            local name=f and character(f.name)
            if name then
                local online=public(f.connected)
                local p={name=name,level=num(f.level),class=title(f.className)}
                local state=online==false and "Offline" or not online and "Unknown" or
                    public(f.dnd) and "Busy" or public(f.afk) and "Away" or "Online"
                local r=person(c,p,details(p).."  •  WoW friend",state,"Friend")
                r.online=online==true
                rows[#rows+1]=r
            end
        end
        table.sort(rows,function(a,b) if a.online~=b.online then return a.online end return a.name<b.name end)
        return rows,help,"No visible WoW character friends. Open Social to check."
    elseif mode==2 then
        local list,n,raid=members(c)
        if n<2 then return rows,"Only your current party or raid is shown.","Solo. See Group finder for a five-player plan." end
        for _,p in ipairs(list) do
            rows[#rows+1]=person(c,p,details(p)..(p.leader and "  •  Leader" or ""),
                p.offline and "Offline" or p.role or "Role unknown",raid and "Raid" or "Party")
        end
        return rows,help,"Roster details are currently unavailable."
    elseif mode==3 then
        if not s.remember then
            rows[1]=row("Recent groups off","Choose whether to remember group members for this character.","Privacy","Open",go(45,4))
        else
            expire(s)
            for _,p in ipairs(s.recent or {}) do
                rows[#rows+1]=person(c,p,p.group.."  •  "..(p.role or "Role unknown"),
                    date("%d %b %H:%M",p.at),"Recent")
            end
        end
        return rows,help,"No recorded groups yet. Log in and join a party or raid."
    else
        for _,p in ipairs(s.favorites or {}) do
            rows[#rows+1]=person(c,p,"Private tag for this character","Local","Saved")
        end
        return rows,help,"Click a friend or group member to save a local favorite."
    end
end

local function allowed()
    if read(L.IsPremadeGroupFinderEnabled)==false then return false end
    if read((C_LFGInfo or {}).CanPlayerUsePremadeGroup)==false then return false end
    return true
end
local function openFinder(mouse)
    if mouse=="RightButton" then return end
    if read(InCombatLockdown) then message("Open Group Finder after combat.") return end
    if not allowed() then message("Group Finder is unavailable for this character.") return end
    -- Match the Forever client's native binding, using its Browse tab.
    if not LFGVanilla_ToggleFrame then read(GroupFinderVanillaStyle_LoadUI) end
    local frame=LFGParentFrame
    if not (frame and read(frame.IsShown,frame) and public(frame.selectedTab)==2) then
        if type(LFGVanilla_ToggleFrame)~="function" or not pcall(LFGVanilla_ToggleFrame,2) then
            message("Use the game's Group Finder key.") return
        end
    end
    frame=LFGParentFrame
    if frame and read(frame.IsShown,frame) and ForeverAccountBookWindow then
        ForeverAccountBookWindow:Hide()
    else message("Use the game's Group Finder key if the window didn't open.") end
end
local function browse()
    return row("Open Group Finder","Browse in Blizzard’s window. Reopen AccountBook to review Listings.",
        "Game window","Open",openFinder)
end
local failed=false
local function listings()
    local rows={}
    local hint="Live results only. Choose a row to open the game’s Group Finder."
    if not allowed() then return rows,hint,"Group Finder is unavailable on this character." end
    if failed then return rows,hint,"The last search failed. Retry in Group Finder." end
    local _,ids=read(L.GetFilteredSearchResults or L.GetSearchResults)
    if not data(ids) or not L.GetSearchResultInfo then
        return rows,hint,"Results unavailable. Browse in the game's Group Finder."
    end
    for i=1,math.min(60,#ids) do
        local id=num(ids[i])
        local result=id and data(read(L.GetSearchResultInfo,id))
        if result and public(result.isDelisted)==false and not (issecretvalue and issecretvalue(result.censored))
           and public(result.censored)~=true then
            local activities=data(result.activityIDs)
            local aid=activities and num(activities[1]) or num(result.activityID)
            local activity=aid and data(read(L.GetActivityInfoTable,aid))
            local name=activity and (title(activity.fullName) or title(activity.shortName))
            if not name and aid then name=title(read(L.GetActivityFullName,aid)) end
            if name then
                local n,max=num(result.numMembers),activity and num(activity.maxNumPlayers)
                local howMany=n and tostring(n)..(max and max>0 and " / "..max or " members") or "Unknown"
                local age=num(result.age)
                local note=age and "Listed "..math.floor(age/60).." min ago" or "Age unavailable"
                if activities and #activities>1 then note=note.."  •  +"..(#activities-1).." activities" end
                if public(result.newPlayerFriendly) then note=note.."  •  New players welcome" end
                rows[#rows+1]=row(name,note,howMany,"Browse",openFinder)
            end
        end
    end
    return rows,hint,"Search in Group Finder first. Hidden or delisted groups are omitted."
end

local roles={"Unassigned","Tank","Healer","Damage"}
local function plan(c)
    local s=c.social or {}
    local out,counts={}, {Tank=0,Healer=0,Damage=0}
    local list,n,raid=members(c)
    local chosen=roles[s.role or 1]
    for _,p in ipairs(list) do
        local role=p.role or (p.self and chosen)
        if not p.offline and counts[role] then counts[role]=counts[role]+1 end
    end
    out[1]=row("My planned role","Click to cycle. Your assigned group role takes priority.","Private",chosen,function()
        settings(c).role=(s.role or 1)%#roles+1
    end)
    if raid then
        out[2]=row("Raid roster","Check raid assignments with your raid leader. Five-player targets are off.",
            n.." players","View",go(44,2))
    else
        out[2]=row("Party size","Members count toward size even when their role is unknown.","5-player plan",math.max(1,n).." / 5",go(44,2))
    end
    for i=2,4 do
        local role=roles[i]
        local need=role=="Damage" and 3 or 1
        local have=counts[role]
        local note=raid and "Known connected players only." or
            (have>=need and "Covered by assigned or planned roles." or "Confirm "..(need-have).." more with the group.")
        local r=row(role,note,raid and "Raid" or "Party",raid and tostring(have) or have.." / "..need)
        if not raid then r.progress=math.min(1,have/need) end
        out[#out+1]=r
    end
    out[#out+1]=row("Dungeon checklist","Click to review bosses, quests and targets.","Guide","View",go(29,1))
    out[#out+1]=row("Access & keys","Check recorded keys and attunements before travelling.","Readiness","View",go(6,1))
    return out,"Planning only. Confirm roles with your group. No role changes are sent."
end

local function privacy(c)
    local s=c.social or {}
    local out={}
    out[1]=row("Remember recent groups","Click to toggle. Switching off also erases recent names for this character.",
        "Last 30 days",s.remember and "On" or "Off",function(button)
            if button=="RightButton" then return end
            local prefs=settings(c)
            prefs.remember=not prefs.remember
            if prefs.remember and c==player() then observe(c) else prefs.recent=nil end
        end)
    out[2]=row("Clear recent groups","Right-click to remove recent names and turn recording off.",
        "This character",tostring(#(s.recent or {})),function(button)
            if button=="RightButton" then s.recent=nil;s.remember=false end
        end)
    out[3]=row("Clear favorites","Right-click to erase local favorites and tags. Game friends are unchanged.",
        "This character",tostring(#(s.favorites or {})),function(button)
            if button=="RightButton" then s.favorites=nil end
        end)
    out[4]=row("What is saved","Up to 50 starred WoW names with tags, 60 recent teammates and your role plan.","Local only","Info")
    out[5]=row("Clear social data","Right-click to remove this character’s social history, favorites and plan.",
        "This character","Clear",function(button) if button=="RightButton" then c.social=nil end end)
    return out,"Only this character. Friends, listings and party membership are live views."
end
function ns.SocialRows(c,tab,mode)
    if not c then return {},"","Log in on a character first." end
    if tab==44 then return people(c,mode or 1) end
    if mode==4 then return privacy(c) end
    if c~=player() then return {},"Live data only.","Select the logged-in character to use Group Finder." end
    if mode==2 then return listings() end
    if mode==3 then return plan(c) end
    return {
        browse(),
        row("Listings","Review activities and group sizes from your last game search.","Read only","View",go(45,2)),
        row("Group plan","Review your role and the party's five-player checklist.","Local","Plan",go(45,3)),
        row("Party","View current teammates and mark favorites.","Live","View",go(44,2)),
        row("Privacy","Manage recent group history and saved favorites.","Local","Open",go(45,4)),
    },"Search and join in Blizzard’s window. AccountBook never contacts players."
end

local f=CreateFrame("Frame")
local pending,dirty=false,false
local function refresh()
    pending=false
    local c=player()
    if dirty and c then
        dirty=false
        if ns.Trap then ns.Trap("Recent group",observe,c) else observe(c) end
    end
    if ns.Changed then
        if ns.Trap then ns.Trap("Social refresh",ns.Changed) else ns.Changed() end
    end
end
for _,event in ipairs({"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","GROUP_LEFT","FRIENDLIST_UPDATE",
    "LFG_LIST_SEARCH_FAILED","LFG_LIST_SEARCH_RESULTS_RECEIVED","LFG_LIST_SEARCH_RESULT_UPDATED",
    "LFG_LIST_UPDATE_SEARCH_RESULTS","LFG_LIST_AVAILABILITY_UPDATE","PLAYER_REGEN_ENABLED"}) do
    pcall(f.RegisterEvent,f,event)
end
f:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_ENTERING_WORLD" or event=="GROUP_ROSTER_UPDATE" then dirty=true end
    if event=="LFG_LIST_SEARCH_FAILED" then failed=true end
    if event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" then failed=false end
    if pending or read(InCombatLockdown) then return end
    pending=true
    if C_Timer and C_Timer.After then C_Timer.After(.25,refresh) else refresh() end
end)
