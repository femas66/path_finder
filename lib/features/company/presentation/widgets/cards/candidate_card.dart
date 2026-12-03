import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/models/candidate_application.dart';

String statusLabel(String status) => switch (status) {
  'pending' => 'Menunggu',
  'accepted' => 'Diterima',
  'rejected' => 'Ditolak',
  _ => status,
};

class CandidateCard extends StatelessWidget {
  const CandidateCard({
    super.key,
    required this.candidate,
    required this.onStatusChanged,
    this.busy = false,
    this.saving = false,
  });
  final CandidateApplication candidate;
  final ValueChanged<String> onStatusChanged;
  final bool busy;
  final bool saving;

  Future<void> _openCv(BuildContext context) async {
    final uri = Uri.tryParse(candidate.cvUrl?.trim() ?? '');
    try {
      if (uri == null ||
          !['https', 'http'].contains(uri.scheme) ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        throw const FormatException('Invalid CV URL');
      }
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('Cannot open CV');
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'CV tidak dapat dibuka. Periksa tautan atau coba lagi.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final supporting = text.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final hasCv = candidate.cvUrl?.trim().isNotEmpty == true;
    final (background, foreground) = switch (candidate.status) {
      'pending' => (colors.tertiaryContainer, colors.onTertiaryContainer),
      'accepted' => (colors.primaryContainer, colors.onPrimaryContainer),
      'rejected' => (colors.errorContainer, colors.onErrorContainer),
      _ => (colors.surfaceContainerHigh, colors.onSurface),
    };
    return Card(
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
            Semantics(
              header: true,
              child: Text(
                candidate.candidateName,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (candidate.email.isNotEmpty)
              Text(candidate.email, style: supporting),
            const SizedBox(height: 8),
            Text(candidate.jobTitle, style: text.titleSmall),
            if (candidate.appliedDate.isNotEmpty)
              Text('Melamar ${candidate.appliedDate}', style: supporting),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    statusLabel(candidate.status),
                    style: text.labelMedium?.copyWith(color: foreground),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: hasCv ? () => _openCv(context) : null,
              icon: Icon(
                hasCv ? Icons.open_in_new : Icons.description_outlined,
              ),
              label: Text(hasCv ? 'Lihat CV' : 'CV tidak tersedia'),
            ),
            if (candidate.canDecide) ...[
              const Divider(),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton.tonal(
                    onPressed: busy
                        ? null
                        : () => _confirm(context, 'accepted'),
                    child: const Text('Terima'),
                  ),
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => _confirm(context, 'rejected'),
                    child: const Text('Tolak'),
                  ),
                ],
              ),
            ] else
              Text('Status final — terkunci', style: supporting),
            if (saving)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(
                  semanticsLabel: 'Menyimpan keputusan',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          '${status == 'accepted' ? 'Terima' : 'Tolak'} ${candidate.candidateName}?',
        ),
        content: const Text('Keputusan ini final dan tidak dapat diubah.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) onStatusChanged(status);
  }
}
