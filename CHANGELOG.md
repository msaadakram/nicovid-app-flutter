# Changelog

All notable changes to NicoVid are documented here.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning follows the Flutter/Play Store convention (`versionName+versionCode`).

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

