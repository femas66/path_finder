import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../recommendation/presentation/providers/recommendation_controller.dart';
import '../widgets/dashboard_app_bar.dart';

class StudentNotificationsPage extends ConsumerWidget {
  const StudentNotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ponytail: one current analysis per session. History needs server-side IDs and retrieval.
    final analysis = ref.watch(recommendationControllerProvider);
    final title = analysis.isLoading
        ? 'Analisis sedang berjalan'
        : analysis.hasError
        ? 'Analisis gagal'
        : analysis.value != null
        ? 'Analisis selesai'
        : null;
    return Scaffold(
      appBar: const DashboardTabAppBar(title: 'Status Analisis'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (title == null)
              Text(
                'Belum ada analisis pada sesi ini.',
                style: Theme.of(context).textTheme.bodyLarge,
              )
            else
              ListTile(
                leading: Icon(
                  analysis.isLoading
                      ? Icons.hourglass_top_rounded
                      : analysis.hasError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                ),
                title: Semantics(liveRegion: true, child: Text(title)),
                subtitle: Text(
                  analysis.isLoading
                      ? 'Hasil akan muncul di sini.'
                      : analysis.hasError
                      ? 'Lihat kendala dan coba lagi.'
                      : 'Lihat hasil analisis Cerita Diri.',
                ),
                trailing: analysis.isLoading
                    ? null
                    : const Icon(Icons.chevron_right),
                onTap: analysis.isLoading
                    ? null
                    : () => context.push(AppRoutePaths.recommendation),
              ),
          ],
        ),
      ),
    );
  }
}
