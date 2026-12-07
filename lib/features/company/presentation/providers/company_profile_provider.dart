import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../auth/domain/entities/auth_session.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../auth/presentation/providers/authenticated_client.dart';
import '../../data/company_profile_repository.dart';

final companyProfileRepositoryProvider = Provider.autoDispose(
  (ref) => CompanyProfileRepository(ref.watch(dioClientProvider)),
);

final companyProfileProvider = FutureProvider.autoDispose<void>((ref) async {
  final identity = ref.watch(
    authControllerProvider.select((auth) {
      final session = auth.asData?.value;
      return session?.user.isMitra == true
          ? (session!.token, session.user.id)
          : null;
    }),
  );
  if (identity == null) throw const UnauthorizedException();
  final session = ref.read(authControllerProvider).asData!.value!;
  final profile = await ref
      .watch(companyProfileRepositoryProvider)
      .profile(session);
  if (ref.mounted) {
    ref
        .read(authControllerProvider.notifier)
        .applyMitraProfile(session, profile);
  }
}, retry: (_, _) => null);

Future<void> saveCompanyProfile(
  WidgetRef ref,
  AuthSession expected,
  Map<String, String> changes, {
  bool onboarding = false,
}) async {
  if (!expected.user.isMitra ||
      (onboarding && !expected.user.needsMitraOnboarding) ||
      !identical(ref.read(authControllerProvider).asData?.value, expected)) {
    throw const UnauthorizedException(
      message: 'Profil telah berubah. Buka kembali formulir.',
    );
  }
  final profile = await ref
      .read(companyProfileRepositoryProvider)
      .profile(expected, changes: changes, onboarding: onboarding);
  if (!ref.context.mounted) return;
  if (!ref
      .read(authControllerProvider.notifier)
      .applyMitraProfile(expected, profile)) {
    throw const UnauthorizedException(
      message: 'Profil telah berubah. Muat ulang profil.',
    );
  }
}
