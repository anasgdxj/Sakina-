import 'dart:convert';

import 'package:flutter/services.dart';

class AsmaAllahEntry {
  final int id;
  final String nameArabic;
  final String meaningArabic;
  final String evidenceArabic;
  final String duaArabic;
  final String category;

  const AsmaAllahEntry({
    required this.id,
    required this.nameArabic,
    required this.meaningArabic,
    required this.evidenceArabic,
    required this.duaArabic,
    required this.category,
  });

  factory AsmaAllahEntry.fromJson(Map<String, dynamic> json) {
    return AsmaAllahEntry(
      id: json['id'] as int,
      nameArabic: json['nameArabic'] as String,
      meaningArabic: json['meaningArabic'] as String,
      evidenceArabic: json['evidenceArabic'] as String,
      duaArabic: json['duaArabic'] as String,
      category: json['category'] as String,
    );
  }
}

class KhatmahPlanOption {
  final int days;
  final String labelArabic;
  final String descriptionArabic;

  const KhatmahPlanOption({
    required this.days,
    required this.labelArabic,
    required this.descriptionArabic,
  });

  factory KhatmahPlanOption.fromJson(Map<String, dynamic> json) {
    return KhatmahPlanOption(
      days: json['days'] as int,
      labelArabic: json['labelArabic'] as String,
      descriptionArabic: json['descriptionArabic'] as String,
    );
  }
}

class KhatmahJuz {
  final int number;
  final String titleArabic;
  final String startSurahArabic;
  final int pageCount;

  const KhatmahJuz({
    required this.number,
    required this.titleArabic,
    required this.startSurahArabic,
    required this.pageCount,
  });

  factory KhatmahJuz.fromJson(Map<String, dynamic> json) {
    return KhatmahJuz(
      number: json['number'] as int,
      titleArabic: json['titleArabic'] as String,
      startSurahArabic: json['startSurahArabic'] as String,
      pageCount: json['pageCount'] as int,
    );
  }
}

class IslamicLibraryCatalog {
  final List<AsmaAllahEntry> names;
  final List<KhatmahPlanOption> khatmahPlans;
  final List<KhatmahJuz> juz;
  final int totalMushafPages;

  const IslamicLibraryCatalog({
    required this.names,
    required this.khatmahPlans,
    required this.juz,
    required this.totalMushafPages,
  });

  static Future<IslamicLibraryCatalog> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final namesJson = jsonDecode(
      await assets.loadString('assets/catalog/asma_allah.json'),
    );
    final khatmahJson = jsonDecode(
      await assets.loadString('assets/catalog/khatmah_catalog.json'),
    );

    if (namesJson is! Map<String, dynamic> ||
        namesJson['entries'] is! List ||
        khatmahJson is! Map<String, dynamic> ||
        khatmahJson['plans'] is! List ||
        khatmahJson['juz'] is! List) {
      throw const FormatException('Islamic library catalogue has an invalid shape.');
    }

    final names = (namesJson['entries'] as List<dynamic>)
        .map((entry) => AsmaAllahEntry.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    final plans = (khatmahJson['plans'] as List<dynamic>)
        .map((entry) => KhatmahPlanOption.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    final juz = (khatmahJson['juz'] as List<dynamic>)
        .map((entry) => KhatmahJuz.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    final totalPages = khatmahJson['totalPages'] as int;

    _validate(names, plans, juz, totalPages);
    return IslamicLibraryCatalog(
      names: names,
      khatmahPlans: plans,
      juz: juz,
      totalMushafPages: totalPages,
    );
  }

  static void _validate(
    List<AsmaAllahEntry> names,
    List<KhatmahPlanOption> plans,
    List<KhatmahJuz> juz,
    int totalPages,
  ) {
    if (names.length != 99 ||
        names.asMap().entries.any((entry) => entry.value.id != entry.key + 1)) {
      throw const FormatException('Asma Allah catalogue must contain 99 ordered entries.');
    }
    if (plans.isEmpty ||
        plans.any((plan) => plan.days < 1) ||
        juz.length != 30 ||
        juz.asMap().entries.any((entry) => entry.value.number != entry.key + 1) ||
        juz.fold<int>(0, (sum, item) => sum + item.pageCount) != totalPages) {
      throw const FormatException('Khatmah catalogue failed its integrity checks.');
    }
  }
}
