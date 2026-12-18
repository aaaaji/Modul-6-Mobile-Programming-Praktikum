# Teman Memasak — Login, API, dan Timer

Aplikasi Flutter katalog resep dengan login server, pencarian, kategori, favorit,
dan timer memasak yang terhubung langsung dengan resep. Backend Python sudah
termasuk; tidak membutuhkan API key atau instalasi paket Python tambahan.

## Jalankan di Android emulator (paling cepat)

Persiapan: Flutter SDK dengan Dart >=3.3, Android Studio/emulator, Python >=3.10.
Buka terminal di folder proyek yang berisi `pubspec.yaml`.

1. Jalankan server di terminal pertama:

   ```sh
   python backend/server.py
   ```

   Pada Windows, gunakan `py backend/server.py` jika perintah `python` tidak tersedia.
   Biarkan terminal server tetap terbuka.

2. Jalankan Flutter di terminal kedua:

   ```sh
   flutter pub get
   flutter run
   ```

   Default API Android emulator: `http://10.0.2.2:8000`.

3. Login dengan **username `chef`** dan **password `masak123`**.
4. Pilih resep → **Mulai Memasak**. Halaman Timer terbuka, memilih menu tersebut,
   memasang durasi resep, dan langsung menghitung mundur setiap detik.

## Jalankan di HP Android fisik

Hubungkan komputer dan HP ke jaringan Wi-Fi yang sama. Jalankan server seperti di atas,
lalu ganti contoh alamat di bawah dengan IP LAN komputer (lihat `ipconfig` pada Windows):

```sh
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

Izinkan koneksi ke port 8000 pada firewall komputer. `localhost` pada HP menunjuk HP,
bukan komputer server. HTTP lokal diizinkan hanya pada build debug/profile Android.
Untuk build release gunakan backend yang dihosting melalui HTTPS:

```sh
flutter build apk --dart-define=API_BASE_URL=https://alamat-server-anda
```

Backend dalam ZIP belum dihosting. Jangan gunakan alamat contoh HTTPS secara literal.
Proyek ini menyertakan konfigurasi Android; platform lain membutuhkan konfigurasi
Flutter platform tersebut. Kode request memakai `http`, sehingga tidak bergantung pada `dart:io`.

## Login dan sesi

- Login memeriksa username/password melalui `POST /api/login`.
- Form memvalidasi isian, menyembunyikan password, menampilkan proses dan pesan gagal.
- Server menerbitkan token acak yang berlaku 24 jam. Daftar resep memerlukan token.
- Sesi aplikasi disimpan di memori; membuka ulang aplikasi memerlukan login kembali.
- Tombol Keluar meminta konfirmasi, menghentikan timer, menghapus favorit sementara,
  dan membatalkan sesi di server bila server dapat dihubungi.
- Jika server gagal dihubungi, sesi lokal tetap dihapus; token server akan kedaluwarsa.
- Jika sesi habis ketika memuat resep, gunakan **Kembali ke login** pada halaman error.
- Server demo memiliki satu akun. Untuk mengganti akun, atur `DEMO_USERNAME` dan
  `DEMO_PASSWORD` sebelum menjalankan server (akun yang tertulis di layar tetap contoh).
- Sesi server hilang ketika server direstart. Server ini ditujukan untuk tugas/demo;
  belum menyediakan registrasi, database pengguna, rate limiting, atau pemulihan password.

## API yang disertakan

Base URL lokal: `http://localhost:8000`.

| Metode | Endpoint | Akses | Respons |
| --- | --- | --- | --- |
| GET | `/api/health` | Publik | Status server |
| POST | `/api/login` | Publik | Token dan username |
| GET | `/api/me` | Bearer token | Akun saat ini |
| GET | `/api/recipes` | Bearer token | Daftar resep |
| POST | `/api/logout` | Bearer token | Batalkan token |

Contoh isi JSON login: `{"username":"chef","password":"masak123"}`.
Endpoint terproteksi memerlukan header `Authorization: Bearer <token>`.
Respons resep: `{"recipes":[...]}`. Sumber data server adalah
`assets/data/recipes.json`, sehingga isi resep dan kategori asli tetap tersedia.
Aplikasi mengambil data lewat HTTP; tidak memakai fallback lokal yang menyamarkan kegagalan API.
Kesalahan koneksi menampilkan tombol Coba lagi dan Kembali ke login.

## Timer yang benar-benar menghitung

- Detail resep: tombol **Mulai Memasak** memulai timer sesuai menu.
- Tab **Timer**: timer bebas, pilihan menu, preset 1/5/10/15/30 menit, slider 1–120 menit.
- Tampilan berisi menu, sisa waktu, waktu terhitung, progres, dan status.
- **Jeda** menghentikan penghitungan; **Lanjutkan** memakai sisa waktu; **Reset** kembali
  ke durasi pilihan. Memilih durasi/menu ketika dijeda memulai persiapan timer baru.
- Satu timer aktif. Memulai menu lain meminta konfirmasi sebelum mengganti timer.
- Timer tetap berjalan saat berpindah tab atau membaca resep lain.
- Selisih dihitung dari waktu akhir, sehingga berpindah aplikasi tidak membuat hitungan
  tertinggal. Ketika kembali, waktu langsung disesuaikan dengan jam perangkat.
- Di Android, izinkan notifikasi agar pengingat sistem muncul di latar belakang.
  Notifikasi Android dapat terlambat karena penghematan daya; tampilan dalam aplikasi
  memakai waktu akhir yang sebenarnya. Perubahan jam perangkat dapat memengaruhi hitungan.
- Jika proses aplikasi dimatikan, tampilan sesi timer tidak dipulihkan. Alarm Android
  yang sudah dijadwalkan dapat tetap muncul, kecuali force-stop/reboot/pembatasan sistem.
- Waktu habis berarti durasi yang ditetapkan sudah tercapai; periksa kematangan makanan.

## Pengujian

```sh
python -m unittest discover -s backend -v
flutter analyze
flutter test
```

Tes backend memeriksa login salah/benar, autentikasi resep, sesi kedaluwarsa, logout,
dan input tidak valid. Tes Flutter mencakup form login, pemuatan resep dengan mock HTTP,
logout, aksi detail resep, dan timer dengan jam terkontrol (hitung mundur, jeda,
lanjutkan, serta kembali dari latar belakang).

## Berkas utama

- `lib/screens/login_screen.dart`: form login.
- `lib/services/api_service.dart`: request HTTP dan token sesi.
- `lib/data/recipe_repository.dart`: daftar resep dari API.
- `lib/app.dart`: login gate, navigasi, logout, dan hubungan detail ke timer.
- `lib/screens/detail_screen.dart`: tombol Mulai Memasak.
- `lib/screens/timer_screen.dart`: penghitungan dan kontrol timer.
- `backend/server.py`: REST API Python.
- `android/app/src/main/kotlin/com/example/teman_memasak/`: alarm/notifikasi Android.

Rating resep masih data contoh. Favorit disimpan sementara selama sesi aplikasi.

## Status verifikasi paket

Tes backend telah dijalankan dan lulus. Flutter SDK tidak tersedia di lingkungan
pengerjaan, sehingga `flutter analyze`, `flutter test`, dan build APK belum
dijalankan. Jalankan perintah Flutter di atas pada komputer dengan SDK terpasang.
File `pubspec.lock` disertakan agar versi dependensi aplikasi lebih konsisten. Jalankan `flutter pub get` untuk mengambil dependensi sesuai lockfile tersebut.


## Catatan untuk repository publik

Akun `chef` / `masak123` adalah kredensial demo bawaan, bukan akun pribadi. Untuk demo publik atau deployment, ubah `DEMO_USERNAME` dan `DEMO_PASSWORD` melalui environment variable dan gunakan HTTPS pada server yang dihosting. Backend contoh ini ditujukan untuk pembelajaran, bukan produksi.
