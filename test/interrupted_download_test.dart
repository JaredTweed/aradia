import 'dart:io';

import 'package:aradia/resources/services/download/download_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('startup makes interrupted downloads retryable and keeps offline counts',
      () async {
    final directory = await Directory.systemTemp.createTemp('aradia_restart');
    Hive.init(directory.path);
    final box = await Hive.openBox('download_status_box');
    try {
      await box.put('status_partial', {
        'audiobookId': 'partial',
        'isDownloading': true,
        'downloadedCount': 2,
      });
      final complete = {
        'audiobookId': 'complete',
        'isCompleted': true,
        'downloadedCount': 4,
      };
      await box.put('status_complete', complete);

      final manager = DownloadManager();
      await manager.recoverInterruptedDownloads();
      await manager.cancelDownload('partial');

      expect(manager.isDownloading('partial'), isFalse);
      expect(manager.getError('partial'), contains('Retry'));
      expect(box.get('status_partial')['downloadedCount'], 2);
      expect(box.get('status_complete'), complete);
    } finally {
      await Hive.close();
      await directory.delete(recursive: true);
    }
  });
}
