// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'student_jobs_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(studentJobs)
final studentJobsProvider = StudentJobsFamily._();

final class StudentJobsProvider
    extends
        $FunctionalProvider<
          AsyncValue<StudentJobsPage>,
          StudentJobsPage,
          FutureOr<StudentJobsPage>
        >
    with $FutureModifier<StudentJobsPage>, $FutureProvider<StudentJobsPage> {
  StudentJobsProvider._({
    required StudentJobsFamily super.from,
    required (int, String, String) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'studentJobsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$studentJobsHash();

  @override
  String toString() {
    return r'studentJobsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<StudentJobsPage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<StudentJobsPage> create(Ref ref) {
    final argument = this.argument as (int, String, String);
    return studentJobs(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is StudentJobsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$studentJobsHash() => r'90c7d46bb57fbbb6a7db70add81cd9e8bcdabf34';

final class StudentJobsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<StudentJobsPage>,
          (int, String, String)
        > {
  StudentJobsFamily._()
    : super(
        retry: _noRetry,
        name: r'studentJobsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  StudentJobsProvider call(int page, String search, String category) =>
      StudentJobsProvider._(argument: (page, search, category), from: this);

  @override
  String toString() => r'studentJobsProvider';
}
