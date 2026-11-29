import 'dart:convert';

import 'package:f1_history/services/openf1_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  OpenF1Service serviceWith(
    Future<http.Response> Function(http.Request) handler,
  ) {
    final client = MockClient(handler);
    addTearDown(client.close);
    return OpenF1Service(client: client);
  }

  Matcher errorContaining(String message) => throwsA(
        isA<OpenF1Exception>().having(
          (error) => error.message,
          'message',
          contains(message),
        ),
      );

  test('kalender memakai GET dan tahun, menyaring serta mengurutkan hasil',
      () async {
    final service = serviceWith((request) async {
      expect(request.method, 'GET');
      expect(request.url.scheme, 'https');
      expect(request.url.host, 'api.openf1.org');
      expect(request.url.path, '/v1/meetings');
      expect(request.url.queryParameters, {'year': '2025'});
      expect(request.headers['Accept'], 'application/json');
      return http.Response(
          jsonEncode([
            {
              'meeting_key': 2,
              'meeting_name': 'Second Grand Prix',
              'date_start': '2025-04-01T00:00:00Z',
            },
            {'meeting_key': 3, 'meeting_name': 'Pre-season Testing'},
            {
              'meeting_key': 1,
              'meeting_name': 'First Grand Prix',
              'date_start': '2025-03-01T00:00:00Z',
            },
          ]),
          200);
    });

    final meetings = await service.meetings(2025);

    expect(meetings.map((meeting) => meeting.meetingKey), [1, 2]);
  });

  test('permintaan berulang menggunakan cache tanpa GET tambahan', () async {
    var requestCount = 0;
    final service = serviceWith((request) async {
      requestCount++;
      return http.Response('[{"meeting_name":"Test Grand Prix"}]', 200);
    });

    final first = await service.meetings(2025);
    final second = await service.meetings(2025);

    expect(first.single.name, second.single.name);
    expect(requestCount, 1);
  });

  test('hasil Race menempatkan posisi tidak valid setelah klasifikasi',
      () async {
    final service = serviceWith((request) async {
      expect(request.url.path, '/v1/session_result');
      expect(request.url.queryParameters, {'session_key': '10'});
      return http.Response(
          jsonEncode([
            {'driver_number': 4, 'position': 0, 'number_of_laps': 5},
            {'driver_number': 2, 'position': 2, 'number_of_laps': 58},
            {'driver_number': 3, 'position': 0, 'number_of_laps': 40},
            {'driver_number': 1, 'position': 1, 'number_of_laps': 58},
          ]),
          200);
    });

    final results = await service.sessionResults(10);

    expect(results.map((result) => result.driverNumber), [1, 2, 3, 4]);
  });

  test('respons daftar kosong tetap menjadi hasil kosong', () async {
    final service = serviceWith((request) async => http.Response('[]', 200));
    expect(await service.meetings(2025), isEmpty);
  });

  test('HTTP 500 menghasilkan error sebelum parsing JSON', () async {
    final service =
        serviceWith((request) async => http.Response('invalid', 500));
    await expectLater(service.meetings(2025), errorContaining('HTTP 500'));
  });

  test('JSON rusak menghasilkan pesan respons tidak dapat dibaca', () async {
    final service =
        serviceWith((request) async => http.Response('invalid', 200));
    await expectLater(
        service.meetings(2025), errorContaining('tidak dapat dibaca'));
  });

  test('JSON bukan daftar menghasilkan pesan format tidak dikenali', () async {
    final service = serviceWith((request) async => http.Response('{}', 200));
    await expectLater(service.meetings(2025), errorContaining('Format data'));
  });

  test('koneksi gagal menghasilkan pesan untuk pengguna', () async {
    final service = serviceWith((request) async {
      throw http.ClientException('offline');
    });
    await expectLater(
        service.meetings(2025), errorContaining('Periksa koneksi'));
  });

  test('HTTP 403 menghasilkan pesan sesi belum tersedia', () async {
    final service =
        serviceWith((request) async => http.Response('Forbidden', 403));
    await expectLater(
        service.meetings(2025), errorContaining('belum tersedia'));
  });

  test('seasonSessions, meetingWeather, dan raceControl memanggil endpoint UAS',
      () async {
    final paths = <String>[];
    final service = serviceWith((request) async {
      paths.add('${request.url.path}?${request.url.query}');
      if (request.url.path == '/v1/sessions') {
        return http.Response(
          jsonEncode([
            {
              'session_key': 2,
              'session_name': 'Race',
              'date_start': '2026-12-06T13:00:00Z',
            },
            {
              'session_key': 1,
              'session_name': 'Practice 1',
              'date_start': '2026-12-04T09:30:00Z',
            },
          ]),
          200,
        );
      }
      if (request.url.path == '/v1/weather') {
        return http.Response(
          jsonEncode([
            {
              'date': '2026-11-29T15:10:00Z',
              'session_key': 11428,
              'air_temperature': 26.0,
              'track_temperature': 34.0,
              'rainfall': 0,
            },
            {
              'date': '2026-11-29T15:05:00Z',
              'session_key': 11428,
              'air_temperature': 25.0,
              'track_temperature': 33.0,
              'rainfall': 1,
            },
          ]),
          200,
        );
      }
      return http.Response(
        jsonEncode([
          {
            'date': '2026-11-29T16:10:00Z',
            'category': 'Flag',
            'flag': 'RED',
            'message': 'RED FLAG',
          },
          {
            'date': '2026-11-29T16:00:00Z',
            'category': 'Flag',
            'flag': 'GREEN',
            'message': 'GREEN LIGHT',
          },
        ]),
        200,
      );
    });

    final sessions = await service.seasonSessions(2026);
    final weather = await service.meetingWeather(1301);
    final rc = await service.raceControl(11428);

    expect(sessions.map((s) => s.sessionKey), [1, 2]);
    expect(weather.first.rainfall, isTrue);
    expect(rc.first.flag, 'GREEN');
    expect(paths, [
      '/v1/sessions?year=2026',
      '/v1/weather?meeting_key=1301',
      '/v1/race_control?session_key=11428',
    ]);
  });
}
