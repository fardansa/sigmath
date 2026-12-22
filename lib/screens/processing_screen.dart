import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/flow_page.dart';
import '../models/soal_input.dart';
import '../models/video_job.dart';
import '../services/app_session.dart';
import '../services/sigmath_api_service.dart';
import '../services/simulated_sigmath_service.dart';
import 'video_result_screen.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});
  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _busy = false;
  String? _error;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 3), _poll);
  }

  Future<void> _poll() async {
    if (!mounted || !_active || _busy) return;
    final session = context.read<AppSession>();
    final job = session.currentVideoJob;
    if (job == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final latest = await context.read<SigmathApiService>().bacaStatusVideo(
        job.id,
      );
      if (!mounted) return;
      session.setVideoJob(latest);
      if (latest.status == VideoJobStatus.queued ||
          latest.status == VideoJobStatus.processing) {
        _schedule();
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Status belum dapat dibaca. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (!_active) {
      _timer?.cancel();
    } else {
      final job = context.read<AppSession>().currentVideoJob;
      if (job != null &&
          (job.status == VideoJobStatus.queued ||
              job.status == VideoJobStatus.processing)) {
        _poll();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _retryRender() async {
    final session = context.read<AppSession>();
    final bp = session.blueprint;
    if (bp == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final job = await context.read<SigmathApiService>().setujuiDanRender(
        blueprintId: bp.id,
        revision: bp.revision,
      );
      if (!mounted) return;
      session.setVideoJob(job);
      _schedule();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Gagal mengulang render.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _stageRow(String title, bool done, bool active) => ListTile(
    leading: Icon(
      done
          ? Icons.check_circle_outline
          : active
          ? Icons.radio_button_checked
          : Icons.circle_outlined,
    ),
    title: Text(title),
    dense: true,
  );

  @override
  Widget build(BuildContext context) {
    final job = context.watch<AppSession>().currentVideoJob;
    final simulated =
        context.read<SigmathApiService>() is SimulatedSigmathService;
    final completed = job?.status == VideoJobStatus.completed;
    final failed = job?.status == VideoJobStatus.failed;
    final stage = switch (job?.stage) {
      VideoJobStage.visual => 'Menyusun visual',
      VideoJobStage.audio => 'Menyusun audio',
      VideoJobStage.assemble => 'Menggabungkan video',
      null => 'Menunggu proses',
    };
    return FlowPage(
      title: 'Membuat Video',
      step: 4,
      children: [
        if (simulated) ...[
          Text(
            'Mode simulasi. Tidak ada video yang dirender.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (_error != null) ...[
          Text(_error!, style: AppTypography.bodyLg),
          OutlinedButton(
            onPressed: _busy ? null : (failed ? _retryRender : _poll),
            child: const Text('Coba Lagi'),
          ),
        ] else if (completed) ...[
          const Icon(Icons.check_circle_outline, size: 48),
          Text(
            simulated ? 'Simulasi selesai' : 'Video siap',
            style: AppTypography.headlineLg,
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const VideoResultScreen(),
              ),
            ),
            child: const Text('Lihat Hasil'),
          ),
        ] else if (failed) ...[
          Text(
            job?.error?.message ?? 'Pembuatan video gagal.',
            style: AppTypography.headlineMd,
          ),
          ElevatedButton(
            onPressed: _busy ? null : _retryRender,
            child: const Text('Coba Lagi'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali ke Penjelasan'),
          ),
        ] else ...[
          const LinearProgressIndicator(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            job?.status == VideoJobStatus.queued ? 'Menunggu antrean' : stage,
            style: AppTypography.headlineLg,
          ),
          Text(
            'Status diperbarui selama layar ini terbuka.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Column(
              children: [
                _stageRow(
                  'Dalam antrean',
                  job?.status == VideoJobStatus.processing,
                  job?.status == VideoJobStatus.queued,
                ),
                for (final item in VideoJobStage.values)
                  _stageRow(
                    switch (item) {
                      VideoJobStage.visual => 'Menyiapkan visual',
                      VideoJobStage.audio => 'Membuat narasi',
                      VideoJobStage.assemble => 'Menggabungkan video',
                    },
                    job?.status == VideoJobStatus.processing &&
                        job?.stage != null &&
                        item.index < job!.stage!.index,
                    job?.status == VideoJobStatus.processing &&
                        job?.stage == item,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
