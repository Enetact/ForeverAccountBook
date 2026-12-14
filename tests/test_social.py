"""Offline Forever API tests. Run with Python and lupa.lua51."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook" / "Social.lua"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
hero={name="Elan Vale"}
alt={name="Other"}
ForeverAccountBookDB={characters={hero=hero,alt=alt}}
ns={key="hero",Planner={},Navigate=function(t,m) nav=t*10+m end}
date=os.date
now=20000000
function GetServerTime() return now end
function CreateFrame()
    return {RegisterEvent=function() end,SetScript=function(_,_,f) fire=function(...) f(nil,...) end end}
end
secret={}
function issecretvalue(x) return x==secret end
function InCombatLockdown() return locked end
function UnitIsUnit(token) return token=="player" or token=="raid1" end
function UnitNameUnmodified(token)
    if UnitIsUnit(token) then return "Elan","Vale" end
    if token=="party1" then return "Ash","Hill" end
    if token=="party2" then return secret end
    if token:match("^raid") then return "Member"..string.char(64+tonumber(token:sub(5)))..suffix end
    error("unexpected unit")
end
function UnitGroupRolesAssigned(token)
    if token=="party1" then return "HEALER" end
    return "NONE"
end
function GetNumGroupMembers() return solo and 0 or raid and 26 or 3 end
function IsInRaid() return raid end
C_FriendList={
 GetNumFriends=function() return 4 end,
 GetFriendInfoByIndex=function(i)
    return ({{name="Offline",connected=false},{name="Ash Hill",connected=true,guid="PRIVATE",notes="PRIVATE"},
        {name=secret},{name="Tag#0000"}})[i]
 end
}
open=0
LFGParentFrame={IsShown=function() return opened end}
function LFGVanilla_ToggleFrame(i) assert(i==2) open=open+1 opened=true LFGParentFrame.selectedTab=i end
local r={{activityIDs={11,22},age=200,numMembers=2,isDelisted=false,censored=false,
            leaderName="PRIVATE",comment="PRIVATE",partyGUID="PRIVATE"},
          {activityIDs={11},isDelisted=true},{activityIDs={11},censored=true,isDelisted=false},
          {activityIDs=secret,isDelisted=false},secret,{activityIDs={11},isDelisted=false,censored=secret}}
C_LFGInfo={CanPlayerUsePremadeGroup=function() return not blocked end}
C_LFGList={
 GetFilteredSearchResults=function() return 6,{1,2,3,4,5,6} end,
 GetSearchResultInfo=function(i) return r[i] end,
 GetActivityInfoTable=function(id) return {fullName="The Hall",maxNumPlayers=5} end
}
""")
lua.execute(src.read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local function page(tab,m,c)
    local rows,footer=ns.SocialRows(c or hero,tab,m)
    assert(#footer<=75,footer)
    return rows
end
fire("PLAYER_ENTERING_WORLD")
fire("GROUP_ROSTER_UPDATE")
local friends=page(44,1)
assert(#friends==2 and friends[1].name=="Ash Hill" and friends[2].kind=="Offline")
assert(#page(44,2)==2 and #page(44,1,alt)==0 and #page(45,2,alt)==0)
assert(not hero.social and not alt.social)
friends[1].action("LeftButton")
local saved=page(44,4)
assert(#saved==1 and saved[1].name=="Ash Hill")
saved[1].action("RightButton")
assert(page(44,4)[1].note:find("Dungeons"))
page(44,3)[1].action()
assert(nav==454)
page(45,4)[1].action("RightButton")
assert(not hero.social.remember)
page(45,4)[1].action()
assert(hero.social.remember and #hero.social.recent==1 and hero.social.recent[1].name=="Ash Hill")
fire("GROUP_ROSTER_UPDATE")
assert(#hero.social.recent==1)
local plan=page(45,3)
assert(plan[3].value=="0 / 1" and plan[4].value=="1 / 1")
plan[1].action()
assert(page(45,3)[3].value=="1 / 1")
assert(#page(45,2)==1 and page(45,2)[1].name=="The Hall" and page(45,2)[1].kind=="2 / 5")
assert(open==0)
local launch=page(45,1)[1].action
locked=true;launch("LeftButton")
locked=false;blocked=true;launch("LeftButton")
blocked=false;launch("RightButton")
assert(open==0)
launch("LeftButton");launch("LeftButton")
assert(open==1)
fire("LFG_LIST_SEARCH_FAILED");assert(#page(45,2)==0)
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED");assert(#page(45,2)==1)
raid=true
for _,s in ipairs({"A","B","C"}) do suffix=s;fire("GROUP_ROSTER_UPDATE") end
assert(#page(44,3)==60 and #page(44,2)==26 and page(45,3)[2].name=="Raid roster")
solo=true
now=now+31*86400
assert(#page(44,3)==0 and #page(44,2)==0)
local function inspect(t)
    for k,v in pairs(t) do
        assert(v~=secret and v~="PRIVATE" and k~="guid" and k~="notes")
        if type(v)=="table" then inspect(v) end
    end
end
inspect(hero.social)
page(45,4)[2].action("RightButton")
solo=false;fire("GROUP_ROSTER_UPDATE")
assert(not hero.social.remember and not hero.social.recent)
page(45,4)[3].action("RightButton")
assert(#page(44,4)==0)
page(45,4)[5].action("RightButton")
assert(not hero.social and not alt.social)
C_FriendList.GetNumFriends=nil
C_LFGList.GetFilteredSearchResults=nil
GetNumGroupMembers=nil
assert(#page(44,1)==0 and #page(45,2)==0 and #page(44,2)==0)
""")
print("PASS - social privacy, party roles, local favorites, Finder, listings and missing APIs")
