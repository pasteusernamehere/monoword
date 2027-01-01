---
name: release-android
description: Use when the owner asks to release, publish, ship or tag a version of MonoWord for Android, to set up or try the Release workflow, or to continue or repair a release that stopped halfway.
argument-hint: "[version, such as 1.1.0]"
---

# Releasing MonoWord for Android

Takes a release as far as it can go without the owner, and asks at the points
that are theirs. [docs/RELEASING.md](../../../docs/RELEASING.md) is the
authority: read it first. If it disagrees with this file, follow it and say so.

## Rules

- **Passwords and keys never enter the conversation.** Do not ask for one, and
  do not print `android/key.properties`, a keystore or a service account file.
  `set-secrets` passes them on unseen. Any other secret the owner enters in a
  terminal of their own.
- **Ask right before each step marked ASK**, and name what it will do. A yes
  covers that step only. Starting this skill is not a yes.
- Ask for values with AskUserQuestion, and offer the likely answer first.
- If a check fails, stop and report it. Never skip a check, move a pushed tag or
  raise the version by hand to get past it.

## 1. Find out where things stand

Run these together. They change nothing.

```bash
git fetch --tags && git status -sb && git branch --show-current
grep '^version:' pubspec.yaml; git tag --sort=-v:refname | head -3
python3 tool/release.py notes Unreleased
gh release list --limit 5; gh pr list --search 'chore: release in:title'
gh api 'repos/{owner}/{repo}/environments' --jq '.environments[].name'
gh secret list --env release; gh variable list
gh run list --workflow release.yml --limit 3
```

Tell the owner in a few lines what is done and what is missing, then start at the
first step that is not done:

| What you see | Go to |
|---|---|
| No `release` environment, or fewer than four `ANDROID_` secrets | 2 |
| No successful run of the Release workflow yet | 2, trial run |
| No release branch or pull request for the version | 3 |
| A release pull request is open | 4, merge |
| `main` has the version, but there is no tag | 5 |
| The tag is pushed | 6 |

## 2. Set up GitHub, once

1. **ASK**, then create the environment and limit who can read its secrets:

   ```bash
   gh api -X PUT 'repos/{owner}/{repo}/environments/release' --input - <<'E'
   {"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
   E
   gh api -X POST 'repos/{owner}/{repo}/environments/release/deployment-branch-policies' -f name=main -f type=branch
   gh api -X POST 'repos/{owner}/{repo}/environments/release/deployment-branch-policies' -f name='v*' -f type=tag
   gh api 'repos/{owner}/{repo}/environments/release/deployment-branch-policies' --jq '.branch_policies[] | {name, type}'
   ```

   Go on only if the last command lists exactly `main` (branch) and `v*` (tag).
2. If `android/key.properties` is missing, the owner creates the upload key and
   that file as RELEASING.md describes. `keytool` asks for passwords, so they run
   it in their own terminal. Never replace an existing keystore.
3. **ASK**, then run `python3 tool/release.py set-secrets`. Remind the owner to
   keep a copy of the keystore and its passwords outside this computer.
4. **ASK**, then make the trial run on `main` with `gh workflow run release.yml`,
   and watch it as in step 6. It publishes nothing.

**Google Play** is optional. Ask whether this release goes there. If so, and
`PLAY_UPLOAD` is not `true`, go through the Google Play section of RELEASING.md
with the owner. The consoles are theirs to use. You can download the `.aab` of
the trial run (`gh run download <id> -n release -D <new empty folder>`) and set
`PLAY_UPLOAD` and `PLAY_RELEASE_STATUS`. They store the service account key.

## 3. Check what goes into the release

Start from a clean, up-to-date `main`. `<last>` is the newest tag.

```bash
git log --oneline <last>..HEAD
git diff <last>..HEAD -- lib/core/storage/database.dart
git diff --stat <last>..HEAD -- lib/l10n/*.arb docs/PRIVACY_POLICY* store
gh run list --workflow ci.yml --commit "$(git rev-parse HEAD)"
```

- **Changelog:** every change a user would notice is under "Unreleased". If one
  is missing, add it through a pull request of its own first.
- **Database:** if the tables changed and `schemaVersion` did not, an update
  breaks existing libraries. Stop if `<last>` was published. If it never was, ask
  whether anyone has it installed, testers included, and stop unless nobody has.
- **Translations:** if they changed, ask whether a fluent speaker has read them.
- **Store listing:** if a screen changed, remind the owner of the screenshots.
- **CI** has passed for this commit.

**Version:** use the one given as an argument. Otherwise ask, and recommend one
from the changelog: major for "Breaking", minor for "Added" or a changed feature,
patch for fixes alone.

## 4. Prepare and merge

```bash
python3 tool/release.py prepare <version>
git show
```

Show the owner the version, the build number and the changelog section. **ASK**,
then push the branch and open a pull request titled `chore: release <version>`.
Its description says what changed, why and how it was tested.

Wait for CI with `gh pr checks <number> --watch`, in the background. Then **ASK**
whether to merge it, or whether the owner will:
`gh pr merge <number> --squash --delete-branch`.

## 5. Tag

```bash
git switch main && git pull --ff-only
python3 tool/release.py check-tag v<version>
git log -1 --oneline
```

The last commit must be the release. If others were merged after it, ask whether
they belong in the release, and if not, tag the release commit instead. **ASK**,
naming the commit, and say whether Google Play gets the build, which uses up its
build number:

```bash
git tag v<version> <commit> && git push origin v<version>
```

## 6. Wait for the workflow

Find the run that belongs to this commit; it can take a few seconds to appear.
Watch it in the background, since it takes longer than a command may run:

```bash
gh run list --workflow release.yml --commit <commit> --json databaseId,status,event
gh run watch <id> --exit-status --interval 30
```

If it fails, read `gh run view <id> --log-failed` and the table "When something
goes wrong" in RELEASING.md. **ASK** before running jobs again or deleting a tag
or a draft.

## 7. Try it on a phone

The owner has to do this; an emulator or the tests do not replace it. Download
the draft into a new, empty folder and check it:

```bash
gh release download v<version> -D <folder> && (cd <folder> && sha256sum -c SHA256SUMS)
```

If `adb devices` lists a phone, offer to install the APK that matches
`adb shell getprop ro.product.cpu.abi` with `adb install -r`. If the signatures
differ, stop: the installed app would have to be removed, and its library with
it. That is the owner's decision.

Ask them to import a book, read, pause, close the app and open the book again,
and to tell you the result.

## 8. Publish

Only after the owner says that the app works on a phone. Show the notes, then
**ASK**, because from here on it is public:

```bash
gh release edit v<version> --draft=false
gh release view v<version> --json url,isDraft,assets
```

The owner promotes the release in the Play Console, and updates the listing from
`store/google-play` if a screen changed. After the first publication there,
offer to delete `PLAY_RELEASE_STATUS`.

Finish with the link, what was published where, and what is left to do. After the
first public release, point out that AGENTS.md still says the app is unreleased:
from then on every change to the database needs a migration.
