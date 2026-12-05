import 'dart:io';

import 'package:aradia/screens/download_audiobook/downloads_shelf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory directory;
  late Box<dynamic> box;
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    directory = await Directory.systemTemp.createTemp('aradia_download_shelf');
    Hive.init(directory.path);
    box = await Hive.openBox('download_status_box');
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets('embedded downloads fits the home scroll and reacts to progress',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
      body: SingleChildScrollView(child: DownloadsShelf()),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Downloads'), findsNothing);
    expect(find.text('No Downloads Yet'), findsNothing);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await tester.runAsync(() => box.put('status_alice', {
          'audiobookId': 'alice',
          'audiobookTitle': 'Alice in Wonderland',
          'isCompleted': true,
          'downloadedCount': 3,
          'totalCount': 21,
        }));
    await tester.pumpAndSettle();
    expect(find.text('No Downloads Yet'), findsNothing);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('See all'), findsNothing);
    expect(find.text('Alice in Wonderland'), findsOneWidget);
    expect(find.text('3 of 21 chapters offline'), findsOneWidget);
    await tester.tap(find.byTooltip('Download options'));
    await tester.pumpAndSettle();
    expect(find.text('Book details and chapters'), findsOneWidget);
    expect(find.text('Delete downloads'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    await tester.runAsync(box.clear);
    await tester.pumpAndSettle();
    expect(find.text('Downloads'), findsNothing);
  });
}
