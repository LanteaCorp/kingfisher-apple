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

## Branding text changes

- `iosApp/iosApp/iOSApp.swift`: macOS main `Window("Silo", ...)` -> `Window("Kingfisher", ...)`.
- `iosApp/iosApp/iOS/CarPlay/CarPlayController.swift`: two `CPListTemplate(title: "Silo", ...)` -> `"Kingfisher"`.
- `iosApp/iosApp/tvOS/Screens/Settings/TVSettingsView.swift`: version line `"Silo \(version)"` -> `"Kingfisher \(version)"`.
- `iosApp/iosApp/Assets.xcassets/NOTICE`: rewritten to Kingfisher/LanteaCorp brand notice with a "Built on Silo" attribution section.
- After a merge, check: `grep -rn '"Silo"' iosApp/iosApp --include=*.swift` for new user-visible Silo strings.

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
- `iosApp/iosApp/Assets.xcassets/KingfisherLockup.imageset/` (`Contents.json`, `kingfisher-lockup-white.svg`), generated by `generate_assets.py`

## Deliberately NOT changed

Do not "fix" these; they are internal identifiers or must stay as upstream.

- Xcode target, product and module names `Silo`, `SiloTV`, `SiloMac`; file and type names containing `Silo`; `project.yml` target names.
- Keychain group `org.siloserver.silo.shared` and keychain service/account names.
- URL schemes `silo://` and `continuum`; BGTask identifiers such as `com.continuum.play.downloads-refresh`.
- OAuth callback scheme `org.siloserver.silo` (and the matching tests in `ExternalSignInTests.swift`).
- Bonjour service types.
- Logger subsystems (e.g. `org.siloserver.silo.NotificationService`); test bundle ids.
- Translated localisation strings that say Silo.
- Upstream `LICENSE`, `APPSTORE-EXCEPTION.md`, `PLATFORM-EXCEPTION.md`, `TRADEMARK.md`, `THIRD_PARTY_NOTICES.md`.

## Known still-upstream, pending a decision

- `fastlane/Appfile` (`app_identifier`), `fastlane/Matchfile` (four bundle IDs), `fastlane/Fastfile` (bundle ID map near line 322, `SOURCE_ARCHIVE_URL` pinned to `Silo-Server/silo-apple` release assets): still `org.siloserver.silo*`, so release lanes do not match the Kingfisher bundle IDs.
- Hosted diagnostics host `https://diagnostics.siloserver.org` in `iosApp/iosApp/Networking/HostedDiagnosticsAPI.swift` (line 126; line 364 also has an `org.siloserver.silo` fallback app id).
- Privacy policy link `https://siloserver.org/privacy` in `iosApp/iosApp/Screens/Settings/SiloLegalLinks.swift`.
- Usage-description strings in `iosApp/InfoPlist/{iOS,tvOS,macOS}/InfoPlist.xcstrings` still say Silo.
- `iosApp/iosApp/Screens/Settings/OpenSourceAcknowledgementsView.swift` trademark text and Silo copyright notice.
- CarPlay: `com.apple.developer.carplay-audio` in `iosApp/Silo.entitlements` needs Apple approval for the new bundle ID.
- macOS privacy manifest `PrivacyInfo.xcprivacy` is excluded in `iosApp/project.yml` (upstream setting, unchanged).
- `scripts/generate-splash-animation.py` is stale relative to the generated splash.
