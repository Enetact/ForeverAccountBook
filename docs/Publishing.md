# Publishing Forever AccountBook

[AccountBook CI](../.github/workflows/ci.yml) tests pull requests, branch pushes, version tags and manual runs. Only a new `v*` tag push to `Enetact/ForeverAccountBook` can reach publication. A manual run is useful for checking a build. **Leave the existing 3.0.0 submission alone.** CurseForge [file 10292598](https://authors.curseforge.com/#/projects/1873703/files/10292598) already exists under project **1873703**. Release tags must be newer.

## One-time setup

1. In [repository environments](https://github.com/Enetact/ForeverAccountBook/settings/environments), create or edit **curseforge**. Enable **Required reviewers** and add a trusted reviewer. One listed reviewer can approve. Enable **Prevent self-review** only if someone else can approve the deployment. The publisher checks that required reviewers are configured.
2. In **Deployment branches and tags**, select **Selected branches and tags** and add a **Tag** rule matching `v*`. Keep branches out of this environment. Limit creation and modification of release tags to trusted maintainers using repository rules. [GitHub environment settings](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)
3. Generate a dedicated [CurseForge author token](https://authors.curseforge.com/#/settings/api-tokens) with access to this project. Save the value directly as the **environment secret** `CURSEFORGE_API_TOKEN` on **curseforge**. Keep it out of chat, source files, workflow inputs and logs. GitHub supplies its own job token for releases.
4. Leave CurseForge **Automatic Packaging** disabled and avoid a second GitHub packaging webhook. The workflow submits the tested archive via the [CurseForge upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api). A source link alone is fine.

## Prepare a release pull request

Start on a clean branch from current `main`. Write player-facing notes under **Unreleased** in [CHANGELOG.md](../CHANGELOG.md). With Python 3.12 on a supported platform, use the following example for a beta.

```sh
python -m pip install --only-binary=:all: --require-hashes -r tools/requirements-ci.txt
python tools/release.py prepare 3.1.0-beta.1
python -m unittest discover -s tools/tests -v
python tools/check.py
python tools/check_levels.py
python tools/release.py build --install-test --tag v3.1.0-beta.1
```

Choose an explicit newer version or `patch`, `minor` or `major` for a stable increment. Preparation updates the manifest, runtime version, guides and changelog. It leaves the edits for review. Inspect `git diff`, commit the intended changes and open a pull request. Keep archives out of Git. A stable tag such as `v3.1.0` selects Release. The suffixes `-alpha.1` and `-beta.1` select their respective test channels and GitHub prereleases.

## Tag the reviewed commit

After merge, confirm the target commit passed CI on `main`. Complete the [live client checks](Release.md) and resolve the [distribution questions](DistributionReview.md). Automated tests cannot establish either. On a clean checkout, verify the displayed commit and version before tagging.

```sh
git switch main
git pull --ff-only origin main
git log -1 --oneline
python tools/release.py version
git tag -a v3.1.0-beta.1 -m "Forever AccountBook 3.1.0-beta.1"
git push origin refs/tags/v3.1.0-beta.1
```

The tag must exactly match `v` plus the addon version and point to a commit reachable from `origin/main`. Push only the intended tag. Avoid creating a separate GitHub release or draft.

## Review and approve

Open the [tag run](https://github.com/Enetact/ForeverAccountBook/actions/workflows/ci.yml). Inspect the commit, notes, clean-install result, ZIP and SHA-256 in the job summary. The build artifact retains the tested ZIP, checksum and notes for 30 days. Extract the Actions artifact wrapper first. In PowerShell, run `Get-FileHash -Algorithm SHA256 .\ForeverAccountBook-3.1.0-beta.1.zip` and compare with both the summary and the adjacent `.zip.sha256` file.

Approve **curseforge** only when ready to publish on both services. The job verifies the archive and tag, resolves the Forever patch, reserves a GitHub draft with the ZIP and checksum, and attempts one upload. A confirmed file ID with the matching digest allows the workflow to attach the receipt and publish the GitHub release. **GitHub publication can precede CurseForge moderation.** CurseForge is set to release automatically after approval. Verify the [release assets](https://github.com/Enetact/ForeverAccountBook/releases) and [CurseForge Files](https://authors.curseforge.com/#/projects/1873703/files) separately.

## Recover without duplicate uploads

- **Before a draft or upload attempt** — Correct the failed configuration or test. Retry only after confirming no draft or corresponding file exists. For changed code, use a new reviewed version and tag.
- **Reserved draft or uncertain upload** — Leave the draft and tag intact. Save the run logs and `curseforge-receipt-*` artifact when available. A pending or missing receipt leaves the outcome unknown. Check Files for the exact version, time and file ID. Compare the downloaded ZIP's SHA-256 to the approved build. If the result remains uncertain, contact CurseForge support before any retry.
- **File confirmed, GitHub step failed** — Skip the upload. Verify the draft assets and receipt against the file ID, project, version and SHA-256. Finish that draft with the reviewed notes and confirmed receipt. Keep a prerelease marked as such. If the receipt is missing, record the reconciliation and obtain confirmation before publishing.
- **Confirmed no file was created** — Preserve the evidence and resolve the draft with the project owner before retrying. A new reviewed version and tag avoid reusing the reservation. A moderation delay alone is never reason to upload another copy.
