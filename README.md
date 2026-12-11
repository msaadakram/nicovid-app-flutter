# NicoVid

**NicoVid** is a free, open-source Android app that saves public video and audio
straight to your phone — paste a link or open a supported link in the app, pick
a quality, and download. Extraction and downloading run **entirely on-device**
(a tailored native path for [Nico Nico Douga](https://www.nicovideo.jp), and
bundled yt-dlp + FFmpeg for the other services). The only server the app talks
to is the Whisper transcript service, and only when a video has no published
captions. No login, no account, no desktop software.

> NicoVid is an independent project and is not affiliated with, endorsed by, or
> connected to the listed platforms. Download only content you have the right
> to access and download, and respect each platform's terms of service and
> applicable copyright law.

## Features

- 🧭 **32 named platforms with official logos** — a complete on-device platform
  directory, plus Universal support for other public yt-dlp sites (YouTube is
  excluded to match the website). All of them are extracted on-device by the
  bundled yt-dlp runtime; each platform has its own help page
- 🎵 **Audio-first services** — SoundCloud, Bandcamp, and Mixcloud open directly
  in Audio mode, with MP3/M4A/WAV/FLAC/AAC/Opus output options
- ⚙️ **Complete on-device download engine** — yt-dlp metadata, direct HTTP
  downloads with Range resume, FFmpeg HLS/split-stream muxing (with transcode
  fallback) and audio extraction, cancellation and pause cleanup, live
  notifications, and history registration. FFmpeg writes to `.part` files and
  only promotes them after success, so canceled jobs cannot leave corrupt
  final files. No extraction server is involved
- 🌐 **Two interface languages** — the first launch asks for English or
  Japanese and every single word of the app follows the choice; it can be
  changed later in Settings
- 📝 **Local-first transcripts** — published captions are fetched on-device
  (NicoNico subtitles/comments, or yt-dlp caption tracks). Only when no
  caption track exists does transcription use the server Whisper service
  ([api.downforge.me](https://api.downforge.me)) — the app's only server call,
  and only when you ask for a transcript
- 📊 **Live download progress** — every active job appears in the Downloads list
  with downloaded, remaining, speed and an honest ETA from a rolling speed
  window
- ⛔ **Cancel anywhere** — the cancel token also hits the transfer phase, so
  stopping a job neither keeps streaming nor leaves `.part` files behind

- 🎬 **Every quality level** the upload offers — FHD 1080p down to mobile-friendly SD
- ⚡ **Fast downloads** with a foreground service, pause-friendly progress UI
- 🔊 **Audio-only saves** — MP3/M4A/WAV at 128–320 kbps (FFmpeg)
- 🔗 **Deep links** — NicoNico and every named website platform can open
  directly in NicoVid; other Universal URLs can be pasted into Home
- 💬 **Transcripts / timed text** saved as readable text next to the video
- 🔊 **1-tap MP3 audio extraction** (FFmpeg)
- 🖼 **Thumbnail saving** for cover art
- 📚 **Download history** and an in-app offline player
- 🔒 **Private by design** — no accounts, no analytics/ads SDKs, all data stays on-device

## Supported platforms

NicoNico, TikTok, Instagram, Facebook, X/Twitter, Bilibili, Twitch, Kick,
SoundCloud, Vimeo, Reddit, Dailymotion, Snapchat, LinkedIn, Pinterest,
TwitCasting, Threads, Bluesky, Rumble, VK Video, OK.ru, Tumblr, Streamable,
Loom, Bandcamp, Mixcloud, TED Talks, Imgur, 9GAG, Odysee, Coub, and Medal.tv.
The catalog and URL routing live in `lib/models/media_platform.dart`; bundled
logo provenance is documented in `assets/platforms/SOURCE.md`.

Universal also accepts other public yt-dlp URLs. As on the website, YouTube is
not supported.

## Screens

| Screen | Path |
|---|---|
| Home — paste/share a link, pick quality, 32-logo platform directory, recent history | `lib/screens/home_screen.dart` |
| Platform help — per-service link formats, steps and outputs | `lib/screens/platform_help_screen.dart` |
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
  models/                    # NicoVideoInfo, DownloadItem, Transcript,
                             # MediaPlatforms catalog + URL routing
  services/                  # niconico_service, ytdlp_service (on-device yt-dlp),
                             # download_service, transcript_service, preferences_service,
                             # backend_niconico_service (Whisper transcripts only)
  screens/                   # home, downloads, transcripts, settings, player
  widgets/                   # official platform logos/grid, preview card, sheets
android/                     # applicationId com.nicovid.downloader
store/                       # Play Store listing artwork (icons)
tool/                        # store/ui deliverables generator
test/                        # unit + widget tests (146 cases)
```

## Privacy

NicoVid collects **nothing**. Metadata extraction and downloads happen entirely
on-device (native NicoNico APIs, bundled yt-dlp, direct HTTP and FFmpeg). The
only URL ever sent to a NicoVid server is the media URL you ask to transcribe
when no published captions exist, and only to run Whisper transcription. No
personal data, accounts, or identifiers are added. History and settings live
in on-device storage only. Full policy:
`https://nicovid-app-policy.pages.dev/privacy` (see also
[nicovid-app-policy](https://github.com/msaadakram/nicovid-app-policy)).
