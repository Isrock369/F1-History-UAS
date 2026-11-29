import 'package:flutter/foundation.dart';

/// Indeks tab utama. Dipakai agar penambahan tab Jadwal (UAS) tidak
/// meninggalkan angka "ajaib" di berbagai halaman.
class ShellTab {
  static const int home = 0;
  static const int grandPrix = 1;
  static const int schedule = 2;
  static const int standings = 3;
  static const int profile = 4;
  static const int count = 5;
}

class ShellNav {
  static final ValueNotifier<int> index = ValueNotifier<int>(ShellTab.home);
}

/// Satu sumber season untuk Beranda, Grand Prix, dan Klasemen.
/// Mengubah season dari dropdown Grand Prix otomatis menyegarkan tab lain.
///
/// UAS: daftar musim kini dinamis, dimulai 2023 sampai tahun berjalan,
/// sehingga musim terbaru otomatis muncul tanpa mengubah kode.
class SeasonNav {
  static const int firstYear = 2023;

  static List<int> yearsUntil(int currentYear) {
    final last = currentYear < firstYear ? firstYear : currentYear;
    return List<int>.generate(last - firstYear + 1, (i) => firstYear + i);
  }

  static final List<int> availableYears = yearsUntil(DateTime.now().year);
  static final ValueNotifier<int> year = ValueNotifier<int>(availableYears.last);
}
