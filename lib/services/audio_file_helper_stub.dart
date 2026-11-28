import 'dart:convert';
import 'dart:typed_data';

/// On Web, `record` manages its own blob output path when given an empty path.
Future<String> buildRecordingFilePath() async => '';

/// Saves picked audio bytes on Web using a base64 data marker.
Future<String?> persistPickedAudioFile({
  required String fileName,
  String? sourcePath,
  Uint8List? bytes,
}) async {
  if (bytes == null) return null;
  if (bytes.lengthInBytes > 1500000) {
    throw const FormatException(
      'En Web el audio no puede superar 1.5 MB. Usá un clip más corto.',
    );
  }
  return 'base64:${base64Encode(bytes)}';
}
