import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router.dart';
import '../../../../core/errors/error_mapper.dart';
import '../providers/student_provider.dart';
import '../widgets/student_api_state.dart';

import '../../domain/models/job_vacancy.dart';

/// Halaman detail sebuah lowongan magang/kerja (Detail Magang).
///
/// Menampilkan informasi lengkap lowongan: header (posisi, perusahaan, lokasi),
/// deskripsi posisi, serta keahlian wajib dan opsional.
class JobDetailPage extends ConsumerStatefulWidget {
  const JobDetailPage({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends ConsumerState<JobDetailPage> {
  bool _submitting = false;
  bool _sent = false;
  bool _posting = false;

  Future<void> _apply(JobVacancy job) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final repository = ref.read(studentRepositoryProvider);
    try {
      final profile = await repository.profile();
      if (!mounted) return;
      final missing = [
        if (profile.picture.trim().isEmpty) 'foto profil',
        if (profile.cv.trim().isEmpty) 'CV',
        if (profile.portfolio.trim().isEmpty) 'portofolio',
      ];
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            missing.isEmpty ? 'Kirim lamaran?' : 'Profil belum lengkap',
          ),
          content: Text(
            missing.isEmpty
                ? 'Lamar ${job.title} di ${job.company}? Mitra dapat melihat foto profil, CV, dan portofoliomu.'
                : 'Lengkapi ${missing.join(', ')} sebelum melamar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                missing.isEmpty ? 'Kirim Lamaran' : 'Lengkapi Profil',
              ),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      if (missing.isNotEmpty) {
        await context.push(AppRoutePaths.studentProfile);
        return;
      }
      // Recheck status after confirmation; Go's apply handler does not reject closed jobs.
      final current = await repository.job(job.id);
      if (!mounted) return;
      if (current.status != 'aktif' ||
          current.mitraId?.trim().isNotEmpty != true) {
        ref.invalidate(studentJobProvider(job.id));
        _message('Lowongan tidak lagi menerima lamaran melalui PathFinder.');
        return;
      }
      setState(() => _posting = true);
      await repository.apply(job.id);
      if (!mounted) return;
      ref.invalidate(studentApplicationsProvider);
      setState(() => _sent = true);
      _message('Lamaran berhasil dikirim.');
    } catch (error) {
      if (mounted) _message(ErrorMapper.fromObject(error).message);
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _posting = false;
        });
      }
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openSource(Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The system may have no handler for this link.
    }
    if (mounted) _message('Tautan lowongan tidak dapat dibuka.');
  }

  Widget _actions(JobVacancy job) {
    if (job.status != 'aktif') return const Text('Lowongan ditutup.');
    if (job.mitraId?.trim().isNotEmpty == true) {
      final applications = ref.watch(studentApplicationsProvider);
      if (!_sent && !_submitting) {
        if (applications.isLoading) return const StudentLoading();
        if (applications.hasError) {
          return StudentRetry(
            error: applications.error!,
            onRetry: () => ref.invalidate(studentApplicationsProvider),
          );
        }
        final items = applications.requireValue;
        if (items.any((item) => item.status == 'accepted')) {
          return const Text(
            'Kamu sudah diterima magang dan tidak dapat melamar lagi.',
          );
        }
        if (items.any((item) => item.status == 'pending')) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tunggu keputusan lamaran aktif sebelum melamar lagi.',
              ),
              TextButton(
                onPressed: () => ref.invalidate(studentApplicationsProvider),
                child: const Text('Perbarui Status Lamaran'),
              ),
            ],
          );
        }
      }
      return FilledButton(
        onPressed: _submitting || _sent ? null : () => _apply(job),
        child: Text(
          _sent
              ? 'Lamaran Terkirim'
              : _submitting
              ? 'Memproses…'
              : 'Lamar Sekarang',
        ),
      );
    }
    final url = studentHttpUrl(job.sourceUrl);
    return url == null
        ? const Text('Pendaftaran langsung tidak tersedia.')
        : OutlinedButton(
            onPressed: () => _openSource(url),
            child: const Text('Buka Situs Lowongan'),
          );
  }

  @override
  Widget build(BuildContext context) {
    final provider = studentJobProvider(widget.jobId);
    final state = ref.watch(provider);
    final scores = ref.watch(studentMatchScoresProvider);
    return PopScope(
      canPop: !_posting,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Detail Magang',
            style: GoogleFonts.sen(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(color: const Color(0xFFE2E8F0), height: 1),
          ),
        ),
        body: state.when(
          loading: StudentLoading.new,
          error: (error, _) => StudentRetry(
            error: error,
            onRetry: () => ref.invalidate(provider),
          ),
          data: (job) => _detail(
            job,
            job.status == 'aktif' && job.id == widget.jobId
                ? scores[job.id]
                : null,
          ),
        ),
      ),
    );
  }

  Widget _detail(JobVacancy job, int? score) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _HeaderCard(job: job),
      if (score != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            '$score% Cocok dengan Ceritamu',
            style: GoogleFonts.sen(),
          ),
        ),
      const SizedBox(height: 16),
      _SectionCard(
        title: 'Deskripsi Posisi',
        child: Text(
          [
            job.category,
            job.description,
          ].where((value) => value.isNotEmpty).join('\n\n'),
          style: GoogleFonts.sen(
            fontSize: 13,
            color: const Color(0xFF334155),
            height: 1.55,
          ),
        ),
      ),
      const SizedBox(height: 16),
      _SectionCard(
        title: 'Syarat & Kualifikasi',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (job.requirements.isEmpty)
              Text('Tidak dicantumkan.', style: GoogleFonts.sen()),
            for (var i = 0; i < job.requirements.length; i++) ...[
              _RequirementRow(text: job.requirements[i]),
              if (i < job.requirements.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
      if (job.optionalSkills.isNotEmpty) ...[
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Keahlian Opsional',
          child: Column(
            children: [
              for (final skill in job.optionalSkills)
                _RequirementRow(text: skill),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      _actions(job),
    ],
  );
}

/// Satu baris syarat/kualifikasi dengan ikon centang.
class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF2373F4).withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 12,
            color: Color(0xFF2373F4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.sen(
              fontSize: 13,
              color: const Color(0xFF334155),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu putih pembungkus satu bagian informasi di halaman detail.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.sen(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Kartu header yang merangkum posisi, perusahaan, lokasi, dan kecocokan.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.job});

  final JobVacancy job;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF0F5FA), Color(0xFFE2EBF8)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Center(
                  child: Text(
                    job.initial,
                    style: GoogleFonts.sen(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF2373F4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: GoogleFonts.sen(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      job.company,
                      style: GoogleFonts.sen(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFF1F5F9), height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  [
                    job.location,
                    job.type,
                  ].where((value) => value.isNotEmpty).join(' • '),
                  style: GoogleFonts.sen(
                    fontSize: 12.5,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
