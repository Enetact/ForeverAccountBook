# Contributing to Forever AccountBook

## Tell us what happened

[Open an issue](https://github.com/Enetact/ForeverAccountBook/issues/new/choose) for a bug, a game data correction or an idea. For an unexpected gear score, open `/fabook why` and check the profile, slot and item being replaced. For missing stock, check the character and last scan time. Those details help distinguish an outdated snapshot from a calculation error.

Issues and pull requests are public. Use fictional characters and small, invented examples. Omit account files, GUIDs, character names, chat and personal notes. See [Security](SECURITY.md) before reporting possible data exposure or a compromised download.

## Make a change

Create a branch from `main` in your fork. Keep the change focused on one player task.

- Write game code for Lua 5.1 in `ForeverAccountBook/`. Keep scans local and interactions player-directed. Handle missing APIs, unvisited storage and combat restrictions explicitly.
- Preserve existing character records. When adding saved fields, test a previous save with those fields absent and check that switching characters keeps each player's choices separate.
- If you add a module, update the [manifest](ForeverAccountBook/ForeverAccountBook.toc) and [package file list](tools/package.py). Keep build tools, fixtures and generated archives outside the runtime folder.
- For data changes, include the Forever build, affected IDs, evidence and any redistribution terms. Document how a regenerated table changed. See the [quest data](docs/QuestData.md), [gear catalog](docs/Catalog.md) and [loot atlas](docs/Atlas.md) guides.
- Update the relevant player guide and add a focused regression test. For UI work, include the click sequence and check large text where possible.

## Run checks

Use a Python 3.12 virtual environment. The pinned wheels cover Ubuntu x64 and Windows x64. From the repository root, install the Lua test dependency and run the checks relevant to your change.

```sh
python -m pip install --require-hashes -r tools/requirements-ci.txt
python tests/test_hub.py
python tools/check.py
python tools/check_levels.py
python -m unittest discover -s tools/tests
python tools/package.py
```

The Hub test is an example of a focused check. The full addon suite runs simulated clients. The level sweep covers classes, gear plans, levels and factions. The publisher tests use test data. The packaging command writes a ZIP and checksum in `dist/`. Attach neither to a source patch.

## Open a pull request

Explain what changed for a player and how to reproduce it. Report which checks you ran. If you used a real Forever client, include the game build and the steps you exercised, separately from simulated results. The [release checklist](docs/Release.md) has examples. Leave version changes and publication to the release process.
