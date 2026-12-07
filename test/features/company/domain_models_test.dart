import 'package:flutter_test/flutter_test.dart';
import 'package:path_finder/features/company/domain/models/candidate_application.dart';

void main() {
  group('CandidateApplication Model', () {
    test('instantiates correctly and copyWith updates status and notes', () {
      final candidate = CandidateApplication(
        id: 'cand-1',
        jobId: 'job-1',
        jobTitle: 'Mobile Developer Intern',
        candidateName: 'Aditya Pratama',
        university: 'Institut Teknologi Bandung',
        major: 'Teknik Informatika • Semester 6',
        appliedDate: '24 Oktober 2026',
        matchScore: 94,
        status: 'Diterima',
        notes: 'Portofolio Flutter sangat relevan.',
      );

      expect(candidate.id, 'cand-1');
      expect(candidate.candidateName, 'Aditya Pratama');
      expect(candidate.status, 'Diterima');
      expect(candidate.matchScore, 94);

      final updated = candidate.copyWith(
        status: 'Ditolak',
        notes: 'Kuota posisi sudah terpenuhi.',
      );

      expect(updated.status, 'Ditolak');
      expect(updated.notes, contains('Kuota posisi sudah terpenuhi.'));
      expect(updated.candidateName, 'Aditya Pratama');
    });
  });
}
