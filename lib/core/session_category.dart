/// Kategori sesi yang dapat dipilih untuk pengingat otomatis.
class SessionCategory {
  static const race = 'race';
  static const sprint = 'sprint';
  static const qualifying = 'qualifying';
  static const practice = 'practice';

  static const all = [race, sprint, qualifying, practice];

  static String label(String category) => switch (category) {
        race => 'Race',
        sprint => 'Sprint',
        qualifying => 'Kualifikasi',
        practice => 'Latihan',
        _ => category,
      };

  static String of(String sessionName, String sessionType) {
    final name = sessionName.toLowerCase();
    final type = sessionType.toLowerCase();
    if (name.contains('practice') || type.contains('practice')) return practice;
    if (name.contains('qualifying') || name.contains('shootout') || type.contains('qualifying')) {
      return qualifying;
    }
    if (name == 'sprint') return sprint;
    return race;
  }
}
