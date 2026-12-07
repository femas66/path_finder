import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../../core/errors/error_mapper.dart';
import '../../../../auth/domain/entities/auth_session.dart';
import '../../../../auth/presentation/providers/auth_controller.dart';
import '../../providers/company_profile_provider.dart';
import '../forms/edit_company_profile_sheet.dart';

class CompanyProfileTab extends ConsumerWidget {
  const CompanyProfileTab({super.key});

  Future<void> _openEditProfile(
    BuildContext context,
    WidgetRef ref,
    AuthSession session,
  ) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => EditCompanyProfileSheet(
        initialProfile: session.user,
        onSave: (changes) => saveCompanyProfile(ref, session, changes),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil perusahaan berhasil diperbarui'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final load = ref.watch(companyProfileProvider);
    final session = ref.watch(authControllerProvider).asData?.value;
    final data = session?.user.isMitra == true ? session!.user : null;
    Future<void> refresh() async {
      try {
        ref.invalidate(companyProfileProvider);
        await ref.read(companyProfileProvider.future);
      } catch (_) {
        // The retry state below reports the request error.
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            _card([
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFF2373F4)
                        .withValues(alpha: 0.1),
                    child: const Icon(
                      Icons.business_rounded,
                      size: 34,
                      color: Color(0xFF2373F4),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profil Perusahaan',
                          style: GoogleFonts.sen(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        if (data?.name.trim().isNotEmpty == true)
                          Text(
                            data!.name,
                            style: GoogleFonts.sen(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        if (data?.industry?.trim().isNotEmpty == true)
                          Text(
                            data!.industry!,
                            style: GoogleFonts.sen(
                              fontSize: 12,
                              color: const Color(0xFF475569),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (load.isLoading) ...[
                const SizedBox(height: 14),
                const LinearProgressIndicator(
                  semanticsLabel: 'Memuat profil perusahaan',
                ),
              ] else if (load.hasError) ...[
                const SizedBox(height: 14),
                Text(ErrorMapper.fromObject(load.error!).message),
                TextButton(onPressed: refresh, child: const Text('Coba Lagi')),
              ] else if (session != null && data?.isMitra == true) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('edit_company_profile_button'),
                    onPressed: () => _openEditProfile(context, ref, session),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: Text(
                      'Edit Profil Perusahaan',
                      style: GoogleFonts.sen(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2373F4),
                      side: const BorderSide(color: Color(0xFF2373F4)),
                      backgroundColor: const Color(0xFFF0F6FF),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
            if (load.hasValue && !load.hasError && data?.isMitra == true) ...[
              const SizedBox(height: 16),
              _card([
                Text(
                  'Informasi Perusahaan',
                  style: GoogleFonts.sen(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Lokasi', data!.location ?? ''),
                _buildInfoRow('Alamat Kantor', data.address ?? ''),
                _buildInfoRow('Email Akun', data.email),
                _buildInfoRow('Nomor Telepon', data.phone ?? ''),
                _buildInfoRow('Situs Web', data.website ?? ''),
                _buildInfoRow('Deskripsi', data.description ?? ''),
                _buildInfoRow('URL Foto Profil', data.profilePicture ?? ''),
                if (data.isProfileCompleted == false)
                  const Text(
                    'Profil belum lengkap. Isi nama, alamat, dan bidang industri.',
                  ),
              ]),
            ],
            const SizedBox(height: 20),
            // Logout Button
            OutlinedButton.icon(
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).logout(),
              icon: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFDC2626),
                size: 18,
              ),
              label: Text(
                'Keluar dari Akun',
                style: GoogleFonts.sen(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFDC2626),
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFFEE2E2)),
                backgroundColor: const Color(0xFFFEF2F2),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.sen(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value.trim().isEmpty ? 'Belum diisi' : value,
              style: GoogleFonts.sen(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
