import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

enum ExportedFileOpenResult { opened, browserDownloads, unavailable }

class StatisticsFileExporter {
  const StatisticsFileExporter();

  static const _fileManagerChannel = MethodChannel(
    'com.drdwarfstudios.swaransh_academy/file_manager',
  );

  Future<String?> saveCsv({
    required String name,
    required Uint8List bytes,
  }) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return FileSaver.instance.saveAs(
        name: name,
        bytes: bytes,
        fileExtension: 'csv',
        mimeType: MimeType.csv,
        dialogTitle: 'Save fee report',
      );
    }

    try {
      return await FileSaver.instance.saveToDownloads(
        name: name,
        bytes: bytes,
        fileExtension: 'csv',
        mimeType: MimeType.csv,
      );
    } on PlatformException catch (error) {
      if (defaultTargetPlatform != TargetPlatform.android ||
          error.code != 'PermissionDenied') {
        rethrow;
      }
      return FileSaver.instance.saveAs(
        name: name,
        bytes: bytes,
        fileExtension: 'csv',
        mimeType: MimeType.csv,
        initialDirectory: '/storage/emulated/0/Download',
        dialogTitle: 'Save fee report',
      );
    }
  }

  Future<ExportedFileOpenResult> showFile(String savedLocation) async {
    if (kIsWeb) return ExportedFileOpenResult.browserDownloads;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final opened = await _fileManagerChannel.invokeMethod<bool>(
        'openDownloads',
      );
      return opened == true
          ? ExportedFileOpenResult.opened
          : ExportedFileOpenResult.unavailable;
    }

    final result = await OpenFilex.open(savedLocation, type: 'text/csv');
    return result.type == ResultType.done
        ? ExportedFileOpenResult.opened
        : ExportedFileOpenResult.unavailable;
  }
}

final statisticsFileExporterProvider = Provider<StatisticsFileExporter>(
  (ref) => const StatisticsFileExporter(),
);
