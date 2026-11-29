import 'app_settings.dart';

String monthId(int m) => const ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'][m-1];
String dayId(int weekday) => const ['Sen','Sel','Rab','Kam','Jum','Sab','Min'][weekday-1];
String two(int v) => v.toString().padLeft(2, '0');

/// Dipertahankan dari versi UTS (waktu tetap WIB).
DateTime toWib(DateTime value) => value.toUtc().add(const Duration(hours: 7));

/// UAS: waktu tampilan mengikuti zona waktu lokasi pengguna.
///
/// Mode otomatis memakai zona waktu perangkat (`toLocal`), sehingga
/// pengguna di WIB, WITA, WIT, atau luar negeri melihat jam yang sesuai.
DateTime toDisplay(DateTime value, [TimeZoneMode? mode]) {
  final m = mode ?? AppSettings.timeZoneMode.value;
  final fixed = m.fixedOffset;
  if (fixed == null) return value.toLocal();
  return value.toUtc().add(fixed);
}

Duration displayOffset(DateTime value, [TimeZoneMode? mode]) {
  final m = mode ?? AppSettings.timeZoneMode.value;
  return m.fixedOffset ?? value.toLocal().timeZoneOffset;
}

String offsetLabel(Duration offset) {
  final sign = offset.isNegative ? '-' : '+';
  final abs = offset.abs();
  final h = abs.inHours;
  final m = abs.inMinutes % 60;
  return m == 0 ? 'GMT$sign$h' : 'GMT$sign$h:${two(m)}';
}

/// Label singkat zona tampilan: WIB/WITA/WIT bila cocok, selain itu GMT±x.
String zoneLabel([DateTime? at, TimeZoneMode? mode]) {
  final offset = displayOffset(at ?? DateTime.now(), mode);
  return switch (offset.inMinutes) {
    420 => 'WIB',
    480 => 'WITA',
    540 => 'WIT',
    _ => offsetLabel(offset),
  };
}

String clockText(DateTime value, [TimeZoneMode? mode]) {
  final d = toDisplay(value, mode);
  return '${two(d.hour)}.${two(d.minute)}';
}

String shortDate(DateTime value) { final d=toDisplay(value); return '${d.day} ${monthId(d.month)} ${d.year}'; }
String dateRange(DateTime a, DateTime b) { final x=toDisplay(a), y=toDisplay(b); if(x.month==y.month) return '${x.day}–${y.day} ${monthId(y.month)} ${y.year}'; return '${x.day} ${monthId(x.month)}–${y.day} ${monthId(y.month)} ${y.year}'; }
String sessionTime(DateTime value, [TimeZoneMode? mode]) { final d=toDisplay(value, mode); return '${dayId(d.weekday)}, ${d.day} ${monthId(d.month)} · ${two(d.hour)}.${two(d.minute)} ${zoneLabel(value, mode)}'; }

/// Waktu lokal di sirkuit berdasarkan `gmt_offset` dari OpenF1.
String circuitTime(DateTime value, Duration gmtOffset, {bool withDay = false}) {
  final d = value.toUtc().add(gmtOffset);
  final clock = '${two(d.hour)}.${two(d.minute)}';
  final prefix = withDay ? '${dayId(d.weekday)}, ${d.day} ${monthId(d.month)} · ' : '';
  return '$prefix$clock ${offsetLabel(gmtOffset)}';
}

/// Teks hitung mundur, mis. `3h 04:12:09` atau `04:12:09`.
String countdownText(Duration d) {
  if (d.isNegative) return '00:00:00';
  final days = d.inDays;
  final hms = '${two(d.inHours % 24)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  return days > 0 ? '${days}h $hms' : hms;
}

/// Teks relatif singkat, mis. `2 hari lagi`, `3 jam lagi`, `15 menit lagi`.
String relativeText(DateTime target, [DateTime? now]) {
  final diff = target.difference(now ?? DateTime.now());
  if (diff.isNegative) return 'sudah dimulai';
  if (diff.inDays >= 1) return '${diff.inDays} hari lagi';
  if (diff.inHours >= 1) return '${diff.inHours} jam lagi';
  return '${diff.inMinutes < 1 ? 1 : diff.inMinutes} menit lagi';
}

String compactNumber(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
String thousands(num v) {
  final s = v.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}
String durationText(dynamic value) {
  if (value == null) return '—';
  if (value is List) return value.map(durationText).join(' / ');
  if (value is num) {
    final s=value.toDouble();
    final h=s~/3600; final m=(s%3600)~/60; final sec=s%60;
    if(h>0) return '$h:${m.toString().padLeft(2,'0')}:${sec.toStringAsFixed(3).padLeft(6,'0')}';
    if(m>0) return '$m:${sec.toStringAsFixed(3).padLeft(6,'0')}';
    return sec.toStringAsFixed(3);
  }
  return value.toString();
}
String gapText(dynamic value) {
  if(value==null) return '—';
  if(value is List) return value.isEmpty ? '—' : gapText(value.last);
  if(value is num) return value==0 ? 'Pemenang' : '+${value.toStringAsFixed(3)}';
  return value.toString();
}
