class JobVacancy {
  const JobVacancy({
    required this.title,
    required this.company,
    required this.location,
    required this.type,
    required this.description,
    required this.requirements,
    required this.optionalSkills,
    required this.category,
  });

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
