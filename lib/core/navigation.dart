import 'package:flutter/foundation.dart';

class ShellNav {
  static final ValueNotifier<int> index = ValueNotifier<int>(0);
}

/// Satu sumber season untuk Beranda, Grand Prix, dan Klasemen.
/// Mengubah season dari dropdown Grand Prix otomatis menyegarkan tab lain.
class SeasonNav {
  static final ValueNotifier<int> year = ValueNotifier<int>(2025);
  static const List<int> availableYears = [2023, 2024, 2025];
}
