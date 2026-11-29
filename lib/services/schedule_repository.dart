import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/openf1_models.dart';
import 'openf1_service.dart';

class ScheduledSession {
  final Session session;
  final Meeting meeting;
  const ScheduledSession(this.session, this.meeting);
}

class ScheduleData {
  final int season;
  final List<Meeting> meetings;
  final List<ScheduledSession> upcoming;
  final bool fromCache;
  final DateTime fetchedAt;
  const ScheduleData({
    required this.season,
    required this.meetings,
    required this.upcoming,
    required this.fromCache,
    required this.fetchedAt,
  });

  ScheduledSession? get next => upcoming.isEmpty ? null : upcoming.first;

  /// Sesi mendatang dikelompokkan per Grand Prix (urut kronologis).
  List<(Meeting, List<ScheduledSession>)> get byMeeting {
    final out = <(Meeting, List<ScheduledSession>)>[];
    for (final s in upcoming) {
      if (out.isEmpty || out.last.$1.meetingKey != s.meeting.meetingKey) {
        out.add((s.meeting, [s]));
      } else {
        out.last.$2.add(s);
      }
    }
    return out;
  }
}

/// UAS: sumber data halaman Jadwal & Pengingat.
///
/// Mengambil sesi musim berjalan, menggabungkannya dengan Grand Prix, lalu
/// menyimpan salinan di perangkat agar jadwal tetap tampil saat offline
/// (atau saat API membatasi akses ketika sesi live berlangsung).
class ScheduleRepository {
  static const _cacheKey = 'schedule_cache_v1';

  final OpenF1Service api;
  final DateTime Function() now;
  ScheduleRepository({OpenF1Service? api, DateTime Function()? now})
      : api = api ?? openF1,
        now = now ?? DateTime.now;

  /// Gabungkan sesi dengan meeting Grand Prix dan sisakan yang belum selesai.
  static List<ScheduledSession> upcomingFrom(
    List<Meeting> meetings,
    List<Session> sessions,
    DateTime nowUtc,
  ) {
    final byKey = {for (final m in meetings) m.meetingKey: m};
    final out = <ScheduledSession>[];
    for (final s in sessions) {
      final m = byKey[s.meetingKey];
      if (m == null || s.isCancelled || m.isCancelled) continue;
      if (!s.dateEnd.isAfter(nowUtc)) continue;
      out.add(ScheduledSession(s, m));
    }
    out.sort((a, b) => a.session.dateStart.compareTo(b.session.dateStart));
    return out;
  }

  Future<ScheduleData> _fetchSeason(int year) async {
    final meetings = await api.meetings(year);
    final sessions = await api.seasonSessions(year);
    return ScheduleData(
      season: year,
      meetings: meetings,
      upcoming: upcomingFrom(meetings, sessions, now().toUtc()),
      fromCache: false,
      fetchedAt: now(),
    );
  }

  Future<ScheduleData> load() async {
    final year = now().year;
    try {
      var data = await _fetchSeason(year);
      if (data.upcoming.isEmpty) {
        // Musim berjalan selesai: coba kalender musim berikutnya bila sudah rilis.
        try {
          final nextSeason = await _fetchSeason(year + 1);
          if (nextSeason.upcoming.isNotEmpty) data = nextSeason;
        } catch (_) {}
      }
      await _save(data);
      return data;
    } catch (error) {
      final cached = await _read();
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<void> _save(ScheduleData data) async {
    try {
      final p = await SharedPreferences.getInstance();
      final usedMeetings = {for (final s in data.upcoming) s.meeting.meetingKey: s.meeting};
      await p.setString(
        _cacheKey,
        jsonEncode({
          'season': data.season,
          'fetched_at': data.fetchedAt.toIso8601String(),
          'meetings': usedMeetings.values.map((m) => m.toJson()).toList(),
          'sessions': data.upcoming.map((s) => s.session.toJson()).toList(),
        }),
      );
    } catch (_) {}
  }

  Future<ScheduleData?> _read() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_cacheKey);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final meetings = (j['meetings'] as List)
          .map((e) => Meeting.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final sessions = (j['sessions'] as List)
          .map((e) => Session.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return ScheduleData(
        season: j['season'] ?? now().year,
        meetings: meetings,
        upcoming: upcomingFrom(meetings, sessions, now().toUtc()),
        fromCache: true,
        fetchedAt: DateTime.tryParse(j['fetched_at'] ?? '') ?? now(),
      );
    } catch (_) {
      return null;
    }
  }
}

final scheduleRepository = ScheduleRepository();
