import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../providers/recommendation_controller.dart';
import '../widgets/ml_processing_view.dart';
import '../widgets/recommendation_failure_view.dart';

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
      // Kegagalan sudah tersimpan pada state controller.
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
        body: SafeArea(
          child: RecommendationFailureView(
            onRetry: () => context.go(AppRoutePaths.recommendation),
            onEdit: () => context.go(AppRoutePaths.story),
            onBack: _leave,
          ),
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
              ? RecommendationFailureView(
                  error: state.error,
                  onRetry: _start,
                  onEdit: () => context.go(AppRoutePaths.story),
                  onBack: _leave,
                )
              : _buildProcessing(isCompleted),
        ),
      ),
    );
  }

  Widget _buildProcessing(bool isCompleted) {
    return MlProcessingView(isCompleted: isCompleted, onLeave: _leave);
  }
}
