# Perubahan versi Login + API + Timer

1. Login akun demo chef / masak123, validasi form, pesan kesalahan, logout.
2. Backend REST Python: health, login, me, recipes, logout. Token acak 24 jam;
   password diverifikasi dengan PBKDF2. Katalog resep diambil Flutter melalui HTTP.
3. Tombol Mulai Memasak di detail memulai timer dan membuka tab Timer.
   Sisa waktu, waktu terhitung, jeda, lanjutkan, reset, serta penggantian menu
   dengan konfirmasi tersedia. Timer tetap berjalan saat berpindah tab.
4. Izin internet Android dan HTTP lokal hanya untuk debug/profile.
5. Tes backend dan Flutter, serta petunjuk emulator/HP di README.md.

Baca README.md untuk menjalankan server lebih dahulu dan mengatur API_BASE_URL.
Dokumen desain/wireframe lama menggambarkan rancangan awal sebelum login dan API.
