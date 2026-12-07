import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:introduction_screen/introduction_screen.dart';

import '../../../../app/router.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  void _onIntroEnd(BuildContext context) {
    context.go(AppRoutePaths.login);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pageDecoration = PageDecoration(
      titleTextStyle: GoogleFonts.sen(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
        letterSpacing: -0.4,
      ),
      bodyTextStyle: GoogleFonts.sen(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: colors.onSurfaceVariant,
        height: 1.5,
      ),
      bodyPadding: const EdgeInsets.symmetric(horizontal: 24),
      titlePadding: const EdgeInsets.only(top: 16, bottom: 8),
      imagePadding: const EdgeInsets.only(top: 16),
      pageColor: colors.surface,
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: IntroductionScreen(
          globalBackgroundColor: colors.surface,
          allowImplicitScrolling: true,
          pages: [
            // Slide 1: Bingung Menentukan Jalur IT?
            PageViewModel(
              title: 'Bingung Menentukan Jalur IT?',
              body: 'Dunia teknologi begitu luas. Mengetahui bidang mana yang paling cocok dengan minat dan potensimu sering kali membingungkan.',
              image: Image.asset(
                'assets/onboarding/undraw_ask-online_8zdn.png',
                height: 220,
                fit: BoxFit.contain,
              ),
              decoration: pageDecoration,
            ),

            // Slide 2: Cukup Ceritakan Dirimu
            PageViewModel(
              title: 'Cukup Ceritakan Dirimu',
              body: 'Tanpa tes teknis yang kaku, ceritakan minat, hobi, dan caramu menyelesaikan masalah dengan bahasamu sendiri.',
              image: Image.asset(
                'assets/onboarding/undraw_casual-browsing_c09r.png',
                height: 220,
                fit: BoxFit.contain,
              ),
              decoration: pageDecoration,
            ),

            // Slide 3: Rekomendasi Lowongan Magang
            PageViewModel(
              title: 'Rekomendasi Lowongan Magang',
              body: 'Setelah kamu setuju, PathFinder mencocokkan keahlian dalam ceritamu dengan lowongan dan menampilkan hasil yang tersedia.',
              image: Image.asset(
                'assets/onboarding/undraw_career-growth_wjul.png',
                height: 220,
                fit: BoxFit.contain,
              ),
              decoration: pageDecoration,
            ),
          ],
          onDone: () => _onIntroEnd(context),
          onSkip: () => _onIntroEnd(context),
          showSkipButton: true,
          skip: Text(
            'Lewati',
            style: GoogleFonts.sen(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
          ),
          next: Icon(
            Icons.arrow_forward_rounded,
            size: 20,
            color: colors.primary,
          ),
          done: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Mulai',
              style: GoogleFonts.sen(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colors.onPrimary,
              ),
            ),
          ),
          dotsDecorator: DotsDecorator(
            size: const Size.square(8.0),
            activeSize: const Size(22.0, 8.0),
            activeColor: colors.primary,
            color: colors.outlineVariant,
            spacing: const EdgeInsets.symmetric(horizontal: 4.0),
            activeShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4.0),
            ),
          ),
        ),
      ),
    );
  }
}
