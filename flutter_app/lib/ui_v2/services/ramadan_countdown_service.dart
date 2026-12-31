import 'package:flutter/foundation.dart';

enum RamadanPhase {
  beforeRamadan,
  inRamadan,
  eidAlFitr,
}

@immutable
class RamadanCountdownInfo {
  final int hijriYear;
  final RamadanPhase phase;
  final int daysRemaining;
  final int? currentRamadanDay;

  const RamadanCountdownInfo({
    required this.hijriYear,
    required this.phase,
    required this.daysRemaining,
    this.currentRamadanDay,
  });

  String label({required String languageCode}) {
    if (phase == RamadanPhase.inRamadan) {
      final day = currentRamadanDay ?? 1;
      return switch (languageCode) {
        'en' => 'Ramadan Day $day · Eid in $daysRemaining d',
        'tr' => 'Ramazan $day. Gün · Bayram $daysRemaining g',
        _ => 'اليوم $day من رمضان · العيد خلال $daysRemaining يوم',
      };
    }
    if (phase == RamadanPhase.eidAlFitr) {
      return switch (languageCode) {
        'en' => 'Eid al-Fitr Mubarak · Ramadan $hijriYear in $daysRemaining d',
        'tr' => 'Ramazan Bayramınız Mübarek · $daysRemaining g',
        _ => 'عيد فطر مبارك · رمضان $hijriYear خلال $daysRemaining يوم',
      };
    }
    return switch (languageCode) {
      'en' => 'Ramadan $hijriYear AH in $daysRemaining d',
      'tr' => 'Ramazan $hijriYear H. · $daysRemaining gün',
      _ => 'رمضان $hijriYear هـ خلال $daysRemaining يوم',
    };
  }
}

class RamadanCountdownService {
  const RamadanCountdownService._();

  // Verified astronomical/Umm al-Qura anchor dates (month, day) for Ramadan 1st & Eid al-Fitr.
  static final List<({int hijriYear, DateTime ramadanStart, DateTime eidStart})> _anchors = [
    (
      hijriYear: 1447,
      ramadanStart: DateTime(2026, 2, 18),
      eidStart: DateTime(2026, 3, 20),
    ),
    (
      hijriYear: 1448,
      ramadanStart: DateTime(2027, 2, 8),
      eidStart: DateTime(2027, 3, 10),
    ),
    (
      hijriYear: 1449,
      ramadanStart: DateTime(2028, 1, 28),
      eidStart: DateTime(2028, 2, 27),
    ),
    (
      hijriYear: 1450,
      ramadanStart: DateTime(2029, 1, 16),
      eidStart: DateTime(2029, 2, 15),
    ),
    (
      hijriYear: 1451,
      ramadanStart: DateTime(2030, 1, 5),
      eidStart: DateTime(2030, 2, 4),
    ),
  ];

  static const double _lunarYearDays = 354.36707;
  static const int _ramadanLengthDays = 30;

  static RamadanCountdownInfo compute(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);

    for (final entry in _anchors) {
      final start = entry.ramadanStart;
      final eid = entry.eidStart;
      final eidEnd = eid.add(const Duration(days: 3));

      if (today.isBefore(start)) {
        final diff = start.difference(today).inDays;
        return RamadanCountdownInfo(
          hijriYear: entry.hijriYear,
          phase: RamadanPhase.beforeRamadan,
          daysRemaining: diff < 1 ? 1 : diff,
        );
      }

      if (!today.isBefore(start) && today.isBefore(eid)) {
        final currentDay = today.difference(start).inDays + 1;
        final daysToEid = eid.difference(today).inDays;
        return RamadanCountdownInfo(
          hijriYear: entry.hijriYear,
          phase: RamadanPhase.inRamadan,
          daysRemaining: daysToEid < 1 ? 1 : daysToEid,
          currentRamadanDay: currentDay.clamp(1, _ramadanLengthDays),
        );
      }

      if (!today.isBefore(eid) && today.isBefore(eidEnd)) {
        final next = _nextAfter(entry.hijriYear);
        final diff = next.ramadanStart.difference(today).inDays;
        return RamadanCountdownInfo(
          hijriYear: next.hijriYear,
          phase: RamadanPhase.eidAlFitr,
          daysRemaining: diff < 1 ? 1 : diff,
        );
      }
    }

    // Dynamic lunar projection beyond 1451 AH so countdown never stalls at 0.
    final last = _anchors.last;
    var year = last.hijriYear;
    var projectedStart = last.ramadanStart;
    while (true) {
      year += 1;
      final offsetDays = (_lunarYearDays * (year - last.hijriYear)).round();
      projectedStart = last.ramadanStart.add(Duration(days: offsetDays));
      final projectedEid = projectedStart.add(const Duration(days: _ramadanLengthDays));

      if (today.isBefore(projectedStart)) {
        final diff = projectedStart.difference(today).inDays;
        return RamadanCountdownInfo(
          hijriYear: year,
          phase: RamadanPhase.beforeRamadan,
          daysRemaining: diff < 1 ? 1 : diff,
        );
      }
      if (!today.isBefore(projectedStart) && today.isBefore(projectedEid)) {
        final currentDay = today.difference(projectedStart).inDays + 1;
        final daysToEid = projectedEid.difference(today).inDays;
        return RamadanCountdownInfo(
          hijriYear: year,
          phase: RamadanPhase.inRamadan,
          daysRemaining: daysToEid < 1 ? 1 : daysToEid,
          currentRamadanDay: currentDay.clamp(1, _ramadanLengthDays),
        );
      }
    }
  }

  static ({int hijriYear, DateTime ramadanStart}) _nextAfter(int hijriYear) {
    for (final entry in _anchors) {
      if (entry.hijriYear == hijriYear + 1) {
        return (hijriYear: entry.hijriYear, ramadanStart: entry.ramadanStart);
      }
    }
    final last = _anchors.last;
    final deltaYears = (hijriYear + 1) - last.hijriYear;
    final offsetDays = (_lunarYearDays * deltaYears).round();
    return (
      hijriYear: hijriYear + 1,
      ramadanStart: last.ramadanStart.add(Duration(days: offsetDays)),
    );
  }
}
