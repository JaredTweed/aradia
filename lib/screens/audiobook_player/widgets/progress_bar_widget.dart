import 'package:aradia/utils/app_logger.dart';
import 'package:aradia/resources/services/my_audio_handler.dart';
import 'package:flutter/material.dart';

class ProgressBarWidget extends StatefulWidget {
  final MyAudioHandler audioHandler;
  const ProgressBarWidget({super.key, required this.audioHandler});

  @override
  State<ProgressBarWidget> createState() => _ProgressBarWidgetState();
}

class _ProgressBarWidgetState extends State<ProgressBarWidget> {
  late Stream<PositionData> _positions =
      widget.audioHandler.getPositionStream();
  double? _scrubPosition;
  int _seekGeneration = 0;

  @override
  void didUpdateWidget(ProgressBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioHandler != widget.audioHandler) {
      _positions = widget.audioHandler.getPositionStream();
      _scrubPosition = null;
      _seekGeneration++;
    }
  }

  String _clock(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    if (duration.inHours == 0) return '$minutes:$seconds';
    return '${duration.inHours}:${(minutes % 60).toString().padLeft(2, '0')}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return StreamBuilder<PositionData>(
      stream: _positions,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final total = data?.duration.inMilliseconds ?? 0;
        final value =
            (_scrubPosition ?? data?.position.inMilliseconds.toDouble() ?? 0.0)
                .clamp(0.0, total.toDouble());
        final position = Duration(milliseconds: value.round());
        final remaining = Duration(milliseconds: total) - position;

        return Column(
          children: [
            SliderTheme(
              data: theme.sliderTheme.copyWith(
                trackHeight: 5,
                thumbSize: const WidgetStatePropertyAll(Size(4, 24)),
                activeTrackColor: colors.primary,
                thumbColor: colors.primary,
                inactiveTrackColor: colors.surfaceContainerHighest,
                secondaryActiveTrackColor:
                    colors.primary.withValues(alpha: 0.3),
              ),
              child: Slider(
                value: value,
                max: total > 0 ? total.toDouble() : 1,
                secondaryTrackValue: data?.bufferedPosition.inMilliseconds
                    .clamp(0, total)
                    .toDouble(),
                semanticFormatterCallback: (value) =>
                    '${_clock(Duration(milliseconds: value.round()))} into chapter',
                onChanged: total <= 0
                    ? null
                    : (value) {
                        _seekGeneration++;
                        setState(() => _scrubPosition = value);
                      },
                onChangeEnd: total <= 0
                    ? null
                    : (value) async {
                        final generation = _seekGeneration;
                        try {
                          await widget.audioHandler
                              .seek(Duration(milliseconds: value.round()));
                        } catch (error) {
                          AppLogger.debug('Could not seek: $error');
                          if (context.mounted && generation == _seekGeneration) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Could not seek. Try again.')),
                            );
                          }
                        } finally {
                          if (context.mounted && generation == _seekGeneration) {
                            setState(() => _scrubPosition = null);
                          }
                        }
                      },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_clock(position)),
                Text('−${_clock(remaining)}',
                    semanticsLabel: '${_clock(remaining)} left in chapter'),
              ],
            ),
          ],
        );
      },
    );
  }
}
