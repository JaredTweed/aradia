import 'package:aradia/resources/designs/themes.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';
import 'dart:async';
import 'package:aradia/widgets/low_and_high_image.dart';

import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/utils/book_navigation.dart';
import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:aradia/resources/services/my_audio_handler.dart';
import 'package:aradia/screens/audiobook_player/widgets/track_section_dialog.dart';
import 'package:aradia/utils/optimized_timer.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';

import 'widgets/controls.dart';
import 'widgets/equalizer_dialog.dart';
import 'widgets/equalizer_icon.dart';
import 'widgets/progress_bar_widget.dart';
import 'widgets/book_progress_widget.dart';
import 'widgets/chromecast_button.dart';
import 'package:aradia/config/build_features.dart';

class AudiobookPlayer extends StatefulWidget {
  const AudiobookPlayer({super.key});

  @override
  State<AudiobookPlayer> createState() => _AudiobookPlayerState();
}

class _AudiobookPlayerState extends State<AudiobookPlayer> {
  late AudioHandlerProvider audioHandlerProvider;
  late Box<dynamic> playingAudiobookDetailsBox;

  // variables for timer and skip silence
  late final OptimizedTimer _sleepTimer;
  StreamSubscription<PositionData>? _positionSubscription;
  bool _isEndOfChapterTimerActive = false;

  // ValueNotifier for skip silence to prevent unnecessary rebuilds
  final ValueNotifier<bool> _skipSilenceNotifier = ValueNotifier<bool>(false);

  // GlobalKey for equalizer icon to refresh it
  final GlobalKey<EqualizerIconState> _equalizerIconKey =
      GlobalKey<EqualizerIconState>();

  @override
  void initState() {
    super.initState();
    playingAudiobookDetailsBox = Hive.box('playing_audiobook_details_box');
    _sleepTimer = OptimizedTimer();
  }

  @override
  void dispose() {
    _sleepTimer.dispose();
    _skipSilenceNotifier.dispose();
    _positionSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    audioHandlerProvider = Provider.of<AudioHandlerProvider>(context);
    // Initialize skip silence state
    _skipSilenceNotifier.value = audioHandlerProvider.audioHandler.skipSilence;
  }

  Future<void> startTimer(Duration duration) async {
    _sleepTimer.cancel();
    _isEndOfChapterTimerActive = false;
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    if (!mounted) return;
    if (duration == TimerDurations.endOfChapter) {
      _startEndOfChapterTimer();
      return;
    }
    _sleepTimer.start(duration: duration, onExpired: _onTimerExpired);
  }

  void _onTimerExpired() {
    _isEndOfChapterTimerActive = false;
    _positionSubscription?.cancel();
    _positionSubscription = null;
    audioHandlerProvider.audioHandler.pause();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sleep timer finished. Audiobook paused.'),
        ),
      );
    }
  }

  void _startEndOfChapterTimer() {
    final handler = audioHandlerProvider.audioHandler;
    final targetIndex = handler.playbackState.value.queueIndex;
    _isEndOfChapterTimerActive = true;
    _positionSubscription = handler.getPositionStream().listen((data) {
      if (!_isEndOfChapterTimerActive) return;
      // Catch automatic chapter transitions as well as reaching the final chapter's end.
      if (handler.playbackState.value.queueIndex != targetIndex ||
          (data.duration > Duration.zero && data.position >= data.duration)) {
        _sleepTimer.cancel();
        _onTimerExpired();
        return;
      }
      if (!handler.playbackState.value.playing ||
          handler.playbackState.value.processingState !=
              AudioProcessingState.ready ||
          data.duration <= Duration.zero) {
        _sleepTimer.cancel();
        return;
      }
      final remaining = data.duration - data.position;
      _sleepTimer.start(
        duration: Duration(
          microseconds: (remaining.inMicroseconds / handler.speed).ceil(),
        ),
        onExpired: () {
          if (handler.playbackState.value.playing &&
              handler.playbackState.value.processingState ==
                  AudioProcessingState.ready &&
              data.duration - handler.position <=
                  const Duration(milliseconds: 200)) {
            _onTimerExpired();
          }
        },
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Timer set to pause at the end of this chapter.'),
      ),
    );
  }

  void cancelTimer() {
    _sleepTimer.cancel();
    _isEndOfChapterTimerActive = false;
    _positionSubscription?.cancel();
    _positionSubscription = null;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Sleep timer canceled.')));
  }

  void showTimerOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Set a Sleep Timer",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _timerButton(context, "15 min", TimerDurations.fifteenMinutes),
                _timerButton(context, "30 min", TimerDurations.thirtyMinutes),
                _timerButton(
                  context,
                  "45 min",
                  TimerDurations.fortyFiveMinutes,
                ),
                _timerButton(context, "60 min", TimerDurations.oneHour),
                _timerButton(context, "90 min", TimerDurations.ninetyMinutes),
                _endOfChapterTimerButton(context),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  FilledButton _timerButton(
    BuildContext context,
    String label,
    Duration duration,
  ) {
    return FilledButton.tonal(
      onPressed: () {
        startTimer(duration);
        Navigator.pop(context);
      },
      child: Text(label),
    );
  }

  FilledButton _endOfChapterTimerButton(BuildContext context) {
    return FilledButton(
      onPressed: () async {
        await startTimer(TimerDurations.endOfChapter);
        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      },
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.skip_next, size: 16),
          SizedBox(width: 4),
          Text('End of Chapter'),
        ],
      ),
    );
  }

  // -------- Artwork helpers (handle local file:// and remote http/https) -----

  Widget _artLarge(Uri? art, {double size = 250}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LowAndHighImage(
        lowQImage: art?.toString() ?? '',
        highQImage: null,
        height: size,
        width: size,
      ),
    );
  }

  void _showTrackSelectionDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) =>
          TrackSelectionDialog(audioHandler: audioHandlerProvider.audioHandler),
    );
  }

  void _showEqualizerDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) =>
          EqualizerDialog(audioHandler: audioHandlerProvider.audioHandler),
    );
    // Refresh the equalizer icon after dialog closes
    _equalizerIconKey.currentState?.refresh();
  }

  ThemeData? _coverTheme;
  String? _coverColorKey;

  Future<void> _loadCoverColors(Uri? art, Brightness brightness) async {
    final key = '$art:$brightness';
    if (_coverColorKey == key) return;
    _coverColorKey = key;
    _coverTheme = null;
    if (art == null) return;
    try {
      final colors = await ColorScheme.fromImageProvider(
        dynamicSchemeVariant: DynamicSchemeVariant.expressive,
        provider: art.scheme == 'file'
            ? FileImage(File.fromUri(art))
            : CachedNetworkImageProvider(art.toString()) as ImageProvider,
        brightness: brightness,
      );
      if (mounted && _coverColorKey == key) {
        setState(() => _coverTheme = Themes.fromScheme(colors));
      }
    } catch (_) {
      // Artwork is optional; the app palette remains usable offline.
    }
  }

  void _openBookDetails() {
    final saved = playingAudiobookDetailsBox.get('audiobook');
    if (saved is! Map) return;
    final files =
        (playingAudiobookDetailsBox.get('audiobookFiles') as List? ?? [])
            .map((value) => AudiobookFile.fromMap(value as Map))
            .toList();
    openBookDetails(context, Audiobook.fromMap(saved), files);
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = Theme.of(context);
    return StreamBuilder<MediaItem?>(
      stream: audioHandlerProvider.audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        if (mediaItem == null) return const SizedBox.shrink();
        _loadCoverColors(mediaItem.artUri, appTheme.brightness);
        final playerTheme = _coverTheme ?? appTheme;
        final colors = playerTheme.colorScheme;
        final toolbarButtonStyle = IconButton.styleFrom(
          backgroundColor: Color.alphaBlend(
            colors.onSurface.withValues(alpha: 0.09),
            colors.surfaceContainerHigh,
          ),
          foregroundColor: colors.onSurface,
        );
        final handler = audioHandlerProvider.audioHandler;
        final queue = handler.queue.value;
        final currentIndex = queue.indexWhere(
          (item) => item.id == mediaItem.id,
        );
        final index = currentIndex < 0 ? 0 : currentIndex;
        return Theme(
          data: playerTheme,
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: colors.surface,
              appBar: AppBar(
                backgroundColor: colors.surfaceContainerHigh,
                foregroundColor: colors.onSurface,
                surfaceTintColor: colors.surfaceTint,
                automaticallyImplyLeading: false,
                leading: IconButton.filledTonal(
                  style: toolbarButtonStyle,
                  tooltip: 'Collapse player',
                  icon: const Icon(Icons.keyboard_arrow_down),
                  onPressed: () => context.read<WeSlideController>().hide(),
                ),
                actions: [
                  if (supportsGoogleCast)
                    ChromeCastButton(
                      chromeCastService: handler.chromeCastService,
                    ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    style: toolbarButtonStyle,
                    tooltip: 'Book details and downloads',
                    onPressed: _openBookDetails,
                    icon: const Icon(Icons.more_vert),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
              body: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [colors.surfaceContainerHigh, colors.surface],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final coverSize = (constraints.maxHeight * 0.32)
                          .clamp(120.0, 240.0)
                          .clamp(0.0, constraints.maxWidth - 64);
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(28),
                                    child: _artLarge(
                                      mediaItem.artUri,
                                      size: coverSize,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  mediaItem.album ?? mediaItem.title,
                                  style: playerTheme.textTheme.headlineSmall
                                      ?.copyWith(
                                    color: colors.onSurface,
                                  ),
                                ),
                                if (mediaItem.artist?.isNotEmpty ?? false) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    mediaItem.artist!,
                                    style: playerTheme.textTheme.bodyLarge
                                        ?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 20),
                                BookProgressWidget(audioHandler: handler),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    IconButton.filledTonal(
                                      tooltip: 'Previous chapter',
                                      onPressed: index > 0
                                          ? handler.playPrevious
                                          : null,
                                      icon: const Icon(Icons.skip_previous),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Material(
                                        color: colors.secondaryContainer,
                                        borderRadius: BorderRadius.circular(24),
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          onTap: () =>
                                              _showTrackSelectionDialog(
                                                  context),
                                          child: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Chapter ${index + 1} of ${queue.isEmpty ? 1 : queue.length}',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: colors
                                                              .onSecondaryContainer,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        mediaItem.title,
                                                        style: TextStyle(
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: colors
                                                              .onSecondaryContainer,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.expand_more,
                                                  color: colors
                                                      .onSecondaryContainer,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton.filledTonal(
                                      tooltip: 'Next chapter',
                                      onPressed: index + 1 < queue.length
                                          ? handler.playNext
                                          : null,
                                      icon: const Icon(Icons.skip_next),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                ProgressBarWidget(audioHandler: handler),
                                const SizedBox(height: 12),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _sleepTimer.isActive,
                                  builder: (context, isTimerActive, _) =>
                                      ValueListenableBuilder<Duration?>(
                                    valueListenable: _sleepTimer.remainingTime,
                                    builder: (context, duration, _) =>
                                        ValueListenableBuilder<bool>(
                                      valueListenable: _skipSilenceNotifier,
                                      builder: (context, skipSilence, _) =>
                                          Controls(
                                        audioHandler: handler,
                                        onTimerPressed: showTimerOptions,
                                        isTimerActive: isTimerActive,
                                        activeTimerDuration: duration,
                                        onCancelTimer: cancelTimer,
                                        onEqualizerPressed: () =>
                                            _showEqualizerDialog(
                                          context,
                                        ),
                                        equalizerIcon: EqualizerIcon(
                                          key: _equalizerIconKey,
                                          size: 24,
                                        ),
                                        onToggleSkipSilence: () {
                                          final value =
                                              !_skipSilenceNotifier.value;
                                          _skipSilenceNotifier.value = value;
                                          handler.setSkipSilence(value);
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              duration: const Duration(
                                                seconds: 1,
                                              ),
                                              content: Text(
                                                value
                                                    ? 'Skip Silence Enabled'
                                                    : 'Skip Silence Disabled',
                                              ),
                                            ),
                                          );
                                        },
                                        skipSilence: skipSilence,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
