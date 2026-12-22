import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Tata letak bersama untuk layar alur pembuatan video.
class FlowPage extends StatelessWidget {
  const FlowPage({
    super.key,
    required this.title,
    required this.step,
    required this.children,
    this.footer,
  });

  final String title;
  final int step;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final subtitle = switch (step) {
      1 => 'Langkah 1 dari 3 • Grafik fungsi kuadrat',
      2 => 'Langkah 2 dari 3 • Verifikasi rumus',
      3 => 'Langkah 3 dari 3 • Rancangan video',
      4 => 'Proses pembuatan MP4',
      _ => 'Hasil penjelasan',
    };
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AppTypography.headlineMd),
            Text(subtitle, style: AppTypography.labelSm),
          ],
        ),
        bottom: step >= 1 && step <= 3
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: Row(
                  children: List.generate(3, (index) {
                    final active = index < step;
                    return Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: index < 2 ? 4 : 0),
                        color: active ? AppColors.primary : AppColors.outline,
                      ),
                    );
                  }),
                ),
              )
            : null,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.pageMargin),
              children: children,
            ),
          ),
        ),
      ),
      bottomNavigationBar: footer == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Align(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: SizedBox(width: double.infinity, child: footer),
                  ),
                ),
              ),
            ),
    );
  }
}

void showFlowMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
