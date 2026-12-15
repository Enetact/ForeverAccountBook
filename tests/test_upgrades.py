"""Offline Lua 5.1 checks for recommendations and character isolation."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
ns={key="player",Planner={}}
live={}
C_Item={
   GetItemInfoInstant=function(i)
       local t=live[i]
       if t then return i,"","",t.loc,0,t.cl,t.sub end
   end,
   GetItemInfo=function(i)
       local t=live[i]
       if t then return "Example "..i,"item:"..i,3,50,t.level end
   end,
   GetItemStats=function(l) return (live[tonumber(l:match("item:(%d+)"))] or {}).stats end,
   IsEquippableItem=function(i) return i~=90007 end
}
''')
for name in ("Gear","Goals","BisData","LootData","Upgrades"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute('''
local function find(t,id)
    for _,r in ipairs(t) do if r.id==id then return r end end
end
local c={level=30,class="PRIEST",bookProfile="Discipline|Pre-raid",faction="Horde",gear={},bags={},bank={}}
ForeverAccountBookDB={characters={player=c}}
local function item(n,loc,cl,sub,stat,amount,level)
    local i=90000+n
    live[i]={loc="INVTYPE_"..loc,cl=cl,sub=sub,level=level or 29,stats={["ITEM_MOD_"..stat.."_SHORT"]=amount}}
    return {id=i,slot=n,bag=2,count=1,name="Equipment "..i,link="item:"..i}
end
c.gear={
    item(1,"HEAD",4,1,"INTELLECT",12),
    item(11,"FINGER",4,0,"INTELLECT",9),
    item(12,"FINGER",4,0,"INTELLECT",2),
    item(16,"WEAPON",2,4,"INTELLECT",10),
    item(17,"HOLDABLE",4,0,"INTELLECT",10)
}
c.bags={
    item(2,"HEAD",4,1,"INTELLECT",10),
    item(3,"HEAD",4,1,"INTELLECT",16),
    item(4,"HEAD",4,4,"INTELLECT",100),
    item(5,"HEAD",4,1,"INTELLECT",100,31),
    item(6,"WEAPON",2,7,"INTELLECT",100),
    item(7,"HEAD",4,1,"INTELLECT",100),
    item(8,"2HWEAPON",2,10,"INTELLECT",15),
    item(9,"2HWEAPON",2,10,"INTELLECT",21),
    item(10,"FINGER",4,0,"INTELLECT",3)
}
c.bank={item(13,"SHOULDER",4,1,"INTELLECT",8)}
local now=ns.UpgradeRows(c,1)
for _,i in ipairs({3,9,10,13}) do assert(find(now,90000+i),i) end
for _,i in ipairs({2,4,5,6,7,8}) do assert(not find(now,90000+i),i) end
assert(find(now,90010).kind=="Ring 2" and find(now,90013).note:match("Bank"))
-- The legal replacement can be the stronger ring or trinket. An explicit
-- slot must never silently redirect, even in a future-level comparison.
do
    local limits,calls={},{}
    C_Item.GetItemUniquenessByID=function(id)
        calls[id]=(calls[id] or 0)+1
        local rule=limits[id]
        if rule then return rule.unique,nil,rule.max,rule.group end
    end
    local function group(id,category,max) limits[id]={group=category,max=max} end
    local who={level=30,class="PRIEST",faction="Horde",bookWeights={int=1},gear=c.gear,
        bags={c.bags[9],c.bags[8]},bank={item(81,"FINGER",4,0,"INTELLECT",15)}}
    group(90011,42,1);group(90010,42,1);group(90081,42,1)
    group(90009,77,1);group(90017,77,1)
    local ready=ns.UpgradeRows(who,5,nil,"Owned")
    assert(not find(ready,90010)) -- 3 beats 2, but the legal comparison is against 9.
    local ring=assert(find(ready,90081))
    assert(ring.slot==11 and ring.gain==6 and ring.storage=="bank")
    assert(find(ready,90009)) -- The two-handed weapon also frees the old off-hand category.
    for _,n in pairs(calls) do assert(n==1) end
    assert(not find(ns.UpgradeRows(who,5,12,"Owned"),90081))
    assert(find(ns.UpgradeRows(who,5,11,"Owned"),90081).gain==6)
    group(90011,42,2);group(90081,42,2)
    assert(find(ns.UpgradeRows(who,1),90081).slot==12)
    group(90001,42,2) -- Limit also counts gear outside the paired slots.
    assert(not find(ns.UpgradeRows(who,5,12,"Owned"),90081))
    assert(find(ns.UpgradeRows(who,1),90081).slot==11)
    who.gear={item(83,"TRINKET",4,0,"INTELLECT",7),item(84,"TRINKET",4,0,"INTELLECT",2)}
    who.gear[1].slot=13;who.gear[2].slot=14
    who.bank={};who.bags={item(82,"TRINKET",4,0,"INTELLECT",11,33)}
    group(90083,88,1);group(90082,88,1)
    local later=assert(find(ns.UpgradeRows(who,5,nil,"Owned",60),90082))
    assert(later.slot==13 and later.level==33 and later.gain==4)
    assert(not find(ns.UpgradeRows(who,5,14,"Owned",60),90082))
    who.bags={who.gear[1]};limits[90083]={unique=true}
    assert(not find(ns.UpgradeRows(who,5,14,"Owned"),90083))
    C_Item.GetItemUniquenessByID=nil
    print("PASS - owned unique IDs, shared limits, forced slots, legal paired rescoring and hand replacement")
end
local to=ns.UpgradeRows(c,2)
local soon=ns.UpgradeRows(c,3)
local holy={class="PRIEST",bookProfile="Holy|Pre-raid",zone="Gnomeregan",level=30,faction="Horde",gear={}}
local localDrops=ns.UpgradeRows(holy,2)
assert(localDrops[1].note:match("^Gnomeregan"))
assert(find(localDrops,9457))
-- A saved Holy plan must not bias current Shadow recommendations.
holy.talents={tree=3,points={0,0,21},group=2}
local active,header=ns.UpgradeRows(holy,4)
assert(find(active,19309) and header:match("Shadow") and holy.bookProfile=="Holy|Pre-raid")
assert(ns.Gear.talentLabel(holy,true):match("0/0/21"))
assert(ns.Gear.talentLabel(holy,false):match("Saved"))
holy.talents={tree=2,points={0,21,0},group=1}
local _,changed=ns.UpgradeRows(holy,2)
assert(changed:match("Holy"))
holy.gear={item(16,"2HWEAPON",2,10,"INTELLECT",15)}
local paired=false
for _,r in ipairs(ns.UpgradeRows(holy,3)) do
    if r.kind=="Off hand" then
        assert(r.extra:find("two%-handed") and not r.extra:find("Empty slot"))
        paired=true
    end
end
assert(paired)
local wand=assert(find(to,273043))
assert(wand.note:find("Arcanic Enigma") and wand.value:find("31.18"))
assert(find(soon,7713) and not find(to,7713) and not find(soon,273043))
wand.action("LeftButton");assert(c.goals[1].id==273043)
ns.Navigate=function(t,m,d) assert(t==16 and m==3 and d.name=="City of Dalaran");visited=true end
wand.action("RightButton");assert(visited)
c.bags={{id=273043,slot=1,count=1,bag=0}}
assert(not find(ns.UpgradeRows(c,2),273043))
c.bookProfile="Shadow|Pre-raid"
local endgame=ns.UpgradeRows(c,4)
assert(#endgame==17 and find(endgame,19309))
c.level=60
c.bank={{id=18372,name="Blade of the New Moon",count=1,slot=1,bag=6}}
assert(find(ns.UpgradeRows(c,1),18372).value=="Plan target")
assert(#ns.UpgradeRows(c,3)==0)
C_Item.GetItemInfoInstant=nil;C_Item.GetItemInfo=nil;C_Item.GetItemStats=nil
local seen=0
for class,profiles in pairs(ns.BisData) do
    for _,p in ipairs(profiles) do
        local alt={class=class,level=30,gear={},bookProfile=p.name.."|"..p.phase}
        local list=ns.UpgradeRows(alt,2)
        assert(#list>0,p.name)
        assert(#ns.UpgradeRows(alt,4)>=16)
        local ids={}
        for _,r in ipairs(list) do
            assert(not ids[r.id] and r.kind and r.name)
            ids[r.id]=true
        end
        seen=seen+1
    end
end
assert(seen==72)
print("PASS - 72 upgrade plans, role comparisons, bank, class and level filters, 2H and paired rings, pin and dungeon navigation")
''')

lua.execute('''
local function find(t,id)
    for _,r in ipairs(t) do if r.id==id then return r end end
end
local c={class="PRIEST",level=30,faction="Horde",bookProfile="Holy|Pre-raid",gear={},bags={},bank={}}
local function rec(n,slot,int,src)
    local loc=({[11]="FINGER",[12]="FINGER",[13]="TRINKET",[14]="TRINKET",
        [16]="WEAPON",[17]="HOLDABLE",[1]="HEAD"})[slot]
    return {id=n,name="Candidate "..n,slot=slot,level=30,classID=slot==16 and 2 or 4,quality=3,
        invType="INVTYPE_"..loc,subClassID=slot==16 and 4 or slot==1 and 1 or 0,stats={int=int},
        source=src or "Quest",where="Test supplier",extra="Test requirements"}
end
local list={}
ns.SourceItems=function(char,ceiling,slot)
    assert(char==c and ceiling==c.level)
    return list
end
local function rows(slot,source) return ns.UpgradeRows(c,5,slot,source) end
local function one(slot,source) return assert(find(rows(slot,source or "Quest"),list[1].id)) end
c.gear={rec(91001,11,10),rec(91002,12,4),rec(91003,13,2),rec(91004,14,12),rec(91005,16,8),rec(91006,17,5)}
list={rec(91100,11,7)}
local r=one(12)
assert(r.verdict=="Upgrade" and r.gain==3 and r.percent==75 and r.score==7 and r.oldScore==4)
assert(r.slot==12 and r.kind=="Ring 2" and r.replaces=="Candidate 91002" and r.delta=="+3 Intellect")
assert(r.note=="Test supplier" and r.extra:match("Test requirements") and r.extra:match("Estimate"))
assert(one(11).verdict=="Downgrade" and one(11).gain==-3 and one(11).percent==-30)
assert(one().slot==12)
list={rec(91100,13,2)}
assert(one(13).verdict=="Sidegrade" and one(13).gain==0 and one(14).gain==-10)
list={rec(91001,11,10)}
assert(not find(rows(11),91001) and one(12).gain==6)
list[1].unique=true
assert(not find(rows(12),91001))
list={rec(91111,16,15)}
list[1].twoHand=true;list[1].invType="INVTYPE_2HWEAPON";list[1].subClassID=10
r=one(16)
assert(r.gain==2 and r.oldScore==13 and r.replaces=="Candidate 91005 + Candidate 91006")
c.gear={list[1]}
list={rec(91112,17,25)}
assert(one(17).verdict=="Compare" and not one(17).gain and one(17).extra:match("two%-handed"))
assert(one(17).requiresMainHand)
list={rec(91113,16,25)}
assert(one(16).verdict=="Compare" and not one(16).gain)
c.gear=nil
list={rec(91114,1,12)}
assert(one(1).verdict=="Compare" and one(1).oldScore==nil and one(1).percent==nil)
c.gear={}
assert(one(1).gain==12 and not one(1).percent)
list[1].stats=nil
assert(one(1).verdict=="Compare" and not one(1).gain)
list[1].stats={int=12};list[1].random=true
assert(one(1).verdict=="Compare" and not one(1).gain)
list={rec(91115,1,10)}
c.gear={rec(91116,1,5)}
c.bookWeights={int=0,unknown=500}
assert(one(1).verdict=="Sidegrade" and one(1).gain==0)
c.bookWeights={int=1.75}
assert(one(1).gain==8.75 and ns.OriginalWeight(c,"int")==1)
c.bookWeights=nil
for _,style in ipairs({"Auto","Damage","Healing","PvP","Tank","Survival","Mana","Solo"}) do
    c.bookStyle=style
    assert(one(1).gain==ns.OriginalWeight(c,"int")*5,style)
end
c.bookStyle="Healing"
list[1].stats={spellCritPct=1,meleeCritPct=50,sp=5,heal=5}
assert(one(1).score==10)
c.bookStyle="Auto"
list={}
for i,src in ipairs({"Quest","Craft","Auction","Vendor","Reputation","World","Raid","PvP"}) do
    list[i]=rec(91200+i,1,8,src)
    if src=="Raid" then assert(not find(rows(1,src),91200+i)) else
        assert(find(rows(1,src),91200+i).source==src)
    end
end
c.level=60
assert(find(rows(1,"Raid"),91207))
list[3].price=150000
local alt=rec(91203,1,8,"Auction")
alt.price=10203;table.insert(list,alt)
local bids=rows(1,"Auction")
assert(#bids==1 and bids[1].price==10203 and bids[1].extra:match("1g 2s 3c"))
c.bank={rec(91201,1,8)}
assert(not find(rows(1,"Quest"),91201))
assert(find(rows(1,"Owned"),91201).note:match("Bank"))
c.bank={}
list={rec(91300,1,8),rec(91301,1,8),rec(91302,1,8),rec(91303,1,8),rec(91304,1,8),rec(91305,1,8)}
list[1].level=61;list[2].level=nil;list[3].class="WARRIOR";list[4].faction="Alliance";list[5].subClassID=4
list[6].requiresProfession="Engineering";list[6].skillRank=200
c.skills={{name="Engineering",rank=199}}
assert(#rows(1,"Quest")==0)
c.skills[1].rank=200
assert(#rows(1,"Quest")==1)
-- A generic one-hand sword can go in a trained off-hand. A main-hand sword cannot.
c.class="WARRIOR";c.bookProfile="Fury|Pre-raid";c.bookStyle="Damage";c.gear={}
c.level=19
list={rec(91306,16,5)}
list[1].subClassID=7;list[1].stats={str=2,dps=9};list[1].level=1
assert(#rows(17,"Quest")==0)
c.level=20
assert(one(17).score==11 and one(16).score==20)
list[1].invType="INVTYPE_WEAPONMAINHAND"
assert(#rows(17,"Quest")==0)
list={rec(91307,1,5)}
list[1].subClassID=4
c.level=39
assert(#rows(1,"Quest")==0)
c.level=40
assert(#rows(1,"Quest")==1)
c.class="PRIEST";c.bookProfile="Holy|Pre-raid";c.bookStyle="Auto";c.gear={rec(91308,1,5)}
local requests=0
C_Item.GetItemStats=function() requests=requests+1 end
C_Item.GetItemInfo=function() requests=requests+1 end
C_Item.GetItemInfoInstant=function() requests=requests+1 end
list={}
for i=1,5000 do list[i]=rec(92000+i,i%10==0 and 1 or 11,1+i%30,"Vendor") end
local many=rows(1,"Vendor")
assert(#many==500 and requests<=2,requests)
assert(many[1].gain>many[#many].gain)
print("PASS - forced ring and trinket slots, 2H pairs, signed changes, 8 styles and sources, unknowns, 5000 records")
''')

# Exercise the production catalog and source adapters under a minimal client.
def check_adapters():
    lua.execute('''
        ns.SourceItems=nil
        function CreateFrame()
            return {SetScript=function() end,RegisterEvent=function() end}
        end
        time=function() return 10000 end
    ''')
    for module in ("Catalog","Rewards","Sources"):
        lua.execute((src/(module+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
    lua.execute('''
        local priest={class="PRIEST",level=30,gear={},zone="Gnomeregan",faction="Horde",bookProfile="Holy|Pre-raid"}
        local function find(t,id) for _,r in ipairs(t) do if r.id==id then return r end end end
        local immediate=ns.UpgradeRows(priest,2)
        local gnome=assert(find(immediate,9457))
        assert(immediate[1].note:find("^Gnomeregan"))
        assert(gnome.slot==16 and gnome.score>0 and gnome.verdict=="Upgrade")
        local wand=assert(find(ns.UpgradeRows(priest,5,18,"Dungeon"),273043))
        assert(wand.slot==18 and wand.score>0)
        local list=ns.UpgradeRows(priest,5)
        assert(#list>20)
        for _,r in ipairs(list) do
            assert(r.level<=30 and r.source~="Raid")
        end
        for _,slot in ipairs(ns.Gear.slots) do
            local matches=ns.UpgradeRows(priest,5,slot)
            assert(#matches>=1,"Slot missing "..slot)
            for _,r in ipairs(matches) do assert(r.slot==slot) end
        end
        local healer={class="PRIEST",level=60,gear={},faction="Horde",bookProfile="Holy|Pre-raid"}
        local function spellWeapon()
            return assert(find(ns.UpgradeRows(healer,5,16,"Raid"),278551))
        end
        local calls=0
        C_Item.IsItemDataCachedByID=function() return false end
        C_Item.GetItemStats=function(link)
            calls=calls+1
            assert(link=="item:278551")
            return {ITEM_MOD_SPELL_HEALING_DONE_SHORT=184,ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=61}
        end
        local pending=spellWeapon()
        assert(calls==0 and not pending.score and not pending.gain and not pending.percent)
        assert(pending.extra:find("Spell bonus unverified"))
        C_Item.IsItemDataCachedByID=function(id) return id==278551 end
        local resolved=spellWeapon()
        assert(calls>0 and resolved.score>0 and not resolved.extra:find("Spell bonus unverified"))
        assert(not ns.CatalogByID(278551).stats.heal)
        C_Item.GetItemStats=nil
        C_Item.IsItemDataCachedByID=nil
        local capped={class="WARRIOR",level=60,gear={},faction="Alliance"}
        local all=ns.UpgradeRows(capped,5)
        local found={}
        for _,r in ipairs(all) do found[r.source]=true end
        for _,src in ipairs({"Dungeon","Quest","Craft","World","Raid","Vendor","Reputation","PvP"}) do
            assert(found[src],"Missing "..src)
        end
        -- Quest acquisition and wearing an item can have distinct level requirements.
        local worn={class="WARRIOR",level=40,gear={},faction="Alliance",bookProfile="Fury|Pre-raid",
                    bags={{id=15411,bag=0,slot=2}}}
        assert(ns.CatalogByID(15411).level>40 and ns.CatalogByID(15411).requiredLevel==0)
        assert(find(ns.UpgradeRows(worn,1),15411))
        print("PASS - catalog and source adapters, all 17 slot filters, "..#list.." level 30 and "..#all.." level 60 comparisons")
    ''')


check_adapters()
