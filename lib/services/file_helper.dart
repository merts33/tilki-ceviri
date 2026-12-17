import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class PickedTextFile {
  final String name;
  final String content;

  const PickedTextFile({required this.name, required this.content});
}

class FileHelper {
  static Future<PickedTextFile?> pickTextFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'md', 'csv', 'srt', 'log'],
    );
    if (files.isEmpty) return null;

    final file = files.first;
    final bytes = await file.xFile.readAsBytes();
    final content = utf8.decode(bytes, allowMalformed: true);
    return PickedTextFile(name: file.name, content: content);
  }

  static Future<String> saveTextFile({
    required String content,
    required String fileName,
    required String dialogTitle,
  }) async {
    final savedUri = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: utf8.encode(content),
    );

    if (savedUri != null) {
      final path = savedUri.scheme == 'file'
          ? savedUri.toFilePath()
          : savedUri.toString();
      if (savedUri.scheme == 'file' && !File(path).existsSync()) {
        await File(path).writeAsString(content, encoding: utf8);
      }
      return path;
    }

    final dir = await getApplicationDocumentsDirectory();
    final fallbackPath = '${dir.path}${Platform.pathSeparator}$fileName';
    await File(fallbackPath).writeAsString(content, encoding: utf8);
    return fallbackPath;
  }
}
