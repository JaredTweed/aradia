import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:aradia/utils/app_logger.dart';
import 'package:aradia/widgets/low_and_high_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/services/download/download_manager.dart';
import 'package:path_provider/path_provider.dart';

class DownloadsShelf extends StatefulWidget {
  const DownloadsShelf({super.key});

  @override
  State<DownloadsShelf> createState() => _DownloadsShelfState();
}

class _DownloadsShelfState extends State<DownloadsShelf> {
  final DownloadManager _downloadManager = DownloadManager();

  Future<void> _openDownloadFolder() async {
    try {
      // Consistently use the directory our DownloadManager saves to
      final directory = await getExternalStorageDirectory();
      final downloadsPath = '${directory?.path}/downloads';
      final downloadsDir = Directory(downloadsPath);

      if (!await downloadsDir.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Downloads folder does not exist yet.'),
            ),
          );
        }
        return;
      }

      AppLogger.debug('Attempting to open downloads folder: $downloadsPath');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Downloads folder: $downloadsPath (Manual navigation may be required)',
            ),
          ),
        );
      }
    } catch (e) {
      AppLogger.debug("Error opening download folder: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open download folder: $e')),
        );
      }
    }
  }

  Future<void> _handleItemDeletion(
    BuildContext context,
    String audiobookId,
    String title,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove downloads for "$title"?'),
        content: const Text(
          'This removes the offline chapters and keeps your listening progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      final handler = this.context.read<AudioHandlerProvider>().audioHandler;
      final removedPaths = await _downloadManager.deleteDownloads(audiobookId);
      try {
        await handler.downloadedChaptersDeleted(audiobookId, removedPaths);
      } catch (error) {
        AppLogger.debug(
            'Could not refresh playback after removing offline chapters: $error');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(content: Text('Offline chapters removed.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text('Could not remove downloads: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Hive.box('download_status_box').listenable(),
      builder: (context, Box<dynamic> box, _) {
        final allStatuses = box.values
            .whereType<Map<dynamic, dynamic>>() // Ensure we only get maps
            .where((status) => status['audiobookId'] is String)
            .toList();

        // Sort by a timestamp if available, otherwise by title
        allStatuses.sort((a, b) {
          final DateTime? dateA = a['downloadDate'] != null
              ? DateTime.tryParse(a['downloadDate'])
              : null;
          final DateTime? dateB = b['downloadDate'] != null
              ? DateTime.tryParse(b['downloadDate'])
              : null;
          if (dateA != null && dateB != null) return dateB.compareTo(dateA);
          if (dateA != null) return -1;
          if (dateB != null) return 1;
          return (a['audiobookTitle'] as String? ?? "").compareTo(
            b['audiobookTitle'] as String? ?? "",
          );
        });

        if (allStatuses.isEmpty) return const SizedBox.shrink();
        return _buildShelf(context, allStatuses);
      },
    );
  }

  Widget _buildShelf(
      BuildContext context, List<Map<dynamic, dynamic>> statuses) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
          child: Row(children: [
            Text('Downloads', style: Theme.of(context).textTheme.headlineSmall),
            const Spacer(),
            IconButton(
                onPressed: _openDownloadFolder,
                icon: const Icon(Icons.folder_open_outlined),
                tooltip: 'Show downloads location'),
          ])),
      SizedBox(
          height: 270 +
              (MediaQuery.textScalerOf(context).scale(16) - 16)
                      .clamp(0.0, 48.0) *
                  3,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: statuses.length,
            itemBuilder: (context, index) =>
                _buildShelfItem(context, statuses[index]),
          )),
    ]);
  }

  Widget _buildShelfItem(BuildContext context, Map<dynamic, dynamic> status) {
    final id = status['audiobookId'] as String;
    final title = status['audiobookTitle'] as String? ?? 'Audiobook';
    final completed = status['isCompleted'] == true;
    final failed = status['error'] != null;
    final paused = status['isPaused'] == true;
    final active =
        !completed && !failed && (paused || status['isDownloading'] == true);
    final progress =
        ((status['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0);
    final downloaded = status['downloadedCount'] as int?;
    final total = status['totalCount'] as int?;
    final label = failed
        ? (downloaded != null && downloaded > 0
            ? 'Interrupted · $downloaded offline'
            : 'Download interrupted')
        : completed
            ? (downloaded != null && total != null
                ? '$downloaded of $total chapters offline'
                : 'Available offline')
            : paused
                ? 'Paused · ${(progress * 100).round()}%'
                : active
                    ? 'Downloading · ${(progress * 100).round()}%'
                    : 'Download pending';
    return SizedBox(
      width: 180,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openDownloadedAudiobook(context, id, title),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
                child: Stack(fit: StackFit.expand, children: [
              LowAndHighImage(
                  lowQImage:
                      'https://archive.org/services/img/${Uri.encodeComponent(id)}',
                  highQImage: null,
                  width: 180,
                  height: 180),
              if (active)
                Align(
                    alignment: Alignment.bottomCenter,
                    child: LinearProgressIndicator(value: progress)),
            ])),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 0, 0),
              child: Row(children: [
                Expanded(
                    child: Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontSize: 16))),
                PopupMenuButton<String>(
                  tooltip: 'Download options',
                  onSelected: (action) async {
                    switch (action) {
                      case 'details':
                        await _openDownloadedAudiobook(context, id, title);
                      case 'delete':
                        await _handleItemDeletion(context, id, title);
                      case 'cancel':
                        try {
                          await _downloadManager.cancelDownload(id);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Could not cancel the download. Try again.')),
                            );
                          }
                        }
                      case 'error':
                        await showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            scrollable: true,
                            title: const Text('Download interrupted'),
                            content: Text(status['error'].toString()),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Close')),
                            ],
                          ),
                        );
                      case 'retry':
                        try {
                          await _downloadManager.retryDownload(id);
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$error')));
                          }
                        }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                        value: 'details',
                        child: Text('Book details and chapters')),
                    if (active)
                      const PopupMenuItem(
                          value: 'cancel', child: Text('Cancel download')),
                    if (failed)
                      const PopupMenuItem(
                          value: 'retry', child: Text('Retry download')),
                    if (failed)
                      const PopupMenuItem(
                          value: 'error', child: Text('View download error')),
                    if (!active)
                      const PopupMenuItem(
                          value: 'delete', child: Text('Delete downloads')),
                  ],
                ),
              ]),
            ),
            Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Text(label,
                    maxLines: 2,
                    style: TextStyle(
                        fontSize: 12,
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant))),
          ]),
        ),
      ),
    );
  }

  Future<void> _openDownloadedAudiobook(
    BuildContext context,
    String audiobookId,
    String audiobookTitle,
  ) async {
    try {
      final appDir = await getExternalStorageDirectory();
      final metadataFile = File(
        '${appDir?.path}/downloads/$audiobookId/audiobook.txt',
      );

      late final Audiobook audiobook;

      if (await metadataFile.exists()) {
        final content = await metadataFile.readAsString();
        audiobook = Audiobook.fromMap(
          jsonDecode(content) as Map<String, dynamic>,
        );
      } else {
        AppLogger.debug(
          'Warning: Metadata file not found for $audiobookId. Playing with minimal data.',
        );
        audiobook = Audiobook.fromMap({
          'id': audiobookId,
          'title': audiobookTitle,
          'origin': 'download',
        });
      }

      AppLogger.debug('Playing downloaded audiobook: ${audiobook.title}');
      if (!mounted) return;
      this.context.pushNamed(
        'audiobook-details',
        extra: {'audiobook': audiobook, 'isDownload': true, 'isLocal': false},
      );
    } catch (e) {
      AppLogger.debug('Error preparing to play audiobook $audiobookId: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        this.context,
      ).showSnackBar(SnackBar(content: Text('Error playing: ${e.toString()}')));
    }
  }
}
