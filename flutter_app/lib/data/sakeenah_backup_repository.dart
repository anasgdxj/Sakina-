import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/bridge/android_native_bridge.dart';

import 'local_journal_repository.dart';

class BackupRestoreSummary {
  final int addedBookmarks;
  final int addedCompletedJuz;
  final int addedJournalEntries;
  final int mergedFavoriteNames;
  final bool restoredPrayerSettings;
  final bool keptExistingPrayerSettings;
  final bool restoredQuietHours;
  final bool restoredActiveKhatmahPlan;
  final String? restoredLocale;
  final String? restoredThemeMode;
  final int restoredCuratedDhikrCounters;
  final int mergedPilgrimageSteps;
  final int addedLocalBookmarks;
  final int addedKhatmahPlans;
  final int updatedKhatmahPlans;
  final int mergedHabitDays;
  final int addedCustomDhikrs;
  final int updatedCustomDhikrs;
  final int addedHifzEntries;
  final int updatedHifzEntries;
  final int addedResearchNotes;

  const BackupRestoreSummary({
    required this.addedBookmarks,
    required this.addedCompletedJuz,
    required this.addedJournalEntries,
    required this.mergedFavoriteNames,
    required this.restoredPrayerSettings,
    required this.keptExistingPrayerSettings,
    required this.restoredQuietHours,
    required this.restoredActiveKhatmahPlan,
    this.restoredLocale,
    this.restoredThemeMode,
    required this.restoredCuratedDhikrCounters,
    required this.mergedPilgrimageSteps,
    required this.addedLocalBookmarks,
    required this.addedKhatmahPlans,
    required this.updatedKhatmahPlans,
    required this.mergedHabitDays,
    required this.addedCustomDhikrs,
    required this.updatedCustomDhikrs,
    required this.addedHifzEntries,
    required this.updatedHifzEntries,
    required this.addedResearchNotes,
  });
}

/// Local, user-controlled backup. The JSON keeps Noor Al-Abad's legacy field
/// names so backups from the original app can also be restored.
class SakeenahBackupRepository {
  static const int schemaVersion = 9;
  static const int maxBackupBytes = 5 * 1024 * 1024;
  static const String activeKhatmahPlanStorageKey = 'sakeenah_khatmah_plan_v1';
  static const String _curatedDhikrCounterPrefix = 'sakeenah_v4_dhikr_count_';
  static const String _umrahProgressKey = 'sakeenah_v4_ritual_umrah_v1';