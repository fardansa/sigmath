/// Status pekerjaan render, sesuai Kontrak-API-Sigmath.md bagian 5 dan 6.
enum VideoJobStatus { queued, processing, completed, failed }

enum VideoJobStage { visual, audio, assemble }

class VideoJobError {
  const VideoJobError({required this.code, required this.message});

  final String code;
  final String message;
}

class VideoJob {
  const VideoJob({
    required this.id,
    required this.blueprintId,
    required this.revision,
    required this.status,
    this.stage,
    this.downloadUrl,
    this.error,
  });

  final String id;
  final String blueprintId;
  final int revision;
  final VideoJobStatus status;
  final VideoJobStage? stage;
  final String? downloadUrl;
  final VideoJobError? error;

  VideoJob copyWith({
    VideoJobStatus? status,
    VideoJobStage? stage,
    String? downloadUrl,
    VideoJobError? error,
  }) {
    return VideoJob(
      id: id,
      blueprintId: blueprintId,
      revision: revision,
      status: status ?? this.status,
      stage: stage ?? this.stage,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      error: error ?? this.error,
    );
  }
}
