import 'package:flutter/foundation.dart';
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
        final index = (audioHandler.playbackState.value.queueIndex ?? 0)
            .clamp(0, queue.length - 1);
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
        final chapterEnds = <int>[];
        var total = 0;
        for (final duration in durations) {
          total += duration.inMilliseconds;
          chapterEnds.add(total);
        }
        final before = index == 0 ? 0 : chapterEnds[index - 1];
        final elapsed = before +
            (data?.position.inMilliseconds ?? 0)
                .clamp(0, durations[index].inMilliseconds);
        final fraction = (elapsed / total).clamp(
          0.0,
          1.0,
        );
        final remaining = Duration(
          milliseconds: total - elapsed,
        );
        final colors = Theme.of(context).colorScheme;
        return Column(
          children: [
            Semantics(
              label: 'Book progress',
              value: '${(fraction * 100).round()}%',
              child: SizedBox(
                width: double.infinity,
                height: 5,
                child: CustomPaint(
                  painter: _ChapterProgressPainter(
                    chapterEnds: chapterEnds,
                    elapsed: elapsed,
                    activeColor: colors.primary,
                    trackColor: colors.surfaceContainerHighest,
                    textDirection: Directionality.of(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text('${(fraction * 100).round()}% of book'),
                  Text('${_time(remaining)} left'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChapterProgressPainter extends CustomPainter {
  const _ChapterProgressPainter({
    required this.chapterEnds,
    required this.elapsed,
    required this.activeColor,
    required this.trackColor,
    required this.textDirection,
  });

  final List<int> chapterEnds;
  final int elapsed;
  final Color activeColor;
  final Color trackColor;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (textDirection == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final pixelsPerMillisecond = size.width / chapterEnds.last;
    final progress = elapsed * pixelsPerMillisecond;
    final gap = (size.width / chapterEnds.length / 4).clamp(0.0, 3.0);
    final active = Paint()..color = activeColor;
    final track = Paint()..color = trackColor;
    final radius = Radius.circular(size.height / 2);
    var start = 0.0;
    for (var i = 0; i < chapterEnds.length; i++) {
      final end = chapterEnds[i] * pixelsPerMillisecond;
      final inset = gap.clamp(0.0, (end - start) / 2) / 2;
      final left = start + (i == 0 ? 0 : inset);
      final right = end - (i == chapterEnds.length - 1 ? 0 : inset);
      final rect = RRect.fromLTRBR(left, 0, right, size.height, radius);
      canvas.drawRRect(rect, progress >= right ? active : track);
      if (progress > left && progress < right) {
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(left, 0, progress, size.height));
        canvas.drawRRect(rect, active);
        canvas.restore();
      }
      start = end;
    }
  }

  @override
  bool shouldRepaint(_ChapterProgressPainter oldDelegate) =>
      elapsed != oldDelegate.elapsed ||
      activeColor != oldDelegate.activeColor ||
      trackColor != oldDelegate.trackColor ||
      textDirection != oldDelegate.textDirection ||
      !listEquals(chapterEnds, oldDelegate.chapterEnds);
}
