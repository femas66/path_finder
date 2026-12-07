import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:path_finder/features/auth/presentation/providers/auth_controller.dart';
import 'package:path_finder/features/story/domain/entities/user_story.dart';

import 'story_providers.dart';

part 'story_controller.g.dart';

/// Menyimpan cerita diri terakhir yang berhasil dikirim ke backend.
///
/// `null` berarti pengguna belum mengirim cerita pada sesi ini.
///
/// `keepAlive` wajib: halaman memanggil controller lewat `ref.read`, tanpa
/// listener. Tanpa ini provider di-dispose saat request masih berjalan dan
/// `state = await ...` akan melempar error "Ref after dispose".
@Riverpod(keepAlive: true)
class StoryController extends _$StoryController {
  @override
  FutureOr<UserStory?> build() {
    ref.watch(authControllerProvider);
    return null;
  }

  /// Mengirim cerita dan mengembalikan hasilnya.
  ///
  /// Melempar `AppException` bila gagal, sehingga UI bisa menampilkan pesan
  /// dari [ErrorMapper].
  Future<UserStory?> submit(String content, {String? storyId}) async {
    final session = ref.read(authControllerProvider).asData?.value;
    state = const AsyncLoading();
    final repository = ref.read(storyRepositoryProvider);

    final result = await AsyncValue.guard(
      () => repository.submitStory(content: content, storyId: storyId),
    );
    if (!ref.mounted ||
        ref.read(authControllerProvider).asData?.value != session) {
      return null;
    }
    state = result;
    if (result.hasError) throw result.error!;
    return result.value;
  }

  void reset() {
    state = const AsyncData(null);
  }
}
