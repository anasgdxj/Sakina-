import 'dart:convert';

/// Where the running build came from. Google Play policy requires that Play-installed
/// builds sell digital goods through Play Billing only.
enum PlusInstallSource { play, external }

class PlusPlan {
  final String code;
  final int priceCents;
  final String currency;
  final String billingCycle;
  final List<Map<String, dynamic>> features;

  const PlusPlan({
    required this.code,
    required this.priceCents,
    required this.currency,
    required this.billingCycle,
    required this.features,
  });

  bool get isPaid => code != 'free' && priceCents > 0;

  String get priceLabel {
    final whole = priceCents ~/ 100;
    final cents = (priceCents % 100).toString().padLeft(2, '0');
    return '$whole.$cents $currency';
  }
}

class PlusPaymentMethod {
  final String id;
  final bool enabled;
  final String channel; // store | external | any
  final String labelAr;
  final String labelEn;
  final List<Map<String, dynamic>> options;

  const PlusPaymentMethod({
    required this.id,
    required this.enabled,
    required this.channel,
    required this.labelAr,
    required this.labelEn,
    this.options = const [],
  });

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
}

/// Immutable snapshot of everything the Plus screen needs. Parsing is defensive:
/// an old server without `paymentMethods` simply yields no purchasable methods.
class PlusState {
  final List<PlusPlan> plans;
  final List<PlusPaymentMethod> methods;
  final Map<String, dynamic>? membership;
  final Map<String, dynamic> entitlements;
  final bool signedIn;
  final bool membershipFromCache;
  final String? membershipError;
  final String? plansError;
  final PlusInstallSource installSource;
  final Map<String, String> playPrices;

  const PlusState({
    this.plans = const [],
    this.methods = const [],
    this.membership,
    this.entitlements = const {},
    this.signedIn = false,
    this.membershipFromCache = false,
    this.membershipError,
    this.plansError,
    this.installSource = PlusInstallSource.external,
    this.playPrices = const {},
  });

  bool get isPlus =>
      membership != null &&
      (membership!['isPlus'] == true) &&
      membership!['effectiveStatus'] != 'expired';

  String get planCode => membership?['planCode']?.toString() ?? 'free';
  bool get isLifetime => isPlus && planCode == 'lifetime';

  DateTime? get expiresAt {
    final raw = membership?['expiresAt']?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  /// True when status could not be confirmed with the server (never present "free" as confirmed).
  bool get unverified => signedIn && membership == null && membershipError != null;

  PlusPaymentMethod? method(String id) {
    for (final m in methods) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Methods that may legally and technically be offered in this build.
  List<PlusPaymentMethod> get availableMethods {
    final play = installSource == PlusInstallSource.play;
    return methods.where((m) {
      if (!m.enabled) return false;
      if (m.channel == 'any') return true;
      return play ? m.channel == 'store' : m.channel == 'external';
    }).toList(growable: false);
  }

  bool get canPurchase => availableMethods.any((m) => m.id != 'redeem_code');

  PlusPlan? plan(String code) {
    for (final p in plans) {
      if (p.code == code) return p;
    }
    return null;
  }

  static PlusState parse(Map<String, dynamic> response) {
    Map<String, dynamic> decode(Object? raw) {
      if (raw is! String || raw.isEmpty) return <String, dynamic>{};
      try {
        final value = jsonDecode(raw);
        return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
      } catch (_) {
        return <String, dynamic>{};
      }
    }

    final root = decode(response['plansJson']);
    final plans = <PlusPlan>[];
    final rawPlans = root['plans'];
    if (rawPlans is List) {
      for (final item in rawPlans.whereType<Map>()) {
        final code = (item['code'] ?? item['id'] ?? '').toString();
        if (code.isEmpty) continue;
        final rawFeatures = item['features'];
        plans.add(PlusPlan(
          code: code,
          priceCents: (item['priceCents'] as num?)?.toInt() ?? 0,
          currency: item['currency']?.toString() ?? 'USD',
          billingCycle: item['billingCycle']?.toString() ?? '',
          features: rawFeatures is List
              ? rawFeatures.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : const [],
        ));
      }
    }

    final methods = <PlusPaymentMethod>[];
    final rawMethods = root['paymentMethods'];
    if (rawMethods is List) {
      for (final item in rawMethods.whereType<Map>()) {
        final options = item['options'];
        methods.add(PlusPaymentMethod(
          id: item['id']?.toString() ?? '',
          enabled: item['enabled'] == true,
          channel: item['channel']?.toString() ?? 'external',
          labelAr: item['labelAr']?.toString() ?? '',
          labelEn: item['labelEn']?.toString() ?? '',
          options: options is List
              ? options.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : const [],
        ));
      }
    }

    final memberRoot = decode(response['membershipJson']);
    final membershipRaw = memberRoot['membership'];
    final membership = membershipRaw is Map ? Map<String, dynamic>.from(membershipRaw) : null;
    final entitlementsRaw = memberRoot['entitlements'];
    final prices = response['playPrices'];

    return PlusState(
      plans: plans,
      methods: methods,
      membership: membership,
      entitlements: entitlementsRaw is Map ? Map<String, dynamic>.from(entitlementsRaw) : const {},
      signedIn: response['signedIn'] == true,
      membershipFromCache: response['membershipFromCache'] == true,
      membershipError: response['membershipError']?.toString(),
      plansError: response['plansError']?.toString(),
      installSource:
          response['installSource'] == 'play' ? PlusInstallSource.play : PlusInstallSource.external,
      playPrices: prices is Map
          ? prices.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
    );
  }
}

/// Maps a stable native/server error code to a user-facing message.
String plusErrorMessage(String code, {required bool isArabic}) {
  const ar = {
    'SIGN_IN_REQUIRED': 'سجّل الدخول بحساب Google أولاً من الإعدادات لتفعيل العضوية على حسابك.',
    'PLAY_BILLING_DISABLED': 'الشراء عبر Google Play غير متاح حالياً.',
    'PRODUCT_NOT_FOUND': 'هذه الخطة غير متاحة على Google Play بعد.',
    'PLAY_UNAVAILABLE': 'خدمة Google Play غير متاحة على هذا الجهاز.',
    'ALREADY_OWNED': 'تملك هذه الخطة بالفعل. استخدم «استعادة المشتريات».',
    'NOT_PLAY_INSTALL': 'الشراء عبر Google Play متاح فقط في نسخة المتجر.',
    'EXTERNAL_NOT_ALLOWED': 'استخدم Google Play للاشتراك في هذه النسخة.',
    'NETWORK': 'تعذّر الاتصال بالخادم. تحقق من الإنترنت وحاول لاحقاً.',
    'PAYMENT_DISABLED': 'الدفع غير مفعّل حالياً.',
    'INVALID_CODE': 'الكود غير صحيح أو مستخدم.',
    'TOO_MANY_ATTEMPTS': 'محاولات كثيرة. حاول بعد ساعة.',
    'PLUS_FAILED': 'تعذّر إكمال العملية. حاول مرة أخرى.',
  };
  const en = {
    'SIGN_IN_REQUIRED': 'Sign in with Google in Settings first so the membership is attached to your account.',
    'PLAY_BILLING_DISABLED': 'Google Play purchases are not available yet.',
    'PRODUCT_NOT_FOUND': 'This plan is not available on Google Play yet.',
    'PLAY_UNAVAILABLE': 'Google Play is not available on this device.',
    'ALREADY_OWNED': 'You already own this plan. Use Restore purchases.',
    'NOT_PLAY_INSTALL': 'Google Play purchases are only available in the Play Store build.',
    'EXTERNAL_NOT_ALLOWED': 'Use Google Play to subscribe in this build.',
    'NETWORK': 'Could not reach the server. Check your connection and try again.',
    'PAYMENT_DISABLED': 'Payments are not enabled yet.',
    'INVALID_CODE': 'This code is invalid or already used.',
    'TOO_MANY_ATTEMPTS': 'Too many attempts. Try again in an hour.',
    'PLUS_FAILED': 'The operation could not be completed. Please try again.',
  };
  final table = isArabic ? ar : en;
  return table[code] ?? table['PLUS_FAILED']!;
}
