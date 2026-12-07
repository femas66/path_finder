import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/entities/auth_user.dart';
import '../features/auth/presentation/providers/auth_controller.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/mitra_invitation_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/company/presentation/pages/company_dashboard_page.dart';
import '../features/company/presentation/pages/mitra_profile_onboarding_page.dart';
import '../features/company/presentation/pages/company_notifications_page.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/dashboard/presentation/pages/job_detail_page.dart';
import '../features/dashboard/presentation/pages/student_profile_page.dart';
import '../features/dashboard/presentation/pages/student_notifications_page.dart';
import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/recommendation/presentation/pages/recommendation_page.dart';
import '../features/recommendation/presentation/pages/recommendation_processing_page.dart';
import '../features/splash/presentation/pages/splash_page.dart';
import '../features/story/presentation/pages/story_page.dart';

abstract class AppRoutePaths {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String dashboard = '/dashboard';
  static const String mitraInvitation = '/mitra-invitation';
  static const String mitraProfileOnboarding = '/mitra-profile-onboarding';
  static const String companyDashboard = '/company-dashboard';
  static const String companyNotifications = '$companyDashboard/notifications';
  static const String jobDetail = '/job-detail';
  static String job(String id) => '$jobDetail/${Uri.encodeComponent(id)}';
  static const String studentNotifications = '$dashboard/notifications';
  static const String studentProfile = '$dashboard/profile';
  static const String story = '/story';
  static const String recommendation = '/recommendation';
  static const String recommendationProcessing = '/recommendation/processing';

  static String? homeFor(AuthUser? user) => switch (user?.role) {
    AuthRoles.mitra =>
      user!.needsMitraOnboarding ? mitraProfileOnboarding : companyDashboard,
    AuthRoles.mahasiswa => dashboard,
    _ => null,
  };
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutePaths.splash,
    redirect: (context, state) async {
      final path = state.fullPath ?? state.uri.path;
      final auth = ref.read(authControllerProvider);
      final isSplash = path == AppRoutePaths.splash || path == '/';
      if (auth.isLoading && isSplash) {
        return path == '/' ? AppRoutePaths.splash : null;
      }

      final session = auth.isLoading
          ? await ref
                .read(authControllerProvider.future)
                .then((value) => value, onError: (Object _) => null)
          : auth.asData?.value;
      final home = session == null || session.token.trim().isEmpty
          ? null
          : AppRoutePaths.homeFor(session.user);
      if (isSplash) return home ?? AppRoutePaths.onboarding;
      if (home == AppRoutePaths.mitraProfileOnboarding) {
        return path == home ? null : home;
      }

      switch (path) {
        case AppRoutePaths.onboarding:
        case AppRoutePaths.login:
        case AppRoutePaths.mitraInvitation:
        case AppRoutePaths.forgotPassword:
          return home;
        case AppRoutePaths.register:
          return session?.user.isMahasiswa == true && home != null
              ? AppRoutePaths.story
              : home;
        case AppRoutePaths.mitraProfileOnboarding:
          return home ?? AppRoutePaths.login;
        case AppRoutePaths.companyDashboard:
        case AppRoutePaths.companyNotifications:
          return home == AppRoutePaths.companyDashboard
              ? null
              : home ?? AppRoutePaths.login;
        case AppRoutePaths.jobDetail:
          return home ?? AppRoutePaths.login;
        case AppRoutePaths.dashboard:
        case '${AppRoutePaths.jobDetail}/:id':
        case AppRoutePaths.studentNotifications:
        case AppRoutePaths.studentProfile:
        case AppRoutePaths.story:
        case AppRoutePaths.recommendation:
        case AppRoutePaths.recommendationProcessing:
          if (home != AppRoutePaths.dashboard) {
            return home ?? AppRoutePaths.login;
          }
          return null;
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: AppRoutePaths.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutePaths.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutePaths.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutePaths.mitraInvitation,
        builder: (context, state) => const MitraInvitationPage(),
      ),
      GoRoute(
        path: AppRoutePaths.mitraProfileOnboarding,
        builder: (context, state) => const MitraProfileOnboardingPage(),
      ),
      GoRoute(
        path: AppRoutePaths.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutePaths.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutePaths.dashboard,
        builder: (context, state) => const DashboardPage(),
      ),
      GoRoute(
        path: AppRoutePaths.companyDashboard,
        builder: (context, state) => const CompanyDashboardPage(),
        routes: [
          GoRoute(
            path: 'notifications',
            builder: (context, state) => const CompanyNotificationsPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutePaths.jobDetail,
        redirect: (_, _) => AppRoutePaths.dashboard,
      ),
      GoRoute(
        path: '${AppRoutePaths.jobDetail}/:id',
        builder: (context, state) =>
            JobDetailPage(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutePaths.studentNotifications,
        builder: (context, state) => const StudentNotificationsPage(),
      ),
      GoRoute(
        path: AppRoutePaths.studentProfile,
        builder: (context, state) => const StudentProfilePage(),
      ),
      GoRoute(
        path: AppRoutePaths.story,
        builder: (context, state) => const StoryPage(),
      ),
      GoRoute(
        path: AppRoutePaths.recommendation,
        builder: (context, state) => const RecommendationPage(),
        routes: [
          GoRoute(
            path: 'processing',
            builder: (context, state) => RecommendationProcessingPage(
              consentAt: state.extra is DateTime
                  ? state.extra as DateTime
                  : null,
            ),
          ),
        ],
      ),
    ],
  );
  ref.listen(authControllerProvider, (_, next) {
    if (!next.isLoading) router.refresh();
  });
  ref.onDispose(router.dispose);
  return router;
});
