import 'package:aradia/resources/archive_api.dart';
import 'package:aradia/resources/designs/themes.dart';
import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/screens/search/bloc/search_bloc.dart';
import 'package:aradia/screens/search/search_audiobook.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class RecordingSearchApi extends ArchiveApi {
  final queries = <String>[];
  @override
  Future<Either<String, List<Audiobook>>> searchAudiobook(
      String query, int page, int rows) async {
    queries.add(query);
    return const Right([]);
  }
}

void main() {
  testWidgets('top search keeps title, author, genre, and multiple terms',
      (tester) async {
    final api = RecordingSearchApi();
    final bloc = SearchBloc(api: api);
    await tester.pumpWidget(BlocProvider.value(
        value: bloc,
        child: MaterialApp(
            theme: Themes.lightTheme, home: const SearchAudiobook())));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Alice, Wonderland');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(api.queries.last, 'title:(Alice OR Wonderland)');
    await tester.tap(find.text('Author'));
    await tester.pumpAndSettle();
    expect(api.queries.last, 'creator:(Alice OR Wonderland)');
    await tester.tap(find.text('Genre'));
    await tester.pumpAndSettle();
    expect(api.queries.last, 'subject:(Alice OR Wonderland)');
    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(bloc.close);
  });
}
