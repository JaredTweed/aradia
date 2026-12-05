import 'dart:io';
import 'package:aradia/resources/designs/themes.dart';
import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/resources/models/history_of_audiobook.dart';
import 'package:aradia/screens/home/widgets/history_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory directory;
  late HistoryOfAudiobook history;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('aradia_empty_history');
    Hive.init(directory.path);
    await Hive.openBox('history_of_audiobook_box');
    GoogleFonts.config.allowRuntimeFetching = false;
    history = HistoryOfAudiobook();
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });
  testWidgets('history hides when empty and reappears as a horizontal shelf',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: Themes.darkTheme,
        home: const Scaffold(
            body: SingleChildScrollView(child: HistorySection()))));
    await tester.pumpAndSettle();
    expect(find.text('Recently Played'), findsNothing);
    await tester.runAsync(() => history.addToHistory(
        Audiobook.fromMap(
            {'id': 'alice', 'title': 'Alice', 'origin': 'librivox'}),
        [
          AudiobookFile.fromMap({'title': 'Chapter one', 'length': 120})
        ],
        0,
        0));
    await tester.pumpAndSettle();
    expect(find.text('Recently Played'), findsOneWidget);
    expect(tester.widget<ListView>(find.byType(ListView)).scrollDirection,
        Axis.horizontal);
    await tester.runAsync(history.clearHistory);
    await tester.pumpAndSettle();
    expect(find.text('Recently Played'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
