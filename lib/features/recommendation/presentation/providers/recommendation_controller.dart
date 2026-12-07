import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/recommendation.dart';
import 'recommendation_providers.dart';

part 'recommendation_controller.g.dart';

/// Mengelola satu siklus analisis rekomendasi.
///
/// `keepAlive` wajib: halaman memanggil controller lewat `ref.read` tanpa
/// listener. Tanpa ini provider di-dispose saat request masih berjalan dan
/// `state = await ...` akan melempar error "Ref after dispose".
@Riverpod(keepAlive: true)
class RecommendationController extends _$RecommendationController {
  int _request = 0;

  @override
  FutureOr<Recommendation?> build() => null;

  Future<Recommendation?> generate({required DateTime consentAt}) async {
    final request = ++_request;
    state = const AsyncLoading();
    final repository = ref.read(recommendationRepositoryProvider);
    final result = await AsyncValue.guard(
      () => repository.generate(consentAt: consentAt),
    );
    if (!ref.mounted || request != _request) return null;
    state = result;
    if (result.hasError) throw result.error!;
    return result.value;
  }

  void reset() {
    ++_request;
    state = const AsyncData(null);
  }
}
