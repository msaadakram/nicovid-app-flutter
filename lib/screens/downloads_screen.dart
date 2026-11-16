import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/download_item.dart';
import '../services/download_service.dart';
import '../services/preferences_service.dart';
import '../widgets/download_item_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/file_options_sheet.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({
    super.key,
    required this.preferences,
    required this.downloadService,
  });

  final PreferencesService preferences;
  final DownloadService downloadService;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  int _tab = 0;
  Timer? _timer;
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<DownloadItem> get _items {
    final all = List<DownloadItem>.from(widget.downloadService.history);
    final filtered = switch (_tab) {
      1 => all.where((item) => item.type == MediaType.video).toList(),
      2 => all.where((item) => item.type == MediaType.image).toList(),
      3 => all.where((item) => item.type == MediaType.audio).toList(),
      4 => all.where((item) => item.type == MediaType.subtitle).toList(),
      _ => all,
    };
    filtered.sort((a, b) => _newestFirst
        ? b.createdAt.compareTo(a.createdAt)
        : a.createdAt.compareTo(b.createdAt));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _buildToolbar(),
          _buildTabs(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(
              children: [
                Text(
                  '${items.length} files',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textColorLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => setState(() => _newestFirst = !_newestFirst),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.swap_vert_rounded,
                            size: 15, color: AppColors.textColorLight),
                        const SizedBox(width: 4),
                        Text(
                          AppStrings.sortBy,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textColorLight,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return DownloadItemCard(
                        item: item,
                        onTap: () => _openOptions(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      AppStrings.appNamePrefix,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.textColor,
                      ),
                    ),
                    const Text(
                      AppStrings.appNameSuffix,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.colorPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  AppStrings.downloadedMediaSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textColorLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    const labels = [
      AppStrings.tabAll,
      AppStrings.tabVideo,
      AppStrings.tabPhoto,
      AppStrings.tabMusic,
      AppStrings.tabText,
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: AppColors.surfaceTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            for (var index = 0; index < labels.length; index++) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _tab = index),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _tab == index ? AppColors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _tab == index
                            ? AppColors.cardBorder
                            : Colors.transparent,
                      ),
                      boxShadow: _tab == index ? AppColors.chipShadow : null,
                    ),
                    child: Text(
                      labels[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            _tab == index ? FontWeight.w800 : FontWeight.w600,
                        color: _tab == index
                            ? AppColors.colorPrimaryDark
                            : AppColors.textColorLight,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                ),
              ),
              if (index != labels.length - 1) const SizedBox(width: 2),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const EmptyState(
      icon: Icons.download_rounded,
      title: AppStrings.noDownloadsYet,
      message: AppStrings.noDownloadsMessage,
      accent: AppColors.colorPrimary,
      softAccent: AppColors.colorPrimarySoft,
    );
  }

  Future<void> _openOptions(DownloadItem item) async {
    final action = await showFileOptionsSheet(context, item: item);
    if (action == null || !mounted) return;
    switch (action) {
      case FileAction.play:
        await OpenFilex.open(item.filePath);
      case FileAction.share:
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(item.filePath)],
            text: item.title,
          ),
        );
      case FileAction.rename:
        final newName = await _promptRename(item);
        if (newName != null && newName.isNotEmpty) {
          await widget.downloadService.renameFile(item, newName);
          setState(() {});
        }
      case FileAction.delete:
        final confirmed = await _confirmDelete();
        if (confirmed) {
          await widget.downloadService.deleteFile(item);
          setState(() {});
        }
      case FileAction.saveToGallery:
        try {
          final path = await widget.downloadService.saveToGallery(item);
          _toast('Saved to gallery: $path');
        } catch (error) {
          _toast('Could not save to gallery: $error');
        }
      case FileAction.extractAudio:
        try {
          await widget.downloadService.extractAudio(item);
          _toast('MP3 created');
          setState(() {});
        } catch (error) {
          _toast('Audio extraction failed: $error');
        }
      case FileAction.viewLocation:
        _toast(item.filePath);
      case FileAction.setRingtone:
        _toast('Set as ringtone is not available for this file');
    }
  }

  Future<String?> _promptRename(DownloadItem item) async {
    final controller = TextEditingController(text: item.title);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          AppStrings.rename,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: AppStrings.renameFileHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          AppStrings.deleteMediaTitle,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text(AppStrings.deleteMediaMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              AppStrings.delete,
              style: TextStyle(color: AppColors.redDanger),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

String formatFileSize(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  var size = bytes.toDouble();
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}

bool fileExists(String path) {
  try {
    return File(path).existsSync();
  } catch (_) {
    return false;
  }
}
