import 'dart:typed_data';

import '../models/blueprint.dart';
import '../models/video_job.dart';

/// Kontrak layanan yang dipakai seluruh layar sigmath.
///
/// [SimulatedSigmathService] mengimplementasikan ini dengan data palsu agar
/// navigasi dapat diuji sebelum backend tersedia. Nanti, [HttpSigmathService]
/// (ditambahkan pada tahap berikutnya) akan mengimplementasikan jalur yang
/// sama memakai FastAPI sungguhan sesuai Kontrak-API-Sigmath.md, tanpa layar
/// manapun perlu diubah.
abstract class SigmathApiService {
  /// POST /v1/soal/baca-foto — mengembalikan kandidat rumus dari foto.
  Future<String> bacaFoto(Uint8List fotoBytes);

  /// POST /v1/blueprints — membuat blueprint dari rumus yang dikonfirmasi.
  Future<Blueprint> buatBlueprint(String formula);

  /// Mengubah narasi terkini menjadi teks yang akan dikirim ke suara.
  Future<String> pratinjauNarasi(
    String formula,
    String narasi, {
    String? sceneId,
    int exampleX = 1,
  });

  Future<String> contohSubstitusi(String formula, int x);

  /// PUT /v1/blueprints/{id} — menyimpan revisi narasi/teks layar.
  Future<Blueprint> simpanRevisi({
    required String blueprintId,
    required int revision,
    required int exampleX,
    required List<BlueprintScene> scenes,
  });

  /// POST /v1/videos — menyetujui blueprint dan memulai render.
  Future<VideoJob> setujuiDanRender({
    required String blueprintId,
    required int revision,
  });

  /// GET /v1/videos/{id} — membaca status pekerjaan render terkini.
  Future<VideoJob> bacaStatusVideo(String videoId);
}
