# artory_movies

A Flutter app for discovering movies and series with TMDb, with a Live TV channel
directory and player.

## Visual identity and motion

The folded Artory A is shared by the launcher icons, vector launch animation,
navigation, title cards and footer. Orbit illustrations, ribbon line work and
ambient lighting are painted in Flutter, with pointer depth on the hero and
genre cards and scroll parallax on the featured artwork. Decorative animation
pauses offscreen, on hidden tabs, behind other routes and in the background.
The system's reduced-motion preference presents a static, shorter introduction.

The introduction has one quiet, synthesized two-note chime. The splash's sound
button remembers the choice for the next launch. Skipping the intro or leaving
the app stops the chime. Playback is optional; a browser that blocks autoplay
continues silently. Navigation and browsing do not trigger sound effects.

Run `python3 tool/generate_brand_icon.py` and then
`dart run flutter_launcher_icons` to regenerate the matching platform icons.
Motion, responsive splash layouts and the audio envelope are covered by
`flutter test test/brand_motion_test.dart`.

## Movie and series playback

VidSrc is the starting source. The player can recover from page failures,
reported video errors, and prolonged buffering by trying another server once
per recovery cycle. A paused video or a loaded player waiting for Play does not
trigger a timeout. Selecting the current server again reloads it.

VidLink uses its JW player to avoid the default player's observed SourceBuffer
failures. Its web playback messages are checked against the active title and
embed URL. VidLink on web, and all native players with the injected media
observer, recover if expected playback progress stops for 35 seconds; a reported
pause or end cancels that recovery timer. 2Embed remains available for manual
selection, with a blocked-source notice, and is skipped during automatic recovery.

Native WebViews observe media events inside player frames. The web build uses
provider playback messages when available; browser security prevents reading
arbitrary cross-origin player frames. Providers that do not report their state
may still need a manual server change. If every attempted source fails, the
player offers retry, server selection, and opening the source in a browser.

The web player includes the WebView support script and playback permissions,
loads provider URLs without fabricated Origin/Referer headers, and uses an
ordinary unsandboxed iframe because VidSrc rejects sandboxed embedding. Its
toolbar and server picker intercept clicks to keep them from reaching the video.

Browser playback checks on December 2, 2026 used movie TMDb 550 and series TMDb
1399, season 1, episode 1:

| Source | Observed result |
| --- | --- |
| VidSrc | Video time advanced on both samples. |
| Screenfetch | Video time advanced; both samples used the same upstream player as VidSrc. |
| ScreenScape Hindi | Video time advanced after some internal source requests returned HTTP 500/502. Audio language was not verified. |
| VidLink | Its default player stalled with SourceBuffer errors on the TV sample. Adding `player=jw` produced advancing video on both samples. |
| 2Embed | Its nested `vidsrc.buzz` player returned HTTP 403 on both samples. |

These were short playback checks in Chrome, not full-length or all-device
validation. A responding embed page does not establish that its video works.
Provider availability, codecs, audio tracks, and network conditions can change.

Playback validation:

```sh
flutter test test/streaming_playback_controller_test.dart test/player_message_test.dart test/streaming_server_test.dart test/player_chrome_test.dart
flutter test --platform chrome test/player_message_listener_web_test.dart
# Checks page connectivity only, not video playback:
dart run tool/check_streaming_servers.dart
```

## Live TV

The **Live TV** tab adds a channel directory alongside the existing TMDb movie
and series library. It uses the public iptv-org channel and stream APIs; no API
key is needed for Live TV. The directory is loaded when that tab is first opened.

- Search by channel name, filter by country or category, and save favorite
  channels across app launches. The India shortcut filters by channel origin;
  it does not change your location or a broadcaster's regional restrictions.
- The HBO, Pogo, Animal Planet, and Discovery shortcuts search the full directory,
  including channels with no public source. Such channels show their availability
  and an official website link when one is listed.
- Live playback uses `media_kit` with play/pause, volume, fullscreen, source
  selection, and retry controls. Streams can go offline or be region restricted.
  A directory entry is not a guarantee that playback works in your region.
- Browsers include HTTPS sources that do not require custom request headers.
  Other listed sources can be attempted in the native apps. Web playback also
  depends on the source's CORS settings and browser codec support.
- The channel list is cached for six hours and retained if a refresh fails.
  An offline cache makes the directory browsable; video still needs a connection.

After pulling these changes, run `flutter pub get` and restart the app to register
the new native video plugins. Linux builds require the system `libmpv` libraries.

Validation:

```sh
flutter analyze
flutter test
# Optional real-network directory and HLS manifest check:
flutter test tool/check_live_tv_test.dart
```

Channel data and stream listings: https://github.com/iptv-org/api

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
