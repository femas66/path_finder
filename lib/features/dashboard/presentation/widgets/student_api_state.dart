import 'package:flutter/material.dart';

import '../../../../core/errors/error_mapper.dart';

class StudentLoading extends StatelessWidget {
  const StudentLoading({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: CircularProgressIndicator(semanticsLabel: 'Memuat data'),
    ),
  );
}

class StudentRetry extends StatelessWidget {
  const StudentRetry({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(ErrorMapper.fromObject(error).message, textAlign: TextAlign.center),
      TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
    ],
  );
}

Uri? studentHttpUrl(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      value.contains(RegExp(r'\s'))) {
    return null;
  }
  return uri;
}
