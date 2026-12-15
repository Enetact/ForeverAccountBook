"""Local release rehearsal with synthetic versions, real packaging and no network."""
from contextlib import redirect_stdout
from hashlib import sha256
import io
import json
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch, Mock
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import curseforge as cf
import publish
import release as rel


class PackageTests(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for name in (cf.ADDON, "tools"):
            shutil.copytree(rel.ROOT / name, self.root / name, ignore=shutil.ignore_patterns("__pycache__"))
        for name in ("LICENSE", "THIRD_PARTY_NOTICES.md", rel.HISTORY):
            shutil.copyfile(rel.ROOT / name, self.root / name)
        # Future releases may have an empty Unreleased section or be pre-releases.
        history = self.root / rel.HISTORY
        history.write_text("## Unreleased\n\n- Add test coverage.\n\n## 3.0.0\n\n- Existing.\n", encoding="utf8")
        self.next = rel.next_version(rel.current_version(self.root), "patch") + "-beta.1"
        self.tag = "v" + self.next

    def test_release_candidate(self):
        with redirect_stdout(io.StringIO()):
            rel.prepare(self.root, self.next)
            self.assertEqual(rel.current_version(self.root), self.next)
            first = rel.check(self.root, self.tag, build=True)
            second = rel.check(self.root, self.tag, build=True, expected=first)
        self.assertEqual(first, second)
        path = self.root / "dist" / f"{cf.ADDON}-{self.next}.zip"
        with ZipFile(path) as archive:
            self.assertEqual(archive.read(f"{cf.ADDON}/LICENSE"), (self.root / "LICENSE").read_bytes())
            self.assertIn(f"{cf.ADDON}/THIRD_PARTY_NOTICES.md", archive.namelist())
        with self.assertRaisesRegex(ValueError, "digest"):
            rel.check(self.root, self.tag, expected="0"*64)
        notes = path.parent / "release-notes.md"
        self.assertEqual(notes.read_text(encoding="utf8"), "- Add test coverage.\n")
        notes.write_text("Unreviewed", encoding="utf8")
        with self.assertRaisesRegex(ValueError, "notes"):
            rel.check(self.root, self.tag)
        with ZipFile(path, "a") as archive:
            archive.writestr("../WTF/secret", "unexpected")
        checksum = sha256(path.read_bytes()).hexdigest()
        path.with_suffix(".zip.sha256").write_text(f"{checksum}  {path.name}\n", encoding="ascii")
        with self.assertRaisesRegex(ValueError, "unexpected"):
            rel.verify_archive(self.root, path, self.next)

    def test_manifest_disagreement_and_empty_notes(self):
        history = self.root / rel.HISTORY
        history.write_text("## Unreleased\n\n## 3.0.0\n- old", encoding="utf8")
        old = rel.current_version(self.root)
        with self.assertRaises(ValueError):
            rel.prepare(self.root, "minor")
        self.assertEqual(rel.current_version(self.root), old)
        (self.root / rel.BUILD).write_text('ns.build="0.0.1"', encoding="utf8")
        with self.assertRaises(ValueError):
            rel.current_version(self.root)

    def test_tag_mismatch(self):
        with self.assertRaises(ValueError):
            rel.verify_tag(self.root, self.tag)
        self.assertEqual(rel.notice_files("3.0.0"), ())
        self.assertEqual(rel.next_version("3.1.0-beta.2", "3.1.0"), "3.1.0")
        self.assertEqual(rel.next_version("3.1.2", "minor"), "3.2.0")
        self.assertEqual(rel.next_version("3.1.2", "major"), "4.0.0")
        for bad in ("3.0.0", "3.0.0-beta.1", "3.1.0-rc.1", "v3.0.1", "3.0.1-beta.0", "3.0.1/.."):
            with self.assertRaises(ValueError):
                rel.next_version("3.0.0", bad)


class PublicationTests(unittest.TestCase):
    def test_refuse_unreviewed_environment(self):
        for env in ({}, {"protection_rules": [{"type": "required_reviewers", "reviewers": []}]}):
            with self.assertRaisesRegex(ValueError, "required reviewers"):
                publish.require_approval(env)
        publish.require_approval({"protection_rules": [{"type": "required_reviewers", "reviewers": [{"id": 1}]}]})

    def test_moved_tag_and_non_tag_events(self):
        env = dict(GITHUB_EVENT_NAME="pull_request", GITHUB_REPOSITORY=publish.REPOSITORY,
                   GITHUB_REF="refs/tags/v3.1.0")
        with patch.dict("os.environ", env), self.assertRaisesRegex(ValueError, "tag push"):
            publish.guard("v3.1.0", "abc")
        env["GITHUB_EVENT_NAME"] = "push"
        with patch.dict("os.environ", env), patch.object(publish, "verify_tag", return_value="3.1.0"), \
                patch.object(publish, "check", return_value="abc"), patch.object(publish, "cli", return_value="commit1"), \
                patch.object(publish, "target_commit", return_value="commit2"), self.assertRaisesRegex(ValueError, "moved"):
            publish.guard("v3.1.0", "abc")

    def test_duplicate_reservation_including_draft(self):
        for draft in (True, False):
            previous = [[], [{"tag_name": "v3.0.1", "draft": draft}]]
            with patch.object(publish, "api", return_value=previous), patch.object(publish, "cli") as run:
                with self.assertRaisesRegex(ValueError, "already exists"):
                    publish.reserve("v3.0.1", "3.0.1", "abc")
                run.assert_not_called()

    def test_draft_visibility_delay_only_retries_verification(self):
        for outcomes in ((ValueError("pending"), None), (ValueError("assets"),) * 5):
            with patch.object(publish, "releases", return_value=[]), patch.object(publish, "cli") as run, \
                    patch.object(publish.time, "sleep") as pause, \
                    patch.object(publish, "verify_draft", side_effect=outcomes) as read:
                if len(outcomes) == 5:
                    with self.assertRaisesRegex(ValueError, "assets"):
                        publish.reserve("v3.4.0", "3.4.0", "abc")
                else:
                    publish.reserve("v3.4.0", "3.4.0", "abc")
                self.assertEqual(read.call_count, len(outcomes))
                self.assertEqual(pause.call_count, len(outcomes) - 1)
                run.assert_called_once()

    def test_no_publication_if_receipt_unconfirmed(self):
        for info in ({"state": "pending"}, {"state": "uploaded", "fileId": 4123, "projectId": 1}):
            receipt = Mock()
            receipt.read_text.return_value = json.dumps(info)
            with patch.object(publish, "cli") as run, self.assertRaisesRegex(ValueError, "receipt"):
                publish.finish("v3.0.1", "3.0.1", "abc", receipt)
            run.assert_not_called()

    def test_reject_altered_or_extra_assets(self):
        name = "ForeverAccountBook-3.0.1.zip"
        expected = {"name": name, "digest": "sha256:abc", "state": "uploaded"}
        checksum = {"name": name + ".sha256", "digest": "sha256:wrong", "state": "uploaded"}
        for assets in ([], [expected], [expected, checksum], [expected, checksum, expected]):
            with patch.object(publish, "releases", return_value=[dict(draft=True, assets=assets)]):
                with self.assertRaisesRegex(ValueError, "assets"):
                    publish.verify_draft("v3.0.1", "3.0.1", "abc")

    def test_approved_prerelease_draft_and_upload(self):
        version = "3.0.1-beta.2"
        tag = "v" + version
        name = f"{cf.ADDON}-{version}.zip"
        receipt = Mock()
        receipt.read_text.return_value = json.dumps(dict(state="uploaded", fileId=123, version=version,
            projectId=cf.PROJECT, sha256="abc", filename=name))
        sidecar = sha256(f"abc  {name}\n".encode("ascii")).hexdigest()
        response = [[dict(tag_name=tag, draft=True, assets=[
            dict(name=name, digest="sha256:abc", state="uploaded"),
            dict(name=name + ".sha256", digest="sha256:" + sidecar, state="uploaded")])]]
        with patch.object(publish, "api", side_effect=[[[]], response, response]), patch.object(publish, "cli") as run:
            publish.reserve(tag, version, "abc")
            publish.finish(tag, version, "abc", receipt)
        calls = [call.args for call in run.call_args_list]
        self.assertIn("--draft", calls[0])
        self.assertIn("--prerelease", calls[0])
        self.assertEqual(calls[-2][2], "upload")
        self.assertIn("--draft=false", calls[-1])
        self.assertIn("--latest=false", calls[-1])


if __name__ == "__main__":
    unittest.main()
