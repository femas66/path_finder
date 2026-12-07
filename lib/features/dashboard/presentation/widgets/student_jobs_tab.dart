import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../company/domain/models/company_job.dart' show jobCategories;
import '../../domain/models/job_vacancy.dart';
import '../providers/student_jobs_provider.dart';
import '../providers/student_provider.dart';
import 'dashboard_app_bar.dart';
import 'job_vacancy_card.dart';
import 'student_api_state.dart';

class StudentJobsTab extends ConsumerStatefulWidget {
  const StudentJobsTab({super.key, required this.active});

  final bool active;

  @override
  ConsumerState<StudentJobsTab> createState() => _StudentJobsTabState();
}

class _StudentJobsTabState extends ConsumerState<StudentJobsTab> {
  final _searchInput = TextEditingController();
  String _search = '';
  String _category = '';
  int _page = 1;
  bool _opened = false;
  bool _aiOnly = false;

  @override
  void dispose() {
    _searchInput.dispose();
    super.dispose();
  }

  void _submitSearch() => setState(() {
    _search = _searchInput.text.trim();
    _page = 1;
  });

  @override
  Widget build(BuildContext context) {
    _opened |= widget.active;
    if (!_opened) return const SizedBox.shrink();
    final provider = studentJobsProvider(_page, _search, _category);
    final scores = ref.watch(studentMatchScoresProvider);
    final sen = GoogleFonts.sen();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const DashboardTabAppBar(title: 'Daftar Lowongan IT'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: Text('Filter AI', style: sen),
              selected: _aiOnly,
              onSelected: (selected) => setState(() => _aiOnly = selected),
            ),
          ),
          const SizedBox(height: 8),
          // ponytail: Top-K IDs use detail reads; use a batch endpoint if K grows.
          if (_aiOnly) ...[
            Text(
              'Hanya lowongan dengan skor dari analisis sesi ini.',
              style: sen,
            ),
            if (scores.isEmpty)
              TextButton(
                onPressed: () => context.push(AppRoutePaths.recommendation),
                child: Text('Lihat Analisis', style: sen),
              ),
            for (final entry in scores.entries) _aiJob(entry.key, entry.value),
          ] else ...[
            TextField(
              controller: _searchInput,
              style: sen,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submitSearch(),
              decoration: InputDecoration(
                labelText: 'Cari posisi atau perusahaan',
                labelStyle: sen,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Cari',
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    _submitSearch();
                  },
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final category in ['', ...jobCategories])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          category.isEmpty ? 'Semua Lowongan' : category,
                          style: sen,
                        ),
                        selected: _category == category,
                        onSelected: (_) => setState(() {
                          _category = category;
                          _page = 1;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...ref
                .watch(provider)
                .when(
                  skipLoadingOnRefresh: false,
                  loading: () => [
                    const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Memuat lowongan',
                      ),
                    ),
                  ],
                  error: (error, _) => [
                    Text(
                      error is AppException
                          ? error.message
                          : 'Lowongan gagal dimuat.',
                      style: sen,
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(provider),
                      child: Text('Coba Lagi', style: sen),
                    ),
                  ],
                  data: (data) => [
                    if (data.jobs.isEmpty)
                      Text('Tidak ada lowongan ditemukan.', style: sen),
                    for (final job in data.jobs) _jobCard(job, scores[job.id]),
                    if (_page > 1 || data.totalPages > 1)
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: _page > 1
                                ? () => setState(() => _page--)
                                : null,
                            child: Text('Sebelumnya', style: sen),
                          ),
                          Text('Halaman $_page', style: sen),
                          TextButton(
                            onPressed: _page < data.totalPages
                                ? () => setState(() => _page++)
                                : null,
                            child: Text('Selanjutnya', style: sen),
                          ),
                        ],
                      ),
                  ],
                ),
          ],
        ],
      ),
    );
  }

  Widget _aiJob(String id, int score) {
    final provider = studentJobProvider(id);
    return ref
        .watch(provider)
        .when(
          loading: StudentLoading.new,
          error: (error, _) => StudentRetry(
            error: error,
            onRetry: () => ref.invalidate(provider),
          ),
          data: (job) => job.id == id && job.status == 'aktif'
              ? _jobCard(job, score)
              : Text(
                  'Lowongan rekomendasi tidak tersedia.',
                  style: GoogleFonts.sen(),
                ),
        );
  }

  Widget _jobCard(JobVacancy job, int? score) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: JobVacancyCard(
      title: job.title,
      company: job.company,
      location: job.location,
      type: job.type,
      matchScore: score,
      description: job.description,
      onTap: () => context.push(AppRoutePaths.job(job.id)),
    ),
  );
}
