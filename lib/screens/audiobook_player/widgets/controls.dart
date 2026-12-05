import 'package:aradia/resources/services/my_audio_handler.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

class Controls extends StatefulWidget {
  final MyAudioHandler audioHandler;
  final void Function(BuildContext) onTimerPressed;
  final VoidCallback onCancelTimer;
  final VoidCallback onToggleSkipSilence;
  final bool isTimerActive;
  final Duration? activeTimerDuration;
  final bool skipSilence;
  final VoidCallback onEqualizerPressed;
  final Widget equalizerIcon;

  const Controls({
    super.key,
    required this.audioHandler,
    required this.onTimerPressed,
    required this.isTimerActive,
    required this.activeTimerDuration,
    required this.onCancelTimer,
    required this.onToggleSkipSilence,
    required this.skipSilence,
    required this.onEqualizerPressed,
    required this.equalizerIcon,
  });

  @override
  State<Controls> createState() => _ControlsState();
}

class _ControlsState extends State<Controls> {
  late double _playbackSpeed;
  late double _volume;

  @override
  void initState() {
    super.initState();
    _playbackSpeed = widget.audioHandler.speed;
    _volume = widget.audioHandler.volume;
  }

  void _changePlaybackSpeed() {
    _playbackSpeed = widget.audioHandler.speed.clamp(0.5, 2.0);
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Adjust Playback Speed',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Slider(
                value: _playbackSpeed,
                min: 0.5,
                max: 2.0,
                divisions: 6,
                label: "${_playbackSpeed.toStringAsFixed(1)}x",
                onChanged: (value) {
                  setModalState(() {
                    _playbackSpeed = value;
                  });
                  setState(() {
                    widget.audioHandler.setSpeed(_playbackSpeed);
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _changeVolume() {
    _volume = widget.audioHandler.volume.clamp(0.0, 1.0);
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Adjust Volume',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Slider(
                value: _volume,
                min: 0.0,
                max: 1.0,
                divisions: 10,
                label: "${(_volume * 100).toInt()}%",
                onChanged: (value) {
                  setModalState(() {
                    _volume = value;
                  });
                  setState(() {
                    widget.audioHandler.setVolume(_volume);
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final transportStyle = IconButton.styleFrom(
      backgroundColor: colors.surfaceContainerHigh,
      foregroundColor: colors.onSurface,
    );
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton.filledTonal(
              style: transportStyle,
              tooltip: 'Rewind 10 seconds',
              onPressed: widget.audioHandler.rewind,
              padding: const EdgeInsets.all(18),
              iconSize: 36,
              icon: const Icon(Icons.replay_10),
            ),
            StreamBuilder<PlaybackState>(
              stream: widget.audioHandler.playbackState,
              builder: (context, snapshot) {
                final state = snapshot.data;
                final busy = state?.processingState ==
                        AudioProcessingState.loading ||
                    state?.processingState == AudioProcessingState.buffering;
                final playing = state?.playing ?? false;
                return SizedBox(
                  width: 88,
                  height: 88,
                  child: busy
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: CircularProgressIndicator(
                            color: colors.primary,
                          ),
                        )
                      : TweenAnimationBuilder<double>(
                          tween: Tween(end: playing ? 28.0 : 44.0),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 250),
                          curve: Curves.easeInOutCubicEmphasized,
                          builder: (context, radius, _) => IconButton.filled(
                            style: IconButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(radius))),
                            tooltip: playing ? 'Pause' : 'Play',
                            onPressed: playing
                                ? widget.audioHandler.pause
                                : widget.audioHandler.play,
                            iconSize: 52,
                            icon:
                                Icon(playing ? Icons.pause : Icons.play_arrow),
                          ),
                        ),
                );
              },
            ),
            IconButton.filledTonal(
              style: transportStyle,
              tooltip: 'Forward 30 seconds',
              onPressed: widget.audioHandler.fastForward,
              padding: const EdgeInsets.all(18),
              iconSize: 36,
              icon: const Icon(Icons.forward_30),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Material(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(40),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Wrap(
                alignment: WrapAlignment.spaceEvenly,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: widget.isTimerActive
                        ? 'Cancel sleep timer'
                        : 'Sleep timer',
                    onPressed: widget.isTimerActive
                        ? widget.onCancelTimer
                        : () => widget.onTimerPressed(context),
                    color: widget.isTimerActive
                        ? colors.primary
                        : colors.onSurfaceVariant,
                    icon: const Icon(Icons.bedtime_outlined),
                  ),
                  TextButton(
                    onPressed: _changePlaybackSpeed,
                    child: Text(
                      '${_playbackSpeed.toStringAsFixed(2).replaceAll(RegExp(r'0$'), '')}×',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Equalizer',
                    onPressed: widget.onEqualizerPressed,
                    icon: widget.equalizerIcon,
                  ),
                  IconButton(
                    tooltip: widget.skipSilence
                        ? 'Skip silence on'
                        : 'Skip silence off',
                    onPressed: widget.onToggleSkipSilence,
                    color: widget.skipSilence
                        ? colors.primary
                        : colors.onSurfaceVariant,
                    icon: Icon(
                      widget.skipSilence ? Icons.flash_on : Icons.flash_off,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Volume',
                    onPressed: _changeVolume,
                    icon: const Icon(Icons.volume_up_outlined),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.isTimerActive && widget.activeTimerDuration != null) ...[
          const SizedBox(height: 8),
          Text(
            'Sleep timer: ${widget.activeTimerDuration!.inMinutes}:${(widget.activeTimerDuration!.inSeconds % 60).toString().padLeft(2, '0')}',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
