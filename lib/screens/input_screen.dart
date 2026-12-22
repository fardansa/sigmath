import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/app_interactive_card.dart';
import '../core/widgets/flow_page.dart';
import '../models/soal_input.dart';
import '../services/app_session.dart';
import '../services/sigmath_api_service.dart';
import '../services/simulated_sigmath_service.dart';
import 'confirm_screen.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});
  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  late final TextEditingController _text;
  bool _busy = false;
  String? _photoError;
  static const examples = ['y = x^2 - 4', 'y = x^2 + 2', 'y = x^2 - 9'];

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(
      text: context.read<AppSession>().typedFormula,
    );
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(source: source);
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        throw const FormatException('Foto maksimal 5 MB.');
      }
      final bytes = await file.readAsBytes();
      final jpeg =
          bytes.length >= 3 &&
          bytes[0] == 0xff &&
          bytes[1] == 0xd8 &&
          bytes[2] == 0xff;
      final png =
          bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4e &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0d &&
          bytes[5] == 0x0a &&
          bytes[6] == 0x1a &&
          bytes[7] == 0x0a;
      if (!jpeg && !png) {
        throw const FormatException('Pilih foto JPG atau PNG.');
      }
      if (mounted) {
        context.read<AppSession>().setPhoto(bytes, file.name);
        setState(() => _photoError = null);
      }
    } catch (e) {
      if (mounted) {
        showFlowMessage(
          context,
          e is FormatException
              ? e.message
              : 'Foto tidak dapat dipilih. Coba lagi atau ketik rumus.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _next() async {
    final session = context.read<AppSession>();
    String? formula;
    if (session.inputMode == SoalInputMode.foto) {
      if (session.photoBytes == null) {
        showFlowMessage(context, 'Pilih foto terlebih dahulu.');
        return;
      }
      setState(() => _busy = true);
      try {
        formula = await context.read<SigmathApiService>().bacaFoto(
          session.photoBytes!,
        );
      } catch (e) {
        if (mounted) {
          setState(
            () => _photoError = e is ApiException
                ? e.message
                : 'Foto gagal dibaca. Coba lagi atau ketik soal.',
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } else if (session.inputMode == SoalInputMode.teks) {
      formula = _text.text.trim();
    } else {
      formula = session.selectedExampleFormula;
    }
    if (!mounted) return;
    if (formula == null || formula.isEmpty || formula.length > 100) {
      showFlowMessage(
        context,
        'Isi rumus maksimal 100 karakter terlebih dahulu.',
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfirmScreen(initialFormula: formula!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    final simulated =
        context.read<SigmathApiService>() is SimulatedSigmathService;
    return FlowPage(
      title: 'Masukkan Soal',
      step: 1,
      footer: ElevatedButton(
        onPressed: _busy ? null : _next,
        child: Text(_busy ? 'Memproses…' : 'Periksa Soal'),
      ),
      children: [
        Text('Pilih sumber soal', style: AppTypography.headlineLg),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Gunakan satu rumus y = x² + c, dengan c bilangan bulat −9 sampai 9.',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final mode in SoalInputMode.values) ...[
          AppInteractiveCard(
            title: switch (mode) {
              SoalInputMode.foto => 'Unggah Foto',
              SoalInputMode.teks => 'Ketik Soal',
              SoalInputMode.contoh => 'Gunakan Contoh',
            },
            leading: Icon(switch (mode) {
              SoalInputMode.foto => Icons.add_a_photo_outlined,
              SoalInputMode.teks => Icons.edit_outlined,
              SoalInputMode.contoh => Icons.functions,
            }),
            selected: session.inputMode == mode,
            onTap: _busy ? null : () => session.setInputMode(mode),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (session.inputMode == SoalInputMode.foto) ...[
          Text(
            'Foto rumus cetak JPG/PNG, maksimal 5 MB.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.md),
          if (session.photoBytes != null) ...[
            Image.memory(session.photoBytes!, height: 180, fit: BoxFit.contain),
            Text(session.photoFileName ?? 'Foto', style: AppTypography.labelSm),
            const SizedBox(height: AppSpacing.md),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Kamera'),
              ),
            ],
          ),
          if (_photoError != null) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_photoError!, style: AppTypography.bodyLg),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _pick(ImageSource.gallery),
                          child: const Text('Unggah Ulang'),
                        ),
                        TextButton(
                          onPressed: () =>
                              session.setInputMode(SoalInputMode.teks),
                          child: const Text('Ketik Soal'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (simulated) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Mode simulasi: pembacaan foto memakai kandidat contoh y = x² − 4. Periksa dan koreksi rumus pada langkah berikutnya.',
              style: AppTypography.bodyMd,
            ),
          ],
        ] else if (session.inputMode == SoalInputMode.teks) ...[
          TextField(
            controller: _text,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Rumus',
              hintText: 'y = x^2 - 4',
            ),
            onChanged: session.setTypedFormula,
          ),
        ] else ...[
          for (final formula in examples) ...[
            AppInteractiveCard(
              title: formula.replaceAll('^2', '²'),
              selected: session.selectedExampleFormula == formula,
              onTap: () => session.setSelectedExample(formula),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}
