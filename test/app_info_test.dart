import 'dart:io';

import 'package:f1_history/core/app_info.dart';
import 'package:f1_history/core/navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versi Profil sesuai versi pada pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*([^\s+]+)', multiLine: true)
        .firstMatch(pubspec)
        ?.group(1);

    expect(version, isNotNull);
    expect(AppInfo.version, version);
  });

  test('daftar tahun musim dinamis dimulai dari 2023 hingga tahun berjalan', () {
    expect(SeasonNav.yearsUntil(2025), [2023, 2024, 2025]);
    expect(SeasonNav.yearsUntil(2026), [2023, 2024, 2025, 2026]);
    expect(SeasonNav.yearsUntil(2020), [2023]);
    expect(SeasonNav.availableYears.first, 2023);
    expect(SeasonNav.availableYears.last, greaterThanOrEqualTo(2025));
  });

  test('perubahan tahun memberi tahu listener dengan musim terpilih', () {
    final previousYear = SeasonNav.year.value;
    final receivedYears = <int>[];
    void recordYear() => receivedYears.add(SeasonNav.year.value);

    SeasonNav.year.value = 2025;
    SeasonNav.year.addListener(recordYear);
    addTearDown(() {
      SeasonNav.year.removeListener(recordYear);
      SeasonNav.year.value = previousYear;
    });

    SeasonNav.year.value = 2024;

    expect(receivedYears, [2024]);
  });
}
