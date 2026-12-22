import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

/// Meminta pengguna memilih lokasi penyimpanan agar MP4 mudah dipindahkan.
Future<Uri?> downloadVideo(Uri url, String name) async {
  final response = await http.get(url).timeout(const Duration(seconds: 90));
  if (response.statusCode != 200 ||
      !(response.headers['content-type'] ?? '').toLowerCase().contains(
        'video/mp4',
      )) {
    throw const FormatException('Server belum menyediakan MP4 yang valid.');
  }
  final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  return FilePicker.saveFile(
    fileName: '$safeName.mp4',
    bytes: response.bodyBytes,
    mimeType: 'video/mp4',
    dialogTitle: 'Simpan video MP4',
  );
}
