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

- 🌐 **Two interface languages** — the first launch asks for English or
  Japanese and every single word of the app follows the choice; it can be
  changed later in Settings
- 🔁 **Automatic fallback to a backend** ([api.downforge.me](https://api.downforge.me),
  yt-dlp + ffmpeg hosted on Heroku) when a video can't be resolved from the
  device — e.g. regional blocks — so downloads and transcripts still work
- 📝 **Server-side transcripts** (Whisper via Groq). They run only when you ask
  — from the download screen, a saved file, or the Transcripts tab — and always
  come from `api.downforge.me`, which returns the full transcript; there is no
  on-device substitute
- 📊 **Live download progress** — every active job appears in the Downloads list
  with downloaded, remaining, speed and an honest ETA from a rolling speed
  window, plus a real *server processing* phase (`api.downforge.me` jobs report
  a percentage, never fake bytes)
- ⛔ **Cancel anywhere** — the cancel token also hits the transfer phase, so
  stopping a job neither keeps streaming nor leaves `.part` files behind

- 🎬 **Every quality level** the upload offers — FHD 1080p down to mobile-friendly SD
- ⚡ **Fast downloads** with a foreground service, pause-friendly progress UI
- 🔊 **Audio-only saves** — MP3/M4A/WAV at 128–320 kbps (FFmpeg)
- 🔗 **Deep links** — `nicovideo.jp/watch/…` URLs open directly in NicoVid
- 💬 **Transcripts / timed text** saved as readable text next to the video
- 🔊 **1-tap MP3 audio extraction** (FFmpeg)
- 🖼 **Thumbnail saving** for cover art
- 📚 **Download history** and an in-app offline player
- 🔒 **Private by design** — no accounts, no analytics/ads SDKs, all data stays on-device

## Screens

| Screen | Path |
|---|---|
| Home — paste/share a link, pick quality, recent history | `lib/screens/home_screen.dart` |
| Download options — Video / Audio / Transcript in one page | `lib/screens/download_options_screen.dart` |
| Download details — live forest progress card | `lib/screens/download_progress_screen.dart` |
| Downloads — filter chips, search, active jobs, file actions | `lib/screens/downloads_screen.dart` |
| Transcripts — library, search, export; dedicated reader | `lib/screens/transcripts_screen.dart`, `lib/screens/transcript_reader_screen.dart` |
| Settings — app language, account, defaults, storage meter | `lib/screens/settings_screen.dart` |
| Language picker — first launch, English / 日本語 | `lib/screens/language_screen.dart` |
| Video unavailable — full-page error state | `lib/screens/video_unavailable_screen.dart` |

**Design system:** forest `#182B27`, lime `#D2F382`, warm canvas `#F4F6F3`,
Fraunces (display) + Plus Jakarta Sans (UI) with a platform CJK fallback for
Japanese copy. Full mockups and the design deck live in `store/ui/`
(13 golden-rendered screens — including the language picker, the Japanese
home/settings screens, and the all-active-downloads list — a contact sheet, and
a 14-page PDF).

```bash
python3 tool/build_deliverables.py   # regenerate store/ui from test/goldens
```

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
                             # (AppStrings — runtime English/Japanese catalog)
  models/                    # NicoVideoInfo, DownloadItem, Transcript
  services/                  # niconico_service, backend_niconico_service (fallback),
                             # download_service, transcript_service, preferences_service
  screens/                   # home, downloads, transcripts, settings, player
  widgets/                   # platform pills, preview card, sheets, banners, shared bits
android/                     # applicationId com.nicovid.downloader
store/                       # Play Store listing artwork (icons)
tool/                        # store/ui deliverables generator
test/                        # unit + widget tests (136 cases)
```

## Privacy

NicoVid collects **nothing**. Requests go directly to nicovideo.jp; when a video
can't be resolved from the device the watch URL is sent to `api.downforge.me`,
which answers with media details and a download link — no personal data, no
accounts, no identifiers. History and settings live in on-device storage
only. Full policy:
`https://nicovid-app-policy.pages.dev/privacy` (see also
[nicovid-app-policy](https://github.com/msaadakram/nicovid-app-policy)).
