import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:path_finder/features/auth/presentation/providers/authenticated_client.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/story/domain/entities/user_story.dart';
import 'package:path_finder/features/story/data/story_remote_source.dart';
import 'package:path_finder/features/story/data/story_repository_impl.dart';
import 'package:path_finder/features/story/domain/story_repository.dart';

part 'story_providers.g.dart';

@riverpod
StoryRemoteSource storyRemoteSource(Ref ref) {
  return StoryRemoteSource(ref.watch(dioClientProvider));
}

@riverpod
StoryRepository storyRepository(Ref ref) {
  final remoteSource = ref.watch(storyRemoteSourceProvider);
  return StoryRepositoryImpl(remoteSource: remoteSource);
}

@Riverpod(retry: _noStoryRetry)
Future<UserStory?> currentStory(Ref ref) {
  ref.watch(authControllerProvider);
  return ref.watch(storyRepositoryProvider).currentStory();
}

Duration? _noStoryRetry(int _, Object _) => null;
