String monthId(int m) => const ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'][m-1];
String dayId(int weekday) => const ['Sen','Sel','Rab','Kam','Jum','Sab','Min'][weekday-1];
DateTime toWib(DateTime value) => value.toUtc().add(const Duration(hours: 7));
String shortDate(DateTime value) { final d=toWib(value); return '${d.day} ${monthId(d.month)} ${d.year}'; }
String dateRange(DateTime a, DateTime b) { final x=toWib(a), y=toWib(b); if(x.month==y.month) return '${x.day}–${y.day} ${monthId(y.month)} ${y.year}'; return '${x.day} ${monthId(x.month)}–${y.day} ${monthId(y.month)} ${y.year}'; }
String sessionTime(DateTime value) { final d=toWib(value); return '${dayId(d.weekday)}, ${d.day} ${monthId(d.month)} · ${d.hour.toString().padLeft(2,'0')}.${d.minute.toString().padLeft(2,'0')} WIB'; }
String compactNumber(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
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
