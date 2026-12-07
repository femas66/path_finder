import 'entities/user_story.dart';

abstract class StoryRepository {
  Future<UserStory?> currentStory();

  Future<UserStory> submitStory({required String content, String? storyId});
}
