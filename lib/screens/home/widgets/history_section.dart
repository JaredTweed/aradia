// lib/screens/home/widgets/history_section.dart
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/utils/book_navigation.dart';
import 'package:aradia/resources/models/history_of_audiobook.dart';
import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:aradia/resources/services/local/cover_image_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ionicons/ionicons.dart';
import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';

import '../../../resources/designs/app_colors.dart';

class HistorySection extends StatefulWidget {
  const HistorySection({super.key});

  @override
  State<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<HistorySection> {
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryColor.withValues(alpha: 0.7),
            AppColors.primaryColor,
          ],
        ),
      ),
      child: const Icon(Icons.headphones, color: Colors.white70, size: 42),
    );
  }

  Widget _buildHistoryItem(
    HistoryOfAudiobookItem item,
    double totalTimeSeconds,
    double completedSecondsBeforeIndex,
  ) {
    final progress = (totalTimeSeconds > 0
            ? (item.position + (completedSecondsBeforeIndex * 1000)) /
                (totalTimeSeconds * 1000)
            : 0.0)
        .clamp(0.0, 1.0);

    return Container(
      width: 175,
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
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
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(
                  'Delete History',
                  style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                ),
                content: Text(
                  'Do you want to delete this audiobook from history?',
                  style: GoogleFonts.lato(),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.lato(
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
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: Text(
                                'Cannot Delete',
                                style: GoogleFonts.lato(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryColor,
                                ),
                              ),
                              content: Text(
                                "This audiobook is currently playing. Can't delete it from history.",
                                style: GoogleFonts.lato(),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text(
                                    'OK',
                                    style: GoogleFonts.lato(
                                      color: AppColors.primaryColor,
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
                      style: GoogleFonts.lato(
                        color: AppColors.primaryColor,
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
                      height: 175,
                      width: 175,
                      child: _historyCoverTile(item, 175),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      tooltip: 'Book details and chapters',
                      onPressed: () => openBookDetails(
                          context, item.audiobook, item.audiobookFiles),
                      icon: const Icon(Icons.more_horiz),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: Colors.black38,
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    right: 8,
                    child: Stack(
                      children: [
                        const IconTheme(
                          data: IconThemeData(color: Colors.black, size: 14),
                          child:
                              Icon(Ionicons.help_circle, color: Colors.black),
                        ),
                        IconTheme(
                          data: const IconThemeData(
                              color: Colors.white, size: 12),
                          child: _getOriginIcon(item.audiobook.origin),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.audiobook.title,
              style: GoogleFonts.lato(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Chapter ${item.index + 1}',
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryColor,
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
                    style: GoogleFonts.lato(
                      fontSize: 12,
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

  Widget _getOriginIcon(String? origin) {
    if (origin == 'librivox') {
      return const Icon(Ionicons.book, color: Colors.white, size: 15);
    } else if (origin == 'download') {
      return const Icon(Ionicons.cloud_download, color: Colors.white, size: 15);
    } else if (origin == 'local') {
      return const Icon(Ionicons.musical_notes, color: Colors.white, size: 15);
    } else {
      return const Icon(Ionicons.help_circle, color: Colors.white, size: 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<HistoryOfAudiobookItem>>(
      stream: historyOfAudiobook.historyStream,
      initialData: historyOfAudiobook.getHistory(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text('Recently Played',
                  style: Theme.of(context).textTheme.headlineSmall)),
          SizedBox(
              height:
                  175 + MediaQuery.textScalerOf(context).scale(16) * 4.5 + 24,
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
                  return _buildHistoryItem(item, total, completed);
                },
              )),
        ]);
      },
    );
  }
}
