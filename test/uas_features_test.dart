import 'dart:convert';

import 'package:f1_history/core/app_settings.dart';
import 'package:f1_history/core/circuits.dart';
import 'package:f1_history/core/formatters.dart';
import 'package:f1_history/models/openf1_models.dart';
import 'package:f1_history/models/weather_models.dart';
import 'package:f1_history/services/openf1_service.dart';
import 'package:f1_history/services/reminder_service.dart';
import 'package:f1_history/services/schedule_repository.dart';
import 'package:f1_history/services/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Formatters & Zona Waktu Dinamis', () {
    test('konversi WIB, WITA, WIT, dan waktu sirkuit konsisten', () {
      final utc = DateTime.utc(2026, 12, 6, 13, 0);
      expect(clockText(utc, TimeZoneMode.wib), '20.00');
      expect(clockText(utc, TimeZoneMode.wita), '21.00');
      expect(clockText(utc, TimeZoneMode.wit), '22.00');
      expect(zoneLabel(utc, TimeZoneMode.wib), 'WIB');
      expect(zoneLabel(utc, TimeZoneMode.wita), 'WITA');
      expect(zoneLabel(utc, TimeZoneMode.wit), 'WIT');
      expect(circuitTime(utc, const Duration(hours: 4)), '17.00 GMT+4');
    });

    test('hitung mundur, jarak ribuan, dan teks relatif diformat rapi', () {
      expect(countdownText(const Duration(days: 2, hours: 3, minutes: 5, seconds: 9)), '2h 03:05:09');
      expect(countdownText(const Duration(hours: 1, minutes: 2, seconds: 3)), '01:02:03');
      expect(countdownText(const Duration(seconds: -5)), '00:00:00');
      expect(thousands(6512.4), '6.512');
      final now = DateTime.utc(2026, 12, 1, 10, 0);
      expect(relativeText(DateTime.utc(2026, 12, 3, 12, 0), now), '2 hari lagi');
      expect(relativeText(DateTime.utc(2026, 12, 1, 14, 0), now), '4 jam lagi');
      expect(relativeText(DateTime.utc(2026, 12, 1, 10, 20), now), '20 menit lagi');
    });
  });

  group('Lokasi & Sirkuit', () {
    test('nearestCircuit dari Malang memilih Singapore sebagai sirkuit F1 terdekat', () {
      final result = nearestCircuit(-7.9666, 112.6326);
      expect(result.circuit.name, 'Singapore');
      expect(result.km, greaterThan(1000));
      expect(result.km, lessThan(2000));
    });
  });

  group('Cuaca & Peringatan', () {
    test('WMO code dan parser hourly Open-Meteo bekerja benar', () {
      expect(weatherKindFromWmo(0), WeatherKind.cerah);
      expect(weatherKindFromWmo(3), WeatherKind.mendung);
      expect(weatherKindFromWmo(63), WeatherKind.hujan);
      expect(weatherKindFromWmo(95), WeatherKind.badai);

      final hours = parseOpenMeteoHourly({
        'hourly': {
          'time': ['2026-12-06T12:00', '2026-12-06T13:00'],
          'temperature_2m': [34.5, 35.0],
          'precipitation_probability': [20, 75],
          'weather_code': [2, 63],
          'wind_speed_10m': [12.0, 35.0],
          'relative_humidity_2m': [50, 72],
          'cloud_cover': [40, 90],
        },
      });
      expect(hours.length, 2);
      final target = forecastAt(hours, DateTime.utc(2026, 12, 6, 13, 15));
      expect(target, isNotNull);
      expect(target!.kind, WeatherKind.hujan);

      final alerts = assessForecast(target);
      expect(alerts.map((a) => a.title).join(' '), contains('hujan'));
      expect(alerts.map((a) => a.title).join(' '), contains('panas'));
      expect(alerts.map((a) => a.title).join(' '), contains('Angin'));
    });

    test('WeatherSummary mengklasifikasikan lintasan hujan, panas, dan kering', () {
      final wet = WeatherSummary.fromSamples([
        WeatherSample(
          date: DateTime.utc(2026, 11, 1, 12, 0),
          sessionKey: 1,
          airTemperature: 19,
          trackTemperature: 22,
          humidity: 88,
          pressure: 1009,
          windSpeed: 4,
          windDirection: 90,
          rainfall: true,
        ),
        WeatherSample(
          date: DateTime.utc(2026, 11, 1, 12, 1),
          sessionKey: 1,
          airTemperature: 19,
          trackTemperature: 22,
          humidity: 89,
          pressure: 1009,
          windSpeed: 5,
          windDirection: 95,
          rainfall: true,
        ),
      ]);
      expect(wet!.condition, 'Hujan');

      final hot = WeatherSummary.fromSamples([
        WeatherSample(
          date: DateTime.utc(2026, 11, 1, 12, 0),
          sessionKey: 1,
          airTemperature: 33,
          trackTemperature: 49,
          humidity: 35,
          pressure: 1012,
          windSpeed: 2,
          windDirection: 120,
          rainfall: false,
        ),
      ]);
      expect(hot!.condition, 'Panas');
    });

    test('WeatherService memakai koordinat sirkuit atau fallback geocoding', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'geocoding-api.open-meteo.com') {
          return http.Response(
            jsonEncode({
              'results': [
                {'name': 'New City', 'latitude': 10.5, 'longitude': 20.5},
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': ['2026-12-06T13:00'],
              'temperature_2m': [28.0],
              'precipitation_probability': [10],
              'weather_code': [0],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);

      final svc = WeatherService(
        client: client,
        now: () => DateTime.utc(2026, 11, 30),
      );
      final known = await svc.locate(circuitKey: 70, location: 'Yas Marina', country: 'UAE');
      expect(known.name, 'Yas Marina');
      final geocoded = await svc.locate(circuitKey: 9999, location: 'New City', country: 'Test');
      expect(geocoded.latitude, 10.5);

      expect(
        svc.canForecast(DateTime.utc(2026, 12, 4), DateTime.utc(2026, 12, 6)),
        isTrue,
      );
      expect(
        svc.canForecast(DateTime.utc(2027, 3, 1), DateTime.utc(2027, 3, 3)),
        isFalse,
      );

      final forecast = await svc.hourlyForecast(
        latitude: 24.46,
        longitude: 54.60,
        startUtc: DateTime.utc(2026, 12, 6),
        endUtc: DateTime.utc(2026, 12, 6),
      );
      expect(forecast.single.kind, WeatherKind.cerah);
    });
  });

  group('Jadwal & Pengingat', () {
    test('ScheduleRepository menyaring sesi mendatang dan mendukung cache offline', () async {
      SharedPreferences.setMockInitialValues({});
      var failNetwork = false;
      final client = MockClient((req) async {
        if (failNetwork) throw http.ClientException('offline');
        if (req.url.path == '/v1/meetings') {
          return http.Response(
            jsonEncode([
              {
                'meeting_key': 1302,
                'year': 2026,
                'meeting_name': 'Abu Dhabi Grand Prix',
                'location': 'Yas Marina',
                'circuit_key': 70,
                'circuit_short_name': 'Yas Marina Circuit',
                'gmt_offset': '04:00:00',
                'date_start': '2026-12-04T09:30:00Z',
                'date_end': '2026-12-06T15:00:00Z',
              },
            ]),
            200,
          );
        }
        return http.Response(
          jsonEncode([
            {
              'session_key': 11428,
              'meeting_key': 1302,
              'year': 2026,
              'session_name': 'Practice 1',
              'session_type': 'Practice',
              'date_start': '2026-11-28T09:30:00Z',
              'date_end': '2026-11-28T10:30:00Z',
            },
            {
              'session_key': 11436,
              'meeting_key': 1302,
              'year': 2026,
              'session_name': 'Race',
              'session_type': 'Race',
              'date_start': '2026-12-06T13:00:00Z',
              'date_end': '2026-12-06T15:00:00Z',
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);

      final repo = ScheduleRepository(
        api: OpenF1Service(client: client),
        now: () => DateTime.utc(2026, 11, 30),
      );
      final online = await repo.load();
      expect(online.fromCache, isFalse);
      expect(online.upcoming.length, 1);
      expect(online.next!.session.name, 'Race');

      failNetwork = true;
      final offlineRepo = ScheduleRepository(
        api: OpenF1Service(client: client),
        now: () => DateTime.utc(2026, 11, 30),
      );
      final cached = await offlineRepo.load();
      expect(cached.fromCache, isTrue);
      expect(cached.upcoming.single.session.sessionKey, 11436);
    });

    test('ReminderService menghitung waktu pengingat dan serialisasi ReminderEntry', () {
      final entry = ReminderEntry(
        sessionKey: 11436,
        meetingKey: 1302,
        sessionName: 'Race',
        meetingName: 'Abu Dhabi Grand Prix',
        circuit: 'Yas Marina',
        category: SessionCategory.race,
        startUtc: DateTime.utc(2026, 12, 6, 13, 0),
        endUtc: DateTime.utc(2026, 12, 6, 15, 0),
        forecast: 'Cerah 27°C · hujan 5%',
      );

      expect(
        ReminderService.reminderTime(entry.startUtc, 15),
        DateTime.utc(2026, 12, 6, 12, 45),
      );
      expect(ReminderService.reminderTitle(entry, 15), contains('15 menit'));
      expect(ReminderService.reminderBody(entry), contains('Cerah 27°C'));

      final restored = ReminderEntry.fromJson(entry.toJson());
      expect(restored.sessionKey, 11436);
      expect(restored.forecast, 'Cerah 27°C · hujan 5%');
    });
  });
}
