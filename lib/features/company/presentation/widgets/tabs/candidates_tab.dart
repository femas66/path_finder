import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_exception.dart';
import '../../providers/applicants_provider.dart';
import '../cards/candidate_card.dart';

class CandidatesTab extends ConsumerStatefulWidget {
  const CandidatesTab({super.key});
  @override
  ConsumerState<CandidatesTab> createState() => _CandidatesTabState();
}

class _CandidatesTabState extends ConsumerState<CandidatesTab> {
  String? _jobId;
  String? _status;

  String _message(Object error) =>
      error is AppException ? error.message : 'Periksa koneksi lalu coba lagi.';

  @override
  Widget build(BuildContext context) {
    final provider = applicantsProvider(_jobId);
    final applicants = ref.watch(provider);
    final jobs = ref.watch(applicantJobsProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final supporting = text.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final data = applicants.asData?.value;
    final items = data?.items
        .where((item) => _status == null || item.status == _status)
        .toList();

    Widget heading(String label, TextStyle? style) => Semantics(
      header: true,
      child: Text(label, style: style?.copyWith(fontWeight: FontWeight.bold)),
    );

    Widget notice(String title, String detail, [Widget? action]) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(title, style: text.titleSmall),
          ),
          const SizedBox(height: 4),
          Text(detail, style: supporting),
          ?action,
        ],
      ),
    );

    return ColoredBox(
      color: theme.brightness == Brightness.light
          ? const Color(0xFFF8FAFC)
          : colors.surface,
      child: RefreshIndicator(
        onRefresh: () async {
          if (data?.busy.isNotEmpty == true) return;
          try {
            ref.invalidate(provider);
            await ref.read(provider.future);
          } catch (_) {
            // The list renders the provider error.
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          heading('Kandidat Magang', text.headlineSmall),
                          const SizedBox(height: 4),
                          Text(
                            'Tinjau CV dan tentukan hasil seleksi pelamar.',
                            style: supporting,
                          ),
                          const SizedBox(height: 16),
                          jobs.when(
                            data: (jobs) => DropdownButtonFormField<String>(
                              initialValue: _jobId ?? '',
                              decoration: const InputDecoration(
                                labelText: 'Lowongan',
                              ),
                              itemHeight: null,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('Semua Lowongan'),
                                ),
                                if (_jobId != null && !jobs.containsKey(_jobId))
                                  DropdownMenuItem(
                                    value: _jobId,
                                    child: const Text('Lowongan terpilih'),
                                  ),
                                for (final job in jobs.entries)
                                  DropdownMenuItem(
                                    value: job.key,
                                    child: Text(
                                      job.value,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (value) => setState(
                                () => _jobId = value == '' ? null : value,
                              ),
                            ),
                            loading: () => const LinearProgressIndicator(
                              semanticsLabel: 'Memuat lowongan',
                            ),
                            error: (error, _) => notice(
                              'Lowongan gagal dimuat',
                              _message(error),
                              TextButton(
                                onPressed: () =>
                                    ref.invalidate(applicantJobsProvider),
                                child: const Text('Muat ulang lowongan'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text('Status lamaran', style: text.titleSmall),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final status in [
                                null,
                                'pending',
                                'accepted',
                                'rejected',
                              ])
                                ChoiceChip(
                                  label: Text(
                                    status == null
                                        ? 'Semua'
                                        : statusLabel(status),
                                  ),
                                  selected: _status == status,
                                  onSelected: (_) =>
                                      setState(() => _status = status),
                                ),
                            ],
                          ),
                          Text(
                            'Filter status berlaku pada pelamar yang sudah dimuat.',
                            style: supporting,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    heading('Daftar Pelamar', text.titleLarge),
                    if (items != null)
                      Text(
                        '${items.length} pelamar ditampilkan',
                        style: supporting,
                      ),
                    if (applicants.isLoading && data == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: LinearProgressIndicator(
                          semanticsLabel: 'Memuat pelamar',
                        ),
                      )
                    else if (applicants.hasError)
                      notice(
                        'Pelamar gagal dimuat',
                        _message(applicants.error!),
                        OutlinedButton(
                          onPressed: () => ref.invalidate(provider),
                          child: const Text('Coba lagi'),
                        ),
                      ),
                    if (data?.error case final error?)
                      notice('Tindakan belum berhasil', _message(error)),
                    if (items?.isEmpty == true)
                      notice(
                        'Belum ada pelamar untuk filter ini.',
                        data!.hasMore
                            ? 'Muat lebih banyak untuk memeriksa halaman berikutnya.'
                            : _jobId != null || _status != null
                            ? 'Pilih lowongan atau status lain.'
                            : 'Lamaran masuk akan muncul di sini.',
                      ),
                  ],
                ),
              ),
            ),
            if (data != null && items != null) ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return CandidateCard(
                      key: ValueKey(item.id),
                      candidate: item,
                      busy:
                          data.busy.isNotEmpty ||
                          data.loadingMore ||
                          applicants.isLoading,
                      saving: data.busy.contains(item.id),
                      onStatusChanged: (status) =>
                          ref.read(provider.notifier).decide(item.id, status),
                    );
                  },
                ),
              ),
              if (data.hasMore)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: OutlinedButton(
                      onPressed:
                          data.loadingMore ||
                              data.busy.isNotEmpty ||
                              applicants.isLoading
                          ? null
                          : () => ref.read(provider.notifier).loadMore(),
                      child: Text(
                        data.loadingMore ? 'Memuat…' : 'Muat lebih banyak',
                      ),
                    ),
                  ),
                ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }
}
