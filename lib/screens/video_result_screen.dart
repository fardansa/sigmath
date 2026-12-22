import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/flow_page.dart';
import '../models/video_job.dart';
import '../services/app_session.dart';
import '../services/download/video_download.dart';
import '../services/sigmath_api_service.dart';
import '../services/simulated_sigmath_service.dart';

class VideoResultScreen extends StatefulWidget {
  const VideoResultScreen({super.key});
  @override
  State<VideoResultScreen> createState() => _VideoResultScreenState();
}

class _VideoResultScreenState extends State<VideoResultScreen> {
  VideoPlayerController? _player;
  Uri? _url;
  String? _error;
  bool _downloading = false;
  bool _muted = false;
  bool _showSubtitle = true;

  @override
  void initState() {
    super.initState();
    final job = context.read<AppSession>().currentVideoJob;
    final simulated =
        context.read<SigmathApiService>() is SimulatedSigmathService;
    if (simulated || job?.status != VideoJobStatus.completed) return;
    if (job?.downloadUrl == null) {
      _error = 'Server belum memberikan alamat video.';
      return;
    }
    const base = String.fromEnvironment('SIGMATH_BASE_URL');
    if (base.isEmpty) {
      _error = 'Alamat server video belum dikonfigurasi.';
      return;
    }
    _url = Uri.parse(base).resolve(job!.downloadUrl!);
    _initializePlayer();
  }

  Uri _variantUrl({required bool audio, required bool subtitle}) =>
      audio && subtitle
      ? _url!
      : _url!.replace(
          queryParameters: {'audio': '$audio', 'subtitle': '$subtitle'},
        );

  Future<void> _initializePlayer({Duration? startAt}) async {
    final oldPlayer = _player;
    final id = context.read<AppSession>().currentVideoJob!.id;
    if (mounted) setState(() => _error = null);
    final url = _variantUrl(audio: true, subtitle: _showSubtitle);
    VideoPlayerController? player;
    try {
      if (kIsWeb) {
        player = VideoPlayerController.networkUrl(url);
      } else {
        final response = await http
            .get(url)
            .timeout(const Duration(seconds: 90));
        if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
          throw Exception('HTTP ${response.statusCode}');
        }
        final file = File(
          '${Directory.systemTemp.path}/sigmath_${id}_sub_$_showSubtitle.mp4',
        );
        await file.writeAsBytes(response.bodyBytes, flush: true);
        player = VideoPlayerController.file(file);
      }
      _player = player;
      await player.initialize();
      await player.setVolume(_muted ? 0 : 1);
      if (startAt != null) await player.seekTo(startAt);
      if (mounted) {
        setState(() {});
        oldPlayer?.dispose();
      } else {
        player.dispose();
      }
    } catch (e) {
      player?.dispose();
      oldPlayer?.dispose();
      if (mounted) {
        setState(
          () => _error = 'Video tidak dapat diputar. Coba buka kembali.\n$e',
        );
      }
    }
  }

  Future<void> _openFullscreen() async {
    final player = _player;
    if (player == null || !player.value.isInitialized) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullscreenVideoPage(
          player: player,
          muted: _muted,
          onToggleMute: _toggleMute,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _player?.setVolume(_muted ? 0 : 1);
  }

  Future<void> _toggleSubtitle(bool value) async {
    if (_url == null || value == _showSubtitle) return;
    final pos = _player?.value.position;
    setState(() => _showSubtitle = value);
    await _initializePlayer(startAt: pos);
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _download({required bool withAudio}) async {
    if (_url == null || _downloading) return;
    setState(() => _downloading = true);
    try {
      final id = context.read<AppSession>().currentVideoJob!.id;
      final suffix = withAudio ? 'narasi' : 'video_saja';
      final saved = await downloadVideo(
        _variantUrl(audio: withAudio, subtitle: _showSubtitle),
        'sigmath_${id}_$suffix',
      );
      if (mounted && saved != null) {
        showFlowMessage(context, 'MP4 berhasil disimpan.');
      }
    } catch (_) {
      if (mounted) showFlowMessage(context, 'Unduhan gagal. Coba unduh lagi.');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _startNew() {
    context.read<AppSession>().resetAll();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    final simulated =
        context.read<SigmathApiService>() is SimulatedSigmathService;
    final player = _player;
    final complete =
        session.currentVideoJob?.status == VideoJobStatus.completed;
    return FlowPage(
      title: 'Video Siap',
      step: 5,
      children: [
        Text('Grafik fungsi kuadrat', style: AppTypography.headlineLg),
        Text(session.blueprint?.formula ?? '', style: AppTypography.mathLg),
        const SizedBox(height: AppSpacing.lg),
        if (simulated) ...[
          const Icon(Icons.smart_display_outlined, size: 64),
          Text('Hasil simulasi', style: AppTypography.headlineMd),
          Text(
            'Belum ada MP4. Pemutar dan unduhan akan tersedia setelah backend render terhubung.',
            style: AppTypography.bodyMd,
          ),
        ] else if (!complete) ...[
          Text('Video belum selesai diproses.', style: AppTypography.bodyMd),
        ] else if (_error != null) ...[
          Text(_error!, style: AppTypography.bodyMd),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _url == null ? null : () => _initializePlayer(),
            icon: const Icon(Icons.refresh, size: 20),
            label: const Text('Coba Lagi'),
          ),
        ] else if (player != null && player.value.isInitialized) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(aspectRatio: 16 / 9, child: VideoPlayer(player)),
          ),
          VideoProgressIndicator(player, allowScrubbing: true),
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: player,
            builder: (context, value, _) => Row(
              children: [
                IconButton(
                  onPressed: () =>
                      value.isPlaying ? player.pause() : player.play(),
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                  tooltip: value.isPlaying ? 'Jeda' : 'Putar',
                ),
                IconButton(
                  onPressed: _toggleMute,
                  icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
                  tooltip: _muted ? 'Nyalakan suara' : 'Bisukan suara',
                ),
                const Spacer(),
                Text('Subtitle', style: AppTypography.labelSm),
                Switch(
                  value: _showSubtitle,
                  onChanged: _downloading ? null : _toggleSubtitle,
                ),
                IconButton(
                  onPressed: _openFullscreen,
                  icon: const Icon(Icons.fullscreen),
                  tooltip: 'Layar penuh',
                ),
              ],
            ),
          ),
        ] else ...[
          const Center(child: CircularProgressIndicator()),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (!simulated && complete && _url != null) ...[
          ElevatedButton.icon(
            onPressed:
                _downloading ? null : () => _download(withAudio: true),
            icon: const Icon(Icons.volume_up_outlined, size: 20),
            label: Text(
              _downloading ? 'Mengunduh…' : 'Unduh dengan Suara Narasi',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed:
                _downloading ? null : () => _download(withAudio: false),
            icon: const Icon(Icons.videocam_outlined, size: 20),
            label: const Text('Unduh Video Saja (Tanpa Suara)'),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        OutlinedButton(
          onPressed: _startNew,
          child: const Text('Buat Video Baru'),
        ),
      ],
    );
  }
}

class _FullscreenVideoPage extends StatefulWidget {
  const _FullscreenVideoPage({
    required this.player,
    required this.muted,
    required this.onToggleMute,
  });

  final VideoPlayerController player;
  final bool muted;
  final VoidCallback onToggleMute;

  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  late bool _muted = widget.muted;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: VideoPlayer(player),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VideoProgressIndicator(player, allowScrubbing: true),
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: player,
                      builder: (context, value, _) => Row(
                        children: [
                          IconButton(
                            color: Colors.white,
                            onPressed: () => value.isPlaying
                                ? player.pause()
                                : player.play(),
                            icon: Icon(
                              value.isPlaying ? Icons.pause : Icons.play_arrow,
                            ),
                            tooltip: value.isPlaying ? 'Jeda' : 'Putar',
                          ),
                          IconButton(
                            color: Colors.white,
                            onPressed: () {
                              widget.onToggleMute();
                              setState(() => _muted = !_muted);
                            },
                            icon: Icon(
                              _muted ? Icons.volume_off : Icons.volume_up,
                            ),
                            tooltip: _muted ? 'Nyalakan suara' : 'Bisukan suara',
                          ),
                          const Spacer(),
                          IconButton(
                            color: Colors.white,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.fullscreen_exit),
                            tooltip: 'Keluar layar penuh',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
