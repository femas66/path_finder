import 'entities/recommendation.dart';

abstract class RecommendationRepository {
  Future<Recommendation> generate({required DateTime consentAt});
}
