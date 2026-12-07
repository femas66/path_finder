import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/network_providers.dart';
import '../../data/student_repository.dart';
import '../../domain/models/job_vacancy.dart';

final studentRepositoryProvider = Provider.autoDispose(
  (ref) => StudentRepository(ref.watch(dioClientProvider)),
);

final studentJobProvider = FutureProvider.autoDispose
    .family<JobVacancy, String>(
      (ref, id) => ref.watch(studentRepositoryProvider).job(id),
    );

final studentApplicationsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(studentRepositoryProvider).applications(),
);

final studentProfileProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(studentRepositoryProvider).profile(),
);
