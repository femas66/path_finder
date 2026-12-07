import 'package:flutter/material.dart';

/// Go returns the result in one response; there are no progress events.
class MlProcessingView extends StatelessWidget {
  const MlProcessingView({super.key, this.isCompleted = false, this.onLeave});

  final bool isCompleted;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isCompleted)
                Icon(
                  Icons.check_circle_outline,
                  size: 40,
                  color: theme.colorScheme.primary,
                )
              else
                const CircularProgressIndicator(
                  semanticsLabel: 'Menunggu hasil analisis',
                ),
              const SizedBox(height: 24),
              Semantics(
                liveRegion: true,
                child: Text(
                  isCompleted ? 'Analisis selesai' : 'Menganalisis ceritamu',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isCompleted ? 'Hasil analisis siap dibuka.' : 'Menunggu hasil dari server. Durasi analisis bisa berbeda-beda.',
                textAlign: TextAlign.center,
              ),
              if (onLeave != null && !isCompleted) ...[
                const SizedBox(height: 16),
                const Text(
                  'Kamu bisa kembali ke Beranda. Cek Status Analisis selama aplikasi tetap berjalan.',
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: onLeave,
                  child: const Text('Kembali ke Beranda'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
