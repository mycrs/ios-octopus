# Octopus Player for iOS — Technical Originality Statement

App: Octopus Player · Bundle ID `com.octopus.iptv` · Apple ID 6802840384 · Build 1.0.0 (14)

Prepared: December 7, 2026

This statement responds to the Guideline 4.3(a) messages of October 7 and
November 11, 2026. Every point below can be verified from our source
repository, and we are glad to provide repository excerpts on request.

## 1. Our own codebase

- Octopus was not purchased, cloned, or rebranded from an app template. It
  was not submitted to the App Store under any other name or account.
- The private repository starts on August 4, 2026 with an empty modular
  skeleton. Its screens are placeholders that read "coming in phase 4".
  Features were then added in numbered phases. Build 14 is built from
  commit `7e7709b`, the 329th commit, and every change is verified by
  automated tests.
- The app is about 28,700 lines of Swift written for this app, in nine
  local Swift packages plus a thin app shell. It has about 16,400 lines of
  test code: around 700 unit and integration tests, and a Release-build UI
  journey on iPhone and iPad simulators.
- No third-party source code is vendored in the repository. The app has
  three open-source dependencies, resolved by Swift Package Manager:
  GRDB.swift (MIT) for the on-device SQLite database, Nuke (MIT) for image
  caching, and VLCKit (LGPL-2.1, unmodified) as a compatibility player for
  formats the native player cannot open. Their licenses are shown in the app
  under Settings > App > Open Source Licenses.

## 2. Design specific to Octopus

- **Two playback engines with one coordinator.** AVPlayer is the primary
  engine and uses the system Now Playing, AirPlay, and Picture in Picture
  APIs. VLCKit is used only when a stream needs it, and the coordinator
  falls back to it at most once. A watcher detects streams where AVPlayer
  plays audio but renders no video.
- **One playback session for preview and full screen.** The live preview
  and the full-screen player share one session, so switching between them
  does not reopen the stream.
- **Parental Controls across the whole app.** Protected categories are
  filtered in lists, search, home shelves, favorites, and channel switching
  inside the player. The PIN is stored in the Keychain as a salted hash.
- **Per-source playlist PIN.** Users manage it in Settings > Sources. A
  locked source asks for its PIN again whenever the app returns from the
  background.
- **Local source check.** It reports catalog counts, duplicate stream keys,
  and missing guide or artwork fields from the on-device database. The
  shareable support report leaves out addresses, credentials, content
  titles, and PINs.
- **iOS integrations.** Users can import an M3U file from the Files app or
  open one in Octopus from Files, Safari, or Mail. Player controls stay
  visible while VoiceOver or Switch Control is running. Interface and
  playback strings are localized in English and Turkish.

## 3. Changes in build 14 and why

Our Android, Android TV, and Windows apps work with our own administration
server, which provides branding, announcements, maintenance notices, backup
server lists, and a code-based TV setup. Earlier iOS builds included
connections to this server so that every platform had the same features.

After the Guideline 5.6 review in August 2026, we removed the code-based
setup. In build 14 we removed the remaining server integration from the iOS
binary: remote branding, announcements, maintenance screens, support links,
and backup server lists. The iOS app now sends no requests to our servers.
It behaves the same during and after review, and nothing in it can be
enabled remotely. The privacy manifest and the App Privacy information
declare that no data is collected.

Users' sources, favorites, viewing history, and progress are kept.

## 4. Request

If App Review still considers the app similar to another app, we would
appreciate any detail about which aspect prompted the concern: binary,
metadata, or concept. We will address it directly.
