# NicoVid

**NicoVid** is a free, open-source Android app that saves
[Nico Nico Douga](https://www.nicovideo.jp) (nicovideo.jp) videos straight to
your phone — paste a link or share it to the app, pick a quality, download.
No login, no account, no desktop software.

> NicoVid is an independent project and is not affiliated with, endorsed by, or
> connected to Nico Nico Douga / Dwango / DMM. Download only content you have
> the right to access and download, and respect Niconico's terms of service and
> applicable copyright law.

## Features

- 🔁 **Automatic fallback to a backend** ([api.downforge.me](https://api.downforge.me),
  yt-dlp + ffmpeg hosted on Heroku) when a video can't be resolved from the
  device — e.g. regional blocks — so downloads and transcripts still work
- 📝 **Server-side transcripts** (Whisper via Groq) permanently served by the
  backend; on-device timed-text parsing kept as a fallback

- 🎬 **Every quality level** the upload offers — FHD 1080p down to mobile-friendly SD
- ⚡ **Fast downloads** with a foreground service, pause-friendly progress UI
- 🔗 **Deep links** — `nicovideo.jp/watch/…` URLs open directly in NicoVid
- 💬 **Transcripts / timed text** saved as readable text next to the video
- 🔊 **1-tap MP3 audio extraction** (FFmpeg)
- 🖼 **Thumbnail saving** for cover art
- 📚 **Watchlist**, download history, in-app offline player
- 🔒 **Private by design** — no accounts, no analytics/ads SDKs, all data stays on-device

## Screens

| Screen | Path |
|---|---|
| Home — paste/share a link, pick quality, recent history | `lib/screens/home_screen.dart` |
| Download options — Video / Audio / Transcript in one page | `lib/screens/download_options_screen.dart` |
| Download details — live forest progress card | `lib/screens/download_progress_screen.dart` |
| Downloads — filter chips, search, active jobs, file actions | `lib/screens/downloads_screen.dart` |
| Transcripts — library, search, export; dedicated reader | `lib/screens/transcripts_screen.dart`, `lib/screens/transcript_reader_screen.dart` |
| Settings — account, defaults, storage meter | `lib/screens/settings_screen.dart` |
| Watchlist — saved for later (home header bookmark) | `lib/screens/watchlist_screen.dart` |
| Video unavailable — full-page error state | `lib/screens/video_unavailable_screen.dart` |

**Design system:** forest `#182B27`, lime `#D2F382`, warm canvas `#F4F6F3`,
Fraunces (display) + Plus Jakarta Sans (UI). Full mockups and the design deck
live in `store/ui/` (11 golden-rendered screens, contact sheet, and a
14-page PDF).

## Getting started

Requirements: Flutter 3.35+ (stable), Android SDK 36, JDK 17.

```bash
flutter pub get
flutter analyze
flutter test
flutter run              # device/emulator
```

## Build & release

Debug-signed release build (works everywhere):

```bash
flutter build apk --split-per-abi --release
```

For a **Play-Store-ready** upload key, create `android/key.properties` (see
`android/key.properties.example`), then rebuild — the Gradle config picks it up
automatically. `key.properties` and `*.jks` are git-ignored; never commit them.

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs `flutter analyze`,
`flutter test`, and a release APK build on every push/PR to `main`.

## Project layout

```
lib/
  main.dart / app.dart       # entry, routing, deep links
  core/                      # theme, design tokens (colors, typography), strings
  models/                    # NicoVideoInfo, DownloadItem, Transcript
  services/                  # niconico_service, backend_niconico_service (fallback),
                             # download_service, transcript_service, preferences_service
  screens/                   # home, downloads, transcripts, settings, player
  widgets/                   # platform pills, preview card, sheets, banners, shared bits
android/                     # applicationId com.nicovid.downloader
store/                       # Play Store listing artwork (icons)
test/                        # unit + widget tests (51 cases)
```

## Privacy

NicoVid collects **nothing**. Requests go directly to nicovideo.jp; watchlist,
history and settings live in on-device storage only. Full policy:
`https://nicovid-app-policy.pages.dev/privacy` (see also
[nicovid-app-policy](https://github.com/msaadakram/nicovid-app-policy)).
