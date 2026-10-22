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
}
