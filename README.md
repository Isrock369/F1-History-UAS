# F1 HISTORY — Flutter

Versi ini dibuat ulang agar mengikuti UI/UX Figma **F1 HISTORY** dan mengambil data Formula 1 dari **OpenF1**.

## Yang sudah disesuaikan dengan Figma

- Warna: `#0B0B0F`, `#17171C`, `#22222A`, `#2E2E38`, merah F1 `#E10600`.
- Tipografi dan hierarchy mengikuti Inter + Roboto Mono dari desain.
- Welcome/Profile setup dengan grid tim.
- Home dengan season summary, hero Grand Prix, weekend sessions, dan podium terakhir.
- Grand Prix dengan year picker, hero GP, dan kalender berbentuk card.
- Detail Grand Prix dengan event card, circuit image, dan daftar sesi.
- Hasil Practice dengan selector FP1/FP2/FP3 dan klasifikasi.
- Hasil Qualifying dengan Q1/Q2/Q3.
- Hasil Race dengan telemetry, klasifikasi, gap, dan poin.
- Klasemen pembalap + klasemen konstruktor.
- Profile/preferences, loading, error, dan empty states.
- Bottom navigation mengikuti struktur Figma: Beranda / Grand Prix / Klasemen / Profil.

## OpenF1 yang dipakai

Base URL: `https://api.openf1.org/v1`

- `meetings` → kalender Grand Prix
- `sessions` → Practice / Qualifying / Race
- `drivers` → nama, nomor, tim, warna tim
- `session_result` → hasil Practice, Qualifying, Race
- `championship_drivers` → klasemen pembalap
- `championship_teams` → klasemen konstruktor

Aplikasi default ke **musim 2025** agar sesuai desain Figma dan tetap memakai data historis. Pilihan kalender dibatasi ke 2023–2025 untuk jalur data historis OpenF1 tanpa autentikasi.

## PENTING — cara pertama kali membuka di Android Studio

Folder `android/` sengaja **tidak disertakan**. Alasannya: sebelumnya Gradle/AGP bawaan ZIP tidak cocok dengan versi Flutter terbaru di komputer Anda. Sekarang konfigurasi Android dibuat langsung oleh Flutter SDK yang terpasang di Mac Anda sehingga lebih aman.

### 1. Extract ZIP

Extract project, lalu buka folder project di Android Studio.

### 2. Jalankan sekali saja di Terminal Android Studio

```bash
bash prepare_android.sh
```

Script tersebut akan:

1. membuat folder Android dengan versi Gradle/AGP yang cocok dengan Flutter Anda;
2. menambahkan izin Internet;
3. menjalankan `flutter pub get`.

### 3. Jalankan aplikasi

- Buka `lib/main.dart`
- Pilih emulator **Pixel 5** atau HP Android
- Tekan tombol **Run ▶**

Atau:

```bash
flutter run
```

## Build APK

Setelah aplikasi berhasil dijalankan:

```bash
flutter build apk --release
```

APK ada di:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Catatan

- Data balapan/klasemen pada aplikasi bukan data dummy; sumbernya OpenF1.
- Nama pengguna, tim favorit, dan preference disimpan lokal menggunakan SharedPreferences.
- Image sirkuit/bendera menggunakan URL yang diberikan OpenF1 apabila tersedia.
- Untuk data yang masih berada pada jendela live OpenF1, server dapat meminta paket berbayar. Karena itu versi ini berfokus pada data historis gratis 2023–2025.


## V4 Clean UI

Pada tampilan aplikasi, label teknis sumber data disembunyikan agar UI lebih clean.
Aplikasi tetap mengambil data Formula 1 dari OpenF1 pada service layer.

## Update V8
- Tombol helm kanan atas di Beranda adalah shortcut ke Profil.
- Splash memakai kembali komposisi Monaco versi awal.
- Glow merah di belakang teks F1 HISTORY pada splash dihilangkan.
- Splash berjalan satu kali ±3,3 detik lalu masuk ke aplikasi.
