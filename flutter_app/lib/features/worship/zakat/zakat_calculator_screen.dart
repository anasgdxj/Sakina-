import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../design/sakeenah_v4_tokens.dart';

enum NisabStandard { gold85, gold8748, silver595, silver61236 }

class ZakatCalculatorScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const ZakatCalculatorScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  static const _prefix = 'sakeenah_zakat_v1_';
  final _currency = TextEditingController();
  final _cash = TextEditingController(text: '0');
  final _savings = TextEditingController(text: '0');
  final _trade = TextEditingController(text: '0');
  final _investments = TextEditingController(text: '0');
  final _goldValue = TextEditingController(text: '0');
  final _silverValue = TextEditingController(text: '0');
  final _debts = TextEditingController(text: '0');
  final _goldPrice = TextEditingController();
  final _silverPrice = TextEditingController();

  NisabStandard _standard = NisabStandard.gold85;
  bool _hawlComplete = false;
  bool _loading = true;
  String? _error;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  List<TextEditingController> get _controllers => [
        _currency, _cash, _savings, _trade, _investments,
        _goldValue, _silverValue, _debts, _goldPrice, _silverPrice,
      ];

  double _value(TextEditingController c) {
    final raw = c.text.trim().replaceAll(',', '.');
    final n = double.tryParse(raw);
    return n != null && n.isFinite && n >= 0 ? n : 0;
  }

  double get _gross => _value(_cash) + _value(_savings) + _value(_trade) +
      _value(_investments) + _value(_goldValue) + _value(_silverValue);
  double get _net => (_gross - _value(_debts)).clamp(0, double.infinity).toDouble();
  double get _grams => switch (_standard) {
        NisabStandard.gold85 => 85,
        NisabStandard.gold8748 => 87.48,
        NisabStandard.silver595 => 595,
        NisabStandard.silver61236 => 612.36,
      };
  bool get _usesGold => _standard == NisabStandard.gold85 || _standard == NisabStandard.gold8748;
  double get _metalPrice => _usesGold ? _value(_goldPrice) : _value(_silverPrice);
  double get _nisab => _grams * _metalPrice;
  double get _due => _hawlComplete && _metalPrice > 0 && _net >= _nisab ? _net * 0.025 : 0;
  String get _currencyCode => _currency.text.trim().toUpperCase();

  @override
  void initState() {
    super.initState();
    _restore();
    for (final c in _controllers) {
      c.addListener(_persist);
    }
  }

  Future<void> _restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _currency.text = p.getString('${_prefix}currency') ?? '';
        _cash.text = p.getString('${_prefix}cash') ?? '0';
        _savings.text = p.getString('${_prefix}savings') ?? '0';
        _trade.text = p.getString('${_prefix}trade') ?? '0';
        _investments.text = p.getString('${_prefix}investments') ?? '0';
        _goldValue.text = p.getString('${_prefix}gold_value') ?? '0';
        _silverValue.text = p.getString('${_prefix}silver_value') ?? '0';
        _debts.text = p.getString('${_prefix}debts') ?? '0';
        _goldPrice.text = p.getString('${_prefix}gold_price') ?? '';
        _silverPrice.text = p.getString('${_prefix}silver_price') ?? '';
        _hawlComplete = p.getBool('${_prefix}hawl') ?? false;
        final raw = p.getString('${_prefix}standard');
        _standard = NisabStandard.values.firstWhere(
          (e) => e.name == raw,
          orElse: () => NisabStandard.gold85,
        );
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _persist() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('${_prefix}currency', _currency.text);
      await p.setString('${_prefix}cash', _cash.text);
      await p.setString('${_prefix}savings', _savings.text);
      await p.setString('${_prefix}trade', _trade.text);
      await p.setString('${_prefix}investments', _investments.text);
      await p.setString('${_prefix}gold_value', _goldValue.text);
      await p.setString('${_prefix}silver_value', _silverValue.text);
      await p.setString('${_prefix}debts', _debts.text);
      await p.setString('${_prefix}gold_price', _goldPrice.text);
      await p.setString('${_prefix}silver_price', _silverPrice.text);
      await p.setBool('${_prefix}hawl', _hawlComplete);
      await p.setString('${_prefix}standard', _standard.name);
      if (mounted && _error != null) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = _isArabic ? 'تعذّر حفظ المدخلات محلياً.' : 'Inputs could not be saved.');
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.removeListener(_persist);
      c.dispose();
    }
    super.dispose();
  }

  String _money(double value) => _currencyCode.isEmpty
      ? value.toStringAsFixed(2)
      : '${value.toStringAsFixed(2)} $_currencyCode';

  Widget _field(String label, TextEditingController c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: TextField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _palette.canvas,
      body: SafeArea(child: _buildScreenContent()),
    );
  }

  Widget _buildScreenContent() {

    final p = _palette;
    if (_loading) {
      return Center(child: SizedBox(width: 40, child: LinearProgressIndicator(
        minHeight: 2, color: p.copper, backgroundColor: p.line,
      )));
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 23, 22, 36),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(_isArabic ? 'حاسبة الزكاة' : 'Zakat calculator', style: SakeenahV4Type.display(p)),
              const SizedBox(height: 7),
              Text(
                _isArabic
                    ? 'أدخل الأرقام وسعر السوق الذي تتحقق منه بنفسك. لا نفترض أسعاراً أو عملة.'
                    : 'Enter your amounts and verified market prices. No currency or metal price is assumed.',
                style: SakeenahV4Type.body(p).copyWith(color: p.inkMuted),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: TextField(
                  controller: _currency,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: _isArabic ? 'رمز العملة (EUR، TRY...)' : 'Currency code (EUR, TRY...)',
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(_isArabic ? 'الأصول' : 'Assets', style: SakeenahV4Type.section(p).copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              _field(_isArabic ? 'النقد' : 'Cash', _cash),
              _field(_isArabic ? 'الأرصدة والمدخرات' : 'Bank balances and savings', _savings),
              _field(_isArabic ? 'قيمة البضائع التجارية' : 'Trade inventory value', _trade),
              _field(_isArabic ? 'الاستثمارات والأصول الخاضعة للزكاة' : 'Zakatable investments and assets', _investments),
              _field(_isArabic ? 'قيمة الذهب الخاضع للزكاة' : 'Value of zakatable gold', _goldValue),
              _field(_isArabic ? 'قيمة الفضة الخاضعة للزكاة' : 'Value of zakatable silver', _silverValue),
              _field(_isArabic ? 'الالتزامات المستحقة التي تخصمها' : 'Due liabilities you deduct', _debts),
              const SizedBox(height: 9),
              Divider(height: 1, color: p.line),
              const SizedBox(height: 16),
              Text(_isArabic ? 'معيار النصاب' : 'Nisab standard', style: SakeenahV4Type.section(p).copyWith(fontSize: 18)),
              const SizedBox(height: 8),
              DropdownButtonFormField<NisabStandard>(
                value: _standard,
                isExpanded: true,
                decoration: InputDecoration(labelText: _isArabic ? 'اختر الوزن المعتمد' : 'Choose the weight standard'),
                items: [
                  DropdownMenuItem(value: NisabStandard.gold85, child: Text(_isArabic ? 'ذهب · 85 غراماً' : 'Gold · 85 g')),
                  DropdownMenuItem(value: NisabStandard.gold8748, child: Text(_isArabic ? 'ذهب · 87.48 غراماً' : 'Gold · 87.48 g')),
                  DropdownMenuItem(value: NisabStandard.silver595, child: Text(_isArabic ? 'فضة · 595 غراماً' : 'Silver · 595 g')),
                  DropdownMenuItem(value: NisabStandard.silver61236, child: Text(_isArabic ? 'فضة · 612.36 غراماً' : 'Silver · 612.36 g')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _standard = v);
                  _persist();
                },
              ),
              const SizedBox(height: 10),
              _field(_isArabic ? 'سعر غرام الذهب في عملتك' : 'Gold price per gram', _goldPrice),
              _field(_isArabic ? 'سعر غرام الفضة في عملتك' : 'Silver price per gram', _silverPrice),
              Text(
                _isArabic
                    ? 'السعر يُدخل بحسب السوق المحلي يوم حساب الزكاة. توجد أوزان معتبرة مختلفة للنصاب؛ اختر ما تتبعه.'
                    : 'Enter your local market price on the calculation date. Recognized nisab weights differ; select the standard you follow.',
                style: SakeenahV4Type.meta(p),
              ),
              const SizedBox(height: 13),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _hawlComplete,
                onChanged: (v) {
                  setState(() => _hawlComplete = v);
                  _persist();
                },
                title: Text(
                  _isArabic ? 'اكتمل الحول القمري' : 'Lunar year (hawl) completed',
                  style: SakeenahV4Type.body(p).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: p.line),
              const SizedBox(height: 17),
              Text(_isArabic ? 'النتيجة التقديرية' : 'Estimated result', style: SakeenahV4Type.section(p).copyWith(fontSize: 18)),
              const SizedBox(height: 12),
              _resultRow(_isArabic ? 'إجمالي الأصول' : 'Gross assets', _money(_gross)),
              _resultRow(_isArabic ? 'الصافي بعد الخصومات' : 'Net after deductions', _money(_net)),
              _resultRow(_isArabic ? 'النصاب المختار' : 'Selected nisab', _metalPrice > 0 ? _money(_nisab) : '—'),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: p.copperSoft, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_isArabic ? 'مقدار الزكاة (2.5%)' : 'Zakat amount (2.5%)',
                        style: SakeenahV4Type.meta(p).copyWith(color: p.ink)),
                    const SizedBox(height: 6),
                    Text(
                      _metalPrice > 0 ? _money(_due) : '—',
                      style: SakeenahV4Type.display(p).copyWith(fontSize: 29, color: p.copper),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _metalPrice <= 0
                          ? (_isArabic ? 'أدخل سعر المعدن المختار لحساب النصاب.' : 'Enter the selected metal price to calculate nisab.')
                          : !_hawlComplete
                              ? (_isArabic ? 'حدد اكتمال الحول بعد التحقق من حالتك.' : 'Confirm the lunar-year condition for your circumstances.')
                              : _net < _nisab
                                  ? (_isArabic ? 'الصافي أقل من النصاب المحدد.' : 'Net wealth is below the selected nisab.')
                                  : (_isArabic ? 'الصافي × 2.5%.' : 'Net eligible wealth × 2.5%.'),
                      style: SakeenahV4Type.meta(p).copyWith(color: p.ink),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: SakeenahV4Type.meta(p).copyWith(color: p.negative)),
              ],
              const SizedBox(height: 14),
              Text(
                _isArabic
                    ? 'هذه أداة حساب مساعدة وليست فتوى. تختلف أحكام بعض الديون والحلي والاستثمارات باختلاف المذهب ونوع المال؛ راجع عالماً موثوقاً قبل اعتماد المبلغ.'
                    : 'This is a calculation aid, not a fatwa. Rulings on debts, jewellery and investments differ by school and asset type; consult a trusted scholar before relying on the result.',
                style: SakeenahV4Type.meta(p),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _resultRow(String label, String value) {
    final p = _palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: SakeenahV4Type.meta(p))),
          Text(value, style: SakeenahV4Type.body(p).copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
