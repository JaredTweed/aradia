import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/resources/services/my_audio_handler.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class TrackSelectionDialog extends StatefulWidget {
  final MyAudioHandler audioHandler;

  const TrackSelectionDialog({
    super.key,
    required this.audioHandler,
  });

  @override
  State<TrackSelectionDialog> createState() => _TrackSelectionDialogState();
}

class _TrackSelectionDialogState extends State<TrackSelectionDialog> {
  bool _showPosition = true;
  late List<Duration> _cumulativePositions;
  late Box<dynamic> playingAudiobookDetailsBox;
  List<AudiobookFile> _audiobookFiles = [];
  int _currentTrackIndex = 0;

  @override
  void initState() {
    super.initState();
    playingAudiobookDetailsBox = Hive.box('playing_audiobook_details_box');
    _loadCurrentData();
  }

  Duration _effectiveLength(int index) {
    final f = _audiobookFiles[index];
    if (f.durationMs != null) return Duration(milliseconds: f.durationMs!);
    if (f.length != null) return Duration(seconds: f.length!.toInt());
    // if last resort and we have the next chapter’s start, infer by diff
    if (f.startMs != null && index + 1 < _audiobookFiles.length) {
      final next = _audiobookFiles[index + 1];
      if (next.startMs != null) {
        final diffMs = next.startMs! - f.startMs!;
        if (diffMs > 0) return Duration(milliseconds: diffMs);
      }
    }
    return Duration.zero;
  }

  void _loadCurrentData() {
    // Get current audiobook files from Hive
    final audiobookFilesData =
        playingAudiobookDetailsBox.get('audiobookFiles') as List?;
    if (audiobookFilesData != null) {
      _audiobookFiles = audiobookFilesData
          .map((fileData) => AudiobookFile.fromMap(fileData))
          .toList();
    }

    // Get current track index from audio handler
    _currentTrackIndex = widget.audioHandler.queue.value.indexWhere(
      (item) => item.id == widget.audioHandler.mediaItem.value?.id,
    );
    if (_currentTrackIndex == -1) _currentTrackIndex = 0;

    _calculateCumulativePositions();
  }

  void _calculateCumulativePositions() {
    _cumulativePositions = [];
    Duration running = Duration.zero;

    for (int i = 0; i < _audiobookFiles.length; i++) {
      final f = _audiobookFiles[i];

      // Prefer explicit chapter start if present (single-file m4b chapters)
      if (f.startMs != null) {
        final start = Duration(milliseconds: f.startMs!);
        _cumulativePositions.add(start);
        // advance running as well so later chapters without startMs still look sane
        running = start + _effectiveLength(i);
      } else {
        // multi-file fallback: use running total of file lengths
        _cumulativePositions.add(running);
        running += _effectiveLength(i);
      }
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  String _getTrackDurationText(int index) {
    if (index >= _audiobookFiles.length) return '';

    if (_showPosition) {
      final position = (index < _cumulativePositions.length)
          ? _cumulativePositions[index]
          : Duration.zero;
      return _formatDuration(position);
    } else {
      // show the chapter/file length
      final len = _effectiveLength(index);
      return _formatDuration(len);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler.mediaItem,
      builder: (context, snapshot) {
        _loadCurrentData();
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Chapters', style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 16),
                        SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                  value: true, label: Text('Position')),
                              ButtonSegment(
                                  value: false, label: Text('Length')),
                            ],
                            selected: {
                              _showPosition
                            },
                            onSelectionChanged: (value) =>
                                setState(() => _showPosition = value.single)),
                      ])),
              Flexible(
                  child: ListView.builder(
                shrinkWrap: true,
                itemCount: _audiobookFiles.length,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemBuilder: (context, index) {
                  final current = index == _currentTrackIndex;
                  return Material(
                    color:
                        current ? colors.primaryContainer : Colors.transparent,
                    borderRadius: const BorderRadius.all(Radius.circular(16)),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      selected: current,
                      selectedColor: colors.onPrimaryContainer,
                      leading: Icon(
                        current ? Icons.play_arrow : Icons.music_note_outlined,
                      ),
                      title: Text(
                        _audiobookFiles[index].title ?? 'Chapter ${index + 1}',
                      ),
                      subtitle: Text(_getTrackDurationText(index)),
                      trailing: current
                          ? const Icon(Icons.check_circle_outline)
                          : null,
                      onTap: () {
                        if (!current) {
                          widget.audioHandler.skipToQueueItem(index);
                        }
                        Navigator.of(context).pop();
                      },
                    ),
                  );
                },
              )),
              Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 16, 16),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${_audiobookFiles.length} chapters',
                            style: theme.textTheme.bodySmall),
                        TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Close')),
                      ])),
            ]),
          ),
        );
      },
    );
  }
}
