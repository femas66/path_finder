import 'models/company_job.dart';

abstract interface class CompanyJobsRepository {
  Future<CompanyJobsPage> list({
    int page = 1,
    int size = 10,
    bool closed = false,
  });
  Future<void> setClosed(
    String id, {
    required bool closed,
    required String token,
  });
  Future<CompanyJob> create(CreateCompanyJob input);
  Future<CompanyJob> update(
    CompanyJob original,
    CreateCompanyJob input, {
    required String token,
  });
  Future<void> delete(String id, {required String token});
}

class CompanyJobsPage {
  const CompanyJobsPage(this.items, this.page, this.hasMore, this.total);
  final List<CompanyJob> items;
  final int page;
  final bool hasMore;
  final int total;
}
