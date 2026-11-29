import 'package:f1_history/models/openf1_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Meeting memetakan identitas, tahun, dan tanggal JSON', () {
    final meeting = Meeting.fromJson({
      'meeting_key': 100,
      'year': 2025,
      'meeting_name': 'Test Grand Prix',
      'location': 'Test Circuit',
      'date_start': '2025-03-01T10:00:00Z',
      'date_end': '2025-03-03T10:00:00Z',
    });

    expect(meeting.meetingKey, 100);
    expect(meeting.year, 2025);
    expect(meeting.name, 'Test Grand Prix');
    expect(meeting.location, 'Test Circuit');
    expect(meeting.dateStart, DateTime.utc(2025, 3, 1, 10));
    expect(meeting.dateEnd, DateTime.utc(2025, 3, 3, 10));
  });

  test('Meeting menyediakan fallback untuk atribut kosong dan tanggal rusak',
      () {
    final meeting = Meeting.fromJson({'date_start': 'invalid'});

    expect(meeting.meetingKey, 0);
    expect(meeting.name, 'Grand Prix');
    expect(meeting.dateStart, DateTime(2000));
    expect(meeting.dateEnd, DateTime(2000));
    expect(meeting.isCancelled, isFalse);
  });

  test('SessionResult mempertahankan waktu kualifikasi dan status hasil', () {
    final result = SessionResult.fromJson({
      'driver_number': 44,
      'position': 0,
      'number_of_laps': 12,
      'duration': [90.5, 89.4, null],
      'gap_to_leader': [0.2, 0.3, null],
      'dnf': true,
    });

    expect(result.driverNumber, 44);
    expect(result.position, 0);
    expect(result.numberOfLaps, 12);
    expect(result.duration, [90.5, 89.4, null]);
    expect(result.gapToLeader, [0.2, 0.3, null]);
    expect(result.dnf, isTrue);
    expect(result.dns, isFalse);
    expect(result.dsq, isFalse);
  });

  test(
      'DriverStanding menerima poin bulat dan desimal serta menghitung selisih',
      () {
    final standing = DriverStanding.fromJson({
      'driver_number': 44,
      'position_current': 2,
      'points_current': 100,
      'points_start': 87.5,
    });

    expect(standing.pointsCurrent, 100.0);
    expect(standing.pointsStart, 87.5);
    expect(standing.racePoints, 12.5);
  });

  test('parseGmtOffset dan serialisasi Meeting/Session mempertahankan zona sirkuit', () {
    expect(parseGmtOffset('04:00:00'), const Duration(hours: 4));
    expect(parseGmtOffset('-05:00:00'), const Duration(hours: -5));
    expect(parseGmtOffset('-03:30:00'), const Duration(hours: -3, minutes: -30));
    expect(parseGmtOffset(null), Duration.zero);

    final m = Meeting.fromJson({
      'meeting_key': 1301,
      'circuit_key': 70,
      'year': 2026,
      'meeting_name': 'Abu Dhabi Grand Prix',
      'gmt_offset': '04:00:00',
      'date_start': '2026-12-04T09:30:00Z',
      'date_end': '2026-12-06T15:00:00Z',
    });
    final roundTrip = Meeting.fromJson(m.toJson());
    expect(roundTrip.circuitKey, 70);
    expect(roundTrip.gmtOffset, const Duration(hours: 4));
  });

  test('WeatherSample dan RaceControlMessage memetakan JSON dan kelompok pesan', () {
    final sample = WeatherSample.fromJson({
      'date': '2026-11-29T15:06:36Z',
      'session_key': 11428,
      'air_temperature': 25.3,
      'track_temperature': 38.6,
      'humidity': 56.5,
      'pressure': 1016.5,
      'wind_speed': 3.2,
      'wind_direction': 140,
      'rainfall': 1,
    });
    expect(sample.rainfall, isTrue);
    expect(sample.trackTemperature, 38.6);

    final sc = RaceControlMessage.fromJson({
      'date': '2026-11-29T16:10:00Z',
      'category': 'SafetyCar',
      'message': 'SAFETY CAR DEPLOYED',
      'lap_number': 18,
    });
    final pen = RaceControlMessage.fromJson({
      'date': '2026-11-29T16:15:00Z',
      'category': 'Other',
      'message': '5 SECOND TIME PENALTY FOR CAR 1',
    });
    final flag = RaceControlMessage.fromJson({
      'date': '2026-11-29T16:00:00Z',
      'category': 'Flag',
      'flag': 'GREEN',
      'message': 'GREEN LIGHT',
    });
    expect(sc.group, 'safety_car');
    expect(pen.group, 'penalty');
    expect(flag.group, 'flag');
  });
}
