import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:aradia/widgets/mini_audio_player.dart';

class ScaffoldWithNavBar extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  const ScaffoldWithNavBar(this.navigationShell, {super.key});

  @override
  State<ScaffoldWithNavBar> createState() => _ScaffoldWithNavBarState();
}

class _ScaffoldWithNavBarState extends State<ScaffoldWithNavBar> {
  late Box<dynamic> playingAudiobookDetailsBox;
  late Stream<BoxEvent> _boxEventStream;

  @override
  void initState() {
    super.initState();
    playingAudiobookDetailsBox = Hive.box('playing_audiobook_details_box');
    _boxEventStream = playingAudiobookDetailsBox.watch();
  }

  @override
  Widget build(BuildContext context) {
    final playerController = context.watch<WeSlideController>();
    return PopScope(
      canPop: !playerController.isOpened &&
          widget.navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (playerController.isOpened) {
          playerController.hide();
        } else if (widget.navigationShell.currentIndex != 0) {
          widget.navigationShell.goBranch(0);
        }
      },
      child: StreamBuilder<BoxEvent>(
        stream: _boxEventStream,
        builder: (context, snapshot) {
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

          if (!playingAudiobookDetailsBox.containsKey('audiobook')) {
            // The library fills the screen until a book is loaded.
            return Scaffold(body: widget.navigationShell);
          }

          // Keep the player mounted when navigating or opening the keyboard.
          return Scaffold(
            body: MiniAudioPlayer(
              playingAudiobookDetailsBox: playingAudiobookDetailsBox,
              navigationShell: widget.navigationShell,
              isKeyboardOpen: keyboardOpen,
            ),
          );
        },
      ),
    );
  }
}
