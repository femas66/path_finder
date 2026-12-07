import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/error_mapper.dart';
import '../../../../auth/presentation/providers/auth_controller.dart';
import '../../../domain/models/company_job.dart';
import '../../providers/applicants_provider.dart';
import '../../providers/company_jobs_provider.dart';
import 'post_job_tab.dart';

class CompanyHomeTab extends ConsumerStatefulWidget {
  const CompanyHomeTab({
    super.key,
    required this.onNavigateToPostJob,
    required this.onNavigateToCandidates,
  });
  final VoidCallback onNavigateToPostJob, onNavigateToCandidates;

  @override
  ConsumerState<CompanyHomeTab> createState() => _CompanyHomeTabState();
}

class _CompanyHomeTabState extends ConsumerState<CompanyHomeTab> {
  bool _closed = false;
  bool _updating = false;

  String? get _mitraToken {
    final session = ref.read(authControllerProvider).asData?.value;
    return session?.user.isMitra == true ? session!.token : null;
  }

  void _refreshJobs() {
    ref.invalidate(companyJobsProvider);
    ref.invalidate(applicantJobsProvider);
  }

  Future<void> _edit(CompanyJob job) async {
    final token = _mitraToken;
    if (_updating || token == null) return;
    setState(() => _updating = true);
    try {
      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => Theme(
            data: Theme.of(context),
            child: PostJobTab(
              original: job,
              onUpdate: (input) async {
                if (!mounted || _mitraToken != token) return null;
                final updated = await ref
                    .read(companyJobsRepositoryProvider)
                    .update(job, input, token: token);
                if (!mounted || _mitraToken != token) return null;
                if (!identical(updated, job)) {
                  _refreshJobs();
                  ref.invalidate(applicantsProvider);
                }
                return updated;
              },
              onJobCreated: (updated) =>
                  Navigator.of(context).pop(!identical(updated, job)),
            ),
          ),
        ),
      );
      if (changed == true && mounted && _mitraToken == token) {
        _notify('Perubahan lowongan disimpan');
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  void _notify(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _confirmMutation(CompanyJob job, {bool delete = false}) async {
    final token = _mitraToken;
    if (_updating || token == null) return;
    final close = job.status == 'aktif';
    final action = delete
        ? 'Hapus Lowongan'
        : close
        ? 'Tutup Lowongan'
        : 'Buka Kembali';
    setState(() => _updating = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(
            delete
                ? 'Hapus lowongan?'
                : close
                ? 'Tutup lowongan?'
                : 'Buka kembali lowongan?',
          ),
          scrollable: true,
          content: Text(
            delete
                ? '“${job.title}” dan riwayat lamarannya akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.'
                : job.title,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              style: delete
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(dialog).colorScheme.error,
                      foregroundColor: Theme.of(dialog).colorScheme.onError,
                    )
                  : null,
              child: Text(action),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || _mitraToken != token) return;
      final repository = ref.read(companyJobsRepositoryProvider);
      if (delete) {
        await repository.delete(job.id, token: token);
      } else {
        await repository.setClosed(job.id, closed: close, token: token);
      }
      if (!mounted || _mitraToken != token) return;
      _refreshJobs();
      if (delete) ref.invalidate(applicantsProvider);
      _notify(
        delete
            ? 'Lowongan dihapus'
            : close
            ? 'Lowongan ditutup'
            : 'Lowongan dibuka kembali',
      );
    } catch (error) {
      if (mounted && _mitraToken == token) {
        _notify(ErrorMapper.fromObject(error).message);
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(companyJobsProvider(false));
    final provider = companyJobsProvider(_closed);
    final jobs = _closed ? ref.watch(provider) : active;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final total = active.asData?.value.result.total;
    Future<void> refresh() async {
      ref.invalidate(provider);
      if (_closed) ref.invalidate(companyJobsProvider(false));
      try {
        await ref.read(provider.future);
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
                        : active.hasError
                        ? 'Jumlah lowongan belum tersedia'
                        : 'Memuat jumlah lowongan…',
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: widget.onNavigateToPostJob,
                    icon: const Icon(Icons.add),
                    label: const Text('Buat Lowongan Baru'),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: widget.onNavigateToCandidates,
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
            Wrap(
              spacing: 8,
              children: [
                for (final closed in [false, true])
                  ChoiceChip(
                    label: Text(closed ? 'Ditutup' : 'Aktif'),
                    selected: _closed == closed,
                    onSelected: (_) => setState(() => _closed = closed),
                  ),
              ],
            ),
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
                            _closed
                                ? 'Belum ada lowongan ditutup.'
                                : 'Belum ada lowongan aktif.',
                            style: text.titleSmall,
                          ),
                          if (!_closed) const SizedBox(height: 4),
                          if (!_closed)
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
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: _updating
                                      ? null
                                      : () => _edit(job),
                                  child: const Text('Edit'),
                                ),
                                TextButton(
                                  onPressed: _updating
                                      ? null
                                      : () => _confirmMutation(job),
                                  child: Text(
                                    _closed ? 'Buka Kembali' : 'Tutup Lowongan',
                                  ),
                                ),
                                TextButton(
                                  onPressed: _updating
                                      ? null
                                      : () =>
                                            _confirmMutation(job, delete: true),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colors.error,
                                  ),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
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
                      onPressed: () => ref.read(provider.notifier).loadMore(),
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
