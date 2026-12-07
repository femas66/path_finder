import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

class CompanyNotificationsPage extends StatelessWidget {
  const CompanyNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Match the intentionally light company portal, even on a dark device.
    final theme = AppTheme.lightTheme;
    final colors = theme.colorScheme;
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Notifikasi')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 40,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Notifikasi mitra belum tersedia',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Buka tab Kandidat untuk melihat lamaran.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
