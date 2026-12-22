import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/flow_page.dart';
import '../models/soal_input.dart';
import '../services/app_session.dart';
import '../services/formula_math.dart';
import '../services/sigmath_api_service.dart';
import 'review_screen.dart';

class ConfirmScreen extends StatefulWidget {
  const ConfirmScreen({super.key, required this.initialFormula});
  final String initialFormula;

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  late final TextEditingController _formula;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _formula = TextEditingController(text: widget.initialFormula);
  }

  @override
  void dispose() {
    _formula.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final session = context.read<AppSession>();
    final service = context.read<SigmathApiService>();
    String normalized;
    int c;
    try {
      c = FormulaMath.parseC(_formula.text);
      normalized = FormulaMath.formatFormula(c);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    final old = session.blueprint;
    final sameFormula = old != null && FormulaMath.parseC(old.formula) == c;
    if (old != null && !sameFormula && session.hasUnsavedChanges) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ganti rumus?'),
          content: const Text(
            'Suntingan penjelasan sebelumnya akan dibuang jika rumus diganti.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ganti Rumus'),
            ),
          ],
        ),
      );
      if (!mounted || discard != true) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!sameFormula) {
        final blueprint = await service.buatBlueprint(normalized);
        if (!mounted) return;
        session.setBlueprint(blueprint);
        session.setConfirmedFormula(normalized);
      }
      if (!mounted) return;
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const ReviewScreen()));
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Penjelasan gagal dibuat. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    return FlowPage(
      title: 'Periksa Soal',
      step: 2,
      footer: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Kembali'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ElevatedButton(
              onPressed: _busy ? null : _confirm,
              child: Text(_busy ? 'Memproses…' : 'Konfirmasi Soal'),
            ),
          ),
        ],
      ),
      children: [
        Text('Pastikan rumus benar', style: AppTypography.headlineLg),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Koreksi rumus sebelum menyusun penjelasan.',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (session.inputMode == SoalInputMode.foto &&
            session.photoBytes != null) ...[
          Image.memory(session.photoBytes!, height: 200, fit: BoxFit.contain),
          const SizedBox(height: AppSpacing.lg),
        ],
        TextField(
          controller: _formula,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: 'Rumus yang dikonfirmasi',
            errorText: _error,
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        Text(
          'Pola yang didukung y = x² + c, dengan c dari −9 sampai 9.',
          style: AppTypography.bodyMd,
        ),
      ],
    );
  }
}
