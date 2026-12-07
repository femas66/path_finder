import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/authenticated_client.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../recommendation/presentation/providers/recommendation_controller.dart';
import '../../data/student_repository.dart';
import '../../domain/models/job_vacancy.dart';

final studentRepositoryProvider = Provider.autoDispose((ref) {
  ref.watch(authControllerProvider);
  return StudentRepository(ref.watch(dioClientProvider));
});

final studentJobProvider = FutureProvider.autoDispose
    .family<JobVacancy, String>(
      (ref, id) => ref.watch(studentRepositoryProvider).job(id),
      retry: (_, _) => null,
    );

final studentApplicationsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(studentRepositoryProvider).applications(),
  retry: (_, _) => null,
);

final studentProfileProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(studentRepositoryProvider).profile(),
  retry: (_, _) => null,
);

final studentMatchScoresProvider = Provider.autoDispose<Map<String, int>>((
  ref,
) {
  final session = ref.watch(authControllerProvider).asData?.value;
  final result = ref.watch(recommendationControllerProvider).asData?.value;
  final user = session?.user;
  if (user == null ||
      !user.isMahasiswa ||
      user.id.isEmpty ||
      result == null ||
      result.studentId != user.id) {
    return const {};
  }
  return Map.unmodifiable({
    for (final item in result.items)
      if (item.matchingScore case final int score
          when score >= 0 &&
              score <= 100 &&
              item.jobId.trim().isNotEmpty &&
              item.scoreStatus == 'ok')
        item.jobId: score,
  });
});
