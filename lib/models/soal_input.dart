/// Mode input soal pada layar Masukkan Soal.
enum SoalInputMode { foto, teks, contoh }

/// Bentuk kesalahan API seragam, sesuai Kontrak-API-Sigmath.md bagian 1.
class ApiException implements Exception {
  const ApiException({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => 'ApiException($code): $message';
}
