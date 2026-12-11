# Changelog

All notable changes to NicoVid are documented here.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning follows the Flutter/Play Store convention (`versionName+versionCode`).

## [Unreleased]

### Added
- **Fully on-device extraction engine.** Metadata and downloads for every
  platform now run inside the app via the bundled yt-dlp/Python runtime
  (youtubedl-android) plus local FFmpeg muxing/transcoding. The extraction
  backend is no longer contacted; the server is used only for Whisper
  transcripts when a video has no published captions (local captions are
  fetched on-device first).
- Multi-platform support matching the website: 32 named services with local
  official logos, dedicated platform API routes, and Universal public URLs.
- Audio-first flows for SoundCloud, Bandcamp, and Mixcloud, plus FLAC/AAC/Opus
  output choices alongside MP3/M4A/WAV.
- Deep links for every named platform and Japanese/English platform-directory
  copy. YouTube remains excluded to match the website.
- **Per-platform help pages.** Every logo on Home opens a guide with supported
  domains, an example link, download steps, available outputs, and shortcuts to
  Home or the platform's official site.
- Platform catalog, backend routing, logo-asset, audio-only, and Home widget
  tests; updated English/Japanese screen goldens.

### Changed
- **Complete local FFmpeg engine.** Audio downloads and "Extract Audio" now
  honor the selected MP3/M4A/AAC/WAV/FLAC/Opus format and bitrate instead of
  always producing MP3. HLS muxing and every encode write to `.part` first,
  then rename only on success; cancel/pause cleans up partial FFmpeg output.
- Audio size estimates now use the selected kbps rather than the unknown-video
  fallback, which previously inflated them by roughly 180×.
- Backend counters serialized as strings are now parsed safely, and the preview
  card shows the real platform logo instead of a generic live-TV icon.
- Removed stale NicoNico-only copy and hardcoded MP3 labels from the
  multi-platform screens.
- Android Gradle Plugin 9.1.1 and a bounded 2 GB Gradle heap for reliable
  current-Flutter builds on developer machines and CI.

## [1.2.7+19] — 2026-11-23

### Added
- **Device notifications for downloads.** A live progress notification shows
  the title and percent while a file transfers (indeterminate while preparing),
  then a "Saved to Downloads" notification on completion, or the error message
  on failure. Canceling dismisses the notification.
- Progress notifications are throttled to whole-percent changes and use a
  low-importance channel so they update silently without alerting each tick.
- Requests the Android 13+ notification permission on the first download.

## [1.2.6+18] — 2026-11-23

### Fixed
- **Audio downloads failing** ("file system / creation failed"): FFmpeg commands
  were built as a single space-joined string, so any file name containing spaces
  (most niconico titles) was split into wrong arguments and the MP3 extraction
  aborted. Audio extraction now passes arguments as a list, which handles
  spaces and special characters correctly.
- FFmpeg failures now report the **real error line** instead of a generic
  "Processing failed", so problems can be diagnosed.
- Directory creation is retried and hardened before every write, so a transient
  "creation failed" no longer aborts a valid download.
- Resuming a download no longer corrupts the file when the server ignores the
  Range header (returns 200 instead of 206): the transfer restarts cleanly
  instead of appending duplicate bytes.

## [1.2.5+17] — 2026-11-23

### Changed
- Finished files are now saved **directly into the phone's Download folder**
  (no `NicoVid` subfolder), so they appear at the top level of the system
  Files app's Downloads. The storage path shown in Settings now reads
  "Internal Storage/Download".

## [1.2.4+16] — 2026-11-23

### Fixed
- Completed downloads are now actually saved where you can find them on the
  device. Previously files were written only to NicoVid's private app folder
  (invisible to the system Files/Gallery apps) even though the UI said
  "Internal Storage/Download/NicoVid".
- Added a native MediaStore bridge (`nicovid/storage`) that copies every
  finished video/audio/image into the public **Download/NicoVid** folder on
  completion, so it shows up in the device Files app. The in-app copy is kept
  for playback and history.
- New Settings toggle "Save to device Downloads" (on by default). The export
  is best-effort: a permission/storage failure never fails the download.

## [1.2.3+15] — 2026-11-23

### Fixed
- Completed videos are now always written to the Downloads list, including
  when a download finishes before history has been loaded (previously that
  write could overwrite entries saved by an earlier session).
- The Downloads tab now reacts immediately to download-service notifications
  instead of waiting for its 500 ms polling tick, so a finished video shows up
  in the list the moment it is saved.
- History.json writes are serialized and flushed, with a rotating backup.
  A truncated main file now falls back to the backup instead of wiping the
  whole saved list on the next launch.
- All completion paths (direct, FFmpeg, backend, audio, thumbnail) share one
  registration helper with a safety net: a finished file is never left out of
  the list because one branch skipped recording it.

## [1.2.2+14] — 2026-11-23

### Fixed
- Completed video downloads are now recorded in the Downloads history and
  appear in the list as soon as the transfer finishes (previously they could
  vanish after reaching 100%).
- Active downloads in the Downloads list now show their own independent live
  progress; completed video/audio/thumbnail cards show a stable finished state.
- Tapping a completed video, audio or thumbnail card now opens the file
  directly in the default system player. The `⋯` menu still exposes the file
  actions (copy path, rename, delete, extract audio, save to gallery, ringtone).
- `DownloadService.renameFile` no longer deletes the file when the sanitized
  new name matches the current one.
- The file options sheet scrolls instead of overflowing on small screens.

### Added
- Copy button on the transcript reader (copies the full exported transcript).
- Click-through widget coverage for home, downloads, transcripts, settings and
  the video player; service/backend error-path tests. 136 tests total.

### Changed
- Splash no longer shows the developer/vendor line.

## [1.2.1+13] — 2026-11-22

### Fixed
- Splash screen copy cleanup and transcript copy action.

## [1.1.0+4] — 2026-11-18

### Added (backend fallback)
- NicoVid now falls back to the **ytback backend on api.downforge.me** when
  Niconico can't be resolved from the device (regional restrictions etc.).
  Same server-side pipeline powers video downloads, audio downloads (mp3),
  transcripts (Whisper/Groq) and metadata.
  - New `BackendNiconicoService` (info/downloads/transcription + job polling)
  - Download flow routes backend jobs through a shared `DownloadService` job
    runner — same progress UI, same history store
  - Direct Niconico remains the primary path; backend only kicks in on failure
- Transcripts are now generated by the backend (Whisper) permanently; the
  on-device timed-text parser remains as a server-down fallback.
- `NicoQuality.isBackendResolved` flag for server-side renditions
- Backend offline unit tests (fetchInfo mapping, download schema, waitForJob,
  absoluteUrl, JSON round-trip) — 69 tests total

### Fixed
- Rendition `videoUrl` was computed by the HLS playlist parser but never
  assigned, so downloads always failed with "No stream is available" after
  the earlier fix (now correctly parsed + tested).

## [1.1.0+3] — 2026-11-17

### Changed (copy & honesty pass)
- Removed all placeholder monetization UI for the production build:
  NicoVid VIP paywall and Rewards Center screens deleted (they showed fake
  prices, a fake trial and an ad-free economy in an app with no ads or
  billing). No fake purchase, trial or 'official' claims remain anywhere.
- Copy now strictly describes the use case: Niconico link in → video/audio
  or transcript saved to the phone, kept on-device.
- Settings: Share app (real share), Privacy Policy (opens the policy page),
  Feedback (mailto:), rate/updates/more-apps placeholders removed.
- Home tutorial card copy trimmed to factual use-case language.

## [1.1.0+2] — 2026-11-16

### Changed (UI overhaul)
- Redesigned the visual system: refreshed violet/slate palette with proper
  design tokens (`AppColors`), hairline borders + soft shadows replacing flat
  grey, consistent 18–26px corner radius across cards and sheets.
- Bottom navigation is now a floating rounded bar with an animated
  violet-tinted selection pill and always-visible labels.
- Home screen: removed the pastel gradient in favor of a neutral canvas with
  subtle violet corner glows; input row is a tinted search field with a
  violet-soft Paste chip; download button is a gradient CTA with glow shadow;
  header actions are circular ghost buttons.
- Downloads screen: removed dead toolbar actions; tabs are now an M3 segmented
  control (All / Video / Photo / Music / Text) on a tinted track.
- Watchlist screen: left-aligned header with icon badge, subtitle and count
  pill; shared empty state.
- Empty states unified (downloads, watchlist) via the new shared `EmptyState`.
- Settings hero uses the real app icon; deep-violet surface; hairline borders.
- Platform pills gain selected-state lift and colored glow; settings/VIP/tile
  borders unified; VIP & Rewards use the shared `ink` brand surface.
- New Material 3 `ColorScheme`, full `TextTheme` scale (Plus Jakarta Sans /
  Lato), themed `FilledButton`/`Chip`/`Switch`/`Dialog`/`SnackBar`.

### Added
- `SoftBackground` — subtle brand canvas widget for screen bodies.
- `EmptyState` — reusable empty-list component (icon disc, title, message, CTA).
- CI: `.github/workflows/ci.yml` — `flutter analyze`, `flutter test`,
  release APK build on pushes/PRs to `main`.
- Release signing: optional untracked `android/key.properties` (see
  `android/key.properties.example`); falls back to debug signing locally.
- `CHANGELOG.md` (this file).

### Fixed
- Header `_HeaderAction` crashed Material assertion (shape + borderRadius) —
  rewritten as circular `InkWell`/`Ink` ripple button.
- **Downloads never worked:** the stream-access request to Niconico's
  `nvapi.../access-rights/hls` omitted the `X-Frontend-ID`/`X-Frontend-Version`
  headers, so Niconico answered `400 INVALID_PARAMETER` and the app silently
  fell back to URL-less qualities. The headers are now sent and the watch API
  + HLS access chain is verified end-to-end (`resolveStreams` test asserts 201
  → parsed HLS master).
- **Rendition URLs were discarded:** `_parseHlsPlaylist` parsed the master
  playlist but never assigned `videoUrl` to video variants, so downloads always
  failed with "No stream is available for this quality". Renditions now carry
  their stream URLs (merged onto the page-parsed qualities).
- **Silent failures:** `NiconicoService` now exposes `lastResolveError` with a
  human-readable reason; the home screen shows it when no stream resolves, and
  stream-less qualities render as "Unavailable" and cannot be enqueued.
- **Watch page 403 (Niconico region-blocks its HTML):** previously the whole
  lookup died with a false "private or members only". The app now falls back
  to the API (a different host) and still resolves metadata + stream tickets;
  genuine transport failures still fail fast with a network error.
- HTTP failures now name the refusing host, e.g. `delivery.domand.nicovideo.jp`
  returning 403 — Niconico's Japan-only streaming CDN, so outside Japan the
  video will be listed but not playable, with an accurate explanation in-app.

### Verification
- `flutter analyze` — no issues.
- `flutter test` — 51/51 passing.

## [1.0.0+1] — 2026-11-07

Initial release: Niconico link parsing, quality selection, FFmpeg-backed
downloads (video/audio/thumbnail/subtitle), watchlist, downloads manager,
in-app player, NicoVid VIP and Rewards Center UI, settings, deep-link
handling.

### Changed (UI redesign — "NicoSave" system, rebranded NicoVid)
- Full re-skin to the NicoSave editorial design system: warm off-white
  canvas, near-black forest for brand surfaces, one confident lime accent
  for actions and progress (single "lime per screen" rule), Fraunces
  (display serif) + Plus Jakarta Sans (UI sans) typography.
- Navigation: new floating 4-tab dark bar — Home, Downloads, Transcripts,
  Settings — with lime active pill. Watchlist now opens from the home
  header bookmark action.
- Home: "Keep what you love." editorial hero, forest hero card with
  "START WITH A LINK", lime CTA, real recent-downloads list from history.
- Downloads: forest "YOUR OFFLINE COLLECTION" stat card, live search,
  filter chips, active-job card, saved-files list, gallery-style empty
  state with the lime download disc.
- New Transcripts tab: searchable, filterable transcript library backed by
  saved subtitle files; new `TranscriptReaderScreen` — timed cues, live
  search, TXT/SRT segmented export with share.
- New Download options full-page flow: one screen with Video / Audio /
  Transcript modes, settings rows, save-location row, dark CTA.
- New full-screen download experience ("Download details"): live forest
  progress card, pause/resume/cancel, details list, transcript queued note.
- New full-page "This video isn't available" error state replacing raw
  toasts for parse failures.
- Settings: account card, DOWNLOAD DEFAULTS / TRANSCRIPTS /
  STORAGE & DEVICE / PREMIUM sections, storage meter.
- Fonts: Fraunces (display) + Plus Jakarta Sans subsets (weights 400–800),
  static instances generated from variable sources (OFL).
- Widget tests updated to the new visual system

### Added (design deliverables)
- `store/ui/`: 11 golden-rendered screens (Splash, Home, Downloads,
  Transcripts, Settings, Download options, Transcript reader, Video
  unavailable, Watchlist, VIP, Rewards), a contact sheet, and a 14-page
  PDF design deck (`NicoVid-UI-Design.pdf`) — cover, design tokens,
  gallery and one page per screen.

### Fixed (rendering)
- Golden tests now render with real brand fonts via
  `test/flutter_test_config.dart` (previously every text rendered as the
  Ahem test-font boxes); app theme uses an explicit text theme (the
  `TextTheme.apply` path silently dropped font families in this SDK).
- Downloads empty-state overflow on small screens; shared `formatFileSize`
  deduplicated; transcript parser no longer risks catastrophic regex
  backtracking (block-wise parsing).

