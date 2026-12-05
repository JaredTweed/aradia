import 'package:aradia/resources/services/my_audio_handler.dart';
import 'package:flutter/material.dart';

/// Whole-book progress, separate from the seekable current-chapter timeline.
class BookProgressWidget extends StatelessWidget {
  final MyAudioHandler audioHandler;
  const BookProgressWidget({super.key, required this.audioHandler});

  String _time(Duration value) =>
      '${value.inHours}:${(value.inMinutes % 60).toString().padLeft(2, '0')}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PositionData>(
      stream: audioHandler.getPositionStream(),
      builder: (context, snapshot) {
        final queue = audioHandler.queue.value;
        if (queue.isEmpty) return const SizedBox.shrink();
        final index = audioHandler.playbackState.value.queueIndex ?? 0;
        final data = snapshot.data;
        final durations = [
          for (var i = 0; i < queue.length; i++)
            i == index && data != null && data.duration > Duration.zero
                ? data.duration
                : queue[i].duration ?? Duration.zero,
        ];
        // Never present an inaccurate whole-book time when metadata is missing.
        if (durations.any((d) => d <= Duration.zero)) {
          return Text(
            'Chapter ${index + 1} of ${queue.length}',
            style: Theme.of(context).textTheme.bodySmall,
          );
        }
        final total = durations.fold(Duration.zero, (a, b) => a + b);
        final before =
            durations.take(index).fold(Duration.zero, (a, b) => a + b);
        final elapsed = before + (data?.position ?? Duration.zero);
        final fraction = (elapsed.inMilliseconds / total.inMilliseconds).clamp(
          0.0,
          1.0,
        );
        final remaining = Duration(
          milliseconds: (total.inMilliseconds - elapsed.inMilliseconds).clamp(
            0,
            total.inMilliseconds,
          ),
        );
        final colors = Theme.of(context).colorScheme;
        final segments = durations.length.clamp(1, 24);
        return Column(
          children: [
            Semantics(
              label: 'Book progress',
              value: '${(fraction * 100).round()} percent',
              child: ExcludeSemantics(
                child: Row(children: [
                  for (var i = 0; i < segments; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                            end: i == segments - 1 ? 0 : 3),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (fraction * segments - i).clamp(0.0, 1.0),
                            minHeight: 6,
                            color: colors.primary,
                            backgroundColor:
                                colors.primary.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${(fraction * 100).round()}% of book'),
                Text('${_time(remaining)} left'),
              ],
            ),
          ],
        );
      },
    );
  }
}
