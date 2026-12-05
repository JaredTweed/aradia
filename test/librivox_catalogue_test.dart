import 'dart:io';
import 'package:aradia/resources/archive_api.dart';
import 'package:aradia/resources/services/json_response_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
      'every discovery endpoint stays in LibriVox and retains language and paging',
      () async {
    final directory = await Directory.systemTemp.createTemp('aradia_librivox');
    Hive.init(directory.path);
    final languages = await Hive.openBox('language_prefs_box');
    await languages.put('selectedLanguages', ['en']);
    final urls = <Uri>[];
    final cache = JsonResponseCache(client: MockClient((request) async {
      urls.add(request.url);
      return http.Response('{"response":{"docs":[]}}', 200);
    }));
    final api = ArchiveApi(responses: cache);
    try {
      await api.searchAudiobook('creator:(Lewis Carroll)', 2, 10);
      await api.getAudiobooksByGenre('History', 2, 10, 'downloads');
      await api.getLatestAudiobook(2, 10);
      await api.getMostViewedWeeklyAudiobook(2, 10);
      await api.getMostDownloadedEverAudiobook(2, 10);
      expect(urls, hasLength(5));
      for (final url in urls) {
        final query = url.queryParameters['q']!;
        expect(query, contains('collection:(librivoxaudio)'));
        expect(query, isNot(contains('audio_bookspoetry')));
        expect(query, contains('language:'));
        expect(url.queryParameters['page'], '2');
        expect(url.queryParameters['rows'], '10');
      }
      expect(
          urls.first.queryParameters['q'], contains('creator:(Lewis Carroll)'));
      expect(urls[1].queryParameters['q'], contains('subject:('));
    } finally {
      cache.close();
      await Hive.close();
      await directory.delete(recursive: true);
    }
  });
}
