import 'dart:async';

import 'package:path_finder/features/company/domain/company_jobs_repository.dart';
import 'package:path_finder/features/company/domain/models/company_job.dart';

CompanyJob jobFixture([String id = 'job-1', bool closed = false]) => CompanyJob(
  id: id,
  title: 'Flutter Intern $id',
  category: jobCategories[2],
  description: 'Mengembangkan aplikasi Flutter bersama tim.',
  location: 'Bandung',
  workType: 'Hybrid',
  requiredSkills: ['Flutter', 'Dart'],
  optionalSkills: ['Git'],
  company: 'Mitra',
  status: closed ? 'ditutup' : 'aktif',
  sourceUrl: '',
);

class FakeJobsRepository implements CompanyJobsRepository {
  bool fail = false;
  bool empty = false;
  int listCalls = 0;
  bool firstClosed = false;
  final statusChanges = <(String, bool, String)>[];
  final creates = <CreateCompanyJob>[];
  Completer<CompanyJob>? pendingCreate;
  Completer<CompanyJobsPage>? pendingList;
  @override
  Future<CompanyJobsPage> list({
    int page = 1,
    int size = 10,
    bool closed = false,
  }) async {
    listCalls++;
    if (pendingList != null) return pendingList!.future;
    if (fail) throw StateError('offline');
    final items = closed
        ? [if (!empty && firstClosed) jobFixture('job-1', true)]
        : [if (!empty && !(page == 1 && firstClosed)) jobFixture('job-$page')];
    return CompanyJobsPage(
      items,
      page,
      !closed && !empty && page == 1,
      empty
          ? 0
          : closed
          ? items.length
          : (firstClosed ? 1 : 2),
    );
  }

  @override
  Future<void> setClosed(
    String id, {
    required bool closed,
    required String token,
  }) async {
    statusChanges.add((id, closed, token));
    if (fail) throw StateError('offline');
    firstClosed = closed;
  }

  @override
  Future<CompanyJob> create(CreateCompanyJob input) async {
    input.validate();
    creates.add(input);
    if (pendingCreate != null) return pendingCreate!.future;
    if (fail) throw StateError('offline');
    return jobFixture();
  }
}
