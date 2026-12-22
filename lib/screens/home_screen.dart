import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../models/soal_input.dart';
import '../services/app_session.dart';
import 'input_screen.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/app_interactive_card.dart';
import '../core/widgets/parabola_illustration.dart';
import '../core/widgets/sigma_badge.dart';

/// Beranda dan titik masuk alur pembuatan video.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageMargin,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(),
              const SizedBox(height: AppSpacing.xl2),
              _WelcomeCard(onBuatVideo: () => _goToInputScreen(context)),
              const SizedBox(height: AppSpacing.xl3),
              Text('Materi Tersedia', style: AppTypography.headlineMd),
              const SizedBox(height: AppSpacing.lg),
              AppInteractiveCard(
                title: 'Grafik Fungsi Kuadrat',
                subtitle: 'Pengayaan dan transisi',
                leading: const Icon(
                  Icons.show_chart_rounded,
                  color: AppColors.primary,
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.onSurfaceVariant,
                ),
                onTap: () => _goToInputScreen(context, isContoh: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _goToInputScreen(BuildContext context, {bool isContoh = false}) {
    if (isContoh) {
      final session = context.read<AppSession>();
      session.setInputMode(SoalInputMode.contoh);
      session.setSelectedExample('y = x^2 - 4');
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const InputScreen()));
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SigmaBadge(),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('sigmath', style: AppTypography.headlineMd),
              const SizedBox(height: 2),
              Text(
                'Asisten Video Pembelajaran Matematika',
                style: AppTypography.bodyMd,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.onBuatVideo});

  final VoidCallback onBuatVideo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ParabolaIllustration(),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Siapkan video matematika dengan lebih mudah',
            style: AppTypography.headlineLg,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Unggah foto soal atau ketik rumusnya, lalu tinjau dan '
            'sunting penjelasannya sebelum membuat video MP4.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onBuatVideo,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: const Text('Buat Video'),
            ),
          ),
        ],
      ),
    );
  }
}
