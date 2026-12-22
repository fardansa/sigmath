import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/flow_page.dart';
import '../core/widgets/quadratic_graph.dart';
import '../models/blueprint.dart';
import '../models/soal_input.dart';
import '../services/app_session.dart';
import '../services/sigmath_api_service.dart';
import 'processing_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool _busy = false;

  Future<Blueprint> _save() async {
    final session = context.read<AppSession>();
    final bp = session.blueprint!;
    if (!session.hasUnsavedChanges) return bp;
    final updated = await context.read<SigmathApiService>().simpanRevisi(
      blueprintId: bp.id,
      revision: bp.revision,
      exampleX: bp.math.exampleX,
      scenes: bp.scenes,
    );
    if (mounted) session.setBlueprint(updated);
    return updated;
  }

  Future<void> _changeExample(int? x) async {
    final session = context.read<AppSession>();
    final bp = session.blueprint;
    if (_busy || x == null || bp == null || x == bp.math.exampleX) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah contoh substitusi?'),
        content: const Text(
          'Visual, judul, dan narasi substitusi akan diperbarui. Suntingan adegan ini akan diganti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ubah contoh'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    setState(() => _busy = true);
    try {
      final narration = await context
          .read<SigmathApiService>()
          .contohSubstitusi(bp.formula, x);
      if (mounted) session.updateSubstitution(x, narration);
    } catch (e) {
      if (mounted) {
        showFlowMessage(
          context,
          e is ApiException ? e.message : 'Contoh belum dapat diperbarui.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit(bool render) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bp = await _save();
      if (!mounted) return;
      if (!render) {
        showFlowMessage(context, 'Perubahan berhasil disimpan.');
        return;
      }
      final job = await context.read<SigmathApiService>().setujuiDanRender(
        blueprintId: bp.id,
        revision: bp.revision,
      );
      if (!mounted) return;
      context.read<AppSession>().setVideoJob(job);
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ProcessingScreen()));
    } catch (e) {
      if (mounted) {
        showFlowMessage(
          context,
          e is ApiException
              ? e.message
              : 'Permintaan gagal. Suntingan tetap tersimpan di sesi ini.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    final bp = session.blueprint;
    if (bp == null) {
      return const Scaffold(
        body: Center(child: Text('Blueprint belum tersedia.')),
      );
    }
    return FlowPage(
      title: 'Tinjau Penjelasan',
      step: 3,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: _busy ? null : () => _submit(true),
            child: Text(_busy ? 'Memproses…' : 'Setujui dan Buat Video'),
          ),
          if (session.hasUnsavedChanges) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: _busy ? null : () => _submit(false),
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ],
      ),
      children: [
        Text('Tujuan belajar', style: AppTypography.headlineLg),
        const SizedBox(height: AppSpacing.sm),
        Text(bp.objective, style: AppTypography.bodyLg),
        const SizedBox(height: AppSpacing.md),
        Text(bp.formula, style: AppTypography.mathLg),
        const SizedBox(height: AppSpacing.xl),
        Text('Pratinjau grafik', style: AppTypography.headlineMd),
        const SizedBox(height: AppSpacing.md),
        QuadraticGraph(math: bp.math),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Puncak (${bp.math.vertex.join(', ')}) • Sumbu simetri x = ${bp.math.symmetryX}',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: AppSpacing.md),
        Table(
          border: TableBorder.all(color: AppColors.outline),
          children: [
            TableRow(
              children: [
                for (final value in [
                  'x',
                  ...bp.math.points.map((p) => '${p[0]}'),
                ])
                  _cell(value),
              ],
            ),
            TableRow(
              children: [
                for (final value in [
                  'y',
                  ...bp.math.points.map((p) => '${p[1]}'),
                ])
                  _cell(value),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Contoh substitusi', style: AppTypography.headlineMd),
        Text(
          'Pilih nilai x untuk contoh pada narasi dan visual.',
          style: AppTypography.bodyMd,
        ),
        DropdownButton<int>(
          value: bp.math.exampleX,
          isExpanded: true,
          items: [
            for (final x in [-2, -1, 0, 1, 2])
              DropdownMenuItem(
                value: x,
                child: Text('x = $x, y = ${x * x + bp.math.c}'),
              ),
          ],
          onChanged: _busy ? null : _changeExample,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Adegan penjelasan', style: AppTypography.headlineMd),
        Text(
          'Periksa narasi dan teks layar setiap adegan. Data matematika hanya dibaca.',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < bp.scenes.length; i++) ...[
          _SceneCard(
            key: ValueKey(
              '${bp.id}_${bp.scenes[i].id}_${i == 0 ? bp.math.exampleX : 0}',
            ),
            index: i,
            title: _sceneTitle(bp.scenes[i].id),
            scene: bp.scenes[i],
            formula: bp.formula,
            exampleX: bp.math.exampleX,
            quizAnswer: bp.math.quiz.answer,
            onChanged: _busy
                ? null
                : (scene) => session.updateSceneInBlueprint(i, scene),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          'Jawaban jeda: (${bp.math.quiz.answer.join(', ')})',
          style: AppTypography.mathMd,
        ),
      ],
    );
  }

  Widget _cell(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
    child: Text(text, textAlign: TextAlign.center, style: AppTypography.mathMd),
  );

  String _sceneTitle(String id) => switch (id) {
    'substitute' => 'Substitusi nilai x',
    'table' => 'Menyusun tabel',
    'plot' => 'Menempatkan titik',
    'curve' => 'Menggambar kurva',
    'quiz' => 'Pertanyaan jeda',
    _ => id,
  };
}

class _SceneCard extends StatefulWidget {
  const _SceneCard({
    super.key,
    required this.index,
    required this.title,
    required this.scene,
    required this.formula,
    required this.exampleX,
    required this.quizAnswer,
    required this.onChanged,
  });
  final int index;
  final String title;
  final BlueprintScene scene;
  final String formula;
  final int exampleX;
  final List<int> quizAnswer;
  final ValueChanged<BlueprintScene>? onChanged;

  @override
  State<_SceneCard> createState() => _SceneCardState();
}

class _SceneCardState extends State<_SceneCard> {
  late final _narration = TextEditingController(text: widget.scene.narration);
  late final _screenText = TextEditingController(text: widget.scene.screenText);

  String? _speech;
  String? _speechError;
  bool _previewBusy = false;

  void _update() {
    if (_speech != null || _speechError != null) {
      setState(() {
        _speech = null;
        _speechError = null;
      });
    }
    widget.onChanged?.call(
      widget.scene.copyWith(
        narration: _narration.text,
        screenText: _screenText.text,
      ),
    );
  }

  Future<void> _previewSpeech() async {
    if (_previewBusy) return;
    final text = _narration.text;
    setState(() {
      _previewBusy = true;
      _speech = null;
      _speechError = null;
    });
    try {
      final speech = await context.read<SigmathApiService>().pratinjauNarasi(
        widget.formula,
        text,
        sceneId: widget.scene.id,
        exampleX: widget.exampleX,
      );
      if (mounted && _narration.text == text) {
        setState(() => _speech = speech);
      }
    } catch (e) {
      if (mounted && _narration.text == text) {
        setState(
          () => _speechError = e is ApiException
              ? e.message
              : 'Pratinjau belum tersedia. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _previewBusy = false);
    }
  }

  @override
  void dispose() {
    _narration.dispose();
    _screenText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.softRose,
        foregroundColor: AppColors.primary,
        child: Text('${widget.index + 1}'),
      ),
      title: Text(widget.title, style: AppTypography.titleMd),
      childrenPadding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (widget.scene.id == 'quiz') ...[
          Text(
            'Jawaban setelah jeda: (${widget.quizAnswer.join(', ')})',
            style: AppTypography.mathMd,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        TextField(
          controller: _screenText,
          maxLength: 60,
          enabled: widget.onChanged != null,
          decoration: const InputDecoration(labelText: 'Teks di layar'),
          onChanged: (_) => _update(),
        ),
        TextField(
          controller: _narration,
          maxLength: 300,
          maxLines: 4,
          enabled: widget.onChanged != null,
          decoration: const InputDecoration(labelText: 'Narasi suara'),
          onChanged: (_) => _update(),
        ),
        OutlinedButton(
          onPressed: _previewBusy ? null : _previewSpeech,
          child: Text(_previewBusy ? 'Memeriksa…' : 'Pratinjau teks suara'),
        ),
        if (_speech != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Teks yang dibaca suara: $_speech'),
          ),
        if (_speechError != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _speechError!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
      ],
    ),
  );
}
