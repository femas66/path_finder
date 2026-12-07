import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:path_finder/features/recommendation/data/recommendation_remote_source.dart';
import 'package:path_finder/features/recommendation/data/recommendation_repository_impl.dart';
import 'package:path_finder/features/recommendation/domain/recommendation_repository.dart';

part 'recommendation_providers.g.dart';

@riverpod
RecommendationRemoteSource recommendationRemoteSource(Ref ref) {
  return RecommendationRemoteSource(ref.watch(dioClientProvider));
}

@riverpod
RecommendationRepository recommendationRepository(Ref ref) {
  final remoteSource = ref.watch(recommendationRemoteSourceProvider);
  return RecommendationRepositoryImpl(remoteSource: remoteSource);
}
