# F1 HISTORY

Aplikasi informasi Formula 1 berbasis **Flutter dan Dart** untuk tugas **Ujian Tengah Semester (UTS) Pemrograman Mobile**. Aplikasi mengambil data historis melalui API OpenF1, mengolah JSON menjadi model Dart, dan menampilkannya pada antarmuka bertema gelap dengan aksen merah.

## Identitas Penyusun

| Keterangan | Identitas |
| --- | --- |
| Nama | Moh. Isro' Ridzaul Karim |
| NIM | 240605110231 |
| Program Studi | Teknik Informatika |
| Fakultas | Sains dan Teknologi |
| Universitas | Universitas Islam Negeri Maulana Malik Ibrahim Malang |
| Mata Kuliah | Pemrograman Mobile |
| Tahun | 2026 |

## Deskripsi Singkat

F1 HISTORY membantu pengguna menelusuri kalender Grand Prix, sesi latihan, kualifikasi, hasil balapan, dan klasemen. Data balapan berasal dari API, bukan daftar hasil yang ditulis langsung pada tampilan. Nama pengguna dan tim favorit disimpan secara lokal.

Versi project pada `pubspec.yaml` adalah **13.0.0+13**. Musim awal adalah **2025**, dengan pilihan **2023, 2024, dan 2025**. Pilihan musim tidak otomatis mengikuti tahun berjalan. Pemilihan API mengikuti klarifikasi dosen yang disampaikan mahasiswa bahwa penyedia API boleh dipilih secara bebas.

## Fitur Utama

- **Splash Monaco:** video lokal `assets/video/splash_monaco.mp4` sekitar 7,73 detik, fullscreen, tanpa suara, dan tidak diulang. Setelah selesai, aplikasi menuju Welcome atau Beranda sesuai status profil. Tersedia fallback ketika pemutaran gagal.
- **Welcome:** pengisian nama dan pemilihan tim favorit sebelum masuk aplikasi.
- **Beranda dinamis:** sapaan, ringkasan musim, sorotan Grand Prix, sesi, dan podium terakhir. Ikon kanan atas menjadi shortcut ke Profil.
- **Grand Prix:** kalender balapan dan pemilih tahun yang dipakai bersama oleh Beranda, Grand Prix, dan Klasemen.
- **Detail Grand Prix:** informasi lokasi, sirkuit, tanggal, serta daftar sesi.
- **Hasil sesi:** latihan FP1/FP2/FP3, catatan Q1/Q2/Q3 pada kualifikasi, serta klasifikasi Race dengan lap, waktu, gap, dan poin sesuai ketersediaan data.
- **Klasemen:** peringkat serta poin pembalap dan konstruktor sesuai musim terpilih.
- **Profil:** perubahan nama dan tim favorit melalui `SharedPreferences`, tanpa akun server.
- **Status data:** loading, success, error dengan tombol **Coba Lagi**, dan tampilan data kosong.

Navigasi utama: **Beranda / Grand Prix / Klasemen / Profil**. Branding layar tetap **F1 HISTORY**; nama penyedia API dijelaskan dalam dokumentasi teknis, bukan sebagai branding utama antarmuka.

## Teknologi dan Package

| Teknologi / package | Konfigurasi project | Kegunaan |
| --- | --- | --- |
| Flutter | Flutter SDK | Antarmuka dan aplikasi Android. |
| Dart | `>=3.4.0 <4.0.0` | Bahasa pemrograman, model, dan proses asinkron. |
| `http` | `^1.2.2` | HTTP GET dan pembacaan respons server. |
| `shared_preferences` | `^2.3.2` | Penyimpanan nama, tim, dan status profil. |
| `google_fonts` | `^6.2.1` | Tipografi Inter dan Roboto Mono. |
| `video_player` | `^2.9.2` | Pemutaran video splash lokal. |
| `flutter_test` | Flutter SDK | Tes versi, state tahun, model JSON, dan service API. |
| `flutter_lints` | `^5.0.0` | Aturan analisis statis Dart. |

Versi package di tabel merupakan batas dependency pada `pubspec.yaml`. Versi hasil resolusi tercatat dalam `pubspec.lock`; sertakan berkas tersebut dalam repositori aplikasi.

## API dan Asynchronous Programming

Base URL pada service:

```text
https://api.openf1.org/v1
```

| Endpoint | Parameter | Pemakaian |
| --- | --- | --- |
| `/meetings` | `year` | Kalender, lokasi, dan tanggal Grand Prix. |
| `/sessions` | `meeting_key` | Sesi pada Grand Prix terpilih. |
| `/drivers` | `session_key` | Nama, nomor, dan tim pembalap. |
| `/session_result` | `session_key` | Hasil latihan, kualifikasi, dan Race. |
| `/championship_drivers` | `session_key` | Posisi dan poin pembalap. |
| `/championship_teams` | `session_key` | Posisi dan poin konstruktor. |

Contoh URL kalender: `https://api.openf1.org/v1/meetings?year=2024`.

Alur pengolahan data:

1. Halaman meminta data ke `OpenF1Service` melalui `Future` dan `async/await`.
2. Service menyusun URL dan mengirim HTTP GET dengan batas waktu 25 detik.
3. Status respons diperiksa; kegagalan koneksi, timeout, status 401/403, 429, dan status selain 200 ditangani.
4. `jsonDecode` membaca respons JSON, lalu service memeriksa bahwa hasilnya berupa daftar.
5. Factory `fromJson` mengubah objek JSON menjadi model seperti `Meeting`, `Session`, `Driver`, dan `SessionResult`.
6. Data disaring, diurutkan, dan dihubungkan melalui `meeting_key`, `session_key`, atau nomor pembalap.
7. `FutureBuilder` memilih loading, error, data kosong, atau konten sukses sesuai `snapshot`.

Service memakai cache **di memori selama 30 menit**, antrean dengan jarak minimum 900 ms antarpermintaan, serta maksimal empat retry tambahan untuk HTTP 429. Cache bukan penyimpanan offline permanen. Data yang tidak tersedia tidak diganti dengan hasil buatan. Implementasi saat ini tidak mengirim API key atau token autentikasi; ketersediaan data tetap bergantung pada respons penyedia.

## Struktur Project

```text
F1-History/
├── android/                 Konfigurasi dan native launcher Android
├── assets/video/            Video splash_monaco.mp4
├── lib/
│   ├── main.dart            Titik masuk, bootstrap, dan transisi awal
│   ├── core/                Tema, formatter, tim, navigasi, dan state tahun
│   ├── models/              Model Dart dan factory fromJson
│   ├── screens/             Halaman dan penyajian data
│   ├── services/            HTTP, validasi, retry, dan cache
│   └── widgets/             Komponen UI bersama dan status data
├── test/                    Tes versi, state tahun, model JSON, dan service API
├── pubspec.yaml             Konfigurasi, dependency, dan aset
├── pubspec.lock             Versi dependency hasil resolusi
├── prepare_android.sh       Skrip penyiapan ulang konfigurasi Android
└── README.md                Dokumentasi project
```

## Langkah Menjalankan Aplikasi

### 1. Siapkan lingkungan

- Flutter SDK yang kompatibel dengan konfigurasi project beserta Dart bawaannya sudah tersedia pada PATH.
- Android Studio dengan plugin Flutter/Dart serta Android SDK sudah terpasang.
- Emulator atau HP Android tersedia.
- Internet tersedia untuk dependency dan data API.

Periksa kesiapan lingkungan:

```bash
flutter doctor
```

Selesaikan masalah Android toolchain yang dilaporkan. Jika lisensi Android belum diterima, jalankan `flutter doctor --android-licenses` dan baca persetujuan yang ditampilkan.

### 2. Buka project dan pasang dependency

Alamat remote Git project adalah `https://github.com/Isrock369/F1-History.git`. Untuk menyalin repositori apabila sudah dapat diakses:

```bash
git clone https://github.com/Isrock369/F1-History.git
cd F1-History
flutter pub get
```

Jika project sudah diunduh atau diekstrak, buka folder yang memuat `pubspec.yaml`, lalu cukup jalankan `flutter pub get` dari folder tersebut.

**Folder `android/` sudah tersedia dan izin Internet sudah tercantum pada manifest utama. Tidak perlu menjalankan `prepare_android.sh` untuk penggunaan normal.** Skrip tersebut menjalankan `flutter create` dan menulis ulang beberapa konfigurasi launcher. Gunakan hanya ketika perlu menyiapkan ulang Android, setelah mencadangkan perubahan project.

### 3. Jalankan pada HP Android atau emulator

Untuk MacBook yang terhubung ke HP melalui USB hub:

1. Aktifkan **Opsi pengembang** dan **USB debugging** pada HP.
2. Gunakan kabel serta hub yang mendukung transfer data, bukan hanya pengisian daya.
3. Buka kunci HP, setujui permintaan izin USB debugging komputer, dan pilih mode transfer file jika diperlukan.
4. Periksa perangkat:

```bash
flutter devices
```

Di Android Studio, pilih **HP Android** pada pemilih perangkat, bukan `macOS (desktop)`. Buka `lib/main.dart`, lalu tekan **Run**. Alternatif dari terminal:

```bash
flutter run
```

Jika terdapat beberapa perangkat, ganti `DEVICE_ID` berikut dengan ID dari `flutter devices`:

```bash
flutter run -d DEVICE_ID
```

Untuk emulator, jalankan perangkat virtual dari Device Manager dan pilih sebagai target.

### 4. Coba alur utama

Tunggu splash selesai, isi profil jika diminta, lalu telusuri Beranda, Grand Prix, Klasemen, dan Profil. Ubah tahun pada Grand Prix dan buka hasil sesi. Jika pengambilan data gagal, periksa koneksi lalu tekan **Coba Lagi**.

## Build APK

Dari folder utama project setelah dependency terpasang:

```bash
flutter build apk --release
```

Jika build berhasil, APK berada di:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Perubahan README saja tidak mengubah isi aplikasi dan tidak memerlukan build APK ulang. Konfigurasi release Android saat ini masih menggunakan signing key debug untuk pengembangan, bukan penandatanganan produksi untuk publikasi toko aplikasi.

## Kesesuaian dengan Ketentuan UTS

| Ketentuan | Penerapan pada project |
| --- | --- |
| Flutter dan Dart | `pubspec.yaml` dan source dalam `lib/`. |
| Minimal satu halaman GUI | Beranda, Grand Prix, detail, hasil sesi, Klasemen, dan Profil. |
| HTTP dan pemeriksaan status respons | `lib/services/openf1_service.dart`. |
| Konversi JSON menjadi objek Dart | `lib/models/openf1_models.dart` dan pemanggilan `fromJson` di service. |
| Penyajian data API | Kartu, kalender, klasifikasi sesi, dan klasemen. |
| Asynchronous programming dengan FutureBuilder | Beranda, Grand Prix, detail, hasil sesi, dan Klasemen. |
| Loading, success, dan error | Kondisi snapshot serta komponen `lib/widgets/f1_widgets.dart`. |
| README wajib | Nama, deskripsi, fitur, teknologi/package, dan cara menjalankan tersedia dalam dokumen ini. |

Pemetaan tersebut menunjukkan lokasi implementasi, bukan jaminan seluruh skenario telah lulus pengujian atau repositori sudah public.

## Pengujian dan Batas Verifikasi

Pengujian manual didokumentasikan pada **ITEL itel S686LN, Android 15**, dengan screenshot 21 Oktober 2026. Bukti yang teramati mencakup splash, Welcome, Beranda, kalender 2024/2025, detail, Race, klasemen pembalap, konfirmasi simpan profil, loading, dan error. Gambar tambahan di percakapan memperlihatkan FP3, Kualifikasi, dan Race Abu Dhabi 2025; file asli ketiga gambar tidak lagi tersedia untuk dilampirkan ulang.

Penguji mengonfirmasi hasil Race muncul kembali setelah data seluler diaktifkan. Urutan penekanan tombol retry tidak direkam. Pengamatan tersebut bukan audit seluruh angka API maupun pengujian menyeluruh semua fitur.

Checklist uji lanjutan:

- [ ] Uji isi FP1/FP2 dan perpindahan tab latihan.
- [ ] Uji klasemen konstruktor serta halaman daftar lengkap.
- [ ] Uji sinkronisasi tahun pada Beranda, Grand Prix, dan Klasemen, termasuk 2023.
- [ ] Simpan profil, tutup aplikasi, lalu buka kembali untuk memeriksa persistensi.
- [ ] Catat alur offline, online, dan tombol Coba Lagi. Gunakan data yang belum masuk cache agar terjadi permintaan jaringan.
- [ ] Dokumentasikan kondisi data kosong, timeout, dan rate-limit jika dapat direproduksi.

### Pengujian otomatis

Tes counter bawaan telah diganti dengan tes yang sesuai domain F1 HISTORY:

| Berkas | Cakupan |
| --- | --- |
| `test/app_info_test.dart` | Kesesuaian versi Profil dengan `pubspec.yaml` serta notifikasi perubahan tahun. |
| `test/openf1_models_test.dart` | Konversi JSON, fallback atribut/tanggal, waktu kualifikasi, status hasil, dan selisih poin. |
| `test/openf1_service_test.dart` | URL/metode/header HTTP, pengurutan dan penyaringan, cache, klasifikasi, data kosong, serta error HTTP/JSON/koneksi. |

Jalankan dari folder utama project setelah `flutter pub get`:

```bash
flutter test
```

Pada 22 Oktober 2026, **15 tes lulus** melalui `flutter test --no-pub` dengan dependency lokal yang sudah terpasang. Service diuji menggunakan `MockClient` dari package `http`, sehingga tidak memerlukan akses OpenF1 dan tidak bergantung pada data server yang berubah. Data tiruan hanya digunakan dalam tes, bukan pada aplikasi.

Profil sekarang menampilkan versi **13.0.0**, bersumber dari `AppInfo.version` pada `lib/core/app_info.dart`. Tes membandingkannya dengan versi utama pada `pubspec.yaml` (tanpa nomor build `+13`), sehingga perubahan versi project yang belum disinkronkan akan terdeteksi.

Tes tersebut merupakan tes unit, bukan pengujian widget atau end-to-end. Playback video, tampilan `FutureBuilder`, persistensi setelah restart, dan interaksi lengkap pada HP tetap perlu diuji secara terpisah. Pemeriksaan statis file baru dan tes tidak menemukan masalah; halaman Profil masih memiliki dua pemberitahuan deprecation `withOpacity` dari kode yang sudah ada.

## Pengumpulan UTS

Siapkan **dua tautan**: repositori GitHub dan laporan PDF di Google Drive. APK tidak menggantikan source code maupun laporan.

- [ ] Unggah source final, `android/`, `lib/`, aset video, `pubspec.yaml`, `pubspec.lock`, dan README.
- [ ] Jangan unggah hasil build, cache, `android/local.properties`, atau kredensial/signing key pribadi.
- [ ] Atur GitHub menjadi **Public** dan pastikan perubahan terakhir sudah di-push.
- [ ] Sesuaikan laporan dengan versi kode serta bukti pengujian final.
- [ ] Unggah PDF ke Drive dengan **Anyone with the link / Siapa saja yang memiliki link**, peran **Viewer**.
- [ ] Uji kedua tautan tanpa login melalui jendela Incognito/Private.

Repositori yang dikonfigurasi: [Isrock369/F1-History](https://github.com/Isrock369/F1-History). Akses public dan kesesuaian isi remote dengan perubahan lokal perlu diperiksa sebelum pengumpulan.

Desain pendukung: [F1 Result / F1 HISTORY](https://www.figma.com/design/gYcAD3aSbGtbRNQ5H3UXag/F1-Result). Screenshot APK menjadi bukti implementasi; frame arsip desain bukan acuan final.

Batas pengumpulan pada dokumen UTS: **Jumat, 23 Oktober 2026, pukul 23.59 WIB**. README diperbarui **22 Oktober 2026** berdasarkan project lokal dan ketentuan tersebut.
