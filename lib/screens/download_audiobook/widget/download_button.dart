import 'dart:async';
import 'package:aradia/resources/archive_api.dart';
import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'dart:io';

import 'package:aradia/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'chapter_selection_dialog.dart';
import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/resources/services/download/download_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:aradia/resources/services/download/chapter_downloads.dart';

class DownloadButton extends StatefulWidget {
  final Audiobook audiobook;
  final List<AudiobookFile> audiobookFiles;
  final VoidCallback? onChanged;

  const DownloadButton({
    super.key,
    required this.audiobook,
    required this.audiobookFiles,
    this.onChanged,
  });

  @override
  State<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<DownloadButton> {
  final DownloadManager _downloadManager = DownloadManager();
  double _progress = 0;
  bool _isDownloading = false;
  bool _isDownloaded = false;
  bool _isManaging = false;
  StreamSubscription<BoxEvent>? _statusSubscription;

  @override
  void initState() {
    super.initState();
    _loadInitialState();
    _statusSubscription = Hive.box('download_status_box')
        .watch(key: 'status_${widget.audiobook.id}')
        .listen((_) {
      if (mounted) setState(_loadInitialState);
    });
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    super.dispose();
  }

  void _loadInitialState() {
    _progress = _downloadManager.getProgress(widget.audiobook.id);
    _isDownloading = _downloadManager.isDownloading(widget.audiobook.id);
    _isDownloaded = _downloadManager.isDownloaded(widget.audiobook.id);
  }

  Future<void> _openChapterManager() async {
    if (_isManaging) return;
    _isManaging = true;
    try {
      await _chooseChapters();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
        ),
      );
      widget.onChanged?.call();
    } finally {
      _isManaging = false;
    }
  }

  Future<void> _chooseChapters() async {
    if (_isDownloading || widget.audiobookFiles.isEmpty) return;
    final audioHandler = context.read<AudioHandlerProvider>().audioHandler;
    final base = await getExternalStorageDirectory();
    if (base == null) throw StateError('Download storage is unavailable.');
    final directory =
        Directory('${base.path}/downloads/${widget.audiobook.id}');
    final saved = await ChapterDownloads.completed(directory);
    final urls = saved.map((e) => e['url']).toSet();
    var entries = [
      for (var i = 0; i < widget.audiobookFiles.length; i++)
        ChapterDownloads.entry(widget.audiobookFiles[i], i)
    ];
    final catalogue = File('${directory.path}/catalogue.json');
    if (widget.audiobook.origin == 'download') {
      if (await catalogue.exists()) {
        entries = (jsonDecode(await catalogue.readAsString()) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } else {
        final result =
            await ArchiveApi().getAudiobookFiles(widget.audiobook.id);
        entries = result.fold(
            (_) => saved,
            (files) => [
                  for (var i = 0; i < files.length; i++)
                    ChapterDownloads.entry(files[i], i)
                ]);
      }
    }
    final fullCatalogue = entries.isNotEmpty &&
        (widget.audiobook.origin != 'download' ||
            await catalogue.exists() ||
            entries.length > saved.length ||
            !identical(entries, saved));
    if (fullCatalogue) {
      await directory.create(recursive: true);
      await catalogue.writeAsString(jsonEncode(entries));
    }
    // Recognize completed downloads made before the chapter manifest existed.
    if (_isDownloaded && saved.isEmpty) {
      for (final entry in entries) {
        if (await File('${directory.path}/${entry['filename']}').exists()) {
          await ChapterDownloads.record(directory, entry);
          urls.add(entry['url']);
        }
      }
    }
    final downloaded = <int>{
      for (var i = 0; i < entries.length; i++)
        if (urls.contains(entries[i]['url'])) i
    };
    if (!mounted) return;
    final selected = await showDialog<Set<int>>(
      useRootNavigator: false,
      context: context,
      builder: (context) => ChapterSelectionDialog(
        chapters: entries,
        downloaded: downloaded,
      ),
    );
    if (selected == null || !mounted) return;
    final additions = selected.difference(downloaded).toList()..sort();
    final removals = downloaded.difference(selected).toList()..sort();
    if (_downloadManager.isDownloading(widget.audiobook.id)) {
      throw StateError(
          'Wait for this book’s download to finish before changing its chapters.');
    }
    try {
      for (final index in removals) {
        final url = entries[index]['url'] as String;
        final current = await ChapterDownloads.completed(directory);
        final savedEntry =
            current.where((entry) => entry['url'] == url).firstOrNull;
        await ChapterDownloads.delete(directory, url);
        if (savedEntry != null) {
          try {
            await audioHandler.downloadedChapterDeleted(widget.audiobook.id,
                '${directory.path}/${savedEntry['filename']}');
          } catch (e) {
            AppLogger.debug(
                'Could not refresh playback after chapter deletion: $e');
          }
        }
      }
    } finally {
      if (removals.isNotEmpty) {
        final remaining = await ChapterDownloads.completed(directory);
        final key = 'status_${widget.audiobook.id}';
        if (remaining.isEmpty) {
          await _downloadManager.downloadStatusBox.delete(key);
        } else {
          final status = Map<String, dynamic>.from(
              _downloadManager.downloadStatusBox.get(key) ?? {});
          status.addAll({
            'audiobookId': widget.audiobook.id,
            'audiobookTitle': widget.audiobook.title,
            'downloadedCount': remaining.length,
            if (fullCatalogue) 'totalCount': entries.length,
            'isCompleted': true,
            'isDownloading': false,
            'progress': 1.0,
          });
          status.remove('error');
          await _downloadManager.downloadStatusBox.put(key, status);
        }
      }
    }
    if (additions.isNotEmpty && mounted) {
      await _startDownload([for (final index in additions) entries[index]]);
    }
    if (mounted) widget.onChanged?.call();
  }

  Future<void> _startDownload(List<Map<String, dynamic>> files) async {
    if (!mounted || _isDownloading || widget.audiobookFiles.isEmpty) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      // we will save audiobook and files in the
      final appDir = await getExternalStorageDirectory();
      if (appDir == null) throw StateError('Download storage is unavailable.');

      // Create parent downloads directory if it doesn't exist
      final downloadsDir = Directory('${appDir.path}/downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final downloadDir =
          Directory('${appDir.path}/downloads/${widget.audiobook.id}');
      if (!await downloadDir.exists()) {
        await downloadDir.create();
      }
      // Now create a file name audiobook.txt and save the audiobook details
      final audiobookFile = File('${downloadDir.path}/audiobook.txt');
      // Create a modified copy of the audiobook with origin set to 'download'
      final modifiedAudiobook =
          Map<String, dynamic>.from(widget.audiobook.toMap())
            ..['origin'] = 'download';
      await audiobookFile.writeAsString(jsonEncode(modifiedAudiobook));

      // Now create a file name files.txt and save the audiobook files
      final filesFile = File('${downloadDir.path}/files.txt');
      await filesFile.writeAsString(
        jsonEncode(files),
      );

      await _downloadManager.downloadAudiobook(
        widget.audiobook.id,
        widget.audiobook.title,
        files,
        (progress) {
          if (mounted) {
            setState(() => _progress = progress);
          }
        },
        (completed) {
          if (!mounted) return;

          setState(() {
            _isDownloading = false;
            _isDownloaded = completed;
          });

          if (!completed) {
            final error = _downloadManager.getError(widget.audiobook.id);
            if (error != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(error)));
            }
          }
          if (completed) {
            widget.onChanged?.call();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    '${files.length} chapters available offline: ${widget.audiobook.title}'),
              ),
            );
          }
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isDownloading = false;
      });

      AppLogger.debug(e.toString());

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download error: $e'),
        ),
      );
    }
  }

  Future<void> _showDownloadProgress() async {
    final id = widget.audiobook.id;
    final box = _downloadManager.downloadStatusBox;
    final confirmed = await showDialog<bool>(
      useRootNavigator: false,
      context: context,
      builder: (context) => ValueListenableBuilder(
        valueListenable: box.listenable(keys: ['status_$id']),
        builder: (context, Box<dynamic> _, child) {
          final active = _downloadManager.isDownloading(id);
          final error = _downloadManager.getError(id);
          final progress = _downloadManager.getProgress(id).clamp(0.0, 1.0);
          return AlertDialog(
            scrollable: true,
            title: Text(active ? 'Downloading chapters' : 'Chapter downloads'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              if (active) ...[
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 12),
                Text('${(progress * 100).round()}%'),
                const SizedBox(height: 8),
                const Text('Canceling keeps the chapters already downloaded.'),
              ] else
                Text(error ?? 'Download complete.'),
            ]),
            actions: [
              if (active)
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Cancel download'),
                ),
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _downloadManager.cancelDownload(id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not cancel the download. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress.clamp(0.0, 1.0);
    return FilledButton.tonalIcon(
      onPressed: _isDownloading ? _showDownloadProgress : _openChapterManager,
      icon: _isDownloading
          ? SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(value: progress, strokeWidth: 2))
          : Icon(_isDownloaded ? Icons.download_done : Icons.download_outlined),
      label: Text(_isDownloading
          ? 'Downloading ${(progress * 100).round()}%'
          : _isDownloaded
              ? 'Manage offline chapters'
              : 'Download chapters'),
    );
  }
}
