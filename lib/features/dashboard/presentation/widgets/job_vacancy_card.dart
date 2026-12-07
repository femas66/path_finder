import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class JobVacancyCard extends StatelessWidget {
  const JobVacancyCard({
    super.key,
    required this.title,
    required this.company,
    required this.location,
    this.type,
    this.matchScore,
    this.description,
    this.logo,
    this.onTap,
    this.onApply,
  });

  final String title;
  final String company;
  final String location;
  final String? type;
  final int? matchScore;
  final String? description;
  final Widget? logo;
  final VoidCallback? onTap;
  final VoidCallback? onApply;

  Widget _buildLogo(ColorScheme colors) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Center(
          child:
              logo ??
              Text(
                _getInitial(company),
                style: GoogleFonts.sen(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.onPrimaryContainer,
                ),
              ),
        ),
      ),
    );
  }

  String _getInitial(String name) {
    final cleanName = name
        .replaceFirst(RegExp(r'^PT\s+', caseSensitive: false), '')
        .trim();
    return cleanName.isNotEmpty ? cleanName[0].toUpperCase() : 'IT';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const double paddingValue = 12.0;

    // Inner White Card (Card Lowongan)
    final cardContent = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Stack(
        children: [
          // Background Asset: Concentric Quarter Circles in Top-Right Corner
          Positioned(
            top: -28,
            right: -28,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.04),
              ),
            ),
          ),
          Positioned(
            top: -14,
            right: -14,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.08),
              ),
            ),
          ),

          // Main Card Content
          Padding(
            padding: const EdgeInsets.all(paddingValue),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo 1:1 di kiri, jarak atas, kiri, dan bawah sama (paddingValue)
                  _buildLogo(colors),
                  const SizedBox(width: 14),
                  // Sisi kanan: Title (bold di atas), Nama Perusahaan, Lokasi
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.sen(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          company,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.sen(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                type != null ? '$location • $type' : location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.sen(
                                  fontSize: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Center(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // If matchScore exists, wrap in parent card with top banner visible
    if (matchScore != null) {
      final parentCard = Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card Parent (Hanya kelihatan di bagian atas)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, size: 13, color: colors.onPrimary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '$matchScore% Cocok dengan Ceritamu',
                      style: GoogleFonts.sen(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: colors.onPrimary,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Child Card Lowongan (Card putih di dalamnya)
            cardContent,
          ],
        ),
      );

      if (onTap != null || onApply != null) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap ?? onApply,
            borderRadius: BorderRadius.circular(18),
            child: parentCard,
          ),
        );
      }

      return parentCard;
    }

    // Default standalone card when no matchScore
    if (onTap != null || onApply != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ?? onApply,
          borderRadius: BorderRadius.circular(16),
          child: cardContent,
        ),
      );
    }

    return cardContent;
  }
}
