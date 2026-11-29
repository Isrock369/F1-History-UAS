import '../core/session_category.dart';

/// Mengubah `gmt_offset` OpenF1 (mis. `03:00:00`, `-05:00:00`) menjadi Duration.
Duration parseGmtOffset(Object? raw) {
  if (raw is! String || raw.isEmpty) return Duration.zero;
  final negative = raw.startsWith('-');
  final parts = raw.replaceFirst(RegExp(r'^[+-]'), '').split(':');
  final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 0;
  final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
  final d = Duration(hours: h, minutes: m);
  return negative ? -d : d;
}

String formatGmtOffset(Duration d) {
  final sign = d.isNegative ? '-' : '';
  final a = d.abs();
  return '$sign${a.inHours.toString().padLeft(2, '0')}:${(a.inMinutes % 60).toString().padLeft(2, '0')}:00';
}

class Meeting {
  final int meetingKey, year, circuitKey;
  final String name, officialName, location, countryCode, countryName, countryFlag;
  final String circuitShortName, circuitType, circuitImage;
  final DateTime dateStart, dateEnd;
  final Duration gmtOffset;
  final bool isCancelled;
  const Meeting({required this.meetingKey, required this.year, required this.name,
    required this.officialName, required this.location, required this.countryCode,
    required this.countryName, required this.countryFlag, required this.circuitShortName,
    required this.circuitType, required this.circuitImage, required this.dateStart,
    required this.dateEnd, required this.isCancelled, this.circuitKey = 0,
    this.gmtOffset = Duration.zero});

  bool isPast([DateTime? now]) => !dateEnd.isAfter((now ?? DateTime.now()).toUtc());
  bool isUpcoming([DateTime? now]) => dateStart.isAfter((now ?? DateTime.now()).toUtc());

  Map<String, dynamic> toJson() => {
    'meeting_key': meetingKey, 'year': year, 'meeting_name': name,
    'meeting_official_name': officialName, 'location': location,
    'country_code': countryCode, 'country_name': countryName, 'country_flag': countryFlag,
    'circuit_key': circuitKey, 'circuit_short_name': circuitShortName,
    'circuit_type': circuitType, 'circuit_image': circuitImage,
    'gmt_offset': formatGmtOffset(gmtOffset),
    'date_start': dateStart.toIso8601String(), 'date_end': dateEnd.toIso8601String(),
    'is_cancelled': isCancelled,
  };

  factory Meeting.fromJson(Map<String,dynamic> j) => Meeting(
    meetingKey: j['meeting_key'] ?? 0,
    circuitKey: j['circuit_key'] ?? 0,
    gmtOffset: parseGmtOffset(j['gmt_offset']),
    year: j['year'] ?? 0,
    name: j['meeting_name'] ?? 'Grand Prix',
    officialName: j['meeting_official_name'] ?? '',
    location: j['location'] ?? '-',
    countryCode: j['country_code'] ?? '',
    countryName: j['country_name'] ?? '-',
    countryFlag: j['country_flag'] ?? '',
    circuitShortName: j['circuit_short_name'] ?? '-',
    circuitType: j['circuit_type'] ?? '-',
    circuitImage: j['circuit_image'] ?? '',
    dateStart: DateTime.tryParse(j['date_start'] ?? '') ?? DateTime(2000),
    dateEnd: DateTime.tryParse(j['date_end'] ?? '') ?? DateTime(2000),
    isCancelled: j['is_cancelled'] ?? false,
  );
}

class Session {
  final int sessionKey, meetingKey, year, circuitKey;
  final String name, type, location, countryName, circuitShortName;
  final DateTime dateStart, dateEnd;
  final Duration gmtOffset;
  final bool isCancelled;
  const Session({required this.sessionKey, required this.meetingKey, required this.year,
    required this.name, required this.type, required this.location, required this.countryName,
    required this.dateStart, required this.dateEnd, required this.isCancelled,
    this.circuitKey = 0, this.circuitShortName = '-', this.gmtOffset = Duration.zero});

  /// race / sprint / qualifying / practice
  String get category => SessionCategory.of(name, type);
  bool isFinished([DateTime? now]) => !dateEnd.isAfter((now ?? DateTime.now()).toUtc());
  bool isLive([DateTime? now]) {
    final n = (now ?? DateTime.now()).toUtc();
    return !dateStart.isAfter(n) && dateEnd.isAfter(n);
  }

  Map<String, dynamic> toJson() => {
    'session_key': sessionKey, 'meeting_key': meetingKey, 'year': year,
    'session_name': name, 'session_type': type, 'location': location,
    'country_name': countryName, 'circuit_key': circuitKey,
    'circuit_short_name': circuitShortName, 'gmt_offset': formatGmtOffset(gmtOffset),
    'date_start': dateStart.toIso8601String(), 'date_end': dateEnd.toIso8601String(),
    'is_cancelled': isCancelled,
  };

  factory Session.fromJson(Map<String,dynamic> j) => Session(
    sessionKey: j['session_key'] ?? 0,
    circuitKey: j['circuit_key'] ?? 0,
    circuitShortName: j['circuit_short_name'] ?? '-',
    gmtOffset: parseGmtOffset(j['gmt_offset']),
    meetingKey: j['meeting_key'] ?? 0,
    year: j['year'] ?? 0,
    name: j['session_name'] ?? 'Session',
    type: j['session_type'] ?? '',
    location: j['location'] ?? '-',
    countryName: j['country_name'] ?? '-',
    dateStart: DateTime.tryParse(j['date_start'] ?? '') ?? DateTime(2000),
    dateEnd: DateTime.tryParse(j['date_end'] ?? '') ?? DateTime(2000),
    isCancelled: j['is_cancelled'] ?? false,
  );
}

class Driver {
  final int number;
  final String fullName, acronym, teamName, teamColour, headshotUrl, countryCode;
  const Driver({required this.number, required this.fullName, required this.acronym,
    required this.teamName, required this.teamColour, required this.headshotUrl,
    required this.countryCode});
  factory Driver.fromJson(Map<String,dynamic> j) => Driver(
    number: j['driver_number'] ?? 0,
    fullName: j['full_name'] ?? 'Driver',
    acronym: j['name_acronym'] ?? '',
    teamName: j['team_name'] ?? '-',
    teamColour: j['team_colour'] ?? '9A9AA8',
    headshotUrl: j['headshot_url'] ?? '',
    countryCode: j['country_code'] ?? '',
  );
}

class SessionResult {
  final int driverNumber, position, numberOfLaps;
  final dynamic duration, gapToLeader;
  final bool dnf, dns, dsq;
  const SessionResult({required this.driverNumber, required this.position,
    required this.numberOfLaps, required this.duration, required this.gapToLeader,
    required this.dnf, required this.dns, required this.dsq});
  factory SessionResult.fromJson(Map<String,dynamic> j) => SessionResult(
    driverNumber: j['driver_number'] ?? 0,
    position: j['position'] ?? 0,
    numberOfLaps: j['number_of_laps'] ?? 0,
    duration: j['duration'], gapToLeader: j['gap_to_leader'],
    dnf: j['dnf'] ?? false, dns: j['dns'] ?? false, dsq: j['dsq'] ?? false,
  );
}

class DriverStanding {
  final int driverNumber, positionCurrent, positionStart;
  final double pointsCurrent, pointsStart;
  const DriverStanding({required this.driverNumber, required this.positionCurrent,
    required this.positionStart, required this.pointsCurrent, required this.pointsStart});
  double get racePoints => pointsCurrent - pointsStart;
  factory DriverStanding.fromJson(Map<String,dynamic> j) => DriverStanding(
    driverNumber: j['driver_number'] ?? 0,
    positionCurrent: j['position_current'] ?? 0,
    positionStart: j['position_start'] ?? 0,
    pointsCurrent: (j['points_current'] as num?)?.toDouble() ?? 0,
    pointsStart: (j['points_start'] as num?)?.toDouble() ?? 0,
  );
}

class TeamStanding {
  final String teamName;
  final int positionCurrent, positionStart;
  final double pointsCurrent, pointsStart;
  const TeamStanding({required this.teamName, required this.positionCurrent,
    required this.positionStart, required this.pointsCurrent, required this.pointsStart});
  factory TeamStanding.fromJson(Map<String,dynamic> j) => TeamStanding(
    teamName: j['team_name'] ?? '-',
    positionCurrent: j['position_current'] ?? 0,
    positionStart: j['position_start'] ?? 0,
    pointsCurrent: (j['points_current'] as num?)?.toDouble() ?? 0,
    pointsStart: (j['points_start'] as num?)?.toDouble() ?? 0,
  );
}

/// Sampel cuaca OpenF1 (`/weather`), direkam sekitar tiap menit selama sesi.
class WeatherSample {
  final DateTime date;
  final int sessionKey;
  final double airTemperature, trackTemperature, humidity, pressure, windSpeed;
  final int windDirection;
  final bool rainfall;
  const WeatherSample({required this.date, required this.sessionKey,
    required this.airTemperature, required this.trackTemperature, required this.humidity,
    required this.pressure, required this.windSpeed, required this.windDirection,
    required this.rainfall});
  factory WeatherSample.fromJson(Map<String, dynamic> j) => WeatherSample(
    date: DateTime.tryParse(j['date'] ?? '') ?? DateTime(2000),
    sessionKey: j['session_key'] ?? 0,
    airTemperature: (j['air_temperature'] as num?)?.toDouble() ?? 0,
    trackTemperature: (j['track_temperature'] as num?)?.toDouble() ?? 0,
    humidity: (j['humidity'] as num?)?.toDouble() ?? 0,
    pressure: (j['pressure'] as num?)?.toDouble() ?? 0,
    windSpeed: (j['wind_speed'] as num?)?.toDouble() ?? 0,
    windDirection: (j['wind_direction'] as num?)?.toInt() ?? 0,
    rainfall: ((j['rainfall'] as num?) ?? 0) > 0,
  );
}

/// Pesan Race Control OpenF1 (`/race_control`): bendera, safety car, penalti.
class RaceControlMessage {
  final DateTime date;
  final String category, message;
  final String? flag, scope;
  final int? lapNumber, driverNumber, sector;
  const RaceControlMessage({required this.date, required this.category,
    required this.message, this.flag, this.scope, this.lapNumber, this.driverNumber,
    this.sector});
  factory RaceControlMessage.fromJson(Map<String, dynamic> j) => RaceControlMessage(
    date: DateTime.tryParse(j['date'] ?? '') ?? DateTime(2000),
    category: j['category'] ?? 'Other',
    message: j['message'] ?? '',
    flag: j['flag'],
    scope: j['scope'],
    lapNumber: (j['lap_number'] as num?)?.toInt(),
    driverNumber: (j['driver_number'] as num?)?.toInt(),
    sector: (j['sector'] as num?)?.toInt(),
  );

  /// Kelompok tampilan: flag, safety_car, penalty, other.
  String get group {
    final c = category.toLowerCase();
    final m = message.toUpperCase();
    if (c == 'safetycar' || m.contains('SAFETY CAR')) return 'safety_car';
    if (c == 'flag') return 'flag';
    if (m.contains('PENALTY') || m.contains('INVESTIGATION') || m.contains('NOTED') ||
        m.contains('REPRIMAND') || m.contains('DELETED')) {
      return 'penalty';
    }
    return 'other';
  }
}
