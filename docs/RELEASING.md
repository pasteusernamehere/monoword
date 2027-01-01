# Releasing for Android

A release starts with a version tag on `main`. GitHub Actions then tests, builds
and signs the app, drafts a GitHub release and uploads the app to internal
testing on Google Play. Nothing reaches the public until you publish it.

The first time, do the [one-time setup](#set-up-once).

In Claude Code, `/release-android 1.1.0` goes through these steps with you. It
asks before anything is pushed or published, and leaves the phone and the Play
Console to you. The skill is in `.claude/skills/release-android`; change it
together with this document.

## Each release

1. **Prepare.** On an up-to-date `main`, with the changes listed under
   "Unreleased" in `CHANGELOG.md`:

   ```bash
   python3 tool/release.py prepare 1.1.0
   ```

   This raises the version and the build number, dates the changelog section and
   commits both to the branch `chore/release-1.1.0`.
2. **Review.** Check it with `git show`, push the branch, open a pull request and
   merge it. Have a fluent speaker read new translations before this point.
3. **Tag** the merged commit:

   ```bash
   git switch main && git pull
   git tag v1.1.0
   git push origin v1.1.0
   ```

4. **Wait** for the
   [Release workflow](https://github.com/pasteusernamehere/monoword/actions/workflows/release.yml).
   It stops if the tag does not match the version, a test fails, or the app is
   signed with the debug key, can be debugged or may use the internet.
5. **Try the app on a phone**, with the APK from the draft release or from
   internal testing: import a book, read, pause, and open it again. The release
   build removes unused code, which the tests do not see.
6. **Publish.** Publish the draft under
   [Releases](https://github.com/pasteusernamehere/monoword/releases), and promote
   the release from internal testing to production in the Play Console. If a
   screen changed, update the listing from `store/google-play` as well.

An app from GitHub and one from Google Play have different signatures, because
Google signs its copies with its own key. One cannot update the other: remove the
app first, which also deletes its library.

## Set up once

### Upload key

Create the key outside the repository:

```bash
keytool -genkeypair -v -keystore ~/upload-keystore.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
```

Keep a copy of the file and its passwords somewhere safe, such as a password
manager. Never commit them. Without the key, people who installed an APK from
GitHub can no longer update it.

### GitHub

1. In the repository settings, under **Environments**, create `release`. Limit it
   to the branch `main` and tags that match `v*`, so that no other branch can
   read the secrets.
2. Store the key. Each command without a pipe asks for the value, which keeps
   passwords out of the shell history:

   ```bash
   base64 -w0 ~/upload-keystore.jks | gh secret set ANDROID_KEYSTORE_BASE64 --env release
   gh secret set ANDROID_STORE_PASSWORD --env release
   gh secret set ANDROID_KEY_ALIAS --env release
   gh secret set ANDROID_KEY_PASSWORD --env release
   ```

   On macOS, use `base64 -i ~/upload-keystore.jks`.

   If `android/key.properties` [is filled in](#without-github-actions),
   `python3 tool/release.py set-secrets` stores all four from it instead.
3. Make a trial run on `main`. It tests, builds and signs, but publishes nothing:

   ```bash
   gh workflow run release.yml
   ```

### Google Play

1. Create the app in the [Play Console](https://play.google.com/console) and fill
   in the listing from `store/google-play`.
2. Upload the first `.aab` to internal testing by hand, since Google accepts
   automatic uploads only after that. Take it from the files of a trial run, or
   [build it yourself](#without-github-actions).
3. In the Google Cloud Console, turn on the Google Play Android Developer API,
   and create a service account with a JSON key.
4. In the Play Console, under **Users and permissions**, invite the service
   account and let it release this app to testing tracks, nothing more.
5. Store its key, delete the file and turn on the upload:

   ```bash
   gh secret set PLAY_SERVICE_ACCOUNT_JSON --env release < service-account.json
   gh variable set PLAY_UPLOAD --body true
   ```

6. Google accepts only draft releases until the app has been published for the
   first time. Until then, set this, and roll out each internal release by hand:

   ```bash
   gh variable set PLAY_RELEASE_STATUS --body draft
   ```

   Afterwards, run `gh variable delete PLAY_RELEASE_STATUS`.

## Without GitHub Actions

Create `android/key.properties`, which Git ignores:

```properties
storeFile=/home/you/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Commit your changes, run both device suites (see
[AGENTS.md](../AGENTS.md#commands)), then:

```bash
python3 tool/release.py build
```

The script runs the analyzer and the tests, builds, and makes the same checks as
the workflow. The results are in `build/release`: the `.aab` for Google Play, and
the APKs with their `SHA256SUMS` for a GitHub release.

## When something goes wrong

| Problem | What to do |
|---|---|
| The workflow failed for a passing reason, such as an emulator that did not start | Run the failed jobs again on the workflow's page. |
| The tagged commit has a fault, and nothing was published or uploaded | Delete the tag (`git push --delete origin v1.1.0` and `git tag -d v1.1.0`) and the draft release, fix `main`, and tag again. |
| Google Play has already received the build | Its build number is used up. Fix the fault and prepare the next version. |
| A published release has a fault | Halt the rollout in the Play Console, then release a higher version. People cannot go back to a lower one. |
| The upload key is lost or stolen | Ask for a new upload key in the Play Console, under app signing, and replace the GitHub secrets. The app on Google Play is not affected, but APKs from GitHub get a new signature. |
