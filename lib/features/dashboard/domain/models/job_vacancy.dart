class JobVacancy {
  const JobVacancy({
    required this.id,
    required this.status,
    required this.mitraId,
    required this.sourceUrl,
    required this.title,
    required this.company,
    required this.location,
    required this.type,
    required this.description,
    required this.requirements,
    required this.optionalSkills,
    required this.category,
  });

  factory JobVacancy.fromJson(Map<String, dynamic> job) => JobVacancy(
    id: job['id'] as String,
    status: job['status'] as String,
    mitraId: job['mitra_id'] as String?,
    sourceUrl: job['source_url'] as String? ?? '',
    title: job['title'] as String,
    company: job['company'] as String,
    location: job['location'] as String,
    type: job['work_type'] as String,
    description: job['description'] as String,
    category: job['category'] as String,
    requirements: List<String>.from(job['required_skills'] as List? ?? []),
    optionalSkills: List<String>.from(job['optional_skills'] as List? ?? []),
  );

  final String id;
  final String status;
  final String? mitraId;
  final String sourceUrl;
  final String title;
  final String company;
  final String location;
  final String type;
  final String description;
  final List<String> requirements;
  final List<String> optionalSkills;
  final String category;

  String get initial {
    final clean = company.replaceFirst(
      RegExp(r'^PT\s+', caseSensitive: false),
      '',
    );
    final trimmed = clean.trim();
    return trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'IT';
  }
}
