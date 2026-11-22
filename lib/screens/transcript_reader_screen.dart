import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/download_item.dart';
import '../models/transcript.dart';

/// Full transcript viewer: timed cues, live search, TXT/SRT export.
class TranscriptReaderScreen extends StatefulWidget {
  const TranscriptReaderScreen({super.key, required this.item});

  final DownloadItem item;

  @override
  State<TranscriptReaderScreen> createState() => _TranscriptReaderScreenState();
}

class _TranscriptReaderScreenState extends State<TranscriptReaderScreen> {
  final TextEditingController _search = TextEditingController();
  List<TranscriptCue> _cues = const [];
  String _raw = '';
  bool _loading = true;
  String? _error;
  String _query = '';
  String _format = 'TXT';

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() => _query = _search.text.trim()));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final text = await File(widget.item.filePath).readAsString();
      final cues = _parseCues(text);
      if (!mounted) return;
      setState(() {
        _raw = text;
        _cues = cues;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppStrings.couldNotReadTranscript('$error');
      });
    }
  }

  List<TranscriptCue> _parseCues(String text) {
    final cues = <TranscriptCue>[];
    final timeline = RegExp(
      r'(\d{1,2}:\d{2}:\d{2})[,\.](\d{1,3})\s*-->\s*(\d{1,2}:\d{2}:\d{2})[,\.](\d{1,3})',
    );
    // Split the file into cue blocks on blank lines (SRT/VTT shape).
    for (final rawBlock in text.split(RegExp(r'\n\s*\n'))) {
      final block = rawBlock.trim();
      if (block.isEmpty) continue;
      final timelineMatch = timeline.firstMatch(block);
      if (timelineMatch == null) continue;
      final start = _toDuration(
        timelineMatch.group(1)!,
        timelineMatch.group(2)!,
      );
      final bodyStart = timelineMatch.end;
      final body = block
          .substring(bodyStart)
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty && !RegExp(r'^\d+$').hasMatch(line))
          .join(' ');
      if (body.isEmpty) continue;
      cues.add(TranscriptCue(start: start, text: body));
    }
    return cues;
  }

  static Duration _toDuration(String time, String millis) {
    final parts = time.split(':').map(int.tryParse).toList();
    final h = parts.length == 3 ? parts[0] ?? 0 : 0;
    final m = parts.length >= 2 ? parts[parts.length - 2] ?? 0 : 0;
    final s = parts.last ?? 0;
    final ms = int.tryParse(millis.padRight(3, '0').substring(0, 3)) ?? 0;
    return Duration(hours: h, minutes: m, seconds: s, milliseconds: ms);
  }

  List<TranscriptCue> get _visibleCues {
    if (_query.isEmpty) return _cues;
    final q = _query.toLowerCase();
    return _cues.where((cue) => cue.text.toLowerCase().contains(q)).toList();
  }

  String get _durationLabel {
    final seconds = widget.item.durationSeconds ?? 0;
    if (seconds <= 0) return AppStrings.typeTranscript;
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return AppStrings.durationLabel('$m:$s');
  }

  static String _mmss(Duration d) =>
      '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  String _exportText() {
    if (_cues.isEmpty) return _raw;
    if (_format == 'SRT') {
      final buffer = StringBuffer();
      for (var i = 0; i < _cues.length; i++) {
        final cue = _cues[i];
        final end = cue.start + const Duration(seconds: 2);
        buffer
          ..writeln(i + 1)
          ..writeln('${_srtTime(cue.start)} --> ${_srtTime(end)}')
          ..writeln(cue.text)
          ..writeln();
      }
      return buffer.toString();
    }
    return _cues.map((cue) => '[${_mmss(cue.start)}] ${cue.text}').join('\n');
  }

  static String _srtTime(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final ms = d.inMilliseconds.remainder(1000).toString().padLeft(3, '0');
    return '$h:$m:$s,$ms';
  }

  Future<void> _copyTranscript() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: _exportText()));
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppStrings.transcriptCopied)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppStrings.couldNotExport('$error'))),
        );
    }
  }

  Future<void> _shareExport() async {
    try {
      final content = _exportText();
      final extension = _format == 'SRT' ? 'srt' : 'txt';
      final safeName = widget.item.title
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final file = File('${Directory.systemTemp.path}/$safeName.$extension');
      await file.writeAsString(content, flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: widget.item.title),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppStrings.couldNotExport('$error'))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _buildError()
                  : _buildBody(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _loading || _error != null ? null : _exportBar(),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          ),
          Expanded(
            child: Text(
              AppStrings.typeTranscript,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
          ),
          IconButton(
            onPressed: _copyTranscript,
            tooltip: AppStrings.copyTranscript,
            icon: const Icon(Icons.content_copy_rounded, color: AppColors.ink),
          ),
          IconButton(
            onPressed: _shareExport,
            icon: const Icon(Icons.ios_share_rounded, color: AppColors.ink),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: AppColors.redDanger,
            ),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.redDanger,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final cues = _visibleCues;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.item.title,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.15,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$_durationLabel · ${AppStrings.aiGenerated}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textColorLight,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.greenSoftBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 18, color: AppColors.nicoGreen),
                SizedBox(width: 10),
                Text(
                  AppStrings.transcriptReady,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.nicoGreenDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 50,
            decoration: const BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.all(Radius.circular(999)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 16),
                const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _search,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                    decoration: InputDecoration(
                      hintText: AppStrings.transcriptSearchHint,
                      hintStyle: TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
                  IconButton(
                    onPressed: _search.clear,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
                const SizedBox(width: 4),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (cues.isEmpty && _raw.trim().isNotEmpty)
            _plainCard()
          else if (cues.isEmpty)
            Padding(
              padding: const EdgeInsets.all(18),
              child: Center(
                child: Text(
                  AppStrings.noMatchingLines,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else
            _cuesCard(cues),
          const SizedBox(height: 10),
          Center(
            child: Text(
              _cues.isEmpty
                  ? AppStrings.plainTextTranscript
                  : AppStrings.showingSegments(cues.length, _cues.length),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cuesCard(List<TranscriptCue> cues) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < cues.length; i++) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 38,
                    child: Text(
                      _mmss(cues[i].start),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      cues[i].text,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i != cues.length - 1)
              const Divider(height: 1, indent: 16, endIndent: 16),
          ],
        ],
      ),
    );
  }

  Widget _plainCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Text(
        _raw,
        style: const TextStyle(
          fontSize: 13.5,
          height: 1.6,
          fontWeight: FontWeight.w500,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _exportBar() {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.bg,
          border: const Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  AppStrings.exportFormat,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.1,
                    color: AppColors.ink,
                  ),
                ),
                const Spacer(),
                _FormatToggle(
                  label: 'TXT',
                  selected: _format == 'TXT',
                  onTap: () => setState(() => _format = 'TXT'),
                ),
                const SizedBox(width: 6),
                _FormatToggle(
                  label: 'SRT',
                  selected: _format == 'SRT',
                  onTap: () => setState(() => _format = 'SRT'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _shareExport,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.forest,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.download_rounded, size: 19, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      AppStrings.downloadTranscript,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.1,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.exportFormatHint,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatToggle extends StatelessWidget {
  const _FormatToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : AppColors.sage,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.forestDeep,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}
