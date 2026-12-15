"""GitHub Actions release guard. Only an approved tag may reserve or finish a release."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time

from curseforge import ADDON, PROJECT, VERSION
from release import ROOT, check, verify_tag

REPOSITORY = "Enetact/ForeverAccountBook"
ENVIRONMENT = "curseforge"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def cli(*args):
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout.strip()


def api(path, *options):
    return json.loads(cli("gh", "api", f"repos/{REPOSITORY}/{path}", *options))


def require_approval(env):
    rules = env.get("protection_rules", [])
    require(any(r.get("type") == "required_reviewers" and r.get("reviewers") for r in rules),
            "Set required reviewers on the curseforge environment before publishing.")


def target_commit(tag):
    obj = api(f"git/ref/tags/{tag}")["object"]
    # Support both lightweight and signed/annotated tags.
    if obj["type"] == "tag":
        obj = api(f"git/tags/{obj['sha']}")["object"]
    require(obj["type"] == "commit", "Tag must point to a commit")
    return obj["sha"]


def guard(tag, sha256):
    require(os.getenv("GITHUB_REPOSITORY") == REPOSITORY, "Unexpected repository")
    require(os.getenv("GITHUB_EVENT_NAME") == "push" and os.getenv("GITHUB_REF") == f"refs/tags/{tag}",
            "Only a tag push may publish")
    version = verify_tag(ROOT, tag)
    require(sha256 and check(ROOT, tag, expected=sha256) == sha256, "Digest missing or changed")
    cli("git", "merge-base", "--is-ancestor", "HEAD", "origin/main")
    require(target_commit(tag) == cli("git", "rev-parse", "HEAD"), "Tag moved after the build")
    require_approval(api(f"environments/{ENVIRONMENT}"))
    return version


def releases(tag):
    # Authenticated list includes drafts. The draft is the durable cross-run marker.
    pages = api("releases?per_page=100", "--paginate", "--slurp")
    return [r for page in pages for r in page if r["tag_name"] == tag]


def verify_draft(tag, version, digest):
    matches = releases(tag)
    require(len(matches) == 1 and matches[0]["draft"], "Expected one reserved draft. Check GitHub Releases.")
    name = f"{ADDON}-{version}.zip"
    checksum = hashlib.sha256(f"{digest}  {name}\n".encode("ascii")).hexdigest()
    expected = {name: "sha256:" + digest, name + ".sha256": "sha256:" + checksum}
    assets = matches[0]["assets"]
    require(len(assets) == 2 and all(a.get("state") == "uploaded" for a in assets)
            and {a["name"]: a.get("digest") for a in assets} == expected,
            "Draft assets differ from the tested ZIP and checksum. Reconcile before retrying.")


def reserve(tag, version, digest):
    require(not releases(tag),
            "A draft or release for this tag already exists. Reconcile it against CurseForge before retrying.")
    filename = f"dist/{ADDON}-{version}.zip"
    options = ["--prerelease"] if VERSION.fullmatch(version)[4] else []
    marker = ("CurseForge submission reserved. Check the workflow receipt and the author's Files tab "
              "before any retry. Do not publish or delete this draft while the result is uncertain.")
    cli("gh", "release", "create", tag, "--repo", REPOSITORY, "--draft", "--verify-tag",
        "--title", "Forever AccountBook " + version, "--notes", marker, *options,
        filename, filename + ".sha256")
    # The releases list can lag a successful draft creation. Retry only the
    # verification read. Never repeat draft creation or either upload.
    for delay in (0, 2, 5, 10, 20):
        if delay:
            time.sleep(delay)
        try:
            verify_draft(tag, version, digest)
        except ValueError:
            if delay == 20:
                raise
        else:
            break
    print(f"Reserved GitHub draft {tag} and attached the tested archive and checksum.")


def finish(tag, version, digest, receipt):
    info = json.loads(receipt.read_text(encoding="utf8"))
    require(info.get("state") == "uploaded" and info.get("version") == version
            and info.get("filename") == f"{ADDON}-{version}.zip"
            and info.get("projectId") == PROJECT and info.get("sha256") == digest
            and type(info.get("fileId")) is int and info["fileId"] > 0,
            "Expected a confirmed CurseForge receipt matching this version, project and ZIP")
    verify_draft(tag, version, digest)
    options = ["--latest=false"] if VERSION.fullmatch(version)[4] else []
    cli("gh", "release", "upload", tag, str(receipt), "--repo", REPOSITORY)
    cli("gh", "release", "edit", tag, "--repo", REPOSITORY, "--notes-file", "dist/release-notes.md",
        "--draft=false", "--verify-tag", *options)
    print(f"Published GitHub release {tag}. CurseForge file {info['fileId']} is subject to moderation.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["guard", "reserve", "finish"])
    parser.add_argument("--tag", required=True)
    parser.add_argument("--sha256", required=True)
    args = parser.parse_args()
    version = guard(args.tag, args.sha256)
    if args.action == "reserve":
        reserve(args.tag, version, args.sha256)
    elif args.action == "finish":
        finish(args.tag, version, args.sha256, Path("dist/curseforge-receipt.json"))


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as exc:
        sys.exit(f"{exc.cmd[0]} {exc.cmd[1]} failed with status {exc.returncode}. Check the tag, GitHub permissions and draft.")
    except (ValueError, KeyError) as exc:
        sys.exit(str(exc))
