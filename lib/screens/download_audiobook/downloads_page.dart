import 'dart:convert';
import 'dart:io';
import 'package:aradia/utils/app_logger.dart';
import 'package:aradia/widgets/low_and_high_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:ionicons/ionicons.dart';
import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/services/download/download_manager.dart';
import 'package:path_provider/path_provider.dart';

class DownloadsPage extends StatefulWidget {
  final bool embedded;
  const DownloadsPage({super.key, this.embedded = false});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  final DownloadManager _downloadManager = DownloadManager();
  // It's better to rely on Hive for state rather than local _isPaused flags in the page
  // final Map<String, bool> _isPausedMap = {};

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
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await _downloadManager.deleteDownloads(audiobookId);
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
    final content = ValueListenableBuilder(
      valueListenable: Hive.box('download_status_box').listenable(),
      builder: (context, Box<dynamic> box, _) {
        final allStatuses = box.values
            .whereType<Map<dynamic, dynamic>>() // Ensure we only get maps
            .where((status) => status['audiobookId'] != null)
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

        if (allStatuses.isEmpty) {
          return widget.embedded
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Ionicons.cloud_offline_outline,
                        size: 40,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No Downloads Yet',
                        style: GoogleFonts.lato(
                          fontSize: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Audiobooks you download will appear here.',
                        style: GoogleFonts.lato(
                          fontSize: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
        }

        if (widget.embedded) return _buildShelf(context, allStatuses);

        final activeDownloads = allStatuses
            .where(
              (status) =>
                  (status['isDownloading'] == true ||
                      status['isPaused'] == true) &&
                  status['isCompleted'] != true &&
                  status['error'] == null,
            )
            .toList();
        final erroredDownloads = allStatuses
            .where(
              (status) =>
                  status['error'] != null && status['isCompleted'] != true,
            )
            .toList();
        final completedDownloads = allStatuses
            .where(
              (status) =>
                  status['isCompleted'] == true && status['error'] == null,
            )
            .toList();

        return ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            if (activeDownloads.isNotEmpty) ...[
              _buildSectionHeader(
                'Active Downloads',
                activeDownloads.length,
                context,
                Ionicons.download_outline,
              ),
              ...activeDownloads.map((status) {
                final String audiobookId = status['audiobookId'] as String;
                return _buildDownloadItem(
                  context,
                  status,
                  onCancel: () => _downloadManager.cancelDownload(audiobookId),
                );
              }),
              const SizedBox(height: 16),
            ],
            if (erroredDownloads.isNotEmpty) ...[
              _buildSectionHeader(
                'Failed Downloads',
                erroredDownloads.length,
                context,
                Ionicons.warning_outline,
                headerColor: Colors.red.shade300,
              ),
              ...erroredDownloads.map(
                (status) => _buildDownloadItem(
                  context,
                  status,
                  onDelete: () => _handleItemDeletion(
                    context,
                    status['audiobookId'] as String,
                    status['audiobookTitle'] as String,
                  ),
                  onRetry: () async {
                    try {
                      await _downloadManager.retryDownload(
                        status['audiobookId'] as String,
                      );
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('$error')));
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (completedDownloads.isNotEmpty) ...[
              _buildSectionHeader(
                'Available offline',
                completedDownloads.length,
                context,
                Ionicons.checkmark_circle_outline,
              ),
              ...completedDownloads.map(
                (status) => _buildDownloadItem(
                  context,
                  status,
                  onDelete: () => _handleItemDeletion(
                    context,
                    status['audiobookId'] as String,
                    status['audiobookTitle'] as String,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );

    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Downloads',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          IconButton(
            icon: const Icon(Ionicons.folder_open_outline),
            onPressed: _openDownloadFolder,
            tooltip: 'Show Downloads Location',
          ),
        ],
        elevation: 0,
      ),
      body: content,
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
            TextButton(
                onPressed: () => context.push('/download'),
                child: const Text('See all')),
            IconButton(
                onPressed: _openDownloadFolder,
                icon: const Icon(Icons.folder_open_outlined),
                tooltip: 'Show downloads location'),
          ])),
      SizedBox(
          height: 270,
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
    final progress =
        ((status['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0);
    final downloaded = status['downloadedCount'] as int?;
    final total = status['totalCount'] as int?;
    final label = failed
        ? 'Download failed'
        : completed
            ? (downloaded != null && total != null
                ? '$downloaded of $total chapters offline'
                : 'Available offline')
            : paused
                ? 'Paused · ${(progress * 100).round()}%'
                : 'Downloading · ${(progress * 100).round()}%';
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
              if (!completed && !failed)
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
                        style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 16,
                            fontWeight: FontWeight.w500))),
                PopupMenuButton<String>(
                  tooltip: 'Download options',
                  onSelected: (action) async {
                    switch (action) {
                      case 'details':
                        await _openDownloadedAudiobook(context, id, title);
                      case 'delete':
                        await _handleItemDeletion(context, id, title);
                      case 'cancel':
                        await _downloadManager.cancelDownload(id);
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
                    if (!completed && !failed)
                      const PopupMenuItem(
                          value: 'cancel', child: Text('Cancel download')),
                    if (failed)
                      const PopupMenuItem(
                          value: 'retry', child: Text('Retry download')),
                    if (completed || failed)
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

  Widget _buildSectionHeader(
    String title,
    int count,
    BuildContext context,
    IconData icon, {
    Color? headerColor,
  }) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: headerColor ??
                (isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700),
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: GoogleFonts.lato(
              fontSize: 18,
              fontWeight: FontWeight.w600, // Bolder
              color: headerColor ??
                  (isDarkMode ? Colors.grey.shade300 : Colors.grey.shade800),
            ),
          ),
          const SizedBox(width: 8),
          if (count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: (headerColor ??
                        (isDarkMode
                            ? Colors.grey.shade700
                            : Colors.grey.shade300))
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color:
                      isDarkMode ? Colors.grey.shade200 : Colors.grey.shade800,
                ),
              ),
            ),
        ],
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
      this.context.push(
        '/audiobook-details',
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

  Widget _buildDownloadItem(
    BuildContext context,
    Map<dynamic, dynamic> status, {
    VoidCallback? onCancel,
    VoidCallback? onDelete,
    VoidCallback? onRetry,
  }) {
    final String audiobookId = status['audiobookId'] as String;
    final String audiobookTitle = status['audiobookTitle'] as String;
    final bool isDownloading = status['isDownloading'] == true &&
        status['isCompleted'] != true &&
        status['error'] == null &&
        status['isPaused'] != true;
    final bool isPaused = status['isPaused'] == true &&
        status['isCompleted'] != true &&
        status['error'] == null;
    final bool isCompleted =
        status['isCompleted'] == true && status['error'] == null;
    final String? errorMessage = status['error'] as String?;
    final bool hasError = errorMessage != null;
    final double progress = (status['progress'] as num?)?.toDouble() ?? 0.0;

    final String? downloadDateStr = status['downloadDate'] as String?;
    String formattedDate = '';
    if (downloadDateStr != null) {
      try {
        formattedDate = DateFormat(
          'MMM d, yyyy',
        ).format(DateTime.parse(downloadDateStr));
      } catch (_) {}
    }

    // Determine icon and color based on state
    IconData itemIcon;
    Color itemIconColor;
    Color progressColor = Theme.of(context).colorScheme.primary;

    if (isDownloading) {
      itemIcon = Ionicons.arrow_down_circle_outline;
      itemIconColor = Theme.of(context).colorScheme.primary;
    } else if (isPaused) {
      itemIcon = Ionicons.pause_circle_outline;
      itemIconColor = Colors.orange.shade600;
      progressColor = Colors.orange.shade600;
    } else if (isCompleted) {
      itemIcon = Ionicons.checkmark_done_circle_outline;
      itemIconColor = Colors.green.shade600;
    } else if (hasError) {
      itemIcon = Ionicons.alert_circle_outline;
      itemIconColor = Theme.of(context).colorScheme.error;
    } else {
      itemIcon = Ionicons.document_text_outline; // Default for unknown state
      itemIconColor = Theme.of(context).colorScheme.onSurfaceVariant;
    }

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ), // Reduced margin
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ), // Softer corners
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(
                // Using CircleAvatar for a cleaner look
                radius: 24,
                backgroundColor: itemIconColor.withValues(alpha: 0.15),
                child: Icon(itemIcon, color: itemIconColor, size: 26),
              ),
              title: Text(
                audiobookTitle,
                style: GoogleFonts.lato(
                  // Changed font for title
                  fontWeight: FontWeight.w600, // Slightly bolder
                  fontSize: 16,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: (isDownloading || isPaused)
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            // Clip progress bar for rounded corners
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: progressColor.withValues(
                                alpha: 0.2,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                progressColor,
                              ),
                              minHeight: 5, // Thicker progress bar
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            isPaused
                                ? 'Paused at ${(progress * 100).toInt()}%'
                                : '${(progress * 100).toInt()}%',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : hasError
                      ? Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            'Error: $errorMessage',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      : isCompleted
                          ? Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                '${status['downloadedCount'] == null ? 'Downloaded' : '${status['downloadedCount']}${status['totalCount'] == null ? '' : ' of ${status['totalCount']}'} chapters available offline'} · $formattedDate',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : null,
              onTap: isCompleted || (status['downloadedCount'] as int? ?? 0) > 0
                  ? () => _openDownloadedAudiobook(
                        context,
                        audiobookId,
                        audiobookTitle,
                      )
                  : null,
              trailing: _buildTrailingActions(
                context: context,
                isDownloading: isDownloading,
                isPaused: isPaused,
                isCompleted: isCompleted,
                hasError: hasError,
                onCancel: onCancel,
                onDelete: onDelete,
                onRetry: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrailingActions({
    required BuildContext context,
    required bool isDownloading,
    required bool isPaused,
    required bool isCompleted,
    required bool hasError,
    VoidCallback? onCancel,
    VoidCallback? onDelete,
    VoidCallback? onRetry,
  }) {
    List<Widget> actions = [];

    if ((isDownloading || isPaused) && onCancel != null) {
      actions.add(
        IconButton(
          icon: const Icon(Ionicons.close_circle_outline),
          tooltip: 'Cancel',
          onPressed: onCancel,
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }

    if ((isCompleted || hasError) && onDelete != null) {
      actions.add(
        IconButton(
          icon: const Icon(Ionicons.trash_outline),
          tooltip: 'Delete',
          onPressed: onDelete,
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (hasError && onRetry != null) {
      actions.add(
        IconButton(
          icon: const Icon(Ionicons.refresh_outline),
          tooltip: 'Retry',
          onPressed: onRetry,
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (actions.isEmpty) {
      return const SizedBox(width: 48); // Keep layout consistent
    }

    return Row(mainAxisSize: MainAxisSize.min, children: actions);
  }
}
