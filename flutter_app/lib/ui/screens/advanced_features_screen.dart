import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/plus/plus_state.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/khushu_experience_panel.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class AdvancedFeaturesScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPlus;

  const AdvancedFeaturesScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.onBack,
    required this.onOpenSettings,
    required this.onOpenPlus,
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

  PlusState _plus = const PlusState();
  bool _plusLoading = false;

  bool get _hasPremiumIcons => _plus.isPlus;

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
    setState(() => _plusLoading = true);
    try {
      final response = await AndroidNativeBridge.plusOverview();
      if (!mounted) return;
      setState(() => _plus = PlusState.parse(response));
    } catch (_) {
      // Alternate icons stay locked when membership cannot be verified.
    } finally {
      if (mounted) setState(() => _plusLoading = false);
    }
  }

  Future<void> _changeIcon(String? style) async {
    if (style == null || _busy) return;
    if (style != 'classic' && !_hasPremiumIcons) {
      setState(() {
        _feedback = _isAr
            ? 'الأيقونات الإضافية متاحة ضمن عضوية سكينة بلس فقط.'
            : 'Alternate launcher icons require Sakeenah Plus.';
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
          title: _isAr ? 'سكينة بلس' : 'Sakeenah Plus',
          subtitle: _isAr
              ? 'عضوية اختيارية تفتح الأيقونات البديلة وكل أنماط النافذة العائمة، وتدعم تطوير التطبيق.'
              : 'Optional membership that unlocks alternate icons and every floating overlay style, and supports development.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _plusLoading
                    ? (_isAr ? 'جارٍ التحقق…' : 'Checking…')
                    : _plus.isPlus
                        ? (_isAr ? 'الحالة: عضو بلس' : 'Status: Plus member')
                        : (_plus.unverified
                            ? (_isAr ? 'الحالة: تعذّر التحقق' : 'Status: could not verify')
                            : (_isAr ? 'الحالة: الباقة المجانية' : 'Status: Free plan')),
                style: TextStyle(color: p.ink, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: widget.onOpenPlus,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: Text(_plus.isPlus ? (_isAr ? 'إدارة العضوية' : 'Manage membership') : (_isAr ? 'اكتشف سكينة بلس' : 'Discover Sakeenah Plus')),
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
