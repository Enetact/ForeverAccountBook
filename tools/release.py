"""Prepare versions and verify the exact game archive in a clean install."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

from curseforge import ADDON, VERSION, inspect_zip, UploadError

ROOT = Path(__file__).resolve().parents[1]
TOC = f"{ADDON}/{ADDON}.toc"
BUILD = f"{ADDON}/Gear.lua"
HISTORY = "CHANGELOG.md"


def rank(version):
    match = VERSION.fullmatch(version)
    if not match:
        raise ValueError("Expected X.Y.Z, X.Y.Z-beta.N or X.Y.Z-alpha.N")
    phase = {"alpha": 0, "beta": 1, None: 2}[match[4]]
    return (*map(int, match.groups()[:3]), phase, int(version.split(".")[-1]) if phase < 2 else 0)


def notice_files(version):
    # Preserve the file set of the existing 3.0.0 submission.
    return ("LICENSE", "THIRD_PARTY_NOTICES.md") if rank(version) > rank("3.0.0") else ()


def current_version(root):
    toc = (root / TOC).read_text(encoding="utf8")
    lua = (root / BUILD).read_text(encoding="utf8")
    versions = re.findall(r"^## Version: (.+)$", toc, re.M)
    if len(versions) != 1 or re.findall(r'^ns\.build="([^"]+)"$', lua, re.M) != versions:
        raise ValueError("The TOC and Gear.lua must declare the same version exactly once")
    rank(versions[0])
    return versions[0]


def next_version(old, target):
    x, y, z = rank(old)[:3]
    version = {"major": f"{x+1}.0.0", "minor": f"{x}.{y+1}.0", "patch": f"{x}.{y}.{z+1}"}.get(target, target)
    if rank(version) <= rank(old):
        raise ValueError("Choose a version newer than the current build")
    return version


def notes_for(history, version):
    matches = re.findall(r"^## " + re.escape(version) + r"\n(.*?)(?=^## |\Z)", history, re.M | re.S)
    if len(matches) != 1 or not matches[0].strip():
        raise ValueError(f"Expected one nonempty ## {version} section in {HISTORY}")
    return matches[0].strip() + "\n"


def prepare(root, target):
    old = current_version(root)
    new = next_version(old, target)
    history = (root / HISTORY).read_text(encoding="utf8")
    notes_for(history, "Unreleased")
    if f"## {new}\n" in history:
        raise ValueError("Version already present in the changelog")
    edits = {
        TOC: (f"## Version: {old}", f"## Version: {new}"),
        BUILD: (f'ns.build="{old}"', f'ns.build="{new}"'),
        HISTORY: ("## Unreleased\n", f"## Unreleased\n\n## {new}\n"),
    }
    staged = {}
    for filename, (before, after) in edits.items():
        path = root / filename
        original = path.read_text(encoding="utf8")
        if original.count(before) != 1:
            raise ValueError(f"Unexpected version marker in {filename}")
        staged[path] = original.replace(before, after)
    # Only maintain version references in current player guides, never old release notes.
    for guide in ("PlayerGuide", "Explore", "Field", "Focus", "Guide", "Kit", "Play", "Tools"):
        path = root / f"docs/{guide}.md"
        if path.is_file():
            original = path.read_text(encoding="utf8")
            changed = re.sub(r"(?<![\w.-])" + re.escape(old) + r"(?![\w-]|\.\d)", new, original)
            if changed != original:
                staged[path] = changed
    notes_for(staged[root / HISTORY], new)
    for path, body in staged.items():
        path.write_text(body, encoding="utf8", newline="\n")
    print(f"Prepared {old} -> {new}. Review the changes before committing. No tag created.")
    return new


def verify_tag(root, tag):
    version = current_version(root)
    if tag != "v" + version or rank(version) <= rank("3.0.0"):
        raise ValueError("Tag must equal v plus the addon version and be newer than v3.0.0")
    return version


def verify_archive(root, path, version):
    if current_version(root) != version:
        raise ValueError("Checkout version mismatch")
    _, digest = inspect_zip(path, version)
    files = {f"{ADDON}/{p.name}": p for p in (root / ADDON).iterdir()}
    files.update({f"{ADDON}/{name}": root / name for name in notice_files(version)})
    with ZipFile(path) as archive:
        if len(archive.infolist()) != len(files) or set(archive.namelist()) != set(files):
            raise ValueError("Archive contains unexpected, missing or duplicate files")
        for name, original in files.items():
            info = archive.getinfo(name)
            if original.is_symlink() or not original.is_file() or info.external_attr >> 28 == 10:
                raise ValueError(f"Unexpected link or directory {name}")
            if info.file_size != original.stat().st_size or archive.read(info) != original.read_bytes():
                raise ValueError(f"File differs from the checkout at {name}")
    return digest


def smoke(root, path):
    with tempfile.TemporaryDirectory(prefix="fab-install-") as tmp:
        install = Path(tmp) / "_forever_/Interface/AddOns"
        with ZipFile(path) as archive:
            archive.extractall(install)  # Called only after exact path and contents verification.
        tests = install / "tests"
        tests.mkdir()
        for filename in ("test_ui.py", "test_first_login.py", "test_hub.py", "test_coach.py",
                         "test_coach_field.py", "test_coach_gear.py", "test_coach_map.py",
                         "test_raidnight.py", "test_raidloot.py", "test_raidpacking.py", "test_raidstories.py",
                         "test_rollgames.py", "test_socialcards.py", "test_pullsummary.py",
                         "test_socialnetwork.py", "test_socialviews.py", "test_partynight.py",
                         "test_socialrecovery.py", "test_socialstats.py", "test_gallery.py",
                         "test_heroes.py", "test_themeviews.py", "test_icons.py", "test_iconkinds.py", "test_play.py",
                         "test_levelroute35.py", "test_guidance35.py", "test_eligibility35.py", "test_pace35.py",
                         "test_minimap_route.py", "test_simple_tracker.py",
                         "test_quest_continuation.py", "test_continuation_find.py", "test_collector.py",
                         "test_navigation_coach.py", "test_coach_actions.py", "test_coach_companion.py",
                         "test_analyze_find.py", "test_analyze_dungeons.py", "test_analyze_arrow.py",
                         "test_quest_effort.py", "test_quest_analysis.py", "test_level_horizon.py",
                         "test_activity.py", "test_levelparty35.py", "test_cashflow.py", "test_trade.py", "test_transfers.py"):
            shutil.copyfile(root / "tests" / filename, tests / filename)
        for test in sorted(tests.glob("*.py")):
            subprocess.run([sys.executable, "-B", str(test)], cwd=install, check=True)


def check(root, tag="", build=False, install=False, expected=""):
    version = verify_tag(root, tag) if tag else current_version(root)
    notes = notes_for((root / HISTORY).read_text(encoding="utf8"), version)
    folder = root / "dist"
    archive = folder / f"{ADDON}-{version}.zip"
    if build:
        subprocess.run([sys.executable, "-B", str(root / "tools/package.py")], cwd=root, check=True)
    digest = verify_archive(root, archive, version)
    if expected and digest != expected:
        raise ValueError("The approved artifact digest changed")
    notes_path = folder / "release-notes.md"
    if build:
        notes_path.write_text(notes, encoding="utf8", newline="\n")
    if notes_path.read_bytes() != notes.encode("utf8"):
        raise ValueError("Release notes differ from the tagged changelog")
    if install:
        smoke(root, archive)
    print(f"Verified {archive.name}  {digest}")
    return digest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("prepare").add_argument("target", help="patch, minor, major or an explicit version")
    commands.add_parser("version")
    for name in ("build", "verify"):
        cmd = commands.add_parser(name)
        cmd.add_argument("--tag", default="")
        cmd.add_argument("--install-test", action="store_true")
        cmd.add_argument("--sha256", default="")
    args = parser.parse_args()
    if args.command == "prepare":
        prepare(ROOT, args.target)
    elif args.command == "version":
        print(current_version(ROOT))
    else:
        check(ROOT, args.tag, args.command == "build", args.install_test, args.sha256)


if __name__ == "__main__":
    try:
        main()
    except (UploadError, ValueError) as exc:
        sys.exit(str(exc))
