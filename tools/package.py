"""Build a deterministic, single-folder WoW archive. Run with Python 3.10+."""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
from hashlib import sha256
import re
from readonly import check_read_only
from release import current_version, notice_files

if not __debug__:
    raise RuntimeError("Run packaging with assertions enabled")
root=Path(__file__).resolve().parent.parent
name="ForeverAccountBook"
src=root/name
toc=name+".toc"
manifest=(src/toc).read_text(encoding="utf8")
version=current_version(root)
assert "## SavedVariables: ForeverAccountBookDB" in manifest
assert "## Interface: 16001" in manifest
modules=[s.strip() for s in manifest.splitlines() if s.strip() and not s.startswith("#")]
assert modules==["Locale.lua","LootData.lua","BisData.lua","Rewards.lua","Access.lua","Goals.lua","History.lua","Gear.lua","Collector.lua","Trade.lua","Catalog.lua","Enchants.lua","Sources.lua","Upgrades.lua","Planner.lua","Journey.lua","IconData.lua","IconKinds.lua","Icons.lua","Insights.lua","QuestData.lua","Navigation.lua","Farming.lua","Social.lua","Guide.lua","QuestEligibility.lua","GuidePages.lua","Activity.lua","QuestTracker.lua","Market.lua","Expeditions.lua","Fieldwork.lua","Itinerary.lua","Supplies.lua","Renown.lua","Pack.lua","Encounters.lua","Training.lua","MapData.lua","DungeonMaps.lua","Explore.lua","ExploreViews.lua","Play.lua","PlayViews.lua","Toolkit.lua","ZoneMap.lua","Workbench.lua","PaperDoll.lua","Hunts.lua","Transfers.lua","Circuits.lua","GearCompare.lua","Focus.lua","FocusViews.lua","MapPins.lua","MinimapRoute.lua","QuestMap.lua","Loadouts.lua","SkillRoute.lua","Progress.lua","FieldBar.lua","Kit.lua","KitViews.lua","RewardChoices.lua","Deadlines.lua","BagReview.lua","SlotBoard.lua","QuickJump.lua","FieldViews.lua","Splits.lua","Enhancements.lua","Cashflow.lua","QuestPaths.lua","Trails.lua","DungeonPrep.lua","LevelRoad.lua","FarmReview.lua","BagAtlas.lua","NextUp.lua","Inbox.lua","ActivityMap.lua","GearReasons.lua","Shopping.lua","RunCompanion.lua","GatherData.lua","GatherRoutes.lua","SessionPlan.lua","Hub.lua","Track.lua","PlanViews.lua","HubViews.lua","TrackViews.lua","Advisor.lua","Builds.lua","Harvest.lua","Profits.lua","QuestLens.lua","QuestLensViews.lua","Readiness.lua","LevelCoach.lua","RouteSolver.lua","QuestEffort.lua","LevelHorizon.lua","LevelRoute.lua","RouteContinuation.lua","CoachCompanion.lua","LevelingViews.lua","QuestAnalysis.lua","MiniDash.lua","Coach.lua","CoachViews.lua","RaidNight.lua","RaidLoot.lua","RaidPacking.lua","RaidStories.lua","RaidPages.lua","RaidViews.lua","RollGames.lua","SocialCards.lua","SocialCardViews.lua","PullSummary.lua","PullViews.lua","SocialStats.lua","SocialRoom.lua","SocialNetwork.lua","SocialViews.lua","Heroes.lua","Art.lua","Dashboard.lua"]
files=[toc,*modules,"Mark.tga","Heroes.tga","Realms.tga","Icons.tga","Direction.tga","Bindings.xml"]
from xml.etree import ElementTree as ET
bindings=ET.parse(src/"Bindings.xml").getroot()
assert bindings.tag=="Bindings" and len(bindings)==3
for b,target in zip(bindings,["JUMP","BOARD","BOOK"]):
    attrs={"name":"FABOOK_"+target}
    if target=="JUMP":
        attrs["header"]="FOREVERACCOUNTBOOK"
    assert b.tag=="Binding" and b.attrib==attrs
    assert b.text.strip()=='ForeverAccountBookBinding("'+target+'")'
assert set(files)=={f.name for f in src.iterdir()}, "Only game files belong in the add-on folder"
data={}
for f in files:
    path=src/f
    assert path.is_file() and not path.is_symlink()
    b=path.read_bytes()
    if f.endswith((".lua", ".xml")):
        check_read_only(f, b.decode("utf-8"))
    if f.endswith(".lua"):
        code=b.decode("utf-8")
        assert not re.search(r"(?:RunScript|loadstring|SendChatMessage|io\.open|os\.execute)\s*\(",code)
        # The only transport is the opt-in Social adapter. Keep all other modules local.
        if f != "SocialNetwork.lua":
            assert "SendAddonMessage" not in code
        else:
            assert code.count("C_ChatInfo.SendAddonMessage") == 1
            assert "SendAddonMessage" not in code.replace("C_ChatInfo.SendAddonMessage", "")
            assert '"GUILD"' not in code and '"CHANNEL"' not in code
    data[name+'/'+f]=b
for f in notice_files(version):
    path=root/f
    assert path.is_file() and not path.is_symlink() and path.stat().st_size>0
    data[name+'/'+f]=path.read_bytes()
dist=root/'dist'
dist.mkdir(exist_ok=True)
output=dist/(name+"-"+version+".zip")
buf=output.with_suffix(".tmp")
with ZipFile(buf,'w') as zip:
    for key,contents in data.items():
        info=ZipInfo(key,date_time=(2026,12,13,0,0,0))
        info.create_system=3
        info.external_attr=0o100644<<16
        zip.writestr(info,contents,compress_type=ZIP_DEFLATED,compresslevel=9)
with ZipFile(buf) as zip:
    assert zip.testzip() is None
    assert zip.namelist()==list(data)
    for k,v in data.items(): assert v==zip.read(k)
if output.exists() and output.read_bytes()!=buf.read_bytes():
    buf.unlink()
    raise SystemExit("Existing ZIP has different bytes. Choose a new version or use a clean checkout.")
buf.replace(output)
digest=sha256(output.read_bytes()).hexdigest()
output.with_suffix(".zip.sha256").write_text(digest+"  "+output.name+"\n",encoding="ascii",newline="\n")
print(output.name,output.stat().st_size,"bytes",digest)
