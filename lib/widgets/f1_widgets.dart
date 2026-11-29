import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../models/openf1_models.dart';
import '../services/reminder_service.dart';

BoxDecoration f1Card({double radius = 16, Color color = AppColors.surface}) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border),
    );

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Text('F1 HISTORY', style: AppText.overline());
}

class SectionHeading extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeading({super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: AppText.titleMedium())),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Row(
                  children: [
                    Text(action!, style: AppText.caption(onAction == null ? AppColors.muted : AppColors.red)),
                    if (onAction != null) ...[
                      const SizedBox(width: 3),
                      const Icon(Icons.north_east, size: 13, color: AppColors.red),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final double height;
  const PrimaryButton({super.key, required this.text, required this.onTap, this.height = 56});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: height,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.red,
            disabledBackgroundColor: AppColors.red.withValues(alpha: .45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(height > 50 ? 16 : 8),
            ),
          ),
          child: Text(text, style: AppText.label()),
        ),
      );
}

class CircleBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const CircleBackButton({super.key, this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap ?? () => Navigator.maybePop(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 40,
          height: 40,
          decoration: f1Card(radius: 20),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
      );
}

class ScreenBackHeader extends StatelessWidget {
  final String title;
  const ScreenBackHeader(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            const CircleBackButton(),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Brand(),
                const SizedBox(height: 2),
                Text(title, style: AppText.label()),
              ],
            ),
          ],
        ),
      );
}

class TabBackHeader extends StatelessWidget {
  final String title;
  final int backTo;
  const TabBackHeader(this.title, {super.key, this.backTo = 0});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            CircleBackButton(onTap: () => ShellNav.index.value = backTo),
            const SizedBox(width: 12),
            Text(title, style: AppText.label()),
          ],
        ),
      );
}

class SeasonSummary extends StatelessWidget {
  final int year, completed, total;
  const SeasonSummary({super.key, required this.year, required this.completed, required this.total});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : (completed / total * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: f1Card(radius: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.red, width: 2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.adjust, size: 20, color: AppColors.red),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Musim $year', style: AppText.label()),
                const SizedBox(height: 3),
                Text('$completed dari $total seri selesai', style: AppText.caption()),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$pct%', style: AppText.mono(17)),
              const SizedBox(height: 6),
              SizedBox(
                width: 52,
                height: 3,
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : completed / total,
                  backgroundColor: AppColors.border,
                  color: AppColors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MeetingRow extends StatelessWidget {
  final Meeting meeting;
  final int round;
  final VoidCallback onTap;
  const MeetingRow({super.key, required this.meeting, required this.round, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: f1Card(),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: meeting.countryFlag.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: Image.network(
                          meeting.countryFlag,
                          width: 34,
                          height: 22,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Text(meeting.countryCode, style: AppText.caption(AppColors.text)),
                        ),
                      )
                    : Text(meeting.countryCode, style: AppText.caption(AppColors.text)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('RONDE ${round.toString().padLeft(2, '0')}', style: AppText.overline()),
                    const SizedBox(height: 2),
                    Text(meeting.name, style: AppText.label(), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      '${meeting.location} · ${dateRange(meeting.dateStart, meeting.dateEnd)}',
                      style: AppText.caption(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 22),
            ],
          ),
        ),
      );
}

class EventContextCard extends StatelessWidget {
  final Meeting meeting;
  final int round, total;
  const EventContextCard({super.key, required this.meeting, required this.round, required this.total});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: f1Card(),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: Text(meeting.countryCode, style: AppText.caption(AppColors.text)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RONDE ${round.toString().padLeft(2, '0')} / $total · ${meeting.year}', style: AppText.overline()),
                  const SizedBox(height: 2),
                  Text(meeting.name, style: AppText.label()),
                  const SizedBox(height: 2),
                  Text('${meeting.location} · ${dateRange(meeting.dateStart, meeting.dateEnd)}', style: AppText.caption()),
                ],
              ),
            ),
          ],
        ),
      );
}

class FeaturedMeetingCard extends StatelessWidget {
  final Meeting meeting;
  final int round, total;
  final String badge;
  final VoidCallback onTap;
  final Color accent;
  const FeaturedMeetingCard({
    super.key,
    required this.meeting,
    required this.round,
    required this.total,
    required this.onTap,
    this.badge = 'GRAND PRIX BERIKUTNYA',
    this.accent = AppColors.red,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc();
    final past = !meeting.dateEnd.isAfter(now);
    final upcoming = meeting.dateStart.isAfter(now);
    final status = upcoming
        ? 'MENUJU GRAND PRIX'
        : past
            ? 'BALAPAN SELESAI'
            : 'AKHIR PEKAN BALAP';

    return Container(
      decoration: f1Card(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 168,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent.withValues(alpha: .26),
                        AppColors.surface2,
                        AppColors.bg,
                      ],
                      stops: const [0, .56, 1],
                    ),
                  ),
                ),
                Positioned(
                  right: -8,
                  top: 20,
                  child: Text(
                    meeting.countryCode.isEmpty ? 'F1' : meeting.countryCode,
                    style: AppText.mono(
                      72,
                      color: Colors.white.withValues(alpha: .035),
                      weight: FontWeight.w900,
                    ),
                  ),
                ),
                if (meeting.circuitImage.isNotEmpty)
                  Positioned(
                    right: 10,
                    top: 26,
                    width: 152,
                    height: 94,
                    child: Opacity(
                      opacity: .26,
                      child: Image.network(
                        meeting.circuitImage,
                        fit: BoxFit.contain,
                        color: Colors.white,
                        colorBlendMode: BlendMode.srcIn,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  )
                else
                  Positioned(
                    right: 26,
                    top: 42,
                    child: Icon(
                      Icons.route_rounded,
                      size: 72,
                      color: Colors.white.withValues(alpha: .10),
                    ),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xF20B0B0F)],
                      stops: [.32, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(badge, style: AppText.overline(AppColors.text)),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 14,
                  child: Container(
                    height: 30,
                    constraints: const BoxConstraints(minWidth: 42),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: AppColors.bg.withValues(alpha: .78),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withValues(alpha: .08)),
                    ),
                    alignment: Alignment.center,
                    child: meeting.countryFlag.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: Image.network(
                              meeting.countryFlag,
                              width: 24,
                              height: 16,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Text(
                                meeting.countryCode,
                                style: AppText.overline(AppColors.text),
                              ),
                            ),
                          )
                        : Text(
                            meeting.countryCode,
                            style: AppText.overline(AppColors.text),
                          ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: .55),
                                  blurRadius: 9,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'RONDE ${round.toString().padLeft(2, '0')} / $total',
                            style: AppText.overline(AppColors.text),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meeting.location.toUpperCase(),
                        style: AppText.titleLarge().copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${meeting.circuitShortName} · ${meeting.countryName}',
                        style: AppText.caption(const Color(0xC9FFFFFF)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(status, style: AppText.overline(AppColors.muted)),
                    ),
                    Text(
                      dateRange(meeting.dateStart, meeting.dateEnd),
                      style: AppText.caption(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        round.toString().padLeft(2, '0'),
                        'RONDE',
                      ),
                    ),
                    Container(width: 1, height: 34, color: AppColors.border),
                    Expanded(child: _HeroMetric('$total', 'TOTAL')),
                    Container(width: 1, height: 34, color: AppColors.border),
                    Expanded(child: _HeroMetric('${meeting.year}', 'MUSIM')),
                  ],
                ),
                const SizedBox(height: 9),
                PrimaryButton(
                  text: past ? 'Lihat hasil & sesi  ↗' : 'Detail Grand Prix  ↗',
                  height: 38,
                  onTap: onTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color meetingAccentColor(String countryCode) {
  const palette = <Color>[
    Color(0xFF00AEEF),
    Color(0xFFFF7A00),
    Color(0xFF8E62FF),
    Color(0xFF00C2A8),
    Color(0xFFFFC400),
    Color(0xFFE10600),
    Color(0xFFEC4C93),
  ];
  if (countryCode.isEmpty) return AppColors.red;
  final hash = countryCode.codeUnits.fold<int>(0, (a, b) => a + b);
  return palette[hash % palette.length];
}

class _HeroMetric extends StatelessWidget {
  final String value, label;
  const _HeroMetric(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value, style: AppText.mono(value.length > 3 ? 18 : 24)),
          const SizedBox(height: 2),
          Text(label, style: AppText.overline(AppColors.muted)),
        ],
      );
}

Color teamColor(String value) {
  try {
    final clean = value.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  } catch (_) {
    return AppColors.muted;
  }
}

Color positionColor(int p) => p == 1
    ? AppColors.gold
    : p == 2
        ? AppColors.silver
        : p == 3
            ? AppColors.bronze
            : AppColors.text;

class ClassificationRow extends StatelessWidget {
  final int position;
  final Driver? driver;
  final String rightTop, rightBottom;
  final VoidCallback? onTap;
  const ClassificationRow({
    super.key,
    required this.position,
    required this.driver,
    required this.rightTop,
    this.rightBottom = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: f1Card(),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text('P$position', textAlign: TextAlign.center, style: AppText.label(positionColor(position))),
              ),
              Container(
                width: 4,
                height: 36,
                decoration: BoxDecoration(
                  color: position <= 3 ? positionColor(position) : teamColor(driver?.teamColour ?? ''),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(driver?.fullName ?? 'Driver #?', style: AppText.label(), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text('${driver?.teamName ?? '-'} · #${driver?.number ?? '-'}', style: AppText.caption(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(rightTop, style: AppText.mono(12, color: position == 1 ? AppColors.gold : AppColors.muted, weight: FontWeight.w400)),
                  if (rightBottom.isNotEmpty)
                    Text(rightBottom, style: AppText.mono(12, color: position == 1 ? AppColors.gold : AppColors.muted, weight: FontWeight.w400)),
                ],
              ),
            ],
          ),
        ),
      );
}

class LoadingState extends StatelessWidget {
  final String text;
  const LoadingState(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          children: [
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: Column(
                children: [
                  const _F1LoadingTire(),
                  const SizedBox(height: 12),
                  Text(text, style: AppText.caption()),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(4, (_) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _SkeletonCard(),
            )),
          ],
        ),
      );
}

class _F1LoadingTire extends StatefulWidget {
  const _F1LoadingTire();
  @override
  State<_F1LoadingTire> createState() => _F1LoadingTireState();
}

class _F1LoadingTireState extends State<_F1LoadingTire> with SingleTickerProviderStateMixin {
  late final AnimationController c;
  @override
  void initState() { super.initState(); c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(); }
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: c,
    child: Container(
      width: 44, height: 44,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.red, width: 4)),
      child: Center(child: Container(width: 15, height: 15, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.border, width: 3)))),
    ),
  );
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();
  @override
  Widget build(BuildContext context) => Container(
    height: 84,
    padding: const EdgeInsets.all(16),
    decoration: f1Card(),
    child: Row(children: [
      Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(10))),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 70, height: 9, decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(5))),
        const SizedBox(height: 8),
        Container(width: 190, height: 13, decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(6))),
        const SizedBox(height: 8),
        Container(width: 140, height: 9, decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(5))),
      ])),
    ]),
  );
}

class ErrorState extends StatelessWidget {
  final Object? error;
  final VoidCallback onRetry;
  const ErrorState({super.key, this.error, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, color: AppColors.red, size: 42),
              const SizedBox(height: 14),
              Text('Gagal Memuat Data', style: AppText.titleMedium()),
              const SizedBox(height: 8),
              Text(error?.toString() ?? 'Periksa koneksi internet.', textAlign: TextAlign.center, style: AppText.caption()),
              const SizedBox(height: 18),
              SizedBox(width: 180, child: PrimaryButton(text: 'Coba Lagi', height: 44, onTap: onRetry)),
            ],
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, color: AppColors.muted, size: 48),
              const SizedBox(height: 12),
              Text(text, style: AppText.label()),
              const SizedBox(height: 6),
              Text('Coba pilih musim atau data lain.', textAlign: TextAlign.center, style: AppText.caption()),
            ],
          ),
        ),
      );
}

class AppBottomNav extends StatelessWidget {
  final int active;
  final bool nested;
  const AppBottomNav({super.key, required this.active, this.nested = false});

  static const items = [
    (Icons.adjust, 'Beranda'),
    (Icons.sports_score_outlined, 'Grand Prix'),
    (Icons.notifications_active_outlined, 'Jadwal'),
    (Icons.emoji_events_outlined, 'Klasemen'),
    (Icons.sports_motorsports_outlined, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Map<int, ReminderEntry>>(
        valueListenable: reminders.entries,
        builder: (context, reminderMap, _) => Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          padding: const EdgeInsets.fromLTRB(6, 9, 6, 8),
          child: SafeArea(
            top: false,
            child: Row(
              children: List.generate(items.length, (i) {
                final on = i == active;
                final showDot = i == ShellTab.schedule && reminderMap.isNotEmpty;
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      ShellNav.index.value = i;
                      if (nested) Navigator.of(context).popUntil((r) => r.isFirst);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(items[i].$1, size: 22, color: on ? AppColors.red : AppColors.muted),
                              if (showDot)
                                Positioned(
                                  right: -3,
                                  top: -2,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: AppColors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            items[i].$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption(on ? AppColors.red : AppColors.muted)
                                .copyWith(fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          Container(width: 16, height: 2, color: on ? AppColors.red : Colors.transparent),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      );
}
