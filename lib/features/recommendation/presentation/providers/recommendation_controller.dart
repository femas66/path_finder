import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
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
  FutureOr<Recommendation?> build() {
    ref.watch(authControllerProvider);
    ++_request;
    return null;
  }

  Future<Recommendation?> generate({required DateTime consentAt}) async {
    if (state.isLoading) return null;
    final session = ref.read(authControllerProvider).asData?.value;
    if (session == null ||
        !session.user.isMahasiswa ||
        session.user.id.isEmpty) {
      const error = UnauthorizedException();
      state = AsyncError(error, StackTrace.current);
      throw error;
    }
    final request = ++_request;
    state = const AsyncLoading();
    final repository = ref.read(recommendationRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      final response = await repository.generate(consentAt: consentAt);
      if (response.studentId != session.user.id) {
        throw const UnexpectedException();
      }
      return response;
    });
    if (!ref.mounted || request != _request) return null;
    if (ref.read(authControllerProvider).asData?.value != session) return null;
    state = result;
    if (result.hasError) throw result.error!;
    return result.value;
  }

  void reset() {
    ++_request;
    state = const AsyncData(null);
  }
}
