# Kingfisher fork changes

Kingfisher is LanteaCorp's fork of Silo (`upstream` = Silo-Server/silo-apple, AGPL-3.0-or-later).
This file lists every upstream file the fork modifies, replaces or adds, so merges from upstream
stay easy. Rule: update this file in the same change as any edit to an upstream file.

Regenerate the file list (replace `upstream/main` with the ref you merge):

    git fetch upstream
    git diff --stat upstream/main
    git diff --name-status upstream/main
    git ls-tree -r upstream/main --name-only | grep -i kingfisher    # must stay empty

After a merge, run the "after a merge, check" command of each entry below.

## Code and behaviour changes

### APNs topic pin (push registration)
- `iosApp/iosApp/Notifications/ApplePushRegistration.swift`: `defaultTopic` `"org.siloserver.silo"` -> `"com.lanteacorp.kingfisher"`.
- `iosApp/Tests/ApplePushRegistrationTests.swift` (lines 14-15) and `iosApp/Tests/ApplePushOrderedRegistrationTests.swift` (lines 396, 420): expected topic updated to match.
- Why: `contractViolation` rejects any body whose `apnsTopic != defaultTopic`, and `topic()` returns the real bundle ID, so a Kingfisher-signed build never registered for push with the upstream value.
- Consequence: this build only registers for push against a Kingfisher server whose topic pin is `com.lanteacorp.kingfisher` (server side: kingfisher-server `internal/notifications/push_devices.go`). It no longer registers against an upstream Silo server.
- After a merge, check: `grep -rn "defaultTopic = " iosApp/iosApp/Notifications/ApplePushRegistration.swift` shows `com.lanteacorp.kingfisher`; `grep -rn '"org.siloserver.silo"' iosApp/Tests/ApplePush*` is empty; run `ApplePushRegistrationTests` and `ApplePushOrderedRegistrationTests`. Re-check if upstream touched `ApplePushRegistrationWire`, `contractViolation` or `APIv2PushModels.swift`.
- Note: `scripts/sync-apiv2-fixtures.sh` syncs fixtures from the server repo. No APNs-topic fixture exists under `iosApp/Tests/Fixtures` today (the topic literals are inline in the tests above), so a sync does not overwrite this edit; re-check after a sync.

### App version

- `iosApp/project.yml` (`ShippableProduct` template): `MARKETING_VERSION` `"1.0.0"` -> `"27.01.002"`, `CURRENT_PROJECT_VERSION` `1` -> `2`.
- Why: LanteaCorp versions as OS version, major (2 digits), minor (3 digits).
- Note: upstream's `scripts/ci/release-version.py` re-prints versions without leading zeros (`27.1.1`) and bumps them numerically; it is unchanged. CI overrides this value through the `MARKETING_VERSION` environment variable.
- After a merge, check: `grep -n MARKETING_VERSION iosApp/project.yml` shows `27.` and not upstream's value. Expect a conflict on this line whenever upstream bumps its version.

### Bundle identifiers
- `iosApp/Signing/Silo.xcconfig` (`SILO_IOS_BUNDLE_ID`), `SiloMac.xcconfig` (`SILO_MAC_BUNDLE_ID`), `SiloTV.xcconfig` (`SILO_TV_BUNDLE_ID`): `org.siloserver.silo` -> `com.lanteacorp.kingfisher`.
- `SiloNotificationService.xcconfig`: `...silo.NotificationService` -> `com.lanteacorp.kingfisher.NotificationService`; `SiloDownloadsActivity.xcconfig`: `.DownloadsActivity`; `SiloTVTopShelf.xcconfig`: `.topshelf` (same suffixes, new prefix).
- Why: app and bundle ID is `com.lanteacorp.kingfisher`.
- After a merge, check: `grep -rn "BUNDLE_ID =" iosApp/Signing/*.xcconfig` shows only `com.lanteacorp.kingfisher*`. Re-check if upstream added a new target or xcconfig (needs the same prefix change).

### App group
- `iosApp/iosApp/Shared/SharedStorage.swift` `appGroup`, and the `com.apple.security.application-groups` entry in `iosApp/Silo.entitlements`, `SiloMac.entitlements`, `SiloTV.entitlements`, `iosApp/NotificationService/NotificationService.entitlements`, `iosApp/TopShelf/TopShelf.entitlements`: `group.org.siloserver.silo` -> `group.com.lanteacorp.kingfisher`.
- Why: the group must match the new bundle ID and be registered under our team.
- After a merge, check: `grep -rn "group\.org\.siloserver" iosApp --include=*.swift --include=*.entitlements --include=*.plist --include=*.yml` is empty. Re-check any new entitlements file or code that hardcodes the group.

### Legal source link
- `iosApp/iosApp/Screens/Settings/SiloLegalLinks.swift` `repository`: `https://github.com/Silo-Server/silo-apple` -> `https://github.com/LanteaCorp/kingfisher-apple` (AGPL source offer must point at our fork).
- `iosApp/Tests/LegalNoticesTests.swift`: the four `releases/download` test URLs changed to the same repo path.
- After a merge, check: run `LegalNoticesTests`; `grep -n "repository" iosApp/iosApp/Screens/Settings/SiloLegalLinks.swift`.

### Privacy policy link
- `iosApp/iosApp/Screens/Settings/SiloLegalLinks.swift` `privacyPolicy`: `https://siloserver.org/privacy` -> `https://kingfisherserver.com/privacy` (the app must show our policy, not upstream's).
- After a merge, check: `grep -rn "siloserver.org/privacy" iosApp` is empty.

### Display names (Info.plist)
- `CFBundleDisplayName` `Silo` -> `Kingfisher` in `iosApp/iosApp/Info.plist`, `iosApp/iosApp/tvOS-Info.plist`, `iosApp/NotificationService/Info.plist`, `iosApp/TopShelf/Info.plist`; `Silo Downloads` -> `Kingfisher Downloads` in `iosApp/DownloadsActivity/Info.plist`.
- `iosApp/macOS-Info.plist`: adds a `CFBundleDisplayName` = `Kingfisher` key (upstream has none).
- After a merge, check: `grep -A1 CFBundleDisplayName iosApp/*Info.plist iosApp/*/Info.plist`.

### Startup splash and wordmark rendering
- `iosApp/iosApp/Components/StartupSplashAnimation.swift`: regenerated (data and header comment) by `kingfisher-resources/Images/Scripts/generate_splash.py`; never hand-edited.
- `iosApp/iosApp/Components/StartupSplashView.swift`: canvas rewritten to draw the generated `bird` and `wordmark` paths (draw-on animation) instead of the upstream Lottie layers. Large diff; expect conflicts if upstream touches the splash.
- `iosApp/iosApp/Components/SiloWordmarkView.swift`: uses the `KingfisherLockup` image when `width >= 130`, else `SiloWordmark`; accessibility label `Kingfisher`.
- `iosApp/iosApp/Theme/Colors.swift`: `siloIconField` `#010D9F` -> `#101D2B` (brand navy).
- After a merge, check: re-run `generate_splash.py`; `git diff upstream/main --stat -- iosApp/iosApp/Components`. Note `scripts/generate-splash-animation.py` is still upstream's and no longer produces the current file.

### Build-time product-name swap (string catalogs)
- The four string catalogs (`iosApp/iosApp/Localizable.xcstrings`, `iosApp/InfoPlist/{iOS,tvOS,macOS}/InfoPlist.xcstrings`) stay exactly as upstream ships them: `scripts/sync-translations` regenerates them and upstream CI diffs them. The name is swapped in the built bundle instead.
- `iosApp/project.yml` (`ShippableProduct` template, so all six shippable targets): one post-build script phase, `Kingfisher brand strings`, which runs `scripts/kingfisher-brand-strings.py` after resources and extension embedding and before code signing, on every build:

      postBuildScripts:
        - name: Kingfisher brand strings
          script: /usr/bin/python3 "$SRCROOT/../scripts/kingfisher-brand-strings.py"
          inputFiles: ["$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)"]
          basedOnDependencyAnalysis: false

- The script (fork-owned) rewrites values, never keys, of every `*.lproj/*.strings` and `*.stringsdict` in the target's own resources folder (not embedded extensions, which run their own phase), plus the built `Info.plist` (`CFBundleName` `Silo`/`SiloTV` -> `Kingfisher`, `CFBundleDisplayName`, `NS*UsageDescription`): substring `Silo` (case-sensitive) -> `Kingfisher`. It only writes files that change, so it is idempotent and leaves signatures of unchanged builds alone. This also fixes the localized `CFBundleDisplayName` in `InfoPlist.xcstrings`, which said `Silo` in every language and overrode the Info.plist value.
- Exclusion lists at the top of the script: `EXCLUDED_KEYS` (`profiles.farm.silo`, the "Grain silo" avatar) and `PROTECTED_PHRASES` kept verbatim ("Built on Silo", "fork of Silo", "based on Silo", "Silo Media", "upstream Silo", "Silo project"). The brand constant is `BRAND`.
- Tests: unit tests hosted in the app assert upstream's English "Silo" wording, so run them with the swap off: `xcodebuild test ... KINGFISHER_BRAND_STRINGS=NO`. The build system re-copies string tables it sees modified, so switching the setting either way takes effect on the next build without cleaning (the cost: tables are re-copied and the app re-signed on every incremental build).
- After a merge, check: build each app, then `scripts/kingfisher-brand-check.sh <DerivedData>/Build/Products` (fails on any compiled string or Info.plist value, or Swift string literal, that still says Silo outside the exclusions); `grep -n -A4 postBuildScripts iosApp/project.yml`. Re-check if upstream adds a shippable target that does not use `ShippableProduct`.
- The three catalogs `iosApp/iosApp/Localizable.xcstrings`, `iosApp/InfoPlist/iOS/InfoPlist.xcstrings` and `iosApp/InfoPlist/tvOS/InfoPlist.xcstrings` may show local changes made by the Xcode IDE when it opens the project. Never commit them; the fork carries no catalog edits.

## Branding text changes

- `iosApp/iosApp/iOSApp.swift`: macOS main `Window("Silo", ...)` -> `Window("Kingfisher", ...)`.
- `iosApp/iosApp/iOS/CarPlay/CarPlayController.swift`: two `CPListTemplate(title: "Silo", ...)` -> `"Kingfisher"`.
- `iosApp/iosApp/tvOS/Screens/Settings/TVSettingsView.swift`: version line `"Silo \(version)"` -> `"Kingfisher \(version)"`.
- Next merge (test-merged 19 Dec 2026 against upstream `v1.3.0-beta.98`): both files above conflict. `CarPlayController.swift`: take upstream's text and redo the two titles. `TVSettingsView.swift`: take upstream's text; upstream removed the version line, so drop that entry here.
- `iosApp/iosApp/Assets.xcassets/NOTICE`: rewritten to Kingfisher/LanteaCorp brand notice with a "Built on Silo" attribution section.
- After a merge, check: `grep -rn '"Silo"' iosApp/iosApp --include=*.swift` for new user-visible Silo strings.

Hardcoded English literals that bypass the catalogs, `Silo` -> `Kingfisher` in the string only:
- `iosApp/iosApp/macOS/PlayerView.swift` (player window title fallback).
- `iosApp/iosApp/Navigation/MainTabView.swift` (server name fallback) and `Navigation/UICustomizationPreferences.swift` (two "Update this Silo server" messages).
- `iosApp/iosApp/Screens/Settings/SettingsViewModel.swift` (account name fallback).
- `iosApp/iosApp/Networking/ServerDiscovery.swift` (two discovered-server name fallbacks) and `Networking/SubtitleSearchModels.swift` (download error).
- `iosApp/iosApp/Components/MediaActionFeedback.swift` (`heldMessage`).
- `iosApp/iosApp/Shared/Diagnostics/DiagnosticsCoordinator.swift` (abnormal-exit crash summary, shown in the diagnostics report list; tests only use the upstream text as input data and were left alone).
- `iosApp/iosApp/Control/iOS/SiloControlMiniBar.swift`, `SiloControlRemoteView.swift` (4), `SiloControlBrowser.swift`, `SiloControlClient.swift` (lock-screen title): `"Silo TV"` fallbacks -> `"Kingfisher TV"`.
- `iosApp/iosApp/Control/tvOS/TVControlReceiver.swift` (advertised server name fallback and seven English error messages sent to the phone) and `Control/tvOS/RemotePlaybackIdentityManager.swift` (two messages).
- After a merge, check: `scripts/kingfisher-brand-check.sh` with no arguments greps Swift sources and must print no hits.
- Deliberately unchanged: `Shared/AppleDeviceIdentity.swift` client and device names (`Silo`, `Silo iPhone`, `Silo Apple TV`, ...) sent as `X-Silo-Client` / `X-Silo-Device-Name`; the server only stores and displays them (no matching on the value), so they can be rebranded later if wanted. Also `reason: "Silo video playback"` in `AetherPlaybackController.swift` (power assertion, not shown in the app).

### Diagnostics disabled
- Decision: Kingfisher has no diagnostics (no hosted collector, no reports to the user's own server). One central constant, `DiagnosticsFeatureState.kingfisherDiagnosticsEnabled = false` in `iosApp/iosApp/Shared/Diagnostics/DiagnosticsFeatureState.swift`, read by four one-line guards:
  - `Networking/HostedDiagnosticsAPI.swift` `request(path:method:)`: throws `invalidBaseURL`, so no hosted request is ever built (capabilities, upload, status, delete, register all pass through it). `defaultBaseURL` literal `https://diagnostics.siloserver.org` -> `https://diagnostics.invalid`, so the upstream host is not in the binary.
  - `Shared/Diagnostics/DiagnosticsCoordinator.swift` `refreshStatus`: throws `APIv2Error.serverUpdateRequired` first, so neither the hosted nor the self-hosted `/api/v2/diagnostics/capabilities` probe runs, the view model goes `.permanentlyHidden` (no settings row on iOS or tvOS) and no consent prompt can be built; `upload(report:automatic:)`: returns `.keptRetryable` first (covers hosted, self-hosted and chunked upload); `breadcrumbCaptureEnabledUncached`: returns false, so breadcrumbs, recent-session tracking and the capture gate stay off. Crash, MetricKit and abnormal-exit capture need `captureContext()` -> `refreshStatus`, which now throws, so nothing is written.
- Tests: upstream diagnostics unit tests that exercise hosted requests, upload, status refresh or capture (`HostedDiagnosticsAPITests`, `DiagnosticsViewModelTests`, `DiagnosticsReviewFixesTests`, `DiagnosticsCapabilitiesV2Tests`, `MetricKitCaptureTests`, `EarlyBootBufferTests`, `PendingReportStoreTests`, `ServerIdentityMatchingTests`, `DiagnosticsCaptureGateCacheTests`) are expected to fail with the flag false. Not edited, not run.
- After a merge, check: `grep -rn "kingfisherDiagnosticsEnabled" iosApp/iosApp` shows the constant (false) and four guards (`request`, `refreshStatus`, `upload`, `breadcrumbCaptureEnabledUncached`); `grep -rn "diagnostics.siloserver.org" iosApp/iosApp` is empty; after a build, `strings` on the app binaries finds no `diagnostics.siloserver`. Re-check if upstream adds a new entry point to `HostedDiagnosticsAPI`, `APIv2Client+Diagnostics` or `DiagnosticsAPI` that bypasses `request`/`refreshStatus`/`upload`.

## Brand assets replaced in place

Same filename, format and size as upstream; generated from `kingfisher-resources/Images/Scripts/generate_assets.py`
(startup splash: `generate_splash.py`) in the workspace's sibling `kingfisher-resources` folder, never hand-edited.
After a merge that touches or adds brand images, re-run the generator.

- `assets/icon.png`
- `iosApp/iosApp/Assets.xcassets/AppIcon.appiconset/AppIcon.png` and `AppIcon-mac-{16x16,32x32,128x128,256x256,512x512}@{1x,2x}.png`
- `iosApp/iosApp/Assets.xcassets/SiloProjectIcon.imageset/silo-project-icon-{128,256,512}.png`
- `iosApp/iosApp/Assets.xcassets/SiloMark.imageset/silo-mark-flat.svg`, `SiloWordmark.imageset/silo-wordmark-white.svg`
- `iosApp/iosApp/Assets.xcassets/TVAppIcon.brandassets/`: `App Icon - App Store` Layer0/Layer1, `App Icon` Layer0/Layer1 (`Content.png`, `Content@2x.png`), `Top Shelf Image` and `Top Shelf Image Wide` (`Content.png`, `Content@2x.png`)

## Files added by the fork

- `KINGFISHER_CHANGES.md` (this file)
- `scripts/kingfisher-brand-strings.py` (build-time name swap) and `scripts/kingfisher-brand-check.sh` (post-merge check)
- `iosApp/iosApp/Assets.xcassets/KingfisherLockup.imageset/` (`Contents.json`, `kingfisher-lockup-white.svg`), generated by `generate_assets.py`

## Deliberately NOT changed

Do not "fix" these; they are internal identifiers or must stay as upstream.

- Xcode target, product and module names `Silo`, `SiloTV`, `SiloMac`; file and type names containing `Silo`; `project.yml` target names.
- Keychain group `org.siloserver.silo.shared` and keychain service/account names.
- URL schemes `silo://` and `continuum`; BGTask identifiers such as `com.continuum.play.downloads-refresh`.
- OAuth callback scheme `org.siloserver.silo` (and the matching tests in `ExternalSignInTests.swift`).
- Bonjour service types.
- Logger subsystems (e.g. `org.siloserver.silo.NotificationService`); test bundle ids.
- The string catalogs (`*.xcstrings`): their Silo text is swapped at build time (see "Build-time product-name swap"), never in the catalogs.
- Upstream `LICENSE`, `APPSTORE-EXCEPTION.md`, `PLATFORM-EXCEPTION.md`, `TRADEMARK.md`, `THIRD_PARTY_NOTICES.md`.

## Known still-upstream, pending a decision

- `fastlane/Appfile` (`app_identifier`), `fastlane/Matchfile` (four bundle IDs), `fastlane/Fastfile` (bundle ID map near line 322, `SOURCE_ARCHIVE_URL` pinned to `Silo-Server/silo-apple` release assets): still `org.siloserver.silo*`, so release lanes do not match the Kingfisher bundle IDs.
- "Silo Sync" is shown as "Kingfisher Sync" (decided 19 Dec 2026), but the service behind it is still hosted by upstream. Diagnostics are disabled (see "Diagnostics disabled").
- `iosApp/iosApp/Screens/Settings/OpenSourceAcknowledgementsView.swift` trademark text and Silo copyright notice.
- CarPlay: `com.apple.developer.carplay-audio` in `iosApp/Silo.entitlements` needs Apple approval for the new bundle ID.
- macOS privacy manifest `PrivacyInfo.xcprivacy` is excluded in `iosApp/project.yml` (upstream setting, unchanged).
- `scripts/generate-splash-animation.py` is stale relative to the generated splash.
