import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/download_item.dart';

enum FileAction {
  play,
  share,
  rename,
  delete,
  saveToGallery,
  extractAudio,
  viewLocation,
  setRingtone,
  transcribe,
}

Future<FileAction?> showFileOptionsSheet(
  BuildContext context, {
  required DownloadItem item,
}) {
  final isVideo = item.type == MediaType.video;
  final isAudio = item.type == MediaType.audio;
  final isImage = item.type == MediaType.image;
  final isText = item.type == MediaType.subtitle;
  return showModalBottomSheet<FileAction>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 4),
            _OptionRow(
              icon: Icons.open_in_new_rounded,
              title: isText ? AppStrings.openText : AppStrings.open,
              onTap: () => Navigator.pop(context, FileAction.play),
            ),
            if (isAudio)
              _OptionRow(
                icon: Icons.notifications_active_rounded,
                title: AppStrings.setAsRingtone,
                onTap: () => Navigator.pop(context, FileAction.setRingtone),
              ),
            _OptionRow(
              icon: Icons.share_rounded,
              title: AppStrings.share,
              onTap: () => Navigator.pop(context, FileAction.share),
            ),
            _OptionRow(
              icon: Icons.folder_rounded,
              title: AppStrings.optionViewFileLocation,
              onTap: () => Navigator.pop(context, FileAction.viewLocation),
            ),
            if (isVideo || isImage)
              _OptionRow(
                icon: Icons.download_rounded,
                title: AppStrings.saveToGallery,
                onTap: () => Navigator.pop(context, FileAction.saveToGallery),
              ),
            if (isVideo)
              _OptionRow(
                icon: Icons.graphic_eq_rounded,
                title: AppStrings.extractAudio,
                onTap: () => Navigator.pop(context, FileAction.extractAudio),
              ),
            if (isVideo || isAudio)
              _OptionRow(
                icon: Icons.article_rounded,
                title: AppStrings.generateTranscript,
                onTap: () => Navigator.pop(context, FileAction.transcribe),
              ),
            _OptionRow(
              icon: Icons.drive_file_rename_outline_rounded,
              title: AppStrings.rename,
              onTap: () => Navigator.pop(context, FileAction.rename),
            ),
            _OptionRow(
              icon: Icons.delete_outline_rounded,
              title: AppStrings.delete,
              destructive: true,
              onTap: () => Navigator.pop(context, FileAction.delete),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.redDanger : AppColors.textColor;
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
