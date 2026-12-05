import 'package:aradia/widgets/player_back_scope.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:aradia/widgets/mini_audio_player.dart';

class LibraryScaffold extends StatefulWidget {
  final Widget child;
  const LibraryScaffold({required this.child, super.key});

  @override
  State<LibraryScaffold> createState() => _LibraryScaffoldState();
}

class _LibraryScaffoldState extends State<LibraryScaffold> {
  late Box<dynamic> playingAudiobookDetailsBox;

  @override
  void initState() {
    super.initState();
    playingAudiobookDetailsBox = Hive.box('playing_audiobook_details_box');
  }

  @override
  Widget build(BuildContext context) {
    return PlayerBackScope(
      child: ValueListenableBuilder(
        valueListenable:
            playingAudiobookDetailsBox.listenable(keys: ['audiobook']),
        builder: (context, box, _) {
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

          if (!playingAudiobookDetailsBox.containsKey('audiobook')) {
            // The library fills the screen until a book is loaded.
            return Scaffold(body: widget.child);
          }

          // Keep the player mounted when navigating or opening the keyboard.
          return Scaffold(
            body: MiniAudioPlayer(
              playingAudiobookDetailsBox: playingAudiobookDetailsBox,
              isKeyboardOpen: keyboardOpen,
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}
