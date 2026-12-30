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

class CuratedDhikrEntry {
  final String id;
  final String textArabic;
  final String virtueArabic;
  final String sourceArabic;
  final int defaultTarget;
  final String category;

  const CuratedDhikrEntry({
    required this.id,
    required this.textArabic,
    required this.virtueArabic,
    required this.sourceArabic,
    required this.defaultTarget,
    required this.category,
  });

  factory CuratedDhikrEntry.fromJson(Map<String, dynamic> json) {
    return CuratedDhikrEntry(
      id: json['id'] as String,
      textArabic: json['textArabic'] as String,
      virtueArabic: json['virtueArabic'] as String,
      sourceArabic: json['sourceArabic'] as String,
      defaultTarget: json['defaultTarget'] as int,
      category: json['category'] as String,
    );
  }
}

class IslamicKnowledgeEntry {
  final String id;
  final String titleArabic;
  final String bodyArabic;
  final String narratorArabic;
  final String sourceArabic;
  final String classification;
  final String category;
  final String reflectionTipArabic;

  const IslamicKnowledgeEntry({
    required this.id,
    required this.titleArabic,
    required this.bodyArabic,
    required this.narratorArabic,
    required this.sourceArabic,
    required this.classification,
    required this.category,
    required this.reflectionTipArabic,
  });

  factory IslamicKnowledgeEntry.fromJson(Map<String, dynamic> json) {
    return IslamicKnowledgeEntry(
      id: json['id'] as String,
      titleArabic: json['titleArabic'] as String,
      bodyArabic: json['bodyArabic'] as String,
      narratorArabic: json['narratorArabic'] as String,
      sourceArabic: json['sourceArabic'] as String,
      classification: json['classification'] as String,
      category: json['category'] as String,
      reflectionTipArabic: json['reflectionTipArabic'] as String,
    );
  }
}

class DailyWirdTemplate {
  final String id;
  final String titleArabic;
  final String descriptionArabic;

  const DailyWirdTemplate({
    required this.id,
    required this.titleArabic,
    required this.descriptionArabic,
  });

  factory DailyWirdTemplate.fromJson(Map<String, dynamic> json) {
    return DailyWirdTemplate(
      id: json['id'] as String,
      titleArabic: json['titleArabic'] as String,
      descriptionArabic: json['descriptionArabic'] as String,
    );
  }
}

class IslamicLibraryCatalog {
  final List<AsmaAllahEntry> names;
  final List<KhatmahPlanOption> khatmahPlans;
  final List<KhatmahJuz> juz;
  final List<CuratedDhikrEntry> adhkar;
  final List<IslamicKnowledgeEntry> knowledge;
  final List<DailyWirdTemplate> dailyWird;
  final int totalMushafPages;

  const IslamicLibraryCatalog({
    required this.names,
    required this.khatmahPlans,
    required this.juz,
    required this.adhkar,
    required this.knowledge,
    required this.dailyWird,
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
    final dhikrJson = jsonDecode(
      await assets.loadString('assets/catalog/dhikr_presets.json'),
    );
    final knowledgeJson = jsonDecode(
      await assets.loadString('assets/catalog/knowledge_entries.json'),
    );
    final wirdJson = jsonDecode(
      await assets.loadString('assets/catalog/daily_wird_presets.json'),
    );

    if (namesJson is! Map<String, dynamic> ||
        namesJson['entries'] is! List ||
        khatmahJson is! Map<String, dynamic> ||
        khatmahJson['plans'] is! List ||
        khatmahJson['juz'] is! List ||
        dhikrJson is! Map<String, dynamic> ||
        dhikrJson['entries'] is! List ||
        knowledgeJson is! Map<String, dynamic> ||
        knowledgeJson['entries'] is! List ||
        wirdJson is! Map<String, dynamic> ||
        wirdJson['entries'] is! List) {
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
    final adhkar = (dhikrJson['entries'] as List<dynamic>)
        .map((entry) => CuratedDhikrEntry.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    final knowledge = (knowledgeJson['entries'] as List<dynamic>)
        .map((entry) => IslamicKnowledgeEntry.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    final dailyWird = (wirdJson['entries'] as List<dynamic>)
        .map((entry) => DailyWirdTemplate.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    final totalPages = khatmahJson['totalPages'] as int;

    _validate(names, plans, juz, totalPages);
    const knowledgeClassifications = {
      'MUTTAFAQ_ALAYH',
      'SAHIH',
      'HASAN',
      'DAIF',
      'EDITORIAL_SUMMARY',
    };
    if (adhkar.length != 44 ||
        adhkar.any((entry) => entry.id.isEmpty || entry.textArabic.isEmpty || entry.sourceArabic.isEmpty) ||
        knowledge.length != 8 ||
        knowledge.any((entry) =>
            entry.id.isEmpty ||
            entry.bodyArabic.isEmpty ||
            entry.sourceArabic.isEmpty ||
            !knowledgeClassifications.contains(entry.classification)) ||
        dailyWird.length != 6 ||
        dailyWird.any((entry) => entry.id.isEmpty || entry.titleArabic.isEmpty)) {
      throw const FormatException('Adhkar or Islamic knowledge catalogue failed validation.');
    }
    return IslamicLibraryCatalog(
      names: names,
      khatmahPlans: plans,
      juz: juz,
      adhkar: adhkar,
      knowledge: knowledge,
      dailyWird: dailyWird,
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
