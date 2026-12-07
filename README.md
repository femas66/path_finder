# path_finder

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

### Analisis Cerita Diri saat meninggalkan halaman

Kembali ke Beranda tidak membatalkan POST `/api/recommendations`. Notifikasi mahasiswa
menampilkan status analisis terkini selama sesi; hasil atau pesan gagal membuka
halaman rekomendasi. Jika masih menunggu di Beranda, aplikasi juga menampilkan
pemberitahuan setelah respons diterima. Logout membuang status dan hasil sesi.

Go mengembalikan hasil langsung dalam respons POST, tanpa ID tugas, endpoint
pemulihan hasil, atau FCM penyelesaian. Proses tidak dijamin berjalan saat aplikasi
ditangguhkan atau ditutup sistem. Setelah membuka ulang aplikasi, gunakan
**Analisis ulang** dari halaman rekomendasi untuk memproses cerita terakhir.
