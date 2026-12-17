# PetCare UAS

PetCare menampilkan panduan perawatan hewan dan jadwal pribadi. Target Firebase yang dikonfigurasi pada proyek ini adalah **Android**. Aplikasi menggunakan Flutter 3.35.3 dan Dart 3.9.2 pada pemeriksaan lokal.

## Konfigurasi Firebase

- Konfigurasi Android berada di `android/app/google-services.json`. Pastikan proyek yang dibuka di Firebase Console sesuai dengan `project_id` di file tersebut.
- Aktifkan penyedia Email/Password pada Firebase Authentication dan siapkan Cloud Firestore.
- Tinjau `firestore.rules` dan publikasikan ke database yang digunakan aplikasi. Jika proyek Firebase dipakai aplikasi lain, gabungkan aturan yang relevan dengan aturan aktif sebelum publikasi. File `firebase.json` menunjuk ke aturan yang disiapkan.
- Pendaftaran dari aplikasi memberikan peran pemilik hewan. Untuk memberi hak Admin, pengelola menambahkan dokumen `admins/{UID}` melalui Firebase Console. Gunakan UID akun yang terlihat di Authentication. Dokumen dapat diberi field `enabled: true`; keberadaan dokumen menentukan izin. Hapus dokumen tersebut untuk mencabut izin. Masuk ulang agar menu mencerminkan hak terbaru.
- Akun demo dari versi lama sebaiknya dinonaktifkan atau diganti kata sandinya jika pernah dibuat pada Firebase aktif.

## Alur data

| Data | Lokasi |
| --- | --- |
| Profil | `users/{uid}` |
| Jadwal | `users/{uid}/schedules` |
| Favorit | `users/{uid}/favorites` |
| Profil hewan | `users/{uid}/pets` |
| Riwayat | `users/{uid}/history` |
| Penambahan, edit dan penghapusan panduan | `guideChanges/{guideId}` |
| Katalog awal (jenis hewan, kelompok, kategori, dan panduan) | REST API GitHub Contents pada repositori UAS |

Daftar jadwal yang kosong tetap kosong. Jadwal contoh yang sudah ada pada akun lama dapat dihapus melalui aplikasi. Perubahan Admin digabung dengan katalog awal ketika panduan dimuat. Setelah Admin mengubah panduan, akun lain dapat membuka ulang aplikasi untuk mengambil perubahan. Panduan unggulan dipertahankan untuk Beranda.

Katalog dibaca melalui HTTP GET pada [REST API GitHub Contents](https://api.github.com/repos/Refki515/Modul-14-UAS-PetCare/contents/assets/data/guides.json?ref=main). File katalog berada di `assets/data/guides.json` dalam repositori sebagai data yang disajikan server dan bahan uji. APK memuat gambar antarmuka, sedangkan katalog diunduh saat aplikasi digunakan. Jika API gagal, halaman panduan menampilkan tombol **Coba lagi**. Jenis hewan yang sudah tersimpan tetap bisa dipakai pada data yang terkait.

## Profil hewan

Dari navigasi bawah, buka **Profil → Profil Hewan**. Ketuk salah satu hewan untuk melihat detailnya, lalu pilih **Buat jadwal perawatan** agar nama dan jenisnya langsung terisi. Form jadwal juga menerima input manual atau pilihan dari daftar hewan tersimpan. Jadwal menyimpan salinan nama dan jenis hewan pada saat dibuat, sehingga edit atau hapus profil hewan tidak mengubah jadwal yang sudah tersimpan.

Ketuk avatar di kanan atas **Beranda** untuk membuka **Profil** akun. Halaman informasi aplikasi dapat dibuka melalui **Profil → Tentang PetCare**.

Publikasikan versi terbaru `firestore.rules` untuk membuka akses koleksi `pets` bagi pemilik akun.

## Tanya PetCare

Buka tab **Tanya** untuk bertanya tentang makanan, kebersihan, dan perawatan rutin hewan. Chat tersedia selama sesi. Pesan yang diperlukan untuk menjawab pertanyaan dikirim ke Gemini lewat Firebase AI Logic.

Di Firebase Console PetCare, aktifkan Firebase AI Logic dengan penyedia Gemini Developer API. Untuk emulator, daftarkan token debug aplikasi di App Check. Build rilis Android memakai Play Integrity. Gunakan [panduan setup Firebase AI Logic](https://firebase.google.com/docs/ai-logic/get-started?platform=flutter) untuk mengaktifkan layanan dan [panduan App Check](https://firebase.google.com/docs/app-check/flutter/debug-provider) untuk mendaftarkan emulator.

## Komunitas Malang

Buka **Beranda → Komunitas Malang → Cek lokasi** saat berada di Kota Malang. Pengguna bisa membaca kiriman, membuat, mengedit, dan menghapus postingan sendiri, serta memberi atau membatalkan Suka. Daftar menampilkan hingga 50 entri terbaru. Untuk menjalankan komunitas pada proyek Firebase, publikasikan revisi `firestore.rules` setelah membandingkannya dengan aturan aktif.

Aplikasi mencocokkan lokasi perangkat dengan poligon Kota Malang di `assets/data/malang_boundary.json`. Poligon WGS84 bersumber dari [Batas Administrasi Jawa, Badan Informasi Geospasial](https://services-ap1.arcgis.com/wYEzTTDGwSuQQW1R/ArcGIS/rest/services/Batas_Adm_Jawa/FeatureServer/0), wilayah `Kota Malang` dengan kode Kemendagri `35.73`. Koordinat diperiksa di perangkat dan tidak dikirim ke Firestore. Aturan Firestore memeriksa akun dan kepemilikan kiriman. Pembatas lokasi berlaku di aplikasi dan bukan verifikasi domisili atau pemeriksaan GPS oleh server.

## Status pengingat

Riwayat menampilkan **Berhasil dijadwalkan**, **Gagal**, **Diajukan ke perangkat**, **Tampil di perangkat**, atau **Belum terverifikasi** untuk data lama. Status Tampil memerlukan bukti notifikasi aktif Android atau pengguna membuka notifikasi. Jika notifikasi sudah dibuang sebelum aplikasi sempat mendeteksinya, status terakhir tetap tersimpan. Pengingat dipasang pada perangkat yang menyimpan jadwal. Saat izin alarm tepat tidak tersedia, Android boleh mengirim pengingat lebih lambat.

## Pemeriksaan sebelum demo

1. Buka folder yang berisi `pubspec.yaml` di Android Studio, jalankan `flutter pub get`, lalu pilih perangkat Android.
2. Masuk dengan akun uji, buat jadwal, dan cek dokumennya di Firestore pada UID yang sesuai. Tutup lalu buka kembali aplikasi dan pastikan jadwal tampil. Hapus seluruh jadwal uji, buka lagi, dan pastikan daftar tetap kosong.
3. Simpan favorit serta satu profil hewan, masuk ulang, dan cek keduanya. Gunakan **Pilih hewan tersimpan** untuk membuat jadwal. Masuk sebagai akun lain untuk memeriksa bahwa profil hewan dan favorit terpisah.
4. Masuk sebagai Admin yang diizinkan. Tambah, edit, dan hapus satu panduan uji. Buka kembali dengan akun pemilik hewan dan pastikan perubahan terlihat serta kontrol Admin tidak tampil.
5. Izinkan notifikasi, simpan jadwal dengan pengingat, lalu pindah ke layar utama Android. Untuk menguji menit yang presisi, aktifkan izin alarm tepat pada pengaturan perangkat. Setelah notifikasi tampil, buka dengan mengetuk notifikasi lalu periksa status pada riwayat. Uji juga setelah izin notifikasi ditolak untuk memeriksa status Gagal. Setelah mengubah izin, buka kembali aplikasi jika Android memulai ulang prosesnya.

`dart analyze` memeriksa kode dan `flutter test` menjalankan tes lokal, termasuk navigasi dari Beranda, akses Profil Hewan, dan pengisian jadwal dari profil tersimpan. Tes memakai data lokal atau penyimpanan uji. Pengujian Firebase aktif dan alarm Android dilakukan pada perangkat.
