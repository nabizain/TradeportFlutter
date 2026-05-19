import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FileLogger {
  static Future<File> _getLogFile() async {
    final dir = await getExternalStorageDirectory();

    // This is the correct Android/data path
    final logDir = Directory("${dir!.path}/Logs");

    if (!await logDir.exists()) {
      await logDir.create(recursive: true);
    }

    final file = File("${logDir.path}/api_logs.txt");

    if (!await file.exists()) {
      await file.create();
    }

    return file;
  }

  static Future<void> write(String message) async {
    final file = await _getLogFile();
    final timestamp = DateTime.now().toIso8601String();

    await file.writeAsString(
      "[$timestamp] $message\n",
      mode: FileMode.append,
    );
  }
}