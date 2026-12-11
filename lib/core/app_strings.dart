import 'package:flutter/widgets.dart';

/// The interface languages NicoVid ships with.
enum AppLanguage {
  english('en'),
  japanese('ja');

  const AppLanguage(this.code);

  /// Stable value stored in preferences and used as the Flutter locale code.
  final String code;

  /// The matching Flutter locale (also drives Material's own strings).
  Locale get locale => Locale(code);

  /// The language shown in its own language on the picker.
  String get nativeName => this == AppLanguage.japanese ? '日本語' : 'English';

  static AppLanguage fromCode(String? code) =>
      code == 'ja' ? AppLanguage.japanese : AppLanguage.english;
}

/// User-facing copy for NicoVid.
///
/// Every visible word lives here. [AppStrings.language] selects the active
/// language at runtime, so choosing Japanese on first launch (or later in
/// Settings) switches the complete interface.
class AppStrings {
  const AppStrings._();

  /// The language currently used for every screen.
  static AppLanguage language = AppLanguage.english;

  static bool get isJapanese => language == AppLanguage.japanese;

  /// Tracking for the small uppercase labels — CJK glyphs need almost none.
  static double labelLetterSpacing(double latin) => isJapanese ? 0.2 : latin;

  static String _t(String en, String ja) => isJapanese ? ja : en;

  // ── brand ────────────────────────────────────────────────────────
  static const String appNamePrefix = 'Nico';
  static const String appNameSuffix = 'Vid';
  static const String appName = 'NicoVid';

  static String get forNiconico => _t('FOR 32 PLATFORMS', '32プラットフォーム対応');
  static String get tagline =>
      _t('Video, audio, and every word.', '動画も、音声も、すべての言葉も。');

  // ── navigation ───────────────────────────────────────────────────
  static String get navHome => _t('Home', 'ホーム');
  static String get navDownloads => _t('Downloads', 'ダウンロード');
  static String get navTranscripts => _t('Transcripts', '文字起こし');
  static String get navSettings => _t('Settings', '設定');

  // ── home ─────────────────────────────────────────────────────────
  static String get pasteLink =>
      _t('Paste any supported media link...', '対応メディアのリンクを貼り付け...');
  static String get paste => _t('Paste', '貼り付け');
  static String get download => _t('Download', 'ダウンロード');
  static String get processing => _t('Processing...', '処理中...');
  static String get preparing => _t('Preparing...', '準備中...');
  static String get preparingEllipsis => _t('Preparing…', '準備中…');
  static String get downloadingWithoutLogin =>
      _t('Fetching video details...', '動画情報を取得しています...');
  static String get fetchingMediaDetails =>
      _t('Fetching video details—almost there...', '動画情報を取得しています—まもなく…');

  static String get platformNiconico => _t('Multi-platform', 'マルチプラットフォーム');
  static String get platformNiconicoSub => _t('Videos', '動画');
  static String get platformLive => _t('Live', 'ライブ');
  static String get platformLiveSub => _t('Streaming', '配信');

  // ── platform help page ───────────────────────────────────────────
  static String get platformHelpHow => _t('HOW TO DOWNLOAD', 'ダウンロード方法');
  static String get platformHelpStep1 => _t(
    'Open the platform app or website and copy a public link.',
    '対象アプリやサイトを開き、公開リンクをコピーします。',
  );
  static String get platformHelpStep2 => _t(
    'Choose this platform below, then paste the link on the Home screen.',
    '下でこのプラットフォームを選び、ホーム画面にリンクを貼り付けます。',
  );
  static String get platformHelpStep3 => _t(
    'Pick video, audio, or transcript and save it to your device.',
    '動画・音声・文字起こしを選んで端末に保存します。',
  );
  static String get platformHelpSupported => _t('SUPPORTED LINKS', '対応リンク');
  static String get platformHelpExample => _t('Link format', 'リンクの形式');
  static String get platformHelpOutputs => _t('AVAILABLE OUTPUTS', '保存できる形式');
  static String get platformHelpUse =>
      _t('Choose this platform', 'このプラットフォームを選ぶ');
  static String get platformHelpOfficial =>
      _t('Open official site', '公式サイトを開く');
  static String get platformHelpPublicOnly => _t(
    'Only public links work. Private, login-only, or paid content cannot be saved.',
    '公開リンクのみ対応しています。非公開・ログイン限定・有料コンテンツは保存できません。',
  );
  static String get platformHelpAudioFirst => _t(
    'Audio-first platform: downloads open in Audio mode.',
    '音声中心のプラットフォームです。音声モードでダウンロードを開始します。',
  );
  static String get platformHelpUniversal => _t(
    'Resolved through the Universal engine used by the website.',
    'ウェブサイトと同じユニバーサルエンジンで取得します。',
  );
  static String get platformHelpDedicated => _t(
    'Uses the optimized dedicated downloader for this platform.',
    'このプラットフォーム専用の最適化された取得処理を使います。',
  );
  static String get platformHelpNoBrowser => _t(
    'Could not open the browser. Check that a browser is installed.',
    'ブラウザを開けませんでした。ブラウザがインストールされているか確認してください。',
  );

  static String get easyToDownload => _t('Easy to Download', 'かんたんダウンロード');
  static String get easyToDownloadSubtitle =>
      _t('No login · MP4 quality · Transcripts', 'ログイン不要 · MP4画質 · 文字起こし');
  static String get step1Share => _t('Tap share', '共有をタップ');
  static String get step2Copy => _t('Copy Link', 'リンクをコピー');
  static String get step3Open => _t('Open NicoVid', 'NicoVidを開く');
  static String get viewMoreTutorials =>
      _t('View More Tutorials', 'チュートリアルをもっと見る');

  static String get homeHeadline => _t('Keep what you love.', '好きなものを、手元に。');
  static String get homeSub =>
      _t('Video, audio, and every word.', '動画も、音声も、すべての言葉も。');
  static String get startWithLink => _t('START WITH A LINK', 'リンクから始める');
  static String get nextOfflineFavorite =>
      _t('Your next offline favorite', '次にオフラインで楽しむ一本');
  static String get findVideo => _t('Find media', 'メディアを探す');
  static String get supportedPlatformsLabel =>
      _t('SUPPORTED PLATFORMS', '対応プラットフォーム');
  static String get supportedPlatformsSubtitle => _t(
    '32 services with their official logos. Universal links work too.',
    '32サービスに対応。ユニバーサルリンクも利用できます。',
  );
  static String get universalSupportCaption => _t(
    '+ 1,000 more public sites through Universal · YouTube excluded',
    'ユニバーサル対応で1,000以上の公開サイト · YouTubeは除く',
  );
  static String get recentDownloadsLabel => _t('RECENT DOWNLOADS', '最近のダウンロード');
  static String get viewAll => _t('View all', 'すべて見る');
  static String get responsibleCaption => _t(
    'Download only content you own or have permission to save. '
        "Respect each platform's terms.",
    '保存する権利のあるコンテンツのみをダウンロードしてください。'
        '各プラットフォームの利用規約を守りましょう。',
  );

  static String get clipboardEmpty => _t('Clipboard is empty', 'クリップボードは空です');
  static String get pasteLinkFirst =>
      _t('Paste a supported media link first', '先に対応メディアのリンクを貼り付けてください');
  static String get unsupportedMediaLink => _t(
    'Enter a valid public media URL. YouTube is not supported.',
    '有効な公開メディアURLを入力してください。YouTubeには対応していません。',
  );
  static String get loadVideoError => _t(
    "We couldn't load this media right now. "
        'Check the link and your connection, then try again.',
    'メディアを読み込めませんでした。'
        'リンクと通信状況を確認して、もう一度お試しください。',
  );
  static String get noStreamReturned => _t(
    'No stream URL was returned — try again on another network.',
    'ストリームURLが返りませんでした。別の通信環境でもう一度お試しください。',
  );
  static String get noDownloadableStream => _t(
    'No downloadable stream found for this video',
    'この動画にはダウンロードできるストリームがありません',
  );
  static String get noThumbnail =>
      _t('This video has no thumbnail', 'この動画にはサムネイルがありません');
  static String get thumbnailSaved =>
      _t('Thumbnail saved to the downloads', 'サムネイルをダウンロードに保存しました');
  static String get preparingTranscript =>
      _t('Preparing transcript...', '文字起こしを準備しています...');
  static String get couldNotCreateTranscript =>
      _t('Could not create the transcript', '文字起こしを作成できませんでした');
  static String savedTitle(String title) =>
      _t('$title saved', '$title を保存しました');
  static String get nothingSavedYet => _t(
    'Nothing saved yet — your downloads will appear here.',
    'まだ保存されたものはありません — ダウンロードがここに表示されます。',
  );
  static String views(int count) => _t('$count views', '$count回再生');

  // ── media types ──────────────────────────────────────────────────
  static String get typeVideo => _t('Video', '動画');
  static String get typeAudio => _t('Audio', '音声');
  static String get typeImage => _t('Image', '画像');
  static String get typeTranscript => _t('Transcript', '文字起こし');
  static String get typeOther => _t('Other', 'その他');
  static String get thumbnailLabel => _t('Thumbnail', 'サムネイル');

  // ── downloads ────────────────────────────────────────────────────
  static String get downloadsTitle => _t('Downloads', 'ダウンロード');
  static String get downloadedMediaSubtitle =>
      _t('Your Downloaded Media', 'ダウンロード済みのメディア');
  static String get noDownloadsYet => _t('No downloads yet', 'ダウンロードはありません');
  static String get noDownloadsMessage => _t(
    'Downloaded videos, photos and music will appear here.',
    'ダウンロードした動画・画像・音楽がここに表示されます。',
  );
  static String get loadingDownloads =>
      _t('Loading downloads...', 'ダウンロードを読み込み中...');
  static String get zeroFiles => _t('0 files', '0件');
  static String get tabAll => _t('All', 'すべて');
  static String get tabVideo => _t('Video', '動画');
  static String get tabPhoto => _t('Photo', '写真');
  static String get tabMusic => _t('Music', '音楽');
  static String get tabText => _t('Text', 'テキスト');
  static String get sortBy => _t('Sort by', '並べ替え');
  static String get clearHistoryTooltip => _t('Clear history', '履歴を消去');
  static String savedCount(int count) => _t('$count saved', '$count件保存');
  static String megabytesOnDevice(int mb) =>
      _t('$mb MB\non device', '$mb MB\n端末内');
  static String get searchDownloads => _t('Search downloads', 'ダウンロードを検索');
  static String activeCount(int count) => _t('Active $count', '進行中 $count');
  static String get activeDownloadsLabel =>
      _t('ACTIVE DOWNLOADS', '実行中のダウンロード');
  static String get serverFetchingMuxing =>
      _t('Fetching + muxing on the server', 'サーバーで取得と映像化中');
  static String get startingTransfer => _t('Starting…', '開始中…');
  static String serverProcessingPercent(int percent) =>
      _t('SERVER PROCESSING · $percent%', 'サーバー処理中 · $percent%');
  static String downloadingPercent(int percent) =>
      _t('DOWNLOADING · $percent%', 'ダウンロード中 · $percent%');
  static String downloadedOf(String downloaded, String total) =>
      _t('$downloaded of $total', '$downloaded / $total');
  static String remainingSize(String size) => _t('$size left', '残り $size');
  static String speedAndEta(String speed, String eta) =>
      _t('$speed · ~$eta left', '$speed · 残り約$eta');
  static String get cancelDownloadTitle =>
      _t('Cancel download?', 'ダウンロードをキャンセルしますか？');
  static String get cancelDownloadBody => _t(
    'The partially downloaded file will be discarded.',
    'ダウンロード途中のファイルは破棄されます。',
  );
  static String get cancelDownloadAction =>
      _t('Cancel download', 'ダウンロードをキャンセル');
  static String get noSourceLinkToTranscribe => _t(
    'This file has no source link to transcribe',
    'このファイルには文字起こしする元のリンクがありません',
  );
  static String get transcriptAlreadyExists => _t(
    'A transcript for this video is already in Transcripts',
    'この動画の文字起こしはすでに文字起こしタブにあります',
  );
  static String get transcribing => _t('Transcribing…', '文字起こし中…');
  static String get couldNotGenerateTranscript =>
      _t('Could not generate the transcript', '文字起こしを生成できませんでした');
  static String savedToGallery(String path) =>
      _t('Saved to gallery: $path', 'ギャラリーに保存しました: $path');
  static String couldNotSaveToGallery(String error) =>
      _t('Could not save to gallery: $error', 'ギャラリーに保存できませんでした。');
  static String get mp3Created => _t('MP3 created', 'MP3を作成しました');
  static String audioExtractionFailed(String error) =>
      _t('Audio extraction failed: $error', '音声の抽出に失敗しました。');
  static String get pathCopied =>
      _t('Path copied to clipboard', 'パスをクリップボードにコピーしました');
  static String get ringtoneUnavailable => _t(
    'Set as ringtone is not available for this file',
    'このファイルは着信音に設定できません',
  );
  static String get clearHistoryTitle =>
      _t('Clear downloads history?', 'ダウンロード履歴を消去しますか？');
  static String get clearHistoryBody => _t(
    'This removes the history list but keeps the files on your device.',
    '履歴リストだけを消去します。ファイルは端末に残ります。',
  );
  static String get clear => _t('Clear', '消去');

  static String get offlineCollection =>
      _t('YOUR OFFLINE COLLECTION', 'オフラインのコレクション');
  static String get savedOnDevice => _t('SAVED ON DEVICE', '端末に保存済み');
  static String get savedSuffix => _t('MB on device', 'MB 端末内');
  static String get downloadsKeepNote => _t(
    'Files stay on your device until you remove them.',
    'ファイルは削除するまで端末に保管されます。',
  );
  static String get downloadsEmptyTitle =>
      _t('Your offline library starts here', 'オフラインライブラリはここから');
  static String get downloadsEmptyMessage => _t(
    'Save video or audio from any supported platform, then find it here anytime.',
    '対応プラットフォームの動画や音声を保存すると、いつでもここで確認できます。',
  );
  static String get pasteFirstLink =>
      _t('Paste your first link', '最初のリンクを貼り付ける');
  static String get controlledFilesTitle =>
      _t("You're in control of your files", 'ファイルはあなたの管理下');
  static String get controlledFilesBody => _t(
    'Choose a save folder before downloading. NicoVid only asks for access when needed.',
    'ダウンロード前に保存先フォルダを選べます。必要なときだけアクセスを求めます。',
  );
  static String get ctrlVideo => _t('Video', '動画');
  static String get ctrlAudio => _t('Audio', '音声');
  static String get ctrlTranscripts => _t('Transcripts', '文字起こし');

  // ── settings ─────────────────────────────────────────────────────
  static String get settings => _t('Settings', '設定');
  static String get sectionDownloadStorage =>
      _t('DOWNLOAD & STORAGE', 'ダウンロードと保存先');
  static String get sectionSupportAbout => _t('SUPPORT & ABOUT', 'サポートと情報');
  static String get settingDefaultQuality =>
      _t('Default Video Quality', '既定の動画画質');
  static String get settingDefaultQualityDesc =>
      _t('FHD 1080p (if available)', 'FHD 1080p（対応する場合）');
  static String get settingAutoDownload =>
      _t('Auto-Download Links', 'リンクの自動ダウンロード');
  static String get settingAutoDownloadDesc => _t(
    'Automatically download single posts after parsing',
    '解析後に自動でダウンロードを開始します',
  );
  static String get settingStorageFolder => _t('Storage Folder', '保存フォルダ');
  static String get settingsDefaultPath =>
      _t('Internal Storage/Download', '内部ストレージ/Download');
  static String get settingClearCache =>
      _t('Clear Temporary Cache', '一時キャッシュを削除');
  static String get checkForUpdates => _t('Check for Updates', '更新を確認');
  static String get rateAppName => _t('Rate App', '評価する');
  static String get shareAppName => _t('Share App', 'アプリを共有');
  static String get moreAppName => _t('More Apps', '他のアプリ');
  static String get privacyPolicy => _t('Privacy Policy', 'プライバシーポリシー');
  static String get termsOfService => _t('Terms of Service', '利用規約');
  static String get appVersion => _t('Version 1.2.7', 'バージョン 1.2.7');
  static String get settingsDownloadDefaults =>
      _t('DOWNLOAD DEFAULTS', 'ダウンロードの既定値');
  static String get sectionLanguage => _t('LANGUAGE', '言語');
  static String get qualityBestAvailable =>
      _t('Best quality available', '利用可能な最高画質');
  static String get settingsTranscripts => _t('TRANSCRIPTS', '文字起こし');
  static String get settingsStorageDevice => _t('STORAGE & DEVICE', 'ストレージと端末');
  static String get downloadsPathTitle => _t('Downloads folder', 'ダウンロードフォルダ');
  static String get saveToDeviceTitle =>
      _t('Save to device Downloads', '端末のダウンロードに保存');
  static String get saveToDeviceDesc => _t(
    'Copy finished files straight to your Download folder so they appear in your Files app',
    '完了したファイルを端末の Download フォルダに直接コピーし、ファイルアプリに表示します',
  );
  static String get privacyTerms => _t('Privacy & terms', 'プライバシーと規約');
  static String get helpSupport => _t('Help & support', 'ヘルプとサポート');
  static String get audioQuality => _t('Audio quality', '音声品質');
  static String get audioBitrate => _t('Audio bitrate', '音声ビットレート');
  static String get autoDownloadOnPaste =>
      _t('Start saving as soon as a link is parsed', 'リンクを解析したらすぐに保存を開始');
  static String get sourceLanguage => _t('Source language', '音声の言語');
  static String get spokenLanguage => _t('Spoken language', '話されている言語');
  static String get languageEnglish => _t('English', '英語');
  static String get languageJapanese => _t('Japanese', '日本語');
  static String get feedback => _t('Feedback', 'フィードバック');
  static String usedByNicoVid(int mb) =>
      _t('$mb MB used by NicoVid', 'NicoVidの使用量 $mb MB');
  static String get noAccountConnected =>
      _t('Public videos · No account connected', '公開動画 · アカウントは未接続');
  static String openUrl(String url) => _t('Open $url', '$url を開く');
  static String get shareText => _t(
    'NicoVid - save video, audio and transcripts from 32 platforms to your '
        'phone. Free and open source.',
    'NicoVid - 32のプラットフォームから動画・音声・文字起こしを端末に保存。'
        '無料・オープンソース。',
  );

  // ── app language ─────────────────────────────────────────────────
  static String get appLanguage => _t('App language', 'アプリの言語');
  static String get appLanguageSubtitle => _t(
    'Choose the language NicoVid uses for every screen',
    'NicoVidのすべての画面で使う言語を選びます',
  );
  static String get chooseLanguageTitle =>
      _t('Choose your language', '言語を選択してください');
  static String get chooseLanguageSubtitle =>
      _t('You can change this later in Settings.', 'あとから設定で変更できます。');
  static String get continueInEnglish => _t('Continue in English', '英語で続ける');
  static String get continueInJapanese => _t('日本語で続ける', '日本語で続ける');
  static String get continueAction => _t('Continue', '続ける');

  // ── tutorials & disclaimer ───────────────────────────────────────
  static String get contentDisclaimerTitle =>
      _t('Responsible Downloading', '責任あるダウンロードを');
  static String get contentDisclaimerBody => _t(
    'Only download content you own or have permission to save. '
        'NicoVid is not affiliated with the listed platforms.',
    '保存する権利のあるコンテンツのみをダウンロードしてください。'
        'NicoVidは掲載各サービスと提携していません。',
  );
  static String get tutorialTitle => _t('How to Download Media', 'ダウンロードの手順');
  static String get tutorialStep1Title => _t('1. Copy Link', '1. リンクをコピー');
  static String get tutorialStep1Desc => _t(
    "Open your platform's app or website, tap Share, and choose 'Copy Link'.",
    '対象サービスのアプリやサイトを開き、共有から「リンクをコピー」を選びます。',
  );
  static String get tutorialStep2Title => _t('2. Paste in App', '2. アプリに貼り付け');
  static String get tutorialStep2Desc => _t(
    "Open this app and tap the 'Paste' button to automatically insert the URL.",
    'このアプリを開き「貼り付け」をタップするとURLが自動入力されます。',
  );
  static String get tutorialStep3Title => _t('3. Instant Save', '3. すぐに保存');
  static String get tutorialStep3Desc => _t(
    'Tap Download. Your video will be saved to your device gallery.',
    '「ダウンロード」をタップ。動画が端末のギャラリーに保存されます。',
  );
  static String get gotIt => _t('Got It!', '了解！');

  // ── file actions ─────────────────────────────────────────────────
  static String get deleteMediaTitle => _t('Delete Media?', 'ファイルを削除しますか？');
  static String get deleteMediaMessage => _t(
    'Are you sure you want to permanently delete this file? '
        'This action cannot be undone.',
    'このファイルを完全に削除しますか？この操作は元に戻せません。',
  );
  static String get rename => _t('Rename', '名前を変更');
  static String get renameFileSubtitle =>
      _t('Enter a new name for this file', '新しいファイル名を入力');
  static String get renameFileHint => _t('File name', 'ファイル名');
  static String get share => _t('Share', '共有');
  static String get optionViewFileLocation =>
      _t('View File Location', '保存場所を表示');
  static String get delete => _t('Delete', '削除');
  static String get cancel => _t('Cancel', 'キャンセル');
  static String get save => _t('Save', '保存');
  static String get copy => _t('Copy', 'コピー');
  static String get open => _t('Open', '開く');
  static String get openText => _t('Open Text', 'テキストを開く');
  static String get retry => _t('Retry', '再試行');
  static String get extractAudio => _t('Extract Audio', '音声を抽出');
  static String get setAsRingtone => _t('Set Ringtone', '着信音に設定');
  static String get bestQuality => _t('Best Quality', '最高画質');
  static String get downloadOptions => _t('Download Options', 'ダウンロード設定');
  static String get downloadNow => _t('Download', 'ダウンロード');
  static String get setDefaultQuality =>
      _t('Save this quality as my default', 'この画質を既定に設定');
  static String get saveToGallery => _t('Save to Gallery', 'ギャラリーに保存');
  static String get generateTranscript => _t('Generate transcript', '文字起こしを生成');
  static String useAsDefault(String label) =>
      _t('Use $label as my default', '$label を既定に設定');
  static String get done => _t('Done', '完了');
  static String get close => _t('Close', '閉じる');
  static String get pause => _t('Pause', '一時停止');
  static String get resume => _t('Resume', '再開');

  // ── transcripts ──────────────────────────────────────────────────
  static String get transcriptsHeadline =>
      _t('Every word, saved.', 'すべての言葉を、保存。');
  static String get transcriptsSub =>
      _t('Read, search, and export your transcripts.', '文字起こしを読む・検索する・書き出す。');
  static String get transcriptsSearchHint =>
      _t('Search titles or transcript text', 'タイトルや文字起こしを検索');
  static String get transcriptsFilterAll => _t('All', 'すべて');
  static String get transcriptsFilterReady => _t('Ready', '準備完了');
  static String get transcriptsReady => _t('Ready', '準備完了');
  static String get newTranscript => _t('New transcript', '新しい文字起こし');
  static String get transcriptsEmptyTitle =>
      _t('No transcripts yet', 'まだ文字起こしがありません');
  static String get transcriptsEmptyMessage => _t(
    'Generate a transcript from a supported media link — the audio is read by AI and saved as text.',
    '対応メディアのリンクから文字起こしを生成できます。AIが音声を読み取り、テキストとして保存します。',
  );
  static String get transcriptsGenerate =>
      _t('Generate from a link', 'リンクから生成');
  static String get transcriptReady => _t('Transcript ready', '文字起こしの準備ができました');
  static String get transcriptQualityLabel => _t('Transcript', '文字起こし');
  static String get transcriptWhisperLabel =>
      _t('Transcript (Whisper)', '文字起こし (Whisper)');
  static String get subtitlesLabel => _t('Subtitles', '字幕');
  static String get timedTextLabel => _t('Timed text', '同期テキスト');
  static String get commentTranscriptLabel =>
      _t('Comment transcript', 'コメント文字起こし');
  static String get videoInformationLabel => _t('Video information', '動画情報');
  static String transcriptChannel(String channel) =>
      _t('Channel: $channel', 'チャンネル: $channel');
  static String transcriptVideoId(String id) =>
      _t('Video id: $id', '動画ID: $id');
  static String transcriptDuration(String duration) =>
      _t('Duration: ${duration}s', '長さ: $duration秒');
  static String transcriptViews(int count) =>
      _t('Views: $count', '再生数: $count');
  static String transcriptLikes(int count) =>
      _t('Likes: $count', 'いいね: $count');
  static String transcriptComments(int count) =>
      _t('Comments: $count', 'コメント: $count');
  static String transcriptPublished(String date) =>
      _t('Published: $date', '公開日: $date');
  static String transcriptSource(String source) =>
      _t('Source: $source', '出典: $source');
  static String get transcriptDescriptionLabel => _t('Description', '説明');
  static String transcriptTags(String tags) => _t('Tags: $tags', 'タグ: $tags');
  static String get transcriptSearchHint =>
      _t('Search in transcript', '文字起こし内を検索');
  static String get exportFormat => _t('Export format', '書き出し形式');
  static String get downloadTranscript =>
      _t('Download transcript', '文字起こしをダウンロード');
  static String get copyTranscript => _t('Copy transcript', '文字起こしをコピー');
  static String get transcriptCopied =>
      _t('Transcript copied to clipboard', '文字起こしをクリップボードにコピーしました');
  static String get transcribeAudio => _t('Transcribing audio', '音声を文字起こし中');
  static String get turnSoundIntoText =>
      _t('Turning sound into text', '音を文字にしています');
  static String get transcribeAction => _t('Transcribe', '文字起こし');
  static String get preparingTranscriptEllipsis =>
      _t('Preparing transcript…', '文字起こしを準備しています…');
  static String get transcriptAlreadySaved =>
      _t('Transcript ready', '文字起こしの準備ができました');
  static String get aiGenerated => _t('AI-generated', 'AI生成');
  static String get noMatchingLines => _t('No matching lines.', '一致する行がありません。');
  static String get plainTextTranscript =>
      _t('Plain text transcript', 'プレーンテキストの文字起こし');
  static String showingSegments(int shown, int total) =>
      _t('Showing $shown of $total segments', '$total件中 $shown件を表示');
  static String get exportFormatHint =>
      _t('TXT for reading · SRT for timed subtitles', 'TXTは閲覧用 · SRTは時間付き字幕用');
  static String couldNotReadTranscript(String error) =>
      _t('Could not read this transcript: $error', 'この文字起こしを読み込めませんでした。');
  static String couldNotExport(String error) =>
      _t('Could not export: $error', '書き出しに失敗しました。');
  static String durationLabel(String duration) =>
      _t('$duration duration', '長さ $duration');
  static String get transcriptMenuSubtitle =>
      _t('Full transcript, generated by Whisper', 'Whisperで生成した全文の文字起こし');
  static String get downloadThumbnail =>
      _t('Download Thumbnail', 'サムネイルをダウンロード');

  // ── download options ─────────────────────────────────────────────
  static String get whatWouldYouLikeToSave =>
      _t('What would you like to save?', '何を保存しますか？');
  static String get downloadSettingsLabel =>
      _t('DOWNLOAD SETTINGS', 'ダウンロード設定');
  static String get videoAndTranscriptSeparate => _t(
    'Video and transcript will be saved separately.',
    '動画と文字起こしは別々に保存されます。',
  );
  static String get onlyTranscriptSaved => _t(
    'Only the transcript is saved. No video download.',
    '文字起こしだけを保存します。動画はダウンロードしません。',
  );
  static String get audioOnlyNote => _t(
    'Audio only. The original video is not saved.',
    '音声のみです。元の動画は保存されません。',
  );
  static String get downloadOptionsTitle => _t('Download options', 'ダウンロード設定');
  static String get niconicoVideoFound =>
      _t('PUBLIC MEDIA FOUND', '公開メディアが見つかりました');
  static String get publicVideo => _t('Public media', '公開メディア');
  static String get videoQuality => _t('Video quality', '動画画質');
  static String get exportFormatPlainText =>
      _t('TXT · plain text', 'TXT · プレーンテキスト');
  static String get aiOriginalLanguage =>
      _t('AI-generated, in the original language.', 'AI生成・元の言語のまま。');
  static String get reviewBeforeSharing =>
      _t('Review names and captions before sharing.', '共有する前に名前や字幕を確認してください。');
  static String get saveTo => _t('Save to', '保存先');
  static String downloadAudioWithSize(String size) =>
      _t('Download audio · $size', '音声をダウンロード · $size');
  static String downloadWithSize(String size) =>
      _t('Download · $size', 'ダウンロード · $size');
  static String get qualityLow => _t('Low', '低');
  static String get qualityRecommended => _t('Recommended', 'おすすめ');
  static String get qualityHigh => _t('High', '高');
  static String get qualityBest => _t('Best', '最高');
  static String get unavailable => _t('Unavailable', '利用不可');
  static String get saveAudioAsMp3 =>
      _t('Save the audio track in the selected format', '選択した形式で音声トラックを保存');
  static String get pickResolution =>
      _t('Pick a resolution to save this video', '保存する解像度を選択');
  static String get downloadAudioMp3 => _t('Download audio', '音声をダウンロード');
  static String get mp4Hd => _t('MP4 · HD', 'MP4 · HD');

  // ── download progress ────────────────────────────────────────────
  static String get downloadDetails => _t('Download details', 'ダウンロード詳細');
  static String get downloadDetailsSection =>
      _t('DOWNLOAD DETAILS', 'ダウンロード詳細');
  static String get refresh => _t('Refresh', '更新');
  static String get fileName => _t('File name', 'ファイル名');
  static String get location => _t('Location', '保存場所');
  static String get connection => _t('Connection', '接続');
  static String get leavePageCaption => _t(
    'You can leave this page while downloading.',
    'ダウンロード中はこの画面を閉じても構いません。',
  );
  static String get backgroundDownload =>
      _t('Background download', 'バックグラウンドダウンロード');
  static String get gettingReady => _t('Getting ready…', '準備しています…');
  static String serverDownloadingMuxing(int percent) => _t(
    'Server is downloading and muxing · $percent%',
    'サーバーでダウンロードと映像化中 · $percent%',
  );
  static String get preparingOnServer =>
      _t('Preparing on the server…', 'サーバーで準備しています…');
  static String processingOnDevice(int percent) =>
      _t('Processing on this device · $percent%', 'この端末で処理中 · $percent%');
  static String get processingWithFfmpeg =>
      _t('Processing with FFmpeg…', 'FFmpegで処理しています…');
  static String get paused => _t('Paused', '一時停止中');
  static String get savedToDownloads =>
      _t('Saved to Downloads', 'ダウンロードに保存しました');
  static String get somethingWentWrong =>
      _t('Something went wrong.', '問題が発生しました。');
  static String get downloadCanceled =>
      _t('Download canceled', 'ダウンロードをキャンセルしました');
  static String totalSize(String size) => _t('$size total', '合計 $size');
  static String get sizeUnknown => _t('size unknown', 'サイズ不明');
  static String remainingWithTotal(String remaining, String total) =>
      _t('$remaining left · $total', '残り $remaining · $total');
  static String etaWithTotal(String eta, String total) =>
      _t('~$eta left · $total', '残り約$eta · $total');
  static String get startingTransferShort =>
      _t('Starting transfer…', '転送を開始しています…');
  static String get statusPreparing => _t('PREPARING', '準備中');
  static String get statusServerProcessing =>
      _t('SERVER PROCESSING', 'サーバー処理中');
  static String get statusProcessing => _t('PROCESSING', '処理中');
  static String get statusQueued => _t('QUEUED', '待機中');
  static String get statusDownloading => _t('DOWNLOADING', 'ダウンロード中');
  static String get statusPaused => _t('PAUSED', '一時停止中');
  static String get statusComplete => _t('COMPLETE', '完了');
  static String get statusFailed => _t('FAILED', '失敗');
  static String get statusCanceled => _t('CANCELED', 'キャンセル済み');
  static String get statDownloaded => _t('DOWNLOADED', 'ダウンロード済み');
  static String get statRemaining => _t('REMAINING', '残り');
  static String get statSpeed => _t('SPEED', '速度');
  static String savedInPath(String path) =>
      _t('Saved in $path.', '$path に保存しました。');
  static String get preparingDownload => _t('Preparing download', 'ダウンロードを準備中');
  static String get statusDownloadingDots => _t('Downloading...', 'ダウンロード中...');
  static String get statusDownloadCompleted =>
      _t('Download completed', 'ダウンロードが完了しました');
  static String get statusDownloadFailed =>
      _t('Download failed', 'ダウンロードに失敗しました');
  static String get statusDownloadCanceled =>
      _t('Download canceled', 'ダウンロードをキャンセルしました');

  // ── transcript card on the progress screen ───────────────────────
  static String whisperListening(int percent) =>
      _t('Whisper is listening · $percent%', 'Whisperが聞き取り中 · $percent%');
  static String get whisperListeningDots =>
      _t('Whisper is listening to the audio…', 'Whisperが音声を聞き取っています…');
  static String get transcriptSavedBody => _t(
    'Saved to Transcripts. Open the Transcripts tab to read or export it.',
    '文字起こしタブに保存しました。開いて読んだり書き出せます。',
  );
  static String get transcriptFailedTitle =>
      _t('Transcript failed', '文字起こしに失敗しました');
  static String get transcriptFailedBody => _t(
    'The audio could not be transcribed. Try again.',
    '音声を文字起こしできませんでした。もう一度お試しください。',
  );
  static String get transcriptPrompt => _t(
    'Turn the audio into text with Whisper. It is saved separately from the video.',
    'Whisperで音声をテキストにします。動画とは別に保存されます。',
  );
  static String get transcriptAfterDownload =>
      _t('Available after the download finishes.', 'ダウンロードの完了後に利用できます。');
  static String get retryTranscription =>
      _t('Retry transcription', '文字起こしを再試行');
  static String get transcribeAudioAction => _t('Transcribe audio', '音声を文字起こし');

  // ── unavailable screen ───────────────────────────────────────────
  static String get unavailableTitle =>
      _t("This video isn't available", 'この動画は利用できません');
  static String get unavailableBody => _t(
    "I couldn't access the video from your link.\nYour existing downloads are safe.",
    'リンクから動画にアクセスできませんでした。\n既存のダウンロードはそのままです。',
  );
  static String get downloadsAreSafe =>
      _t('Your existing downloads are safe.', '既存のダウンロードはそのままです。');
  static String get unavailableChecksTitle =>
      _t('A few things to check', '確認してほしいこと');
  static String get unavailableCheckPrivate =>
      _t('The video may be private or removed.', '動画が非公開か、削除された可能性があります。');
  static String get unavailableCheckLink =>
      _t('The link may be incomplete.', 'リンクが不完全な可能性があります。');
  static String get unavailableCheckService => _t(
    'The source platform may be temporarily unavailable.',
    '取得元のサービスが一時的に利用できない可能性があります。',
  );
  static String get unavailableTryAgain => _t('Try again', 'もう一度試す');
  static String get unavailableEditLink => _t('Edit link', 'リンクを編集');
  static String get unavailableFoot => _t(
    'Only download content you have permission to save.',
    '保存する権限のあるコンテンツのみをダウンロードしてください。',
  );
  static String get videoUnavailableTitle =>
      _t('Video unavailable', '動画を利用できません');

  // ── player ───────────────────────────────────────────────────────
  static String get quality => _t('Quality', '画質');
  static String get niconico => _t('Online', 'オンライン');
  static String get downloadThisVideo =>
      _t('Download this video', 'この動画をダウンロード');
  static String get previewUnavailable =>
      _t('Preview is unavailable for this video', 'この動画はプレビューできません');
  static String get downloadForHd =>
      _t('Download it to watch in HD', 'ダウンロードするとHDで視聴できます');
  static String get copyVideoText => _t('Copy Video Text', '動画の説明をコピー');
  static String get descriptionCopied => _t('Description copied', '説明をコピーしました');
  static String get copyHashtag => _t('Copy Hashtag', 'ハッシュタグをコピー');
  static String get tagsCopied => _t('Tags copied', 'タグをコピーしました');
  static String get copyDownloadFolderPath =>
      _t('Copy Download Folder Path', '保存フォルダのパスをコピー');
  static String get downloadFolderPathCopied =>
      _t('Download folder path copied', '保存フォルダのパスをコピーしました');
  static String get internalStoragePath =>
      _t('Internal Storage/NicoVid', '内部ストレージ/NicoVid');

  // ── errors raised by the app itself ──────────────────────────────
  static String get fileNotFound => _t('File not found', 'ファイルが見つかりません');
  static String get fileMissing => _t('File is missing', 'ファイルがありません');
  static String get videoFileMissing =>
      _t('Video file is missing', '動画ファイルがありません');
  static String get onlyVideoToMp3 =>
      _t('Only video files can be converted to MP3', 'MP3に変換できるのは動画ファイルだけです');
  static String get galleryPermissionDenied =>
      _t('Gallery permission denied', 'ギャラリーの権限が拒否されました');
  static String get mp3GalleryUnsupported => _t(
    'MP3 files cannot be exported to the gallery on Android',
    'AndroidではMP3ファイルをギャラリーに書き出せません',
  );
  static String get transcriptGalleryUnsupported => _t(
    'Transcript files cannot be exported to the gallery',
    '文字起こしファイルをギャラリーに書き出せません',
  );
  static String get downloadFailed =>
      _t('The download failed.', 'ダウンロードに失敗しました。');
  static String get audioFileEmpty =>
      _t('The audio file is empty', '音声ファイルが空です');
  static String get noStreamForQuality =>
      _t('No stream is available for this quality', 'この画質ではストリームを取得できません');
  static String get downloadedFileEmpty =>
      _t('The downloaded file is empty', 'ダウンロードしたファイルが空です');
  static String get noSourceUrlForJob =>
      _t('No source URL for the backend job', 'バックエンドジョブの元のURLがありません');
  static String get noDownloadLinkReturned => _t(
    'The server did not return a download link',
    'サーバーからダウンロードリンクが返されませんでした',
  );
  static String get noThumbnailAvailable =>
      _t('No thumbnail is available for this video', 'この動画にはサムネイルがありません');
  static String get thumbnailEmpty => _t('The thumbnail is empty', 'サムネイルが空です');
  static String get serverEmptyResponse =>
      _t('The server returned an empty response', 'サーバーの応答が空でした');
  static String get serverEmptyTranscript =>
      _t('The server returned an empty transcript', 'サーバーが空の文字起こしを返しました');
  static String get connectionTimedOut =>
      _t('The connection timed out', '接続がタイムアウトしました');
  static String serverError(int? code) =>
      _t('Server error (${code ?? 'unknown'})', 'サーバーエラー (${code ?? '不明'})');
  static String get networkErrorDownloading =>
      _t('Network error while downloading', 'ダウンロード中に通信エラーが発生しました');
  static String get networkErrorNiconico => _t(
    'Network error while contacting Niconico',
    'Niconicoへの接続中に通信エラーが発生しました',
  );
  static String get couldNotFetchStream =>
      _t('Could not fetch the stream', 'ストリームを取得できませんでした');
  static String get processingFailed => _t('Processing failed', '処理に失敗しました');
  static String get serverJobTimedOut => _t(
    'The server job timed out after 30 minutes.',
    'サーバーのジョブが30分以内に終わりませんでした。',
  );
  static String get serverReportedFailure =>
      _t('The server reported a failure.', 'サーバーでエラーが発生しました。');
  static String serverRejectedRequest(String what, [String? details]) => _t(
    details == null || details.isEmpty
        ? 'The server rejected the $what request.'
        : 'The server rejected the $what request: $details',
    'サーバーが$whatリクエストを拒否しました。',
  );
  static String serverFailedToProcessVideo([String? details]) => _t(
    details == null || details.isEmpty
        ? 'The server failed to process the video.'
        : 'The server failed to process the video: $details',
    'サーバーで動画の処理に失敗しました。',
  );
  static String serverVideoDetailsUnreadable(int status) => _t(
    'The server returned video details we could not read (HTTP $status).',
    'サーバーから読み取れない動画情報が返されました（HTTP $status）。',
  );
  static String get videoDownloadRequest => _t('video download', '動画ダウンロード');
  static String get audioDownloadRequest => _t('audio download', '音声ダウンロード');
  static String get transcriptionRequest => _t('transcription', '文字起こし');
  static String get couldNotPollJob =>
      _t('Could not poll the job.', 'ジョブの進行状況を取得できませんでした。');
  static String get couldNotReadJobResult =>
      _t('Could not read the job result.', 'ジョブの結果を取得できませんでした。');
  static String get unknownValue => _t('unknown', '不明');
  static String get invalidLinkLooksNotNiconico => _t(
    'That link does not look like a Niconico video.',
    'このリンクはNiconicoの動画ではないようです。',
  );
  static String get noVideoDetailsAnswer => _t(
    'Niconico did not answer with video details. The network may be blocking '
        'the request — check the connection and try again.',
    'Niconicoから動画情報が返りませんでした。通信がリクエストをブロックしている可能性があります。接続を確認して再試行してください。',
  );
  static String get streamsDeliveryChanged => _t(
    'Niconico changed how streams are delivered (no domand media block). '
        'The video details are still shown.',
    'Niconicoの配信方法が変わりました（domandメディアブロックがありません）。動画情報は表示されています。',
  );
  static String get noStreamingTicket => _t(
    'Niconico did not issue a streaming ticket for this video '
        '(it may be unpublished or region-restricted).',
    'Niconicoがこの動画の配信チケットを発行しませんでした（非公開または地域制限の可能性があります）。',
  );
  static String get noPlayableRenditions => _t(
    'No playable renditions were published for this video.',
    'この動画には再生可能な配信がありません。',
  );
  static String noPlaylistAddress(int status) => _t(
    'The stream service sent no playlist address (HTTP $status).',
    'ストリームサービスからプレイリストURLが返されませんでした（HTTP $status）。',
  );
  static String get noRenditionsInPlaylist => _t(
    'The playlist was received but no playable renditions could be read from it.',
    'プレイリストは取得しましたが、再生可能な配信を読み取れませんでした。',
  );
  static String get connectionToNiconicoTimedOut => _t(
    'Connection to Niconico timed out. Check the network and try again.',
    'Niconicoへの接続がタイムアウトしました。通信環境を確認して再試行してください。',
  );
  static String get regionLockedHint => _t(
    ' The video CDN refused the request (HTTP 403) — the video is very likely '
        'region-locked for streaming outside Japan.',
    ' 動画のCDNがリクエストを拒否しました（HTTP 403）。日本国外では地域制限で配信できない可能性が高いです。',
  );
  static String invalidNiconicoUrl(String input) => _t(
    'Not a valid niconico URL or video id: $input',
    '有効なNiconicoのURLまたは動画IDではありません: $input',
  );
  static String privateOrMembersOnly(String id) => _t(
    'This video is private or members only: $id',
    'この動画は非公開またはメンバー限定です: $id',
  );
  static String blockedInThisRegion(String id) => _t(
    'This video is blocked in this region: $id',
    'この地域ではこの動画を視聴できません: $id',
  );
  static String videoNotFound(String id) =>
      _t('Video not found: $id', '動画が見つかりません: $id');
  static String get niconicoBlockedRequest => _t(
    'Niconico blocked the request for this video (HTTP 403). '
        'The video may be region-restricted or the network is blocked.',
    'Niconicoがこの動画のリクエストを拒否しました（HTTP 403）。'
        '地域制限の可能性があるか、通信がブロックされています。',
  );
  static String unexpectedResponse(int status, String id) => _t(
    'Unexpected response ($status) for video: $id',
    '想定外の応答 ($status): $id',
  );
  static String networkErrorLoadingInfo([String? message]) => _t(
    message == null || message.isEmpty
        ? 'Network error while loading video info.'
        : 'Network error while loading video info: $message',
    '動画情報の読み込み中に通信エラーが発生しました。',
  );
  static String httpErrorFromHost(int code, String host) =>
      _t('HTTP $code from $host.', '$host から HTTP $code が返されました。');

  // ── durations & sizes ────────────────────────────────────────────
  /// Compact duration used in lists and ETAs ("45s", "3m 20s").
  static String shortDuration(int seconds) {
    if (seconds < 60) {
      return isJapanese ? '$seconds秒' : '${seconds}s';
    }
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (isJapanese) {
      return s == 0 ? '$m分' : '$m分 $s秒';
    }
    return s == 0 ? '${m}m' : '${m}m ${s}s';
  }
}
