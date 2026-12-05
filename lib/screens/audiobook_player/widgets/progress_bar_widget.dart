import 'package:aradia/resources/services/my_audio_handler.dart';
import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';

class ProgressBarWidget extends StatelessWidget {
  final MyAudioHandler audioHandler;
  const ProgressBarWidget({super.key, required this.audioHandler});

  String _clock(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    if (duration.inHours == 0) return '$minutes:$seconds';
    return '${duration.inHours}:${(minutes % 60).toString().padLeft(2, '0')}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PositionData>(
      stream: audioHandler.getPositionStream(),
      builder: (context, snapshot) {
        final positionData = snapshot.data;
        final totalDuration = positionData?.duration ?? Duration.zero;
        final position = Duration(
            milliseconds: (positionData?.position.inMilliseconds ?? 0)
                .clamp(0, totalDuration.inMilliseconds));
        final buffered = Duration(
            milliseconds: (positionData?.bufferedPosition.inMilliseconds ?? 0)
                .clamp(0, totalDuration.inMilliseconds));
        final remainingTime = totalDuration - position;
        final colors = Theme.of(context).colorScheme;
        return Column(
          children: [
            ProgressBar(
              progressBarColor: colors.primary,
              thumbColor: colors.primary,
              baseBarColor: colors.surfaceContainerHighest,
              bufferedBarColor: colors.primary.withValues(alpha: 0.3),
              timeLabelLocation: TimeLabelLocation.none,
              progress: position,
              buffered: buffered,
              total: totalDuration,
              onSeek: totalDuration > Duration.zero ? audioHandler.seek : null,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_clock(position)),
                Text('−${_clock(remainingTime)}',
                    semanticsLabel: '${_clock(remainingTime)} left in chapter'),
              ],
            ),
          ],
        );
      },
    );
  }
}
