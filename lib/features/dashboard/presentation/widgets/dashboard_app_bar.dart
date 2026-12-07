import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Simple, compact app bar for the Home (Beranda) tab.
/// Themed surface with subtle bottom border, no heavy or unnecessary assets.
class DashboardHomeAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const DashboardHomeAppBar({
    super.key,
    this.title = 'Halo, Mahasiswa 👋',
    this.subtitle = 'Siap temukan karir IT impianmu?',
    this.actions,
  });

  final String title;
  final String subtitle;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBar(
      titleSpacing: 20,
      actions: actions,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: GoogleFonts.sen(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.sen(
              fontSize: 11,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: colors.outlineVariant, height: 1),
      ),
    );
  }
}

/// Simple, compact app bar for dashboard sub-tabs (Lowongan, Lamaran, Profil).
class DashboardTabAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const DashboardTabAppBar({super.key, required this.title, this.actions});

  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBar(
      titleSpacing: 20,
      title: Text(
        title,
        style: GoogleFonts.sen(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: colors.onSurface,
        ),
      ),
      actions: actions,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: colors.outlineVariant, height: 1),
      ),
    );
  }
}
