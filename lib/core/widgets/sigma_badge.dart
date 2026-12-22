import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Lencana kotak navy dengan simbol Sigma (Σ) geometris, dipakai sebagai
/// app mark di header Beranda.
class SigmaBadge extends StatelessWidget {
  const SigmaBadge({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      alignment: Alignment.center,
      child: Text(
        'Σ',
        style: TextStyle(
          fontFamily: 'Red Hat Mono',
          fontWeight: FontWeight.w600,
          fontSize: size * 0.56,
          color: AppColors.surface,
          height: 1,
        ),
      ),
    );
  }
}
