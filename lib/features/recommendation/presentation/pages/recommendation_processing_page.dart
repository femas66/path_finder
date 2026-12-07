import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/widgets/error_view.dart';
import '../providers/recommendation_controller.dart';
import '../widgets/ml_processing_view.dart';

class RecommendationProcessingPage extends ConsumerStatefulWidget {
  const RecommendationProcessingPage({super.key, required this.consentAt});

  final DateTime? consentAt;

  @override
  ConsumerState<RecommendationProcessingPage> createState() =>
      _RecommendationProcessingPageState();
}

class _RecommendationProcessingPageState
    extends ConsumerState<RecommendationProcessingPage> {
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    // Dijalankan setelah frame pertama agar `ref` sudah siap dan UI sempat
    // menampilkan indikator loading.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final consentAt = widget.consentAt;
    if (!mounted || consentAt == null) return;

    try {
      final result = await ref
          .read(recommendationControllerProvider.notifier)
          .generate(consentAt: consentAt);
      if (result == null) return;
    } catch (_) {
      // Kegagalan sudah tersimpan pada state controller; UI menampilkannya
      // lewat ErrorView di bawah.
      return;
    }

    if (!mounted || _leaving || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    context.go(AppRoutePaths.recommendation);
  }

  void _leave() {
    _leaving = true;
    context.go(AppRoutePaths.dashboard);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.consentAt == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analisis Cerita')),
        body: ErrorView(
          message: 'Persetujuan diperlukan sebelum menganalisis cerita.',
          onRetry: () => context.go(AppRoutePaths.recommendation),
        ),
      );
    }
    final state = ref.watch(recommendationControllerProvider);
    final isCompleted = state.hasValue && state.value != null;
    final hasError = state.hasError;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: hasError
              ? _buildError(state.error!)
              : _buildProcessing(isCompleted),
        ),
      ),
    );
  }

  Widget _buildProcessing(bool isCompleted) {
    return MlProcessingView(isCompleted: isCompleted, onLeave: _leave);
  }

  Widget _buildError(Object error) {
    final exception = ErrorMapper.fromObject(error);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorView(
              message: exception.message,
              icon: _iconFor(exception),
              onRetry: _start,
            ),
            TextButton(
              onPressed: () => context.go(AppRoutePaths.story),
              child: const Text('Ubah cerita'),
            ),
            TextButton(
              onPressed: _leave,
              child: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(AppException exception) => switch (exception) {
    NetworkException() => Icons.wifi_off_rounded,
    ServerException() => Icons.cloud_off_rounded,
    ValidationException() => Icons.edit_note_rounded,
    _ => Icons.error_outline_rounded,
  };
}
