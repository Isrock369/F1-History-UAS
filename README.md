# F1 HISTORY

Aplikasi informasi Formula 1 berbasis **Flutter dan Dart** yang dikembangkan dari proyek **UTS** menjadi proyek **Ujian Akhir Semester (UAS) Pemrograman Mobile**. Aplikasi menggabungkan data historis serta jadwal balapan dari **OpenF1 API** dengan prakiraan cuaca berbasis lokasi sirkuit dari **Open-Meteo API**, dilengkapi **pengingat notifikasi lokal**, **zona waktu & lokasi GPS dinamis**, dan **kronologi Race Control**.

## Identitas Penyusun

| Keterangan | Identitas |
| --- | --- |
| Nama | Moh. Isro' Ridzaul Karim |
| NIM | 240605110231 |
| Program Studi | Teknik Informatika |
| Fakultas | Sains dan Teknologi |
| Universitas | Universitas Islam Negeri Maulana Malik Ibrahim Malang |
| Mata Kuliah | Mobile Programming Teori & Praktikum |
| Tahun | 2026 |

## Deskripsi Singkat

F1 HISTORY membantu pengguna memantau jadwal Formula 1 mendatang secara dinamis sesuai zona waktu lokasi perangkat, mengaktifkan notifikasi pengingat sebelum sesi dimulai, memantau cuaca sirkuit (prakiraan hujan/mendung/panas maupun telemetri historis), menelusuri kronologi FIA Race Control, serta melihat hasil latihan, kualifikasi, Race, dan klasemen.

Versi project pada `pubspec.yaml` ditingkatkan dari **13.0.0+13 (UTS)** menjadi **14.0.0+14 (UAS)**. Pilihan musim kini **dinamis** dari **2023 hingga tahun berjalan** (mis. 2023–2026) tanpa perlu mengubah kode secara manual setiap tahun.

## Perubahan dari UTS ke UAS (Bahan Laporan UAS)

Bagian ini merangkum seluruh pengembangan dari versi UTS ke versi UAS untuk dimasukkan ke dalam laporan UAS:

| Aspek | Versi UTS (`13.0.0+13`) | Versi UAS (`14.0.0+14`) |
| --- | --- | --- |
| **Navigasi & Halaman** | 4 tab utama (`Beranda`, `Grand Prix`, `Klasemen`, `Profil`) + detail GP, hasil sesi, klasemen lengkap/konstruktor. | **5 tab utama** dengan tab baru **`Jadwal`** (`ScheduleScreen`), ditambah **3 halaman baru**: **`Cuaca & Kondisi Sirkuit`** (`CircuitWeatherScreen`), **`Race Control & Kronologi Sesi`** (`RaceControlScreen`), dan **`Pengaturan Notifikasi & Lokasi`** (`NotificationSettingsScreen`). |
| **Penyesuaian Lokasi & Zona Waktu** | Semua jadwal dikunci statis ke `WIB` (`toWib`). Tahun musim dikunci `[2023, 2024, 2025]`. | **Zona waktu dinamis** mengikuti lokasi perangkat (`flutter_timezone` + `toLocal`), tersedia pilihan manual `Otomatis / WIB / WITA / WIT`, perbandingan **Waktu Lokalmu vs Waktu Sirkuit (`gmt_offset`)**, deteksi **lokasi GPS (`geolocator`)** untuk menghitung jarak ke sirkuit F1 & sirkuit terdekat, serta daftar musim dinamis (`2023..tahun berjalan`). |
| **Informasi Cuaca Sirkuit** | Belum ada informasi cuaca. | **Cuaca sesuai lokasi sirkuit**: prakiraan per jam dari **Open-Meteo** (kondisi *Cerah, Cerah Berawan, Mendung, Berkabut, Gerimis, Hujan, Badai Petir, Salju*, suhu, peluang hujan, angin, kelembapan) untuk balapan mendatang, dan **telemetri cuaca aktual** (`/weather`) per sesi (suhu udara, suhu lintasan, curah hujan, tekanan, angin) untuk balapan selesai. |
| **Notifikasi Lokal** | Belum ada notifikasi. | **Notifikasi lokal Android (`flutter_local_notifications`)**: pengingat terjadwal sebelum sesi dimulai (5/15/30/60 menit sebelumnya), notifikasi hasil Race selesai, **peringatan cuaca ekstrem** (hujan lebat, badai petir, panas ekstrem, angin kencang), pengingat otomatis berdasarkan kategori sesi, tombol **Tes Pengingat** & **Tes Cuaca**, serta dukungan jadwal ulang saat reboot (`RECEIVE_BOOT_COMPLETED`). |
| **Informasi Balapan Tambahan** | Hanya hasil klasifikasi sesi dan klasemen. | **Race Control & Kronologi Sesi** (`/race_control`): bendera (*Red/Yellow/Green/Blue*), Safety Car / VSC, investigasi & penalti steward, filter kategori, urutan waktu, dan ringkasan cuaca sesi. |
| **Ketahanan Offline & Bugfix** | Cache hanya di memori (hilang saat restart); badge detail GP selalu bertuliskan `SELESAI`; tile Tentang belum interaktif; ada peringatan deprecation `withOpacity`. | **Cache offline jadwal** di `SharedPreferences` saat jaringan bermasalah; badge status GP dinamis (`SELESAI` / `BERLANGSUNG` / `MENDATANG`); modal **Tentang F1 HISTORY** interaktif; seluruh peringatan `flutter analyze` dibersihkan (0 issue). |

## Kesesuaian dengan Ketentuan UAS

| Ketentuan UAS | Penerapan pada F1 HISTORY |
| --- | --- |
| Melanjutkan dari project UTS | Membangun langsung di atas arsitektur UTS (`lib/`, OpenF1, tema gelap-merah) tanpa menghapus fitur UTS. |
| Data tetap dinamis | Seluruh jadwal, musim (`2023..tahun berjalan`), hasil, klasemen, Race Control, dan cuaca diambil dinamis dari REST API. |
| Tambah minimal 1 halaman khusus pengatur jadwal dinamis + lokasi dinamis | Tab baru **Jadwal & Pengingat** (`lib/screens/schedule_screen.dart`) lengkap dengan hitung mundur langsung (live countdown), filter kategori sesi, penyesuaian zona waktu dinamis, dan deteksi lokasi GPS. |
| Penyesuaian lokasi & kondisi cuaca (hujan/mendung/panas) | Halaman **Cuaca & Kondisi Sirkuit** (`lib/screens/circuit_weather_screen.dart`) + koordinat sirkuit (`lib/core/circuits.dart`) + geocoding Open-Meteo menampilkan kondisi *Cerah / Mendung / Hujan / Panas / Badai* sesuai lokasi sirkuit. |
| Tambahkan halaman, informasi, fitur, notifikasi | +4 halaman baru (`ScheduleScreen`, `CircuitWeatherScreen`, `RaceControlScreen`, `NotificationSettingsScreen`), informasi cuaca & Race Control, fitur GPS & cache offline, serta notifikasi lokal terjadwal + peringatan cuaca. |
| Laporan memuat perubahan UTS ke UAS | Terdokumentasi pada bagian **Perubahan dari UTS ke UAS** di README ini. |

## Fitur Utama

- **Splash Monaco & Welcome:** video splash lokal `assets/video/splash_monaco.mp4` dengan fallback otomatis, dilanjutkan pengisian nama dan tim favorit.
- **Beranda Dinamis:** sapaan personal, ringkasan progres musim, kartu akses cepat ke **Jadwal, Pengingat & Cuaca**, sorotan Grand Prix (carousel), sesi akhir pekan, dan podium terakhir.
- **Grand Prix & Detail Grand Prix:** kalender musim dinamis (`2023` sampai tahun berjalan), informasi sirkuit, jarak dari lokasi GPS pengguna, kartu pintasan **Cuaca & Kondisi Sirkuit**, serta daftar sesi lengkap dengan tombol lonceng pengingat untuk sesi mendatang.
- **Jadwal & Pengingat (Baru — UAS):**
  - Zona waktu dinamis (`Otomatis / WIB / WITA / WIT`) dan deteksi **GPS** untuk jarak ke sirkuit berikutnya serta sirkuit F1 terdekat.
  - Kartu **Hitung Mundur Live** sesi berikutnya dengan perbandingan waktu lokalmu vs waktu sirkuit.
  - Prakiraan cuaca otomatis untuk akhir pekan balapan berikutnya beserta kartu peringatan cuaca.
  - Toggle lonceng pengingat lokal per sesi dan filter kategori (`Semua`, `Race`, `Sprint`, `Kualifikasi`, `Latihan`).
  - Cache offline jadwal di perangkat.
- **Cuaca & Kondisi Sirkuit (Baru — UAS):**
  - Untuk GP mendatang (≤ 15 hari): prakiraan per sesi & per jam (*Cerah, Berawan, Mendung, Gerimis, Hujan, Badai Petir*), suhu udara, peluang hujan, angin, tutupan awan, dan peringatan cuaca.
  - Untuk GP > 15 hari: menampilkan kondisi cuaca live lokasi sirkuit saat ini.
  - Untuk GP selesai: telemetri cuaca aktual dari OpenF1 (suhu udara, suhu lintasan, kelembapan, tekanan, kecepatan angin, persentase hujan) per sesi.
- **Hasil Sesi & Race Control (Baru — UAS):** klasifikasi FP1–FP3, Q1–Q3, dan Race, dilengkapi tombol menuju **Cuaca Sirkuit** serta **Race Control & Kronologi Sesi** (bendera, Safety Car, penalti, filter kategori, urutan waktu).
- **Klasemen:** peringkat pembalap, daftar lengkap, dan klasemen konstruktor yang tersinkron dengan musim terpilih.
- **Profil & Pengaturan Notifikasi/Lokasi (Baru — UAS):** manajemen izin notifikasi Android & alarm presisi, pengaturan waktu pengingat (5/15/30/60 menit), kategori pengingat otomatis, toggle peringatan cuaca ekstrem, tombol **Tes Pengingat** & **Tes Cuaca**, manajemen lokasi GPS, daftar pengingat aktif, dan lembar informasi aplikasi.

Navigasi utama: **Beranda / Grand Prix / Jadwal / Klasemen / Profil**.

## Teknologi dan Package

| Teknologi / package | Konfigurasi project | Kegunaan |
| --- | --- | --- |
| Flutter & Dart | Dart `>=3.4.0 <4.0.0` | Antarmuka Android, model data, dan pemrograman asinkron. |
| `http` | `^1.2.2` | Permintaan HTTP GET ke OpenF1 dan Open-Meteo. |
| `shared_preferences` | `^2.3.2` | Penyimpanan profil, pengaturan notifikasi/zona waktu, lokasi GPS, dan cache jadwal offline. |
| `google_fonts` | `^6.2.1` | Tipografi Inter dan Roboto Mono. |
| `video_player` | `^2.9.2` | Pemutaran video splash lokal. |
| `flutter_local_notifications` | `^23.0.4` | *(UAS)* Notifikasi lokal terjadwal, notifikasi uji, dan peringatan cuaca Android. |
| `timezone` | `^0.11.2` | *(UAS)* Penjadwalan waktu notifikasi berbasis zona waktu UTC/lokal. |
| `flutter_timezone` | `^5.1.1` | *(UAS)* Membaca identitas zona waktu perangkat (mis. `Asia/Jakarta`). |
| `geolocator` | `^14.1.2` | *(UAS)* Deteksi lokasi GPS pengguna dan izin lokasi runtime Android. |
| `flutter_test` & `flutter_lints` | SDK / `^5.0.0` | Pengujian unit otomatis dan analisis statis Dart. |

Konfigurasi native Android telah diperbarui di `android/app/build.gradle.kts` (`compileSdk = 37`, `isCoreLibraryDesugaringEnabled = true`, `multiDexEnabled = true`, `desugar_jdk_libs:2.1.4`), `android/settings.gradle.kts` (AGP `9.1.1`), dan `android/app/src/main/AndroidManifest.xml` (izin `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `VIBRATE`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, serta receiver notifikasi terjadwal).

## API dan Asynchronous Programming

### 1. OpenF1 API (`https://api.openf1.org/v1`)

| Endpoint | Parameter | Pemakaian |
| --- | --- | --- |
| `/meetings` | `year` | Kalender, lokasi, `circuit_key`, `gmt_offset`, dan tanggal Grand Prix. |
| `/sessions` | `meeting_key` / `year` | Daftar sesi pada Grand Prix terpilih atau seluruh sesi satu musim *(UAS)*. |
| `/drivers` | `session_key` | Nama, nomor, warna tim, dan data pembalap. |
| `/session_result` | `session_key` | Hasil latihan, kualifikasi, dan Race. |
| `/championship_drivers` | `session_key` | Klasemen pembalap. |
| `/championship_teams` | `session_key` | Klasemen konstruktor. |
| `/weather` | `session_key` / `meeting_key` | *(UAS)* Sampel telemetri cuaca aktual sirkuit (suhu lintasan, udara, hujan, angin). |
| `/race_control` | `session_key` | *(UAS)* Pesan FIA Race Control (bendera, Safety Car, investigasi, penalti). |

### 2. Open-Meteo API *(Baru — UAS, gratis tanpa API key)*

| Endpoint | Pemakaian |
| --- | --- |
| `https://api.open-meteo.com/v1/forecast` | Prakiraan cuaca per jam berdasarkan koordinat lintang/bujur sirkuit (suhu, kode cuaca WMO, peluang hujan, angin, kelembapan, awan). |
| `https://geocoding-api.open-meteo.com/v1/search` | Fallback pencarian koordinat otomatis apabila ada sirkuit baru yang belum terdaftar di tabel referensi lokal. |

## Struktur Project

```text
F1-History/
├── android/                           Konfigurasi Android, izin notifikasi/GPS, desugaring
├── assets/video/                      Video splash_monaco.mp4
├── lib/
│   ├── main.dart                      Bootstrap, inisialisasi pengaturan, zona waktu & notifikasi
│   ├── core/
│   │   ├── app_info.dart              Versi aplikasi (14.0.0) & tahap (UAS)
│   │   ├── app_settings.dart          Pengaturan zona waktu, pengingat, cuaca & lokasi GPS
│   │   ├── circuits.dart              Koordinat sirkuit F1, jarak Haversine & sirkuit terdekat
│   │   ├── formatters.dart            Konversi waktu dinamis, waktu sirkuit & hitung mundur
│   │   ├── navigation.dart            Indeks 5 tab & pilihan tahun musim dinamis
│   │   ├── session_category.dart      Klasifikasi kategori sesi (Race/Sprint/Quali/Practice)
│   │   ├── teams.dart                 Pilihan tim favorit
│   │   └── theme.dart                 Tema gelap & aksen merah F1
│   ├── models/
│   │   ├── openf1_models.dart         Model OpenF1 (Meeting, Session, Driver, WeatherSample, RaceControlMessage)
│   │   └── weather_models.dart        Model prakiraan Open-Meteo, aturan peringatan & WeatherSummary
│   ├── services/
│   │   ├── location_service.dart      Deteksi zona waktu perangkat & GPS runtime
│   │   ├── openf1_service.dart        Client OpenF1 dengan antrean, retry 429 & cache 30 menit
│   │   ├── reminder_service.dart      Penjadwalan notifikasi lokal, hasil Race & peringatan cuaca
│   │   ├── schedule_repository.dart   Penggabungan jadwal musim berjalan & cache offline
│   │   └── weather_service.dart       Client Open-Meteo (forecast & geocoding)
│   ├── screens/
│   │   ├── main_shell.dart            Navigasi lazy 5 tab utama
│   │   ├── home_screen.dart           Beranda dinamis + pintasan Jadwal & Cuaca
│   │   ├── grand_prix_screen.dart     Kalender Grand Prix + pemilih tahun dinamis
│   │   ├── grand_prix_detail_screen.dart Detail sirkuit, pintasan cuaca & lonceng pengingat
│   │   ├── schedule_screen.dart       [UAS] Jadwal & Pengingat dinamis + lokasi & countdown
│   │   ├── circuit_weather_screen.dart [UAS] Cuaca & Kondisi Sirkuit (prakiraan & historis)
│   │   ├── race_control_screen.dart   [UAS] Race Control & Kronologi Sesi
│   │   ├── notification_settings_screen.dart [UAS] Pengaturan Notifikasi, Zona Waktu & GPS
│   │   ├── session_result_screen.dart Hasil sesi + akses cepat Cuaca & Race Control
│   │   ├── standings_screen.dart      Klasemen pembalap & konstruktor
│   │   ├── profile_screen.dart        Profil fans, akses pengaturan & info aplikasi
│   │   ├── splash_screen.dart         Video splash Monaco
│   │   └── welcome_screen.dart        Onboarding nama & tim favorit
│   └── widgets/
│       ├── f1_widgets.dart            Komponen UI bersama & navigasi 5 tab
│       └── weather_widgets.dart       [UAS] Chip cuaca, kartu peringatan & label jarak sirkuit
├── test/
│   ├── app_info_test.dart             Tes versi & daftar tahun musim dinamis
│   ├── openf1_models_test.dart        Tes model OpenF1, gmt_offset, cuaca & Race Control
│   ├── openf1_service_test.dart       Tes HTTP OpenF1, cache, error & endpoint UAS
│   └── uas_features_test.dart         Tes zona waktu, lokasi/jarak, cuaca, jadwal offline & pengingat
├── pubspec.yaml                       Konfigurasi project & dependency
└── README.md                          Dokumentasi & ringkasan perubahan UTS ke UAS
```

## Langkah Menjalankan Aplikasi

1. Pastikan Flutter SDK, Android SDK, dan emulator atau HP Android (dengan USB debugging) siap.
2. Pasang dependency:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi pada perangkat Android:
   ```bash
   flutter run
   ```
4. Untuk membuat berkas APK rilis:
   ```bash
   flutter build apk --release
   ```
   Hasil build berada di `build/app/outputs/flutter-apk/app-release.apk`.

## Pengujian dan Verifikasi

### Pengujian Otomatis & Analisis Statis

Jalankan pemeriksaan statis dan tes unit dari folder utama project:

```bash
flutter analyze
flutter test
```

Hasil verifikasi terakhir:
- `flutter analyze`: **0 issues found** (bebas error, warning, maupun deprecation info).
- `flutter test`: **27 tes unit lulus** mencakup `app_info_test.dart`, `openf1_models_test.dart`, `openf1_service_test.dart`, dan `uas_features_test.dart`.
- `flutter build apk --debug`: **berhasil** membangun `build/app/outputs/flutter-apk/app-debug.apk` (AGP 9.1.1, `compileSdk = 37`, desugaring aktif).

### Skenario Demo untuk Penilaian UAS (HP Android)

1. **Tab Jadwal (Halaman Baru):** tunjukkan hitung mundur live, perpindahan zona waktu `Otomatis / WIB / WITA / WIT` yang langsung mengubah seluruh jam sesi, dan tekan **Deteksi** pada kartu lokasi GPS untuk menampilkan jarak ke sirkuit F1.
2. **Notifikasi Lokal:** tekan ikon lonceng pada sesi mendatang untuk menyetujui izin notifikasi Android dan menjadwalkan pengingat, lalu buka **Pengaturan Notifikasi** (`ikon slider` / menu Profil) untuk mencoba tombol **Tes Pengingat** dan **Tes Cuaca**.
3. **Cuaca Sirkuit:** buka **Cuaca** dari tab Jadwal (untuk prakiraan GP mendatang) dan dari Detail GP musim lalu (untuk telemetri suhu lintasan & udara historis).
4. **Race Control:** buka hasil sesi Race dari Grand Prix yang sudah selesai, lalu ketuk **Race Control** untuk melihat kronologi bendera, Safety Car, dan penalti.
