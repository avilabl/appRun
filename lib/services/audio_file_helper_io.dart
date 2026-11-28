import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

/// Builds a persistent file path for a new microphone recording on Mobile/Desktop.
Future<String> buildRecordingFilePath() async {
  final docsDir = await getApplicationDocumentsDirectory();
  final audioDir =
      Directory('${docsDir.path}${Platform.pathSeparator}activity_audios');
  if (!await audioDir.exists()) {
    await audioDir.create(recursive: true);
  }
  return '${audioDir.path}${Platform.pathSeparator}rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
}

/// Persists picked audio bytes into app documents directory so it survives restarts.
Future<String?> persistPickedAudioFile({
  required String fileName,
  String? sourcePath,
  Uint8List? bytes,
}) async {
  final docsDir = await getApplicationDocumentsDirectory();
  final audioDir =
      Directory('${docsDir.path}${Platform.pathSeparator}activity_audios');
  if (!await audioDir.exists()) {
    await audioDir.create(recursive: true);
  }

  final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final destPath =
      '${audioDir.path}${Platform.pathSeparator}${DateTime.now().millisecondsSinceEpoch}_$sanitized';

  if (sourcePath != null && sourcePath.isNotEmpty) {
    final src = File(sourcePath);
    if (await src.exists()) {
      await src.copy(destPath);
      return destPath;
    }
  }

  if (bytes != null) {
    final dest = File(destPath);
    await dest.writeAsBytes(bytes);
    return destPath;
  }

  return null;
}
