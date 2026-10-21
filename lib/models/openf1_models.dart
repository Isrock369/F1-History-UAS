class Meeting {
  final int meetingKey, year;
  final String name, officialName, location, countryCode, countryName, countryFlag;
  final String circuitShortName, circuitType, circuitImage;
  final DateTime dateStart, dateEnd;
  final bool isCancelled;
  const Meeting({required this.meetingKey, required this.year, required this.name,
    required this.officialName, required this.location, required this.countryCode,
    required this.countryName, required this.countryFlag, required this.circuitShortName,
    required this.circuitType, required this.circuitImage, required this.dateStart,
    required this.dateEnd, required this.isCancelled});
  factory Meeting.fromJson(Map<String,dynamic> j) => Meeting(
    meetingKey: j['meeting_key'] ?? 0,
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
  final int sessionKey, meetingKey, year;
  final String name, type, location, countryName;
  final DateTime dateStart, dateEnd;
  final bool isCancelled;
  const Session({required this.sessionKey, required this.meetingKey, required this.year,
    required this.name, required this.type, required this.location, required this.countryName,
    required this.dateStart, required this.dateEnd, required this.isCancelled});
  factory Session.fromJson(Map<String,dynamic> j) => Session(
    sessionKey: j['session_key'] ?? 0,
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
