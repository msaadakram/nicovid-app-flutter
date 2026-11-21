import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../services/preferences_service.dart';

/// Japanese glyphs live in the platform CJK font (the brand font is
/// latin-only), so Japanese copy asks for the CJK fallback explicitly.
const TextStyle _japaneseFallback = TextStyle(
  fontFamilyFallback: ['Droid Sans Fallback'],
);

/// First-launch screen: asks for the interface language before anything
/// else. The answer is stored and the whole app switches to it.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({
    super.key,
    required this.preferences,
  });

  final PreferencesService preferences;

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  AppLanguage? _selected;

  Future<void> _continue() async {
    final language = _selected;
    if (language == null) return;
    await widget.preferences.setAppLanguage(language);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Wordmark(),
              const Spacer(),
              Container(
                width: 74,
                height: 74,
                decoration: const BoxDecoration(
                  color: AppColors.sage,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.language_rounded,
                  size: 34,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                AppStrings.chooseLanguageTitle,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  height: 1.12,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '言語を選択してください',
                style: _japaneseFallback.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: AppColors.textColorLight,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'You can change this later in Settings.\n'
                'この設定はあとから「設定」で変更できます。',
                style: _japaneseFallback.copyWith(
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 26),
              _LanguageCard(
                title: 'English',
                subtitle: AppStrings.continueInEnglish,
                selected: _selected == AppLanguage.english,
                onTap: () => setState(
                  () => _selected = AppLanguage.english,
                ),
              ),
              const SizedBox(height: 12),
              _LanguageCard(
                title: '日本語',
                subtitle: AppStrings.continueInJapanese,
                selected: _selected == AppLanguage.japanese,
                onTap: () => setState(
                  () => _selected = AppLanguage.japanese,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: InkWell(
                  onTap: _selected == null ? null : _continue,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selected == null
                          ? AppColors.sage
                          : AppColors.forest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _selected == null
                          ? 'Continue / 続ける'
                          : (_selected == AppLanguage.japanese
                              ? '続ける'
                              : 'Continue'),
                      style: _japaneseFallback.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.1,
                        color: _selected == null
                            ? AppColors.textMuted
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
         Text(
          AppStrings.appNamePrefix,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: AppColors.ink,
          ),
        ),
         Text(
          AppStrings.appNameSuffix,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: AppColors.forest,
          ),
        ),
        const Spacer(),
        Text(
          AppStrings.forNiconico,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.forest : AppColors.cardBorder,
            width: selected ? 1.8 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.forest.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? AppColors.lime : AppColors.sage,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.translate_rounded,
                size: 21,
                color: AppColors.forestDeep,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: _japaneseFallback.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: _japaneseFallback.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
