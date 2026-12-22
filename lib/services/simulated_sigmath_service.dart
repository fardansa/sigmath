import 'dart:typed_data';

import '../models/blueprint.dart';
import '../models/soal_input.dart';
import '../models/video_job.dart';
import 'formula_math.dart';
import 'sigmath_api_service.dart';

/// Implementasi simulasi sesuai Kontrak-API-Sigmath.md, agar seluruh alur
/// navigasi dapat diuji sebelum backend FastAPI tersedia. Tidak melakukan
/// panggilan jaringan apa pun.
class SimulatedSigmathService implements SigmathApiService {
  int _blueprintCounter = 0;
  int _videoCounter = 0;
  final Map<String, int> _statusPollCount = {};
  final Map<String, Blueprint> _blueprints = {};
  final Map<String, VideoJob> _jobs = {};

  @override
  Future<String> bacaFoto(Uint8List fotoBytes) async {
    await _simulateDelay();
    // Simulasi selalu berhasil membaca kandidat contoh dari SRS.
    return 'y = x^2 - 4';
  }

  @override
  Future<Blueprint> buatBlueprint(String formula) async {
    await _simulateDelay();
    final c = FormulaMath.parseC(formula);
    final math = FormulaMath.computeMathData(c);
    _blueprintCounter += 1;
    final id = 'bp_${_blueprintCounter.toString().padLeft(3, '0')}';

    final blueprint = Blueprint(
      id: id,
      revision: 1,
      formula: FormulaMath.formatFormula(c),
      objective: 'Mengubah tabel nilai menjadi sketsa grafik fungsi kuadrat',
      math: math,
      scenes: [
        BlueprintScene(
          id: 'substitute',
          narration: 'Masukkan nilai x ke dalam fungsi.',
          screenText: 'Substitusi nilai x',
        ),
        BlueprintScene(
          id: 'table',
          narration: 'Susun hasil perhitungan ke dalam tabel.',
          screenText: 'Menyusun tabel',
        ),
        BlueprintScene(
          id: 'plot',
          narration: 'Letakkan setiap pasangan pada bidang koordinat.',
          screenText: 'Menempatkan titik',
        ),
        BlueprintScene(
          id: 'curve',
          narration: 'Gambar kurva halus melalui titik-titik tersebut.',
          screenText: 'Menggambar kurva',
        ),
        BlueprintScene(
          id: 'quiz',
          narration: 'Jika x sama dengan tiga, di mana titiknya?',
          screenText: 'Jika x = 3, di mana titiknya?',
        ),
      ],
    );
    _blueprints[id] = blueprint;
    return blueprint;
  }

  @override
  Future<String> pratinjauNarasi(
    String formula,
    String narasi, {
    String? sceneId,
    int exampleX = 1,
  }) async {
    throw const ApiException(
      code: 'SIMULATION_ONLY',
      message: 'Hubungkan backend untuk melihat teks suara yang sebenarnya.',
    );
  }

  @override
  Future<String> contohSubstitusi(String formula, int x) async {
    if (x < -2 || x > 2) {
      throw const ApiException(
        code: 'INVALID_INPUT',
        message: 'Pilih x dari −2 sampai 2.',
      );
    }
    return FormulaMath.substitutionNarration(FormulaMath.parseC(formula), x);
  }

  @override
  Future<Blueprint> simpanRevisi({
    required String blueprintId,
    required int revision,
    required int exampleX,
    required List<BlueprintScene> scenes,
  }) async {
    await _simulateDelay();
    final current = _blueprints[blueprintId];
    if (current == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Blueprint tidak ditemukan.',
      );
    }
    if (current.revision != revision) {
      throw const ApiException(
        code: 'REVISION_CONFLICT',
        message: 'Revisi telah berubah. Tinjau kembali penjelasan.',
      );
    }
    if (scenes.length != current.scenes.length ||
        List.generate(
          scenes.length,
          (i) =>
              scenes[i].id != current.scenes[i].id ||
              scenes[i].narration.trim().isEmpty ||
              scenes[i].narration.length > 300 ||
              scenes[i].screenText.trim().isEmpty ||
              scenes[i].screenText.length > 60,
        ).any((v) => v)) {
      throw const ApiException(
        code: 'INVALID_INPUT',
        message: 'Periksa isi setiap adegan.',
      );
    }
    final updated = current.copyWith(
      revision: revision + 1,
      math: current.math.withExample(exampleX),
      scenes: scenes.map((s) => s.copyWith()).toList(),
    );
    _blueprints[blueprintId] = updated;
    return updated;
  }

  @override
  Future<VideoJob> setujuiDanRender({
    required String blueprintId,
    required int revision,
  }) async {
    await _simulateDelay();
    final current = _blueprints[blueprintId];
    if (current == null || current.revision != revision) {
      throw const ApiException(
        code: 'REVISION_CONFLICT',
        message: 'Simpan dan tinjau revisi terbaru terlebih dahulu.',
      );
    }
    _videoCounter += 1;
    final id = 'vid_${_videoCounter.toString().padLeft(3, '0')}';
    _statusPollCount[id] = 0;
    final job = VideoJob(
      id: id,
      blueprintId: blueprintId,
      revision: revision,
      status: VideoJobStatus.queued,
    );
    _jobs[id] = job;
    return job;
  }

  @override
  Future<VideoJob> bacaStatusVideo(String videoId) async {
    await _simulateDelay();
    final job = _jobs[videoId];
    if (job == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Pekerjaan video tidak ditemukan.',
      );
    }
    final pollCount = (_statusPollCount[videoId] ?? 0) + 1;
    _statusPollCount[videoId] = pollCount;
    if (pollCount < 4) {
      final stage = [
        VideoJobStage.visual,
        VideoJobStage.audio,
        VideoJobStage.assemble,
      ][pollCount - 1];
      return job.copyWith(status: VideoJobStatus.processing, stage: stage);
    }
    // Simulasi tidak menghasilkan berkas MP4 atau URL unduhan.
    return job.copyWith(status: VideoJobStatus.completed);
  }

  Future<void> _simulateDelay() {
    return Future.delayed(const Duration(milliseconds: 400));
  }
}
