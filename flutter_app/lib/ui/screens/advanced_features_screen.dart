import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/khushu_experience_panel.dart';
import '../widgets/sanctuary_feature_label.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class AdvancedFeaturesScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;

  const AdvancedFeaturesScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.onBack,
    required this.onOpenSettings,
  });

  @override
  State<AdvancedFeaturesScreen> createState() => _AdvancedFeaturesScreenState();
}

class _AdvancedFeaturesScreenState extends State<AdvancedFeaturesScreen>
    with WidgetsBindingObserver {
  String _iconStyle = 'classic';
  bool _overlayPermission = false;
  bool _overlayRunning = false;
  bool _busy = false;
  String? _feedback;
  bool _feedbackIsError = false;

  List<Map<String, dynamic>> _plans = const [];
  Map<String, dynamic>? _membership;
  bool _paymentEnabled = false;
  bool _plusSignedIn = false;
  bool _plusLoading = false;
  String? _plusError;
  String? _membershipError;

  bool get _hasPremiumIcons {
    final entitlements = _membership?['entitlements'];
    final hasEntitlement = entitlements is Map && entitlements['premiumTypographyAndIcons'] == true;
    return hasEntitlement || _membership?['isPlus'] == true || _membership?['effectiveStatus'] == 'active';
  }


  bool get _isAr => widget.isArabic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadDeviceFeatures());
    unawaited(_refreshPlus());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_loadDeviceFeatures());
    }
  }

  Future<void> _loadDeviceFeatures() async {
    try {
      final values = await Future.wait<Object>([
        AndroidNativeBridge.getAppIconStyle(),
        AndroidNativeBridge.getFloatingAdhkarStatus(),
      ]);
      if (!mounted) return;
      final overlay = values[1] as Map<String, dynamic>;
      setState(() {
        _iconStyle = values[0] as String;
        _overlayPermission = overlay['permissionGranted'] == true;
        _overlayRunning = overlay['running'] == true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _overlayPermission = false;
        _overlayRunning = false;
      });
    }
  }

  Future<void> _refreshPlus() async {
    if (_plusLoading) return;
    setState(() {
      _plusLoading = true;
      _plusError = null;
      _membershipError = null;
    });
    try {
      final response = await AndroidNativeBridge.getAnasqorPlusOverview();
      final rawPlans = jsonDecode(response['plansJson']?.toString() ?? '{}');
      final root = rawPlans is Map ? Map<String, dynamic>.from(rawPlans) : <String, dynamic>{};
      final plansValue = root['plans'];
      final plans = plansValue is List
          ? plansValue.whereType<Map>().map((v) => Map<String, dynamic>.from(v)).toList()
          : <Map<String, dynamic>>[];

      final gateway = root['paymentGateway'];
      Map<String, dynamic>? member;
      final memberRaw = response['membershipJson']?.toString();
      if (memberRaw != null && memberRaw.isNotEmpty) {
        final memberJson = jsonDecode(memberRaw);
        if (memberJson is Map) {
          final memberRoot = Map<String, dynamic>.from(memberJson);
          final snapshotRaw = memberRoot['snapshot'];
          final snapshot = snapshotRaw is Map
              ? Map<String, dynamic>.from(snapshotRaw)
              : memberRoot;
          final membershipRaw = snapshot['membership'] ?? memberRoot['membership'];
          final membership = membershipRaw is Map
              ? Map<String, dynamic>.from(membershipRaw)
              : snapshot;
          final entitlementsRaw = snapshot['entitlements'] ??
              memberRoot['entitlements'] ??
              membership['entitlements'];
          member = {
            ...membership,
            if (entitlementsRaw is Map) 'entitlements': Map<String, dynamic>.from(entitlementsRaw),
          };
        }
      }
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _membership = member;
        _membershipError = response['membershipError']?.toString();
        _paymentEnabled = gateway is Map && gateway['enabled'] == true;
        _plusSignedIn = response['signedIn'] == true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _plusError = _isAr
            ? 'تعذّر الاتصال بخدمة ANASQOR Plus حالياً. المزايا الأساسية تبقى مجانية.'
            : 'ANASQOR Plus is currently unavailable. Core features remain free.';
      });
    } finally {
      if (mounted) setState(() => _plusLoading = false);
    }
  }

  Future<void> _changeIcon(String? style) async {
    if (style == null || _busy) return;
    if (style != 'classic' && !_hasPremiumIcons) {
      setState(() {
        _feedback = _isAr
            ? 'الأيقونات الإضافية متاحة ضمن عضوية ANASQOR Plus فقط.'
            : 'Alternate launcher icons require ANASQOR Plus.';
        _feedbackIsError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      final ok = await AndroidNativeBridge.setAppIconStyle(style);
      if (!mounted) return;
      setState(() {
        if (ok) {
          _iconStyle = style;
          _feedback = _isAr
              ? 'تم تطبيق اختيار الأيقونة. قد يتأخر تحديثها في المشغّل.'
              : 'Icon choice applied. Your launcher may refresh it shortly.';
        } else {
          _feedback = _isAr ? 'لم يتمكن Android من تغيير الأيقونة.' : 'Android could not change the icon.';
          _feedbackIsError = true;
        }
      });
    } catch (_) {
      if (mounted) setState(() {
        _feedback = _isAr ? 'تعذّر تغيير الأيقونة.' : 'Could not change the icon.';
        _feedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleOverlay() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      if (_overlayRunning) {
        await AndroidNativeBridge.stopFloatingAdhkarOverlay();
        if (!mounted) return;
        setState(() => _overlayRunning = false);
        _feedback = _isAr ? 'أُرسل طلب إيقاف نافذة الأذكار.' : 'Overlay stop request sent.';
      } else {
        final response = await AndroidNativeBridge.startFloatingAdhkarOverlay();
        final status = response['status']?.toString();
        if (status == 'permission_required') {
          _overlayPermission = false;
          _feedback = _isAr
              ? 'فعّل إذن الظهور فوق التطبيقات من إعدادات Android، ثم ارجع واضغط تشغيل.'
              : 'Allow display over other apps in Android settings, then return and tap Start.';
        } else if (status == 'started') {
          _overlayPermission = true;
          _overlayRunning = true;
          _feedback = _isAr
              ? 'بدأت النافذة. أوقفها من هنا أو من إشعارها الدائم.'
              : 'Overlay started. Stop it here or from its ongoing notification.';
        } else {
          _feedback = _isAr ? 'النافذة غير مدعومة على هذا الجهاز.' : 'Overlay is not supported on this device.';
          _feedbackIsError = true;
        }
        if (mounted) setState(() {});
      }
    } catch (_) {
      if (mounted) setState(() {
        _feedback = _isAr ? 'تعذّر التحكم بنافذة الأذكار.' : 'Could not control the adhkar overlay.';
        _feedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pinWidget(String kind) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      final ok = await AndroidNativeBridge.pinHomeWidget(kind);
      if (!mounted) return;
      setState(() {
        _feedback = ok
            ? (_isAr ? 'أرسل Android طلب إضافة الأداة للشاشة الرئيسية.' : 'Android received the widget pin request.')
            : (_isAr ? 'لم يدعم المشغّل الإضافة المباشرة. أضف الأداة من قائمة أدوات الشاشة الرئيسية.' : 'Direct pinning is unavailable. Add the widget from your launcher widget picker.');
      });
    } catch (_) {
      if (mounted) setState(() {
        _feedback = _isAr ? 'تعذّر إرسال طلب إضافة الأداة.' : 'Could not request the widget.';
        _feedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _panel({required String title, required String subtitle, required Widget child}) {
    final p = widget.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.45)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = MediaQuery.sizeOf(context).width >= 680
        ? 32.0
        : sanctuaryDockBottomPadding(context);
    final p = widget.palette;
    final membershipName = !_plusSignedIn
        ? (_isAr ? 'ضيف' : 'Guest')
        : (_membership?['planNameAr']?.toString() ??
            _membership?['planName']?.toString() ??
            (_membershipError != null ? (_isAr ? 'غير متاحة' : 'Unavailable') : (_isAr ? 'المجانية' : 'Free')));
    final membershipStatus = !_plusSignedIn
        ? 'guest'
        : (_membership?['effectiveStatus']?.toString() ??
            _membership?['status']?.toString() ??
            (_membershipError != null ? 'unverified' : 'free'));

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 14, 20, dockClearance),
      children: [
        Row(
          children: [
            IconButton(onPressed: widget.onBack, icon: Icon(Icons.arrow_back_rounded, color: p.ink)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isAr ? 'الميزات الإضافية' : 'Extended features',
                      style: TextStyle(color: p.ink, fontSize: 22, fontWeight: FontWeight.w900)),
                  Text(_isAr ? 'ميزات سكينة المتقدمة' : 'Sakeenah advanced features',
                      style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        KhushuExperiencePanel(
          palette: p,
          isArabic: _isAr,
        ),
        const SizedBox(height: 14),
        _panel(
          title: _isAr ? 'النافذة العائمة للأذكار' : 'System floating adhkar',
          subtitle: _isAr
              ? 'تظهر فوق التطبيقات بعد إذنك. يوجد إشعار دائم وزر إيقاف، ولا تعمل تلقائياً دون اختيارك.'
              : 'Appears over other apps only after your permission. An ongoing notification includes a Stop action.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _overlayRunning
                    ? (_isAr ? 'الحالة: تعمل الآن' : 'Status: running')
                    : (_overlayPermission ? (_isAr ? 'الإذن متاح والنافذة متوقفة' : 'Permission granted; overlay stopped') : (_isAr ? 'إذن الظهور فوق التطبيقات غير مفعّل' : 'Overlay permission is off')),
                style: TextStyle(color: _overlayRunning ? p.terracotta : p.inkMuted, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _toggleOverlay,
                  icon: Icon(_overlayRunning ? Icons.stop_circle_outlined : Icons.open_in_new_rounded),
                  label: Text(_overlayRunning ? (_isAr ? 'إيقاف النافذة' : 'Stop overlay') : (_isAr ? 'تفعيل / تشغيل النافذة' : 'Enable / start overlay')),
                ),
              ),
            ],
          ),
        ),
        _panel(
          title: _isAr ? 'أيقونة التطبيق' : 'App icon',
          subtitle: _isAr ? 'اختر أحد أشكال أيقونة سكينة.' : 'Choose a Sakeenah launcher icon.',
          child: DropdownButtonFormField<String>(
            value: _iconStyle,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              DropdownMenuItem(value: 'classic', child: Text(_isAr ? 'الأيقونة الأصلية' : 'Classic')),
              DropdownMenuItem(
                value: 'night',
                enabled: _hasPremiumIcons,
                child: Text(_isAr ? 'الليل الهلالي • Plus' : 'Celestial night • Plus'),
              ),
              DropdownMenuItem(
                value: 'star',
                enabled: _hasPremiumIcons,
                child: Text(_isAr ? 'النجمة الثمانية • Plus' : 'Eight-point star • Plus'),
              ),
            ],
            onChanged: _busy ? null : _changeIcon,
          ),
        ),
        _panel(
          title: _isAr ? 'أدوات الشاشة الرئيسية' : 'Home-screen widgets',
          subtitle: _isAr ? 'أضف أداة متابعة القرآن أو أداة ذكر سريع إلى شاشة Android الرئيسية.' : 'Add Quran resume and quick adhkar widgets to your Android home screen.',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pinWidget('quran'),
                icon: const Icon(Icons.menu_book_rounded),
                label: Text(_isAr ? 'إضافة أداة القرآن' : 'Add Quran widget'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pinWidget('adhkar'),
                icon: const Icon(Icons.spa_rounded),
                label: Text(_isAr ? 'إضافة أداة الأذكار' : 'Add adhkar widget'),
              ),
            ],
          ),
        ),
        _panel(
          title: 'ANASQOR Plus',
          subtitle: _isAr
              ? 'العضوية اختيارية. تُقرأ الخطط وحالة الحساب باستخدام حساب Google الاختياري فقط. لا يوجد تسجيل ببريد أو هاتف هنا.'
              : 'Membership is optional. Plans and status use the optional Google/Firebase session only. No phone or email sign-up is added.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isAr ? 'الحالة: ' + membershipName + ' (' + membershipStatus + ')' : 'Status: ' + membershipName + ' (' + membershipStatus + ')',
                style: TextStyle(color: p.ink, fontWeight: FontWeight.w800),
              ),
              if (!_plusSignedIn) ...[
                const SizedBox(height: 6),
                Text(_isAr ? 'تستخدم التطبيق كضيف. يمكنك ربط Google اختيارياً من الإعدادات.' : 'You are using guest mode. Google sign-in is optional in Settings.',
                    style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
                TextButton(onPressed: widget.onOpenSettings, child: Text(_isAr ? 'فتح إعدادات الحساب' : 'Open account settings')),
              ],
              if (_plusLoading)
                const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator()))
              else if (_plusError != null)
                Text(_plusError!, style: TextStyle(color: p.terracotta, fontSize: 11.5)),
              if (_membershipError != null && _plusSignedIn) ...[
                const SizedBox(height: 6),
                Text(
                  _isAr
                      ? 'تعذّر التحقق من حالة عضويتك من الخادم. لن نعرض حالة مجانية على أنها مؤكدة.'
                      : 'Membership could not be verified. The app will not mislabel an unavailable result as a confirmed free account.',
                  style: TextStyle(color: p.terracotta, fontSize: 11.5),
                ),
              ]
              else if (_plans.isNotEmpty) ..._plans.take(4).map((plan) {
                final rawName = (plan[_isAr ? 'nameAr' : 'nameEn'] ?? plan['name'] ?? plan['id'] ?? '').toString();
                final planKey = (plan['key'] ?? plan['tier'] ?? plan['id'] ?? '')
                    .toString()
                    .toLowerCase();
                final normalizedName = rawName.toLowerCase();
                final isPlusPlan = planKey.contains('plus') ||
                    planKey.contains('premium') ||
                    normalizedName.contains('plus') ||
                    rawName.contains('بلس') ||
                    rawName.contains('بريميوم');
                final name = isPlusPlan ? (_isAr ? 'أنسقور بلس' : 'ANASQOR Plus') : rawName;
                final description = (plan[_isAr ? 'descriptionAr' : 'descriptionEn'] ?? '').toString();
                final cents = (plan['priceCents'] as num?)?.toInt();
                final currency = plan['currency']?.toString() ?? '';
                final price = cents == null
                    ? ''
                    : (cents == 0
                        ? (_isAr ? 'مجانية' : 'Free')
                        : (cents / 100).toStringAsFixed(2) + ' ' + currency);
                final rawFeatures = plan['features'];
                final features = rawFeatures is List
                    ? extractPlanFeatureLabels(
                        rawFeatures,
                        isArabic: _isAr,
                        isPlusPlan: isPlusPlan,
                      ).take(4).toList(growable: false)
                    : const <String>[];
                return Padding(
                  padding: const EdgeInsets.only(top: 7, bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name, style: TextStyle(color: p.ink, fontWeight: FontWeight.w800)),
                          ),
                          Text(price, style: TextStyle(color: p.terracotta, fontWeight: FontWeight.w900)),
                        ],
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(description, style: TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.4)),
                      ],
                      for (final feature in features)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.check_rounded, size: 13, color: p.terracotta),
                              const SizedBox(width: 5),
                              Expanded(child: Text(feature, style: TextStyle(color: p.inkMuted, fontSize: 10.8))),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
              Text(
                _paymentEnabled
                    ? (_isAr ? 'الخادم يعلن توفر بوابة الدفع، لكن الشراء داخل التطبيق غير مفعّل.' : 'The server reports checkout enabled, but in-app purchases are not implemented.')
                    : (_isAr ? 'بوابة الدفع غير مفعّلة حالياً. لا توجد عملية شراء أو تحصيل من التطبيق.' : 'The payment gateway is disabled. No purchase or charge is initiated from the app.'),
                style: TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.4),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _plusLoading ? null : _refreshPlus,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(_isAr ? 'تحديث الخطط والحالة' : 'Refresh plans and status'),
              ),
            ],
          ),
        ),
        _panel(
          title: _isAr ? 'الاختصارات' : 'Quick shortcuts',
          subtitle: _isAr
              ? 'اختصارات القرآن والصلاة والأذكار والمساعد والعادات باقية، مع قبول وجهات القرآن والمسبحة وأذكار الصباح والمساء القديمة.'
              : 'Quran, prayer, adhkar, assistant and habits remain; legacy Quran, tasbih, morning and evening routes are recognized.',
          child: Text(
            _isAr ? 'أضف اختصارات التطبيق من قائمة التطبيق في المشغّل.' : 'Add shortcuts from your launcher app menu.',
            style: TextStyle(color: p.inkMuted, fontSize: 12),
          ),
        ),
        if (_feedback != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(_feedback!, style: TextStyle(
              color: _feedbackIsError ? p.carmine : p.terracotta,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            )),
          ),
      ],
    );
  }
}
