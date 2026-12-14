"""Preview or submit a verified Forever AccountBook ZIP to CurseForge.

https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api
An authenticated GET resolves the game version. There is at most one POST.
"""

import argparse
import hashlib
import http.client
import io
import json
import os
from pathlib import Path
import re
import secrets
import sys
from tempfile import NamedTemporaryFile
from zipfile import BadZipFile, ZipFile

HOST = "wow.curseforge.com"
PROJECT = 1873703
GAME = "1.60.1"
FOREVER = 88568  # WoW Forever gameVersionTypeID, distinct from the patch's id.
INTERFACE = "16001"
ADDON = "ForeverAccountBook"
VERSION = re.compile(r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-(alpha|beta)\.[1-9][0-9]*)?")
MAX_RESPONSE = 4 * 1024 * 1024


class UploadError(Exception):
    """Safe to log. Never include a token, response body or user text."""


def inspect_zip(path, version):
    if path.name != f"{ADDON}-{version}.zip":
        raise UploadError("Expected the versioned archive name produced by tools/package.py.")
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    checksum = path.with_suffix(".zip.sha256").read_text(encoding="ascii").strip()
    if checksum != f"{digest}  {path.name}":
        raise UploadError("ZIP does not match its .zip.sha256 file.")
    with ZipFile(io.BytesIO(data)) as archive:
        manifest = f"{ADDON}/{ADDON}.toc"
        if archive.namelist().count(manifest) != 1:
            raise UploadError("Missing or duplicate addon manifest.")
        toc = archive.read(manifest).decode("utf-8-sig")
        for key, value in (("Interface", INTERFACE), ("Version", version), ("Title", "Forever AccountBook")):
            values = re.findall(rf"^##[ \t]*{key}:[ \t]*(.*)$", toc, re.MULTILINE)
            if [v.strip() for v in values] != [value]:
                raise UploadError(f"Unexpected or duplicate TOC {key}.")
    return data, digest


def request(token, body=None, content_type=None):
    # Direct, fixed-host HTTPS transport. Never follow redirects or retry a POST.
    headers = {"X-Api-Token": token, "Accept": "application/json", "User-Agent": "ForeverAccountBook-release"}
    method, route = "GET", "/api/game/versions"
    if body is not None:
        method, route = "POST", f"/api/projects/{PROJECT}/upload-file"
        headers["Content-Type"] = content_type
    connection = http.client.HTTPSConnection(HOST, timeout=60)
    try:
        connection.request(method, route, body=body, headers=headers)
        response = connection.getresponse()
        if not 200 <= response.status < 300:
            raise UploadError(f"CurseForge {method} returned HTTP {response.status}.")
        content = response.read(MAX_RESPONSE + 1)
        if len(content) > MAX_RESPONSE:
            raise UploadError("CurseForge response too large.")
        return json.loads(content)
    except (ValueError, OSError, http.client.HTTPException, RecursionError):
        raise UploadError(f"CurseForge {method} failed or returned invalid JSON.") from None
    finally:
        connection.close()


def resolve(token):
    rows = request(token)
    if not isinstance(rows, list):
        raise UploadError("Unexpected CurseForge game version response.")
    matches = [
        row.get("id")
        for row in rows
        if isinstance(row, dict) and row.get("name") == GAME
        and row.get("gameVersionTypeID", row.get("gameVersionTypeId")) == FOREVER
    ]
    if len(matches) != 1 or type(matches[0]) is not int or matches[0] <= 0:
        raise UploadError(f"Expected exactly one numeric patch ID for Forever {GAME}, flavor {FOREVER}.")
    return matches[0]


def submit(token, info, notes, data):
    metadata = {
        "displayName": "Forever AccountBook " + info["version"],
        "changelog": notes,
        "changelogType": "markdown",
        "gameVersions": [info["gameVersionId"]],
        "releaseType": info["releaseType"],
        "isMarkedForManualRelease": False,
    }
    boundary = secrets.token_hex(24)
    prefix = (
        f'--{boundary}\r\nContent-Disposition: form-data; name="metadata"\r\n'
        'Content-Type: application/json; charset=utf-8\r\n\r\n'
        f'{json.dumps(metadata)}\r\n'
        f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{info["filename"]}"\r\n'
        'Content-Type: application/zip\r\n\r\n'
    )
    body = prefix.encode("ascii") + data + f"\r\n--{boundary}--\r\n".encode("ascii")
    result = request(token, body, f"multipart/form-data; boundary={boundary}")
    if not isinstance(result, dict) or type(result.get("id")) is not int or result["id"] <= 0:
        raise UploadError("CurseForge did not confirm a numeric file ID.")
    return result["id"]


def save_new(path, info):
    try:
        with path.open("x", encoding="utf8") as out:
            print(json.dumps(info, sort_keys=True), file=out)
    except FileExistsError:
        raise UploadError("Receipt already exists. Check previous results before continuing.") from None


def run(args):
    match = VERSION.fullmatch(args.version)
    if not match:
        raise UploadError("Expected X.Y.Z, X.Y.Z-alpha.N or X.Y.Z-beta.N with a positive N.")
    if args.upload and tuple(map(int, match.groups()[:3])) <= (3, 0, 0):
        raise UploadError("3.0.0 is already submitted. Only upload newer versions.")
    data, digest = inspect_zip(args.zip, args.version)
    notes = args.notes.read_text(encoding="utf-8-sig").strip()
    if not notes:
        raise UploadError("A nonempty Markdown changelog is required.")
    info = {
        "state": "dry-run", "projectId": PROJECT, "filename": args.zip.name, "sha256": digest,
        "version": args.version, "releaseType": match[4] or "release",
        "gameVersion": GAME, "gameVersionTypeId": FOREVER,
    }

    if args.resolve or args.upload:
        token = os.environ.get("CURSEFORGE_API_TOKEN", "")
        if not re.fullmatch(r"[!-~]+", token):
            raise UploadError("Missing or malformed CURSEFORGE_API_TOKEN.")
        info.update(state="resolved", gameVersionId=resolve(token))

    if not args.upload:
        if args.receipt:
            save_new(args.receipt, info)
        return info

    # Keep the pending receipt intact on timeout, malformed response or interrupted write.
    receipt = args.receipt or args.zip.with_suffix(".curseforge.json")
    info["state"] = "pending"
    save_new(receipt, info)
    try:
        file_id = submit(token, info, notes, data)
        info.update(state="uploaded", fileId=file_id)
        print(f"CurseForge accepted file ID {file_id}. Moderation is separate.", file=sys.stderr)
        with NamedTemporaryFile("w", encoding="utf8", dir=receipt.parent, delete=False) as out:
            print(json.dumps(info, sort_keys=True), file=out)
        Path(out.name).replace(receipt)
    except (UploadError, OSError) as exc:
        reason = str(exc) if isinstance(exc, UploadError) else "Receipt or network error."
        raise UploadError(f"{reason} Check the project's Files tab before any retry. A pending receipt remains.") from None
    return info


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--zip", type=Path, required=True)
    parser.add_argument("--notes", type=Path, required=True)
    parser.add_argument("--version", required=True)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--upload", action="store_true", help="Submit once after authenticated version resolution")
    mode.add_argument("--resolve", action="store_true", help="Resolve the patch ID with the token, without uploading")
    parser.add_argument("--receipt", type=Path, help="New JSON file (defaults beside ZIP for uploads)")
    try:
        print(json.dumps(run(parser.parse_args(argv)), sort_keys=True))
    except UploadError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    except (BadZipFile, OSError, RuntimeError, ValueError):
        print("Error: check the ZIP, checksum, notes and receipt path.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
