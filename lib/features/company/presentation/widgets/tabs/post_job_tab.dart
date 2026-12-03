import 'package:flutter/material.dart';

import '../../../domain/models/company_job.dart';
import '../forms/post_job_form.dart';

class PostJobTab extends StatelessWidget {
  const PostJobTab({super.key, required this.onJobCreated});

  final ValueChanged<CompanyJob> onJobCreated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      backgroundColor: theme.brightness == Brightness.light
          ? const Color(0xFFF8FAFC)
          : colors.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Buka Peluang Magang Baru',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Isi detail posisi dan keahlian yang dibutuhkan. Semua kolom wajib diisi kecuali yang bertanda opsional.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                PostJobForm(onSubmitSuccess: onJobCreated),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
