import 'dart:io';

import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';

/// Удаляет кэш tessdata в documents, чтобы плагин заново скопировал файлы из assets.
Future<void> refreshTessDataCache() async {
  final tessDir = Directory(await FlutterTesseractOcr.getTessdataPath());
  if (!await tessDir.exists()) return;
  for (final entity in tessDir.listSync()) {
    if (entity is File) {
      await entity.delete();
    }
  }
}
