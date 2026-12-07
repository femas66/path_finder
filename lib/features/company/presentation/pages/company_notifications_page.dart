import 'package:flutter/material.dart';

class CompanyNotificationsPage extends StatelessWidget {
  const CompanyNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Notifikasi mitra belum tersedia. Buka tab Kandidat untuk melihat lamaran.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
