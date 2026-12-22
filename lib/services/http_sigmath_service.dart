import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/blueprint.dart';
import '../models/soal_input.dart';
import '../models/video_job.dart';
import 'sigmath_api_service.dart';

/// Klien untuk kontrak FastAPI. Alamat server ditentukan saat aplikasi dijalankan.
class HttpSigmathService implements SigmathApiService {
  HttpSigmathService(String baseUrl, {http.Client? client})
    : _base = Uri.parse(baseUrl),
      _client = client ?? http.Client();

  final Uri _base;
  final http.Client _client;
  static const _timeout = Duration(seconds: 45);

  void close() => _client.close();

  Uri _uri(String path) => _base.resolve(path);

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data;
    try {
      data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Respons server tidak dapat dibaca.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = data['error'];
      throw ApiException(
        code: error is Map
            ? error['code']?.toString() ?? 'HTTP_ERROR'
            : 'HTTP_ERROR',
        message: error is Map
            ? error['message']?.toString() ?? 'Permintaan gagal.'
            : 'Permintaan gagal (HTTP ${response.statusCode}).',
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> _json(
    String method,
    String path, [
    Map<String, dynamic>? body,
    Duration timeout = _timeout,
  ]) async {
    final request = http.Request(method, _uri(path));
    request.headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(timeout);
    return _decode(response);
  }

  @override
  Future<String> bacaFoto(Uint8List fotoBytes) async {
    final png = fotoBytes.isNotEmpty && fotoBytes.first == 0x89;
    final request = http.MultipartRequest('POST', _uri('/v1/soal/baca-foto'))
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          fotoBytes,
          filename: png ? 'soal.png' : 'soal.jpg',
          contentType: http.MediaType('image', png ? 'png' : 'jpeg'),
        ),
      );
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(_timeout);
    final candidate = _decode(response)['formula_candidate'];
    if (candidate is! String || candidate.trim().isEmpty) {
      throw const ApiException(
        code: 'IMAGE_UNREADABLE',
        message: 'Rumus pada foto belum terbaca.',
      );
    }
    return candidate;
  }

  @override
  Future<Blueprint> buatBlueprint(String formula) async => Blueprint.fromJson(
    await _json('POST', '/v1/blueprints', {
      'formula': formula,
    }, const Duration(seconds: 90)),
  );

  @override
  Future<String> pratinjauNarasi(
    String formula,
    String narasi, {
    String? sceneId,
    int exampleX = 1,
  }) async {
    final data = await _json('POST', '/v1/narasi/pratinjau', {
      'formula': formula,
      'narration': narasi,
      'scene_id': sceneId,
      'example_x': exampleX,
    });
    return data['speech_text'] as String;
  }

  @override
  Future<String> contohSubstitusi(String formula, int x) async {
    final data = await _json('POST', '/v1/substitusi/contoh', {
      'formula': formula,
      'x': x,
    });
    return data['narration'] as String;
  }

  @override
  Future<Blueprint> simpanRevisi({
    required String blueprintId,
    required int revision,
    required int exampleX,
    required List<BlueprintScene> scenes,
  }) async => Blueprint.fromJson(
    await _json('PUT', '/v1/blueprints/${Uri.encodeComponent(blueprintId)}', {
      'revision': revision,
      'example_x': exampleX,
      'scenes': scenes.map((s) => s.toJson()).toList(),
    }),
  );

  @override
  Future<VideoJob> setujuiDanRender({
    required String blueprintId,
    required int revision,
  }) async => _job(
    await _json('POST', '/v1/videos', {
      'blueprint_id': blueprintId,
      'revision': revision,
      'approved': true,
    }),
  );

  @override
  Future<VideoJob> bacaStatusVideo(String videoId) async =>
      _job(await _json('GET', '/v1/videos/${Uri.encodeComponent(videoId)}'));

  VideoJob _job(Map<String, dynamic> json) {
    final error = json['error'];
    return VideoJob(
      id: json['id'] as String,
      blueprintId: json['blueprint_id'] as String,
      revision: json['revision'] as int,
      status: VideoJobStatus.values.byName(json['status'] as String),
      stage: json['stage'] == null
          ? null
          : VideoJobStage.values.byName(json['stage'] as String),
      downloadUrl: json['download_url'] as String?,
      error: error is Map<String, dynamic>
          ? VideoJobError(
              code: error['code'] as String,
              message: error['message'] as String,
            )
          : null,
    );
  }
}
