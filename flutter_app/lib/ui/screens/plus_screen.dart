import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/plus/plus_state.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/sanctuary_dock_clearance.dart';

/// Abstraction over the native Plus bridge so the screen can be tested without a device.
abstract class PlusGateway {
  Future<Map<String, dynamic>> overview();
  Future<Map<String, dynamic>> purchasePlay(String planCode);
  Future<Map<String, dynamic>> restorePlay();
  Future<Map<String, dynamic>> startCheckout(String planCode);
  Future<Map<String, dynamic>> redeem(String code);
  Future<Map<String, dynamic>> manualRequest(String optionId, String planCode, String reference, String note);
}

class NativePlusGateway implements PlusGateway {
  const NativePlusGateway();
  @override
  Future<Map<String, dynamic>> overview() => AndroidNativeBridge.plusOverview();
  @override
  Future<Map<String, dynamic>> purchasePlay(String planCode) => AndroidNativeBridge.plusPurchasePlay(planCode);
  @override
  Future<Map<String, dynamic>> restorePlay() => AndroidNativeBridge.plusRestorePlay();
  @override
  Future<Map<String, dynamic>> startCheckout(String planCode) => AndroidNativeBridge.plusStartCheckout(planCode);
  @override
  Future<Map<String, dynamic>> redeem(String code) => AndroidNativeBridge.plusRedeemCode(code);
  @override
  Future<Map<String, dynamic>> manualRequest(String optionId, String planCode, String reference, String note) =>
      AndroidNativeBridge.plusManualRequest(optionId: optionId, planCode: planCode, reference: reference, note: note);
}

/// "سكينة بلس" — optional supporter membership. Core worship features always stay free.
class PlusScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;
  final PlusGateway gateway;

  const PlusScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.onBack,
    required this.onOpenSettings,
    this.gateway = const NativePlusGateway(),
  });

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> with WidgetsBindingObserver {
  PlusState _state = const PlusState();
  bool _loading = true;
  bool _busy = false;
  String? _loadError;
  String? _message;
  bool _messageIsError = false;
  String _selectedPlan = 'yearly';
  String? _selectedMethod;
  String? _selectedManualOption;
  final _codeController = TextEditingController();
  final _referenceController = TextEditingController();
  final _noteController = TextEditingController();

  bool get _ar => widget.isArabic;
  SakeenahSanctuaryPalette get _p => widget.palette;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _codeController.dispose();
    _referenceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning from the browser after a hosted checkout: re-read the server-verified status.
    if (state == AppLifecycleState.resumed && !_loading && !_busy) unawaited(_refresh(silent: true));
  }

  Future<void> _refresh({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final response = await widget.gateway.overview();
      if (!mounted) return;
      final parsed = PlusState.parse(response);
      setState(() {
        _state = parsed;
        _loadError = null;
        final methods = parsed.availableMethods.where((m) => m.id != 'redeem_code').toList();
        if (_selectedMethod == null || !methods.any((m) => m.id == _selectedMethod)) {
          _selectedMethod = methods.isEmpty ? null : methods.first.id;
        }
        final manual = parsed.method('manual_transfer');
        if (manual != null && manual.options.isNotEmpty) {
          _selectedManualOption ??= manual.options.first['id']?.toString();
        }
      });
    } on PlatformException catch (e) {
      if (mounted) setState(() => _loadError = plusErrorMessage(e.code, isArabic: _ar));
    } catch (_) {
      if (mounted) setState(() => _loadError = plusErrorMessage('NETWORK', isArabic: _ar));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _say(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = text;
      _messageIsError = error;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on PlatformException catch (e) {
      _say(plusErrorMessage(e.code, isArabic: _ar), error: true);
    } catch (_) {
      _say(plusErrorMessage('PLUS_FAILED', isArabic: _ar), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _purchase() => _run(() async {
        if (!_state.signedIn) {
          _say(plusErrorMessage('SIGN_IN_REQUIRED', isArabic: _ar), error: true);
          return;
        }
        final method = _selectedMethod;
        if (method == 'play_billing') {
          final result = await widget.gateway.purchasePlay(_selectedPlan);
          switch (result['status']) {
            case 'success':
              _say(_ar ? 'تم تفعيل سكينة بلس. جزاك الله خيراً على دعمك.' : 'Sakeenah Plus is active. Thank you for your support.');
              await _refresh(silent: true);
            case 'pending':
              _say(_ar ? 'عملية الدفع قيد المعالجة. سيُفعَّل بلس تلقائياً عند اكتمالها.' : 'Your payment is pending. Plus will activate automatically once it completes.');
            default:
              break; // cancelled by the user: stay quiet
          }
        } else if (method == 'hosted_card') {
          await widget.gateway.startCheckout(_selectedPlan);
          _say(_ar ? 'فُتحت صفحة الدفع الآمنة في المتصفح. بعد الدفع ارجع إلى التطبيق وسيتحدّث وضعك.' : 'The secure checkout opened in your browser. Return here after paying and your status will refresh.');
        } else if (method == 'manual_transfer') {
          final reference = _referenceController.text.trim();
          if (reference.length < 3 || _selectedManualOption == null) {
            _say(_ar ? 'أدخل رقم العملية أو مرجع التحويل.' : 'Enter the transfer reference or transaction number.', error: true);
            return;
          }
          await widget.gateway.manualRequest(_selectedManualOption!, _selectedPlan, reference, _noteController.text.trim());
          _referenceController.clear();
          _noteController.clear();
          _say(_ar ? 'استلمنا طلبك وسنفعّل العضوية بعد مراجعة التحويل.' : 'Request received. We will activate your membership after reviewing the transfer.');
        }
      });

  Future<void> _restore() => _run(() async {
        final result = await widget.gateway.restorePlay();
        if (result['status'] == 'nothing_to_restore') {
          _say(_ar ? 'لا توجد مشتريات سابقة على هذا الحساب في Google Play.' : 'No previous purchases were found for this Google Play account.');
        } else {
          _say(_ar ? 'تمت استعادة عضويتك.' : 'Your membership was restored.');
          await _refresh(silent: true);
        }
      });

  Future<void> _redeem() => _run(() async {
        final code = _codeController.text.trim();
        if (code.length < 4) {
          _say(_ar ? 'أدخل كود التفعيل.' : 'Enter an activation code.', error: true);
          return;
        }
        await widget.gateway.redeem(code);
        _codeController.clear();
        _say(_ar ? 'تم تفعيل الكود بنجاح.' : 'Code redeemed successfully.');
        await _refresh(silent: true);
      });

  // ------------------------------------------------------------------ UI

  String _planName(String code) => switch (code) {
        'monthly' => _ar ? 'شهري' : 'Monthly',
        'yearly' => _ar ? 'سنوي' : 'Yearly',
        'lifetime' => _ar ? 'مدى الحياة' : 'Lifetime',
        _ => code,
      };

  String _planNote(String code) => switch (code) {
        'monthly' => _ar ? 'مرونة كاملة، يمكن الإلغاء في أي وقت' : 'Fully flexible, cancel anytime',
        'yearly' => _ar ? 'الأوفر لمن يداوم' : 'Best value for regular use',
        'lifetime' => _ar ? 'دفعة واحدة بلا تجديد' : 'One payment, no renewals',
        _ => '',
      };

  String _priceFor(PlusPlan plan) {
    if (_state.installSource == PlusInstallSource.play && _state.playPrices[plan.code] != null) {
      return _state.playPrices[plan.code]!;
    }
    return plan.priceLabel;
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<String> get _benefits {
    final fromServer = <String>[];
    for (final plan in _state.plans) {
      for (final f in plan.features) {
        if (f['plusIncluded'] == false) continue;
        if (f['freeIncluded'] == true) continue;
        final t = (_ar ? f['titleAr'] : f['titleEn'])?.toString().trim() ?? '';
        if (t.isNotEmpty && !fromServer.contains(t)) fromServer.add(t);
      }
      if (fromServer.isNotEmpty) break;
    }
    if (fromServer.isNotEmpty) return fromServer;
    return _ar
        ? const [
            'جميع أنماط النافذة العائمة للأذكار (٣٠ نمطاً)',
            'أيقونات التطبيق البديلة: الليل الهلالي والنجمة الثمانية',
            'دعم استمرار تطوير سكينة وتحسينها',
          ]
        : const [
            'All 30 floating adhkar overlay styles',
            'Alternate app icons: Celestial night and Eight-point star',
            'Support the ongoing development of Sakeenah',
          ];
  }

  Widget _card({required Widget child, EdgeInsets? padding, Color? color}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color ?? _p.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _p.hairline),
        ),
        child: child,
      );

  Widget _heading(String text, {String? sub}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text, style: TextStyle(color: _p.ink, fontSize: 16, fontWeight: FontWeight.w900)),
          if (sub != null) ...[
            const SizedBox(height: 3),
            Text(sub, style: TextStyle(color: _p.inkMuted, fontSize: 12, height: 1.45)),
          ],
        ]),
      );

  Widget _hero() {
    final s = _state;
    final String status;
    if (_loading && s.membership == null) {
      status = _ar ? 'جارٍ التحقق من العضوية…' : 'Checking membership…';
    } else if (s.isLifetime) {
      status = _ar ? 'عضو بلس مدى الحياة' : 'Lifetime Plus member';
    } else if (s.isPlus) {
      final exp = s.expiresAt;
      status = exp == null
          ? (_ar ? 'عضوية بلس فعّالة' : 'Plus is active')
          : (_ar ? 'فعّالة حتى ${_formatDate(exp)}' : 'Active until ${_formatDate(exp)}');
    } else if (s.unverified) {
      status = _ar ? 'تعذّر التحقق من العضوية الآن' : 'Membership could not be verified';
    } else if (!s.signedIn) {
      status = _ar ? 'وضع الضيف' : 'Guest mode';
    } else {
      status = _ar ? 'الباقة المجانية' : 'Free plan';
    }
    final dark = _p.isDark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: dark
              ? [const Color(0xFF2B2438), const Color(0xFF14202B)]
              : [const Color(0xFFF6E3C8), const Color(0xFFE8F0F1)],
        ),
        border: Border.all(color: _p.hairline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: _p.terracotta, borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_ar ? 'سكينة بلس' : 'Sakeenah Plus',
                  style: TextStyle(color: _p.ink, fontSize: 24, fontWeight: FontWeight.w900)),
              Text(_ar ? 'عضوية اختيارية لمن أحبّ دعم التطبيق' : 'Optional membership to support the app',
                  style: TextStyle(color: _p.inkMuted, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: s.isPlus ? _p.terracotta : _p.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: s.isPlus ? _p.terracotta : _p.hairline),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(s.isPlus ? Icons.verified_rounded : Icons.info_outline_rounded,
                size: 16, color: s.isPlus ? Colors.white : _p.inkMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(status,
                  style: TextStyle(
                      color: s.isPlus ? Colors.white : _p.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        if (s.membershipFromCache) ...[
          const SizedBox(height: 8),
          Text(_ar ? 'عرض آخر حالة تم التحقق منها (بدون اتصال).' : 'Showing your last verified status (offline).',
              style: TextStyle(color: _p.inkMuted, fontSize: 11.5)),
        ],
      ]),
    );
  }

  Widget _benefitsCard() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _heading(_ar ? 'ماذا تشمل العضوية' : 'What Plus includes',
              sub: _ar
                  ? 'القرآن والصلاة والأذكار وكل العبادات الأساسية مجانية دائماً.'
                  : 'The Quran, prayer times, adhkar and every core act of worship stay free forever.'),
          for (final b in _benefits)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.check_circle_rounded, size: 18, color: _p.terracotta),
                const SizedBox(width: 9),
                Expanded(child: Text(b, style: TextStyle(color: _p.ink, fontSize: 13, height: 1.45))),
              ]),
            ),
        ]),
      );

  Widget _signInCard() => _card(
        color: _p.celestialSoft,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_ar ? 'اربط حساب Google أولاً' : 'Connect your Google account first',
              style: TextStyle(color: _p.ink, fontSize: 14.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(
              _ar
                  ? 'نربط العضوية بحسابك كي تبقى معك عند تغيير الهاتف. تسجيل الدخول اختياري ولا يتطلب بريداً أو رقماً آخر.'
                  : 'Your membership is attached to your account so it survives a phone change. Sign-in is optional and needs no extra email or phone.',
              style: TextStyle(color: _p.inkMuted, fontSize: 12, height: 1.5)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: widget.onOpenSettings,
            icon: const Icon(Icons.login_rounded),
            label: Text(_ar ? 'فتح إعدادات الحساب' : 'Open account settings'),
          ),
        ]),
      );

  Widget _planTile(PlusPlan plan) {
    final selected = _selectedPlan == plan.code;
    final best = plan.code == 'yearly';
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _busy ? null : () => setState(() => _selectedPlan = plan.code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? _p.terracottaSoft : _p.surfaceMuted,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? _p.terracotta : _p.hairline, width: selected ? 2 : 1),
          ),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? _p.terracotta : _p.inkSubtle),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(_planName(plan.code),
                      style: TextStyle(color: _p.ink, fontSize: 15, fontWeight: FontWeight.w900)),
                  if (best)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: _p.terracotta, borderRadius: BorderRadius.circular(99)),
                      child: Text(_ar ? 'الأفضل قيمة' : 'Best value',
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                    ),
                ]),
                const SizedBox(height: 2),
                Text(_planNote(plan.code), style: TextStyle(color: _p.inkMuted, fontSize: 11.5)),
              ]),
            ),
            Text(_priceFor(plan),
                textDirection: TextDirection.ltr,
                style: TextStyle(color: _p.ink, fontSize: 15, fontWeight: FontWeight.w900)),
          ]),
        ),
      ),
    );
  }

  IconData _methodIcon(String id) => switch (id) {
        'play_billing' => Icons.shop_rounded,
        'hosted_card' => Icons.credit_card_rounded,
        'manual_transfer' => Icons.account_balance_rounded,
        _ => Icons.payments_rounded,
      };

  Widget _purchaseCard() {
    final paid = _state.plans.where((p) => p.isPaid).toList()
      ..sort((a, b) => ['monthly', 'yearly', 'lifetime'].indexOf(a.code).compareTo(['monthly', 'yearly', 'lifetime'].indexOf(b.code)));
    final methods = _state.availableMethods.where((m) => m.id != 'redeem_code').toList();
    final play = _state.installSource == PlusInstallSource.play;

    if (paid.isEmpty) {
      return _card(
        child: Text(_state.plansError != null
            ? plusErrorMessage('NETWORK', isArabic: _ar)
            : (_ar ? 'الخطط غير متاحة الآن.' : 'Plans are not available right now.'),
            style: TextStyle(color: _p.inkMuted, fontSize: 12.5)),
      );
    }
    final manual = _state.method('manual_transfer');
    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(_state.isPlus ? (_ar ? 'تمديد العضوية' : 'Extend membership') : (_ar ? 'اختر خطتك' : 'Choose your plan')),
        for (final plan in paid) _planTile(plan),
        const SizedBox(height: 6),
        if (methods.isEmpty)
          Text(
              _ar
                  ? 'الدفع غير متاح حالياً. يمكنك استخدام كود تفعيل إن كان لديك.'
                  : 'Payments are not available right now. You can still use an activation code.',
              style: TextStyle(color: _p.inkMuted, fontSize: 12.5, height: 1.5))
        else ...[
          Text(_ar ? 'طريقة الدفع' : 'Payment method',
              style: TextStyle(color: _p.ink, fontSize: 13.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final m in methods)
            Semantics(
              button: true,
              selected: _selectedMethod == m.id,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _busy ? null : () => setState(() => _selectedMethod = m.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                  child: Row(children: [
                    Icon(_selectedMethod == m.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        size: 20, color: _selectedMethod == m.id ? _p.terracotta : _p.inkSubtle),
                    const SizedBox(width: 10),
                    Icon(_methodIcon(m.id), size: 20, color: _p.inkMuted),
                    const SizedBox(width: 8),
                    Expanded(child: Text(m.label(_ar), style: TextStyle(color: _p.ink, fontSize: 13.5))),
                  ]),
                ),
              ),
            ),
          if (_selectedMethod == 'manual_transfer' && manual != null) ..._manualForm(manual),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: _p.terracotta,
                foregroundColor: Colors.white,
              ),
              onPressed: (_busy || _selectedMethod == null) ? null : _purchase,
              child: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_ctaLabel(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
              play
                  ? (_ar
                      ? 'الدفع والتجديد والإلغاء تتم عبر Google Play. يمكنك الإلغاء من إعدادات الاشتراكات في المتجر في أي وقت.'
                      : 'Billing, renewal and cancellation are handled by Google Play. Cancel anytime from your Play subscriptions.')
                  : (_ar
                      ? 'لا يخزّن التطبيق بيانات بطاقتك أبداً؛ يتم الدفع في صفحة المزوّد الآمنة.'
                      : 'The app never stores your card details; payment happens on the provider\'s secure page.'),
              style: TextStyle(color: _p.inkMuted, fontSize: 11.5, height: 1.5)),
        ],
      ]),
    );
  }

  String _ctaLabel() => switch (_selectedMethod) {
        'manual_transfer' => _ar ? 'إرسال طلب التفعيل' : 'Send activation request',
        'hosted_card' => _ar ? 'المتابعة إلى الدفع الآمن' : 'Continue to secure checkout',
        _ => _ar ? 'اشترك عبر Google Play' : 'Subscribe with Google Play',
      };

  List<Widget> _manualForm(PlusPaymentMethod manual) {
    Map<String, dynamic>? current;
    for (final o in manual.options) {
      if (o['id']?.toString() == _selectedManualOption) current = o;
    }
    final instructions = current == null
        ? ''
        : (_ar ? current['instructionsAr'] : current['instructionsEn'])?.toString() ?? '';
    return [
      if (manual.options.length > 1)
        Wrap(spacing: 8, children: [
          for (final o in manual.options)
            ChoiceChip(
              label: Text((_ar ? o['labelAr'] : o['labelEn'])?.toString() ?? ''),
              selected: o['id']?.toString() == _selectedManualOption,
              onSelected: _busy ? null : (_) => setState(() => _selectedManualOption = o['id']?.toString()),
            ),
        ]),
      if (instructions.isNotEmpty)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _p.surfaceMuted, borderRadius: BorderRadius.circular(14)),
          child: SelectableText(instructions, style: TextStyle(color: _p.ink, fontSize: 12.5, height: 1.55)),
        ),
      const SizedBox(height: 8),
      TextField(
        controller: _referenceController,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: _ar ? 'رقم العملية / مرجع التحويل' : 'Transaction number / reference',
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _noteController,
        maxLines: 2,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: _ar ? 'ملاحظة (اختياري)' : 'Note (optional)',
        ),
      ),
    ];
  }

  Widget _redeemCard() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _heading(_ar ? 'لديك كود تفعيل؟' : 'Have an activation code?',
              sub: _ar ? 'أدخل الكود لتفعيل العضوية فوراً.' : 'Enter it to activate your membership instantly.'),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]'))],
                decoration: InputDecoration(border: const OutlineInputBorder(), hintText: _ar ? 'XXXX-XXXX-XXXX' : 'XXXX-XXXX-XXXX'),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(80, 52), backgroundColor: _p.terracotta, foregroundColor: Colors.white),
              onPressed: _busy ? null : _redeem,
              child: Text(_ar ? 'تفعيل' : 'Redeem'),
            ),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final clearance = MediaQuery.sizeOf(context).width >= 680 ? 32.0 : sanctuaryDockBottomPadding(context);
    final play = _state.installSource == PlusInstallSource.play;
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 14, 20, clearance),
      children: [
        Row(children: [
          IconButton(
              tooltip: _ar ? 'رجوع' : 'Back',
              onPressed: widget.onBack,
              icon: Icon(Icons.arrow_back_rounded, color: _p.ink)),
          Expanded(
              child: Text(_ar ? 'سكينة بلس' : 'Sakeenah Plus',
                  style: TextStyle(color: _p.ink, fontSize: 20, fontWeight: FontWeight.w900))),
          IconButton(
              tooltip: _ar ? 'تحديث' : 'Refresh',
              onPressed: _loading || _busy ? null : _refresh,
              icon: Icon(Icons.refresh_rounded, color: _p.ink)),
        ]),
        const SizedBox(height: 8),
        _hero(),
        if (_loadError != null)
          _card(
            color: _p.terracottaSoft,
            child: Text(_loadError!, style: TextStyle(color: _p.carmine, fontSize: 12.5, height: 1.5)),
          ),
        if (_state.unverified && _loadError == null)
          _card(
            color: _p.terracottaSoft,
            child: Text(
                _ar
                    ? 'تعذّر التحقق من حالة عضويتك من الخادم. لن نعرض حالة مجانية على أنها مؤكدة.'
                    : 'Your membership could not be verified. We will not show an unconfirmed free status.',
                style: TextStyle(color: _p.carmine, fontSize: 12.5, height: 1.5)),
          ),
        if (_loading && _state.plans.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else ...[
          _benefitsCard(),
          if (!_state.signedIn) _signInCard(),
          if (_state.signedIn && !_state.isLifetime) _purchaseCard(),
          if (_state.signedIn) _redeemCard(),
          if (_state.signedIn && play)
            Center(
              child: TextButton.icon(
                onPressed: _busy ? null : _restore,
                icon: const Icon(Icons.restore_rounded),
                label: Text(_ar ? 'استعادة المشتريات' : 'Restore purchases'),
              ),
            ),
        ],
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Semantics(
              liveRegion: true,
              child: Text(_message!,
                  style: TextStyle(
                      color: _messageIsError ? _p.carmine : _p.terracotta,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.5)),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
              _ar
                  ? 'سكينة بلس اختيارية ولا تحجب أي عبادة أساسية. لا نشارك بياناتك مع أي طرف لأغراض إعلانية.'
                  : 'Plus is optional and never locks core worship features. We never share your data for advertising.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _p.inkSubtle, fontSize: 11.5, height: 1.5)),
        ),
      ],
    );
  }
}
