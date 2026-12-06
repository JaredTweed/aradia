// lib/screens/home/widgets/history_section.dart
import 'package:aradia/resources/designs/themes.dart';
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/utils/book_navigation.dart';
import 'package:aradia/resources/models/history_of_audiobook.dart';
import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:aradia/resources/services/local/cover_image_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';

class HistorySection extends StatefulWidget {
  const HistorySection({super.key});

  @override
  State<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<HistorySection> {
  static const _coverSize = 175.0;
  static const _coverTitleGap = 12.0;
  static const _metadataGap = 4.0;
  static const _chapterPadding =
      EdgeInsets.symmetric(horizontal: 6, vertical: 2);
  static const _titleStyle = TextStyle(
    fontSize: 15,
    height: 4 / 3,
    fontWeight: FontWeight.w600,
  );
  static const _metadataStyle = TextStyle(fontSize: 12, height: 4 / 3);

  final HistoryOfAudiobook historyOfAudiobook = HistoryOfAudiobook();
  AudioHandlerProvider get audioHandlerProvider =>
      context.read<AudioHandlerProvider>();

  // Helper: seconds for a file whether it's a full file (length in seconds)
  // or a chapter slice (durationMs in milliseconds).
  double _secondsForFile(AudiobookFile f) {
    if (f.durationMs != null) return (f.durationMs! / 1000.0);
    return f.length ?? 0.0;
  }

  // This method is used to format the progress of the audiobook.
  // position = current track position in ms
  // total = total duration of the whole book in seconds
  // completedTime = total seconds from all tracks BEFORE the current index
  String formatProgress(int position, double total, double completedTime) {
    final totalTimeCompleted = position + completedTime * 1000;
    final duration = Duration(milliseconds: totalTimeCompleted.toInt());

    final totalMinutes = total / 60.0; // total seconds → minutes
    final completedMinutes = duration.inMinutes.toDouble();

    if (totalMinutes >= 1000) {
      final completedHours = completedMinutes / 60.0;
      final totalHours = totalMinutes / 60.0;
      return '${completedHours.toStringAsFixed(1)}h / ${totalHours.toStringAsFixed(1)}h';
    } else {
      return '${completedMinutes.toStringAsFixed(0)}m / ${totalMinutes.toStringAsFixed(0)}m';
    }
  }

  // Uses the centralized cover resolver/provider so History shows the same cover
  // precedence as the grid and the player.
  Widget _historyCoverTile(HistoryOfAudiobookItem item, double size) {
    return StreamBuilder<String>(
      stream: coverArtBus.stream,
      builder: (context, _) {
        return FutureBuilder<String?>(
          future: resolveCoverForHistory(item),
          builder: (context, snap) {
            final v = snap.data;
            if (v != null && v.isNotEmpty) {
              return Image(
                image: coverProvider(v),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, _, __) => _placeholderCover(size),
              );
            }
            return _placeholderCover(size);
          },
        );
      },
    );
  }

  Widget _placeholderCover(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Theme.of(context).colorScheme.primaryContainer,
      ),
      child: Icon(Icons.headphones,
          color: Theme.of(context).colorScheme.onPrimaryContainer, size: 42),
    );
  }

  Widget _buildHistoryItem(
    HistoryOfAudiobookItem item,
    double totalTimeSeconds,
    double completedSecondsBeforeIndex,
    int progressLines,
  ) {
    final progress = (totalTimeSeconds > 0
            ? (item.position + (completedSecondsBeforeIndex * 1000)) /
                (totalTimeSeconds * 1000)
            : 0.0)
        .clamp(0.0, 1.0);

    return Container(
      width: _coverSize,
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final handler = audioHandlerProvider.audioHandler;
          try {
            if (handler.getCurrentAudiobookId() != item.audiobook.id) {
              final hist = historyOfAudiobook
                  .getHistoryOfAudiobookItem(item.audiobook.id);
              await handler.initSongs(item.audiobookFiles, item.audiobook,
                  hist.index, hist.position);
            }
            await handler.play();
            if (mounted) context.read<WeSlideController>().show();
          } catch (_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'Unable to resume this audiobook. Please try again.')),
            );
          }
        },
        onLongPress: () {
          showDialog(
            useRootNavigator: false,
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(
                  'Delete History',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                content: Text(
                  'Do you want to delete this audiobook from history?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (audioHandlerProvider.audioHandler
                              .getCurrentAudiobookId() ==
                          item.audiobook.id) {
                        Navigator.of(context).pop();
                        showDialog(
                          useRootNavigator: false,
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: Text(
                                'Cannot Delete',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              content: Text(
                                "This audiobook is currently playing. Can't delete it from history.",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text(
                                    'OK',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                        return;
                      }

                      historyOfAudiobook
                          .removeAudiobookFromHistory(item.audiobook.id);
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      'Delete',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover + progress bar + origin badge
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: SizedBox(
                      height: _coverSize,
                      width: _coverSize,
                      child: _historyCoverTile(item, _coverSize),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      style: Themes.surfaceIconButton(
                        Theme.of(context).colorScheme,
                      ),
                      tooltip: 'Book details and chapters',
                      onPressed: () => openBookDetails(
                          context, item.audiobook, item.audiobookFiles),
                      icon: const Icon(Icons.more_horiz),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 12,
                    right: 12,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 24,
                    right: 12,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor:
                          Theme.of(context).colorScheme.surfaceContainerHigh,
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      child: Icon(_originIcon(item.audiobook.origin), size: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: _coverTitleGap),
            Text(
              item.audiobook.title,
              style: _titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: _metadataGap),
            Row(
              children: [
                Container(
                  padding: _chapterPadding,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Chapter ${item.index + 1}',
                    style: _metadataStyle.copyWith(
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formatProgress(
                      item.position,
                      totalTimeSeconds,
                      completedSecondsBeforeIndex,
                    ),
                    maxLines: progressLines,
                    overflow: TextOverflow.ellipsis,
                    style: _metadataStyle.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _originIcon(String? origin) => switch (origin) {
        'librivox' => Icons.menu_book_outlined,
        'download' => Icons.download_done,
        'local' => Icons.audio_file_outlined,
        _ => Icons.headphones_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<HistoryOfAudiobookItem>>(
      stream: historyOfAudiobook.historyStream,
      initialData: historyOfAudiobook.getHistory(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const SizedBox.shrink();
        final scaler = MediaQuery.textScalerOf(context);
        final titleHeight =
            scaler.scale(_titleStyle.fontSize!) * _titleStyle.height!;
        final metadataHeight =
            scaler.scale(_metadataStyle.fontSize!) * _metadataStyle.height!;
        final progressLines = metadataHeight > 16 ? 2 : 1;
        final shelfHeight = _coverSize +
            _coverTitleGap +
            titleHeight.ceil() +
            _metadataGap +
            (metadataHeight * progressLines).ceil() +
            _chapterPadding.vertical +
            4;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text('Recently Played',
                  style: Theme.of(context).textTheme.headlineSmall)),
          SizedBox(
              height: shelfHeight,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final total = item.audiobookFiles
                      .fold(0.0, (sum, f) => sum + _secondsForFile(f));
                  final completed = item.audiobookFiles
                      .take(item.index)
                      .fold(0.0, (sum, f) => sum + _secondsForFile(f));
                  return _buildHistoryItem(
                      item, total, completed, progressLines);
                },
              )),
        ]);
      },
    );
  }
}
