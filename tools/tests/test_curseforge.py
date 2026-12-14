"""Exercise the release CLI against an in-memory HTTPS double. No API key or network required."""
from contextlib import redirect_stderr, redirect_stdout
from email import policy
from email.parser import BytesParser
from hashlib import sha256
import io
import json
import os
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import curseforge as cf  # noqa: E402

TOKEN = "offline-fixture-only"
FOREVER = {"gameVersionTypeID": 88568, "name": "1.60.1", "id": 123456}
VERSIONS = [
    {**FOREVER, "gameVersionTypeID": 517, "id": 33},
    {**FOREVER, "name": "1.60.0", "id": 44},
    FOREVER,
]


class Response:
    def __init__(self, body, status=200):
        self.body = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.status = status

    def read(self, size):
        return self.body[:size]


class PublisherTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.notes = self.root / "notes.md"
        self.notes.write_text("## Changes\n- +3 spirit → +2.5 pts", encoding="utf8")
        self.receipt = self.root / "receipt.json"
        self.archive()
        env = patch.dict(os.environ, {"CURSEFORGE_API_TOKEN": TOKEN})
        env.start()
        self.addCleanup(env.stop)
        https = patch.object(cf.http.client, "HTTPSConnection")
        self.https = https.start()
        self.addCleanup(https.stop)
        self.conn = self.https.return_value
        self.conn.getresponse.side_effect = [Response(VERSIONS), Response({"id": 334455})]

    def archive(self, version="3.1.0-beta.2", game="16001", declared=None, addon="ForeverAccountBook"):
        self.version = version
        self.zip = self.root / f"ForeverAccountBook-{version}.zip"
        toc = f"## Title: Forever AccountBook\n## Interface: {game}\n## Version: {declared or version}\n"
        with ZipFile(self.zip, "w") as archive:
            archive.writestr(f"{addon}/ForeverAccountBook.toc", toc)
            archive.writestr(f"{addon}/LICENSE", "fixture")
            archive.writestr(f"{addon}/THIRD_PARTY_NOTICES.md", "fixture")
        self.digest = sha256(self.zip.read_bytes()).hexdigest()
        self.zip.with_suffix(".zip.sha256").write_text(f"{self.digest}  {self.zip.name}\n", encoding="ascii")

    def cli(self, *args, result=0):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = cf.main(["--zip", str(self.zip), "--version", self.version, "--notes", str(self.notes), *args])
        self.assertEqual(code, result, err.getvalue())
        self.assertNotIn(TOKEN, out.getvalue() + err.getvalue())
        self.err = err.getvalue()
        if code:
            self.assertFalse(out.getvalue())
            return None
        return json.loads(out.getvalue())

    def test_dry_run_needs_no_secret_and_classifies_versions(self):
        del os.environ["CURSEFORGE_API_TOKEN"]
        for version, channel in (("3.0.0", "release"), ("3.1.0", "release"),
                                 ("3.1.0-alpha.1", "alpha"), ("3.1.0-beta.19", "beta")):
            with self.subTest(version=version):
                self.archive(version)
                info = self.cli()
                self.assertEqual(info["state"], "dry-run")
                self.assertEqual(info["releaseType"], channel)
                self.assertEqual(info["sha256"], self.digest)
                self.assertNotIn("gameVersionId", info)
        self.https.assert_not_called()

    def test_default_dry_run_receipt(self):
        info = self.cli("--receipt", str(self.receipt))
        self.assertEqual(info, json.loads(self.receipt.read_text()))
        self.cli("--receipt", str(self.receipt), result=1)
        self.https.assert_not_called()

    def test_resolve_only_authenticated_get(self):
        self.archive("3.0.0")
        info = self.cli("--resolve")
        self.assertEqual(info["state"], "resolved")
        self.assertEqual(info["gameVersionId"], 123456)
        self.assertEqual(info["gameVersionTypeId"], 88568)
        self.assertFalse(self.receipt.exists())
        self.https.assert_called_once_with("wow.curseforge.com", timeout=60)
        self.conn.request.assert_called_once()
        call = self.conn.request.call_args
        self.assertEqual(call.args, ("GET", "/api/game/versions"))
        self.assertEqual(call.kwargs["headers"]["X-Api-Token"], TOKEN)
        self.assertIsNone(call.kwargs["body"])

    def test_exact_multipart_no_secret_in_changelog_or_receipt(self):
        def confirm_reservation(method, _route, **_kwargs):
            if method == "POST":
                self.assertEqual(json.loads(self.receipt.read_text())["state"], "pending")

        self.conn.request.side_effect = confirm_reservation
        info = self.cli("--upload", "--receipt", str(self.receipt))
        self.assertEqual(info["projectId"], 1873703)
        self.assertEqual(info["fileId"], 334455)
        self.assertEqual(info["state"], "uploaded")
        self.assertEqual(info, json.loads(self.receipt.read_text()))
        self.assertEqual(self.conn.request.call_count, 2)
        self.assertEqual(self.conn.close.call_count, 2)
        call = self.conn.request.call_args
        self.assertEqual(call.args, ("POST", "/api/projects/1873703/upload-file"))
        headers = call.kwargs["headers"]
        self.assertEqual(headers["X-Api-Token"], TOKEN)
        self.assertNotIn(TOKEN.encode(), call.kwargs["body"])
        message = BytesParser(policy=policy.default).parsebytes(
            f"Content-Type: {headers['Content-Type']}\r\n\r\n".encode() + call.kwargs["body"]
        )
        self.assertEqual(message.get_content_type(), "multipart/form-data")
        parts = {part.get_param("name", header="Content-Disposition"): part for part in message.iter_parts()}
        self.assertEqual(set(parts), {"metadata", "file"})
        self.assertEqual(parts["file"].get_filename(), self.zip.name)
        self.assertEqual(parts["file"].get_payload(decode=True), self.zip.read_bytes())
        self.assertEqual(json.loads(parts["metadata"].get_payload(decode=True)), {
            "displayName": "Forever AccountBook 3.1.0-beta.2",
            "gameVersions": [123456],
            "changelog": self.notes.read_text(encoding="utf8"),
            "changelogType": "markdown",
            "releaseType": "beta",
            "isMarkedForManualRelease": False,
        })

    def test_invalid_inputs_fail_offline(self):
        for v in ("3.0.0", "2.9.0", "3.0.0-alpha.1", "3.01.0", "3.1", "3.1.0+test",
                  "3.1.0-beta.0", "v3.1.0", "3.1.0-rc.1", "3.1.0\n"):
            self.version = v
            self.cli("--upload", result=1)
        for args in ({"game": "120000"}, {"addon": "Other"}, {"declared": "3.0.0"},
                     {"declared": "3.1.0-beta.2\n## Version: 3.1.0-beta.2"}):
            self.archive(**args)
            self.cli("--upload", result=1)
        self.archive()
        self.notes.write_text(" \n")
        self.cli("--upload", result=1)
        self.notes.write_text("Valid")
        self.zip.write_bytes(b"changed")
        self.cli("--upload", result=1)
        self.https.assert_not_called()

    def test_missing_and_invalid_tokens(self):
        for token in ("", " ", "secret\nother", "secret\r\ninjection", "not ascii ✓"):
            os.environ["CURSEFORGE_API_TOKEN"] = token
            self.cli("--upload", result=1)
            self.cli("--resolve", result=1)
        self.https.assert_not_called()

    def test_bad_resolution_never_posts(self):
        for rows in ([], {}, [FOREVER, FOREVER], [{**FOREVER, "id": True}], [{**FOREVER, "id": -1}],
                     [{**FOREVER, "id": "1"}], VERSIONS[:2], [None], b"broken json", b"x" * (cf.MAX_RESPONSE + 1)):
            self.conn.request.reset_mock()
            self.conn.getresponse.side_effect = [Response(rows)]
            self.cli("--upload", "--receipt", str(self.receipt), result=1)
            self.assertEqual(self.conn.request.call_count, 1)
            self.assertFalse(self.receipt.exists())

    def test_no_redirect_or_body_leak(self):
        for status in (301, 302, 307, 308, 401, 403, 500):
            self.conn.request.reset_mock()
            self.conn.getresponse.side_effect = [Response({"error": TOKEN}, status)]
            self.cli("--upload", result=1)
            self.assertIn(str(status), self.err)
            self.assertEqual(self.conn.request.call_count, 1)

    def test_existing_receipt_blocks_another_post(self):
        for state in ("uploaded", "pending"):
            self.receipt.write_text(state)
            self.conn.request.reset_mock()
            self.conn.getresponse.side_effect = [Response(VERSIONS)]
            self.cli("--upload", "--receipt", str(self.receipt), result=1)
            self.assertEqual(self.receipt.read_text(), state)
            self.assertNotIn("POST", [call.args[0] for call in self.conn.request.call_args_list])

    def test_unknown_post_preserves_pending_receipt_and_never_retries(self):
        for index, failure in enumerate([TimeoutError(TOKEN), Response({"message": TOKEN}, 500),
                                          Response({}, 307), Response(b"malformed"),
                                          Response({"id": True}), Response({"id": 0}), Response({})]):
            self.archive(f"3.2.{index}")
            self.conn.request.reset_mock()
            self.conn.getresponse.side_effect = [Response(VERSIONS), failure]
            self.cli("--upload", result=1)
            self.assertIn("before any retry", self.err)
            self.assertEqual(self.conn.request.call_count, 2)
            receipt = json.loads(self.zip.with_suffix(".curseforge.json").read_text())
            self.assertEqual(receipt["state"], "pending")
            self.assertEqual(receipt["sha256"], self.digest)
            self.assertNotIn("fileId", receipt)


if __name__ == "__main__":
    unittest.main()
