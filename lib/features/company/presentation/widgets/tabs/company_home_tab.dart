import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/error_mapper.dart';
import '../../providers/company_jobs_provider.dart';

class CompanyHomeTab extends ConsumerWidget {
  const CompanyHomeTab({
    super.key,
    required this.onNavigateToPostJob,
    required this.onNavigateToCandidates,
  });
  final VoidCallback onNavigateToPostJob, onNavigateToCandidates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(companyJobsProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final total = jobs.asData?.value.result.total;
    Future<void> refresh() async {
      ref.invalidate(companyJobsProvider);
      try {
        await ref.read(companyJobsProvider.future);
      } catch (_) {
        /* Error rendered below. */
      }
    }

    Widget retry(Object error) => Column(
      children: [
        Text(ErrorMapper.fromObject(error).message),
        OutlinedButton(onPressed: refresh, child: const Text('Coba lagi')),
      ],
    );
    return Scaffold(
      backgroundColor: theme.brightness == Brightness.light
          ? const Color(0xFFF8FAFC)
          : colors.surface,
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Ringkasan Rekrutmen',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    total != null
                        ? '$total lowongan aktif'
                        : jobs.hasError
                        ? 'Jumlah lowongan belum tersedia'
                        : 'Memuat jumlah lowongan…',
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: onNavigateToPostJob,
                    icon: const Icon(Icons.add),
                    label: const Text('Buat Lowongan Baru'),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: onNavigateToCandidates,
                    icon: const Icon(Icons.people_outline),
                    label: const Text('Lihat Pelamar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                'Lowongan Magang Anda',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            jobs.when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => retry(error),
              data: (state) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.result.items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Belum ada lowongan aktif.',
                            style: text.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Buat lowongan untuk mulai menerima lamaran magang.',
                            style: text.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final job in state.result.items)
                    Card(
                      color: colors.surfaceContainerLowest,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${job.category}\n${job.location} • ${job.workType}',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(job.description, style: text.bodyMedium),
                            if (job.requiredSkills.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: job.requiredSkills
                                    .map((s) => Chip(label: Text(s)))
                                    .toList(),
                              ),
                            ],
                            if (job.optionalSkills.isNotEmpty)
                              Text(
                                'Keahlian tambahan: ${job.optionalSkills.join(', ')}',
                              ),
                            if (job.sourceUrl.isNotEmpty)
                              SelectableText(job.sourceUrl),
                          ],
                        ),
                      ),
                    ),
                  if (state.error != null)
                    Text(ErrorMapper.fromObject(state.error!).message),
                  if (state.loadingMore)
                    const Center(child: CircularProgressIndicator())
                  else if (state.result.hasMore)
                    OutlinedButton(
                      onPressed: () =>
                          ref.read(companyJobsProvider.notifier).loadMore(),
                      child: Text(
                        state.error == null
                            ? 'Muat lebih banyak'
                            : 'Coba muat lagi',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
