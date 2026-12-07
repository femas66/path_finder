import 'package:path_finder/features/recommendation/domain/entities/recommendation.dart';
import 'package:path_finder/features/recommendation/domain/recommendation_repository.dart';

import 'recommendation_remote_source.dart';

class RecommendationRepositoryImpl implements RecommendationRepository {
  RecommendationRepositoryImpl({required this.remoteSource});

  final RecommendationRemoteSource remoteSource;

  @override
  Future<Recommendation> generate({required DateTime consentAt}) async {
    final response = await remoteSource.generate(consentAt: consentAt);
    return response.data!.toEntity();
  }
}
