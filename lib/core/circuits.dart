import 'dart:math' as math;

/// Koordinat sirkuit Formula 1 berdasarkan `circuit_key` OpenF1.
///
/// OpenF1 tidak menyediakan lintang/bujur sirkuit, padahal prakiraan cuaca
/// (Open-Meteo) membutuhkan koordinat. Daftar ini adalah data referensi
/// lokasi (bukan hasil balapan). Sirkuit yang belum terdaftar dicari lewat
/// geocoding Open-Meteo berdasarkan nama lokasi dari API.
class CircuitPoint {
  final int key;
  final String name;
  final double latitude, longitude;
  const CircuitPoint(this.key, this.name, this.latitude, this.longitude);
}

const Map<int, CircuitPoint> circuitPoints = {
  2: CircuitPoint(2, 'Silverstone', 52.0786, -1.0169),
  4: CircuitPoint(4, 'Hungaroring', 47.5789, 19.2486),
  6: CircuitPoint(6, 'Imola', 44.3439, 11.7167),
  7: CircuitPoint(7, 'Spa-Francorchamps', 50.4372, 5.9714),
  9: CircuitPoint(9, 'Austin', 30.1328, -97.6411),
  10: CircuitPoint(10, 'Melbourne', -37.8497, 144.9680),
  12: CircuitPoint(12, 'Kuala Lumpur', 2.7608, 101.7382),
  14: CircuitPoint(14, 'Interlagos', -23.7036, -46.6997),
  15: CircuitPoint(15, 'Catalunya', 41.5700, 2.2611),
  19: CircuitPoint(19, 'Spielberg', 47.2197, 14.7647),
  22: CircuitPoint(22, 'Monte Carlo', 43.7347, 7.4206),
  23: CircuitPoint(23, 'Montreal', 45.5000, -73.5228),
  39: CircuitPoint(39, 'Monza', 45.6156, 9.2811),
  46: CircuitPoint(46, 'Suzuka', 34.8431, 136.5407),
  49: CircuitPoint(49, 'Shanghai', 31.3389, 121.2197),
  55: CircuitPoint(55, 'Zandvoort', 52.3888, 4.5409),
  61: CircuitPoint(61, 'Singapore', 1.2914, 103.8640),
  63: CircuitPoint(63, 'Sakhir', 26.0325, 50.5106),
  65: CircuitPoint(65, 'Mexico City', 19.4042, -99.0907),
  70: CircuitPoint(70, 'Yas Marina', 24.4672, 54.6031),
  144: CircuitPoint(144, 'Baku', 40.3725, 49.8533),
  149: CircuitPoint(149, 'Jeddah', 21.6319, 39.1044),
  150: CircuitPoint(150, 'Lusail', 25.4900, 51.4542),
  151: CircuitPoint(151, 'Miami', 25.9581, -80.2389),
  152: CircuitPoint(152, 'Las Vegas', 36.1147, -115.1728),
  153: CircuitPoint(153, 'Madring', 40.4655, -3.6157),
};

/// Jarak lingkaran besar (haversine) dalam kilometer.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(a.toDouble()));
}

/// Sirkuit terdekat dari koordinat pengguna.
({CircuitPoint circuit, double km}) nearestCircuit(double lat, double lon) {
  CircuitPoint best = circuitPoints.values.first;
  var bestKm = double.infinity;
  for (final c in circuitPoints.values) {
    final km = distanceKm(lat, lon, c.latitude, c.longitude);
    if (km < bestKm) {
      best = c;
      bestKm = km;
    }
  }
  return (circuit: best, km: bestKm);
}
