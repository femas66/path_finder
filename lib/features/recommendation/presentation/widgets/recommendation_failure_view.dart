import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';

class RecommendationFailureView extends StatelessWidget {
  const RecommendationFailureView({
    super.key,
    this.error,
    required this.onRetry,
    required this.onEdit,
    required this.onBack,
  });

  final Object? error;
  final VoidCallback onRetry;
  final VoidCallback onEdit;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (title, message, editFirst) = switch (error) {
      null => (
        'Persetujuan diperlukan',
        'Buka rekomendasi, lalu pilih Analisis ulang untuk memberi persetujuan.',
        false,
      ),
      AppException(statusCode: 400) => (
        'Permintaan analisis ditolak',
        'Server tidak menerima permintaan analisis. '
            'Coba lagi tanpa mengirim ulang cerita.',
        false,
      ),
      NotFoundException(message: 'Story not found') => (
        'Cerita belum ditemukan',
        'Buka formulir cerita, lalu kirim ceritamu sebelum menganalisis.',
        true,
      ),
      NetworkException() => (
        'Analisis belum selesai',
        'Periksa koneksi internetmu, lalu coba lagi.',
        false,
      ),
      AppException(statusCode: 429) => (
        'Layanan analisis sedang sibuk',
        'Tunggu sebentar, lalu coba lagi.',
        false,
      ),
      _ => (
        'Analisis belum berhasil',
        'Coba lagi nanti atau kembali ke Beranda.',
        false,
      ),
    };
    final retryLabel = error == null ? 'Buka rekomendasi' : 'Coba lagi';

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(
                        error is NetworkException
                            ? Icons.wifi_off_rounded
                            : Icons.info_outline_rounded,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(title, style: theme.textTheme.headlineSmall),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: editFirst ? onEdit : onRetry,
                  child: Text(editFirst ? 'Ubah cerita' : retryLabel),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: editFirst ? onRetry : onEdit,
                  child: Text(editFirst ? retryLabel : 'Ubah cerita'),
                ),
                TextButton(
                  onPressed: onBack,
                  child: const Text('Kembali ke Beranda'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
