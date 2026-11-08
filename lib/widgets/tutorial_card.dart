import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';

class TutorialCard extends StatelessWidget {
  const TutorialCard({super.key, required this.onMore});

  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            AppStrings.easyToDownload,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textColor,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            AppStrings.easyToDownloadSubtitle,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _Step(
                  icon: Icons.ios_share_rounded,
                  label: AppStrings.step1Share,
                ),
              ),
              const Text(
                '›››',
                style: TextStyle(
                  fontSize: 22,
                  color: AppColors.pinkSoftBorder,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: _Step(
                  icon: Icons.link_rounded,
                  label: AppStrings.step2Copy,
                ),
              ),
              const Text(
                '›››',
                style: TextStyle(
                  fontSize: 22,
                  color: AppColors.pinkSoftBorder,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: _Step(
                  icon: Icons.download_rounded,
                  label: AppStrings.step3Open,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onMore,
              child: const Text(
                AppStrings.viewMoreTutorials,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.colorPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: Color(0xFFFCE4EC),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.colorPrimary, size: 20),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

Future<void> showTutorialDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              AppStrings.tutorialTitle,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textColor,
              ),
            ),
            const SizedBox(height: 16),
            const _TutorialStep(
              title: AppStrings.tutorialStep1Title,
              description: AppStrings.tutorialStep1Desc,
            ),
            const SizedBox(height: 12),
            const _TutorialStep(
              title: AppStrings.tutorialStep2Title,
              description: AppStrings.tutorialStep2Desc,
            ),
            const SizedBox(height: 12),
            const _TutorialStep(
              title: AppStrings.tutorialStep3Title,
              description: AppStrings.tutorialStep3Desc,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.colorPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  AppStrings.gotIt,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TutorialStep extends StatelessWidget {
  const _TutorialStep({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.colorPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          description,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
