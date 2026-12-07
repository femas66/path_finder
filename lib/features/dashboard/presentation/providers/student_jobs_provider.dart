import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/providers/authenticated_client.dart';
import '../../data/student_jobs_repository.dart';

part 'student_jobs_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

@Riverpod(retry: _noRetry)
Future<StudentJobsPage> studentJobs(
  Ref ref,
  int page,
  String search,
  String category,
) =>
    StudentJobsRepository(ref.watch(dioClientProvider))
        .list(page: page, search: search, category: category);
