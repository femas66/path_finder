import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../recommendation/presentation/providers/recommendation_controller.dart';
import '../../../recommendation/presentation/widgets/recommendation_card.dart';
import '../../../story/presentation/providers/story_controller.dart';
import '../../data/student_repository.dart';
import '../providers/student_jobs_provider.dart';
import '../providers/student_provider.dart';
import '../widgets/student_api_state.dart';
import '../widgets/application_status_card.dart';
import '../widgets/dashboard_app_bar.dart';
import '../widgets/dashboard_bottom_navbar.dart';
import '../widgets/job_vacancy_card.dart';
import '../widgets/student_jobs_tab.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  late int _currentIndex;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(recommendationControllerProvider, (previous, next) {
      final messenger = _messenger.currentState;
      if (messenger == null) return;
      if (next.isLoading || (!next.hasError && next.value == null)) {
        messenger.removeCurrentSnackBar();
        return;
      }
      if (previous?.isLoading != true ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            next.hasError ? 'Analisis gagal.' : 'Analisis selesai.',
          ),
          action: SnackBarAction(
            label: next.hasError ? 'Lihat detail' : 'Lihat hasil',
            onPressed: () {
              if (context.mounted) context.push(AppRoutePaths.recommendation);
            },
          ),
        ),
      );
    });
    return ScaffoldMessenger(
      key: _messenger,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            if (_currentIndex == 0)
              _HomeTab(
                onNavigateToJobs: () => _onTabSelected(1),
                onNavigateToApplications: () => _onTabSelected(2),
              )
            else
              const SizedBox.shrink(),
            StudentJobsTab(active: _currentIndex == 1),
            if (_currentIndex == 2)
              const _ApplicationsTab()
            else
              const SizedBox.shrink(),
            if (_currentIndex == 3)
              const _ProfileTab()
            else
              const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: DashboardBottomNavbar(
          currentIndex: _currentIndex,
          onTap: _onTabSelected,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1: Beranda (Home)
// ---------------------------------------------------------------------------
class _HomeTab extends ConsumerWidget {
  const _HomeTab({
    required this.onNavigateToJobs,
    required this.onNavigateToApplications,
  });

  final VoidCallback onNavigateToJobs;
  final VoidCallback onNavigateToApplications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsProvider = studentJobsProvider(1, '', '');
    final jobs = ref.watch(jobsProvider);
    final applications = ref.watch(studentApplicationsProvider);
    final recommendation = ref.watch(recommendationControllerProvider);
    final scores = ref.watch(studentMatchScoresProvider);
    final applicationSummary = applications.when<Widget?>(
      skipLoadingOnRefresh: false,
      loading: StudentLoading.new,
      error: (error, _) => StudentRetry(
        error: error,
        onRetry: () => ref.invalidate(studentApplicationsProvider),
      ),
      data: (items) => items.isEmpty
          ? null
          : _applicationCard(context, items.first, onNavigateToApplications),
    );
    final recommendationSummary = recommendation.when<Widget?>(
      loading: StudentLoading.new,
      error: (_, _) =>
          const Text('Analisis gagal. Buka hasil analisis untuk mencoba lagi.'),
      data: (result) => result == null || result.items.isEmpty
          ? null
          : Column(
              children: [
                for (final item in result.items.take(2))
                  RecommendationCard(
                    item: item,
                    onTap: item.jobId.isEmpty
                        ? null
                        : () => context.push(AppRoutePaths.job(item.jobId)),
                  ),
              ],
            ),
    );
    return Scaffold(
      appBar: DashboardHomeAppBar(
        actions: [
          IconButton(
            tooltip: 'Status Analisis',
            onPressed: () => context.push(AppRoutePaths.studentNotifications),
            icon: Badge(
              isLabelVisible:
                  recommendation.hasError ||
                  recommendation.asData?.value != null,
              child: const Icon(Icons.analytics_outlined),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref
                .refresh(jobsProvider.future)
                .then<void>((_) {}, onError: (Object _) {}),
            ref
                .refresh(studentApplicationsProvider.future)
                .then<void>((_) {}, onError: (Object _) {}),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            _buildStoryBanner(context),
            if (applicationSummary != null) ...[
              const SizedBox(height: 24),
              _buildSectionHeader(
                context,
                title: 'Status Lamaran Terkini',
                actionText: 'Lihat Semua',
                onAction: onNavigateToApplications,
              ),
              applicationSummary,
            ],
            if (recommendationSummary != null) ...[
              const SizedBox(height: 24),
              _buildSectionHeader(
                context,
                title: 'Rekomendasi Lowongan Untukmu',
                actionText: 'Lihat Analisis',
                onAction: () => context.push(AppRoutePaths.recommendation),
              ),
              recommendationSummary,
            ],
            const SizedBox(height: 24),
            _buildSectionHeader(
              context,
              title: 'Lowongan Aktif',
              actionText: 'Eksplorasi',
              onAction: onNavigateToJobs,
            ),
            jobs.when(
              skipLoadingOnRefresh: false,
              loading: StudentLoading.new,
              error: (error, _) => StudentRetry(
                error: error,
                onRetry: () => ref.invalidate(jobsProvider),
              ),
              data: (page) => page.jobs.isEmpty
                  ? const Text('Belum ada lowongan aktif.')
                  : Column(
                      children: [
                        for (final job in page.jobs.take(3))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: JobVacancyCard(
                              title: job.title,
                              matchScore: scores[job.id],
                              company: job.company,
                              location: job.location,
                              type: job.type,
                              onTap: () =>
                                  context.push(AppRoutePaths.job(job.id)),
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

  Widget _buildStoryBanner(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.go(AppRoutePaths.story),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'AI MATCHING',
                        style: GoogleFonts.sen(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: colors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Ceritakan Dirimu untuk Rekomendasi Lowongan',
                  style: GoogleFonts.sen(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tulis pengalamanmu untuk menemukan posisi IT dengan kecocokan tertinggi.',
                  style: GoogleFonts.sen(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton(
                    onPressed: () => context.go(AppRoutePaths.story),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Buka Cerita Diri',
                          style: GoogleFonts.sen(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: colors.onPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required String actionText,
    required VoidCallback onAction,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.sen(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        TextButton(onPressed: onAction, child: Text(actionText)),
      ],
    );
  }
}

const _statuses = {
  'pending': 'Menunggu',
  'accepted': 'Diterima',
  'rejected': 'Ditolak',
};

Widget _applicationCard(
  BuildContext context,
  StudentApplication item,
  VoidCallback onTap,
) => ApplicationStatusCard(
  title: item.title,
  company: item.company,
  appliedDate: MaterialLocalizations.of(context)
      .formatMediumDate(item.createdAt.toLocal()),
  status: _statuses[item.status] ?? item.status,
  // The API exposes a decision, not interview or screening stages.
  isCompact: true,
  onTap: onTap,
);

class _ApplicationsTab extends ConsumerStatefulWidget {
  const _ApplicationsTab();

  @override
  ConsumerState<_ApplicationsTab> createState() => _ApplicationsTabState();
}

class _ApplicationsTabState extends ConsumerState<_ApplicationsTab> {
  String? _filter;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const DashboardTabAppBar(title: 'Status Lamaran'),
    body: ref
        .watch(studentApplicationsProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: StudentLoading.new,
          error: (error, _) => StudentRetry(
            error: error,
            onRetry: () => ref.invalidate(studentApplicationsProvider),
          ),
          data: (items) {
            final filtered = items.where(
              (item) => _filter == null || item.status == _filter,
            );
            return RefreshIndicator(
              onRefresh: () async {
                try {
                  await ref
                      .refresh(studentApplicationsProvider.future)
                      .then<void>((_) {});
                } catch (_) {
                  // The provider renders the error.
                }
              },
              child: items.isEmpty
                  ? const CustomScrollView(
                      physics: AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: Text('Belum ada lamaran')),
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          'Riwayat Lamaran',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final entry in {
                              null: 'Semua',
                              ..._statuses,
                            }.entries)
                              ChoiceChip(
                                label: Text(
                                  '${entry.value} (${items.where((item) => entry.key == null || item.status == entry.key).length})',
                                ),
                                selected: _filter == entry.key,
                                onSelected: (selected) => setState(
                                  () => _filter = selected ? entry.key : null,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (filtered.isEmpty)
                          const Text('Tidak ada lamaran dengan status ini.'),
                        for (final item in filtered)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _applicationCard(
                              context,
                              item,
                              () => context.push(AppRoutePaths.job(item.jobId)),
                            ),
                          ),
                      ],
                    ),
            );
          },
        ),
  );
}

class _ProfileTab extends ConsumerStatefulWidget {
  const _ProfileTab();

  @override
  ConsumerState<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<_ProfileTab> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    await ref.read(authControllerProvider.notifier).logout();
    if (!mounted) return;
    setState(() => _loggingOut = false);
    final error = ref.read(authControllerProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMapper.fromObject(error).message)),
      );
      return;
    }
    ref.read(recommendationControllerProvider.notifier).reset();
    ref.read(storyControllerProvider.notifier).reset();
    context.go(AppRoutePaths.login);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const DashboardTabAppBar(title: 'Profil Mahasiswa'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ref
                    .watch(studentProfileProvider)
                    .when(
                      loading: StudentLoading.new,
                      error: (error, _) => StudentRetry(
                        error: error,
                        onRetry: () => ref.invalidate(studentProfileProvider),
                      ),
                      data: (profile) => _ProfileDetails(profile: profile),
                    ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () => context.push(AppRoutePaths.story),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Submit Ulang Cerita ML'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: const Icon(Icons.history_edu_rounded),
                  title: const Text('Cerita & Rekomendasi'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  textColor: colors.onSurfaceVariant,
                  iconColor: colors.onSurfaceVariant,
                  onTap: () => context.push(AppRoutePaths.recommendation),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _loggingOut ? null : _logout,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onSurfaceVariant,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(
                    _loggingOut ? 'Sedang keluar…' : 'Keluar dari Akun',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.profile});

  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = profile.name.trim();
    final initials = name.isEmpty
        ? ''
        : name
              .split(RegExp(r'\s+'))
              .take(2)
              .map(
                (part) => part.characters.first.toUpperCase().characters.first,
              )
              .join();
    final links = [
      (Icons.image_outlined, 'Foto profil', profile.picture),
      (Icons.description_outlined, 'CV', profile.cv),
      (Icons.folder_outlined, 'Portofolio', profile.portfolio),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card.outlined(
          margin: EdgeInsets.zero,
          color: colors.surfaceContainerLowest,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // ponytail: initials only until a trusted image source exists.
                    ExcludeSemantics(
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        child: initials.isEmpty
                            ? const Icon(Icons.person_outline_rounded)
                            : Padding(
                                padding: const EdgeInsets.all(8),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    initials,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: colors.onPrimaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          name.isEmpty ? 'Nama belum diisi' : name,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                for (final (label, value) in [
                  ('Email', profile.email),
                  ('NIM', profile.nim),
                  ('Lokasi', profile.location),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            value.trim().isEmpty ? 'Belum diisi' : value,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.push(AppRoutePaths.studentProfile),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profil'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            'Kelengkapan Profil',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final (icon, label, value) in links) ...[
          const Divider(height: 1),
          MergeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: colors.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(label, style: theme.textTheme.bodyMedium),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        value.isEmpty ? 'Belum diisi' : 'Tautan tersimpan',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: value.isEmpty
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const Divider(height: 1),
        const SizedBox(height: 24),
        _PrimaryCvCard(cvUrl: profile.cv),
      ],
    );
  }
}

class _PrimaryCvCard extends ConsumerWidget {
  const _PrimaryCvCard({required this.cvUrl});

  final String cvUrl;

  Future<void> _openCv(BuildContext context, Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // No external handler available.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan CV tidak dapat dibuka.')),
      );
    }
  }

  Future<void> _showUpdateSheet(BuildContext context) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _UpdateCvSheet(initialCv: cvUrl),
    );
    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CV utama berhasil diperbarui.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final trimmed = cvUrl.trim();
    final validUri = studentHttpUrl(trimmed);

    return Card.outlined(
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Manajemen CV Utama',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              trimmed.isEmpty
                  ? 'Belum ada file atau tautan CV utama yang tersimpan.'
                  : trimmed,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: trimmed.isEmpty
                    ? colors.onSurfaceVariant
                    : colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _showUpdateSheet(context),
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Update CV Utama'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
                if (validUri != null)
                  OutlinedButton.icon(
                    onPressed: () => _openCv(context, validUri),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Lihat CV'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UpdateCvSheet extends ConsumerStatefulWidget {
  const _UpdateCvSheet({required this.initialCv});

  final String initialCv;

  @override
  ConsumerState<_UpdateCvSheet> createState() => _UpdateCvSheetState();
}

class _UpdateCvSheetState extends ConsumerState<_UpdateCvSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialCv,
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    final value = _controller.text.trim();
    if (value == widget.initialCv.trim()) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      await ref.read(studentRepositoryProvider).updateProfile({'cv': value});
      if (!mounted) return;
      ref.invalidate(studentProfileProvider);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _error = ErrorMapper.fromObject(error).message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 20 + bottomInset),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Update File CV Utama',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Masukkan tautan HTTP/HTTPS file CV utama (PDF/Drive) yang dapat diakses mitra.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              enabled: !_saving,
              maxLength: 500,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL CV Utama',
                hintText: 'https://drive.google.com/...',
                border: OutlineInputBorder(),
              ),
              validator: (raw) {
                final value = (raw ?? '').trim();
                if (value.isEmpty) {
                  return 'Masukkan URL HTTP atau HTTPS yang valid.';
                }
                if (studentHttpUrl(value) == null) {
                  return 'Masukkan URL HTTP atau HTTPS yang valid.';
                }
                return null;
              },
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 8),
              Text(
                error,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(_saving ? 'Menyimpan…' : 'Simpan CV Utama'),
            ),
          ],
        ),
      ),
    );
  }
}
