import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/gradient_header.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_title.dart';
import '../../../design/sakeenah_v4_tokens.dart';

enum PilgrimageType { umrah, hajj }

class _RitualStep {
  final String id;
  final String titleArabic;
  final String titleEnglish;
  final String detailArabic;
  final String detailEnglish;

  const _RitualStep(
    this.id,
    this.titleArabic,
    this.titleEnglish,
    this.detailArabic,
    this.detailEnglish,
  );
}

const List<_RitualStep> _umrahSteps = [
  _RitualStep(
    'ihram',
    'الإحرام من الميقات',
    'Ihram at the Miqat',
    'تهيأ للإحرام قبل تجاوز الميقات، وانْوِ العمرة وابدأ التلبية. تختلف المواقيت باختلاف جهة القدوم.',
    'Prepare before passing the Miqat, intend Umrah and begin the Talbiyah. The Miqat depends on your route.',
  ),
  _RitualStep(
    'tawaf',
    'الطواف بالبيت',
    'Tawaf around the Kaaba',
    'اجعل الكعبة عن يسارك وأكمل سبعة أشواط، مبتدئاً من محاذاة الحجر الأسود.',
    'Keep the Kaaba to your left and complete seven circuits, beginning at the Black Stone alignment.',
  ),
  _RitualStep(
    'tawaf_prayer',
    'صلاة ركعتين',
    'Two rak‘ahs',
    'صلّ ركعتين بعد الطواف إن تيسر، من غير مزاحمة أو إيذاء للآخرين.',
    'Pray two rak‘ahs after Tawaf when possible, without crowding or harming others.',
  ),
  _RitualStep(
    'sai',
    'السعي بين الصفا والمروة',
    'Sa‘i between Safa and Marwah',
    'ابدأ بالصفا، وأكمل سبعة أشواط تنتهي بالمروة. يهرول الرجال بين العلامتين الخضراوين.',
    'Begin at Safa and complete seven lengths, ending at Marwah. Men jog between the green markers.',
  ),
  _RitualStep(
    'tahallul',
    'الحلق أو التقصير',
    'Shaving or trimming',
    'يحلق الرجل أو يقصر، وتأخذ المرأة من أطراف شعرها. بذلك تتم العمرة.',
    'Men shave or trim their hair; women trim a small amount from the ends. This completes Umrah.',
  ),
];

const List<_RitualStep> _hajjSteps = [
  _RitualStep(
    'hajj_ihram',
    'الإحرام ونوع النسك',
    'Ihram and type of Hajj',
    'حدد نسكك: تمتع أو قران أو إفراد، وأحرم من الميقات. تختلف الأعمال اللاحقة باختلاف نوع النسك.',
    'Confirm whether you are performing Tamattu‘, Qiran or Ifrad, and enter Ihram at the Miqat. Later rites vary by type.',
  ),
  _RitualStep(
    'mina',
    'منى',
    'Mina',
    'التوجه إلى منى في اليوم الثامن من ذي الحجة بحسب ترتيب حملتك وتعليمات التفويج.',
    'Proceed to Mina on the eighth of Dhul-Hijjah according to your group plan and official movement instructions.',
  ),
  _RitualStep(
    'arafah',
    'الوقوف بعرفة',
    'Standing at Arafat',
    'يوم عرفة في التاسع من ذي الحجة هو الركن الأعظم من الحج. اتبع موقع مخيمك وتعليمات التفويج.',
    'The standing at Arafat on the ninth of Dhul-Hijjah is the greatest pillar of Hajj. Follow your camp and official movement plan.',
  ),
  _RitualStep(
    'muzdalifah',
    'مزدلفة',
    'Muzdalifah',
    'بعد الغروب ينتقل الحجاج إلى مزدلفة وفق جداول التفويج المعتمدة، مع مراعاة الرخص الشرعية.',
    'After sunset, pilgrims move to Muzdalifah according to official dispatch schedules, observing applicable concessions.',
  ),
  _RitualStep(
    'mina_rites',
    'أعمال منى والجمرات',
    'Mina and the Jamarat',
    'تتضمن أيام منى رمي الجمرات، والهدي لمن وجب عليه، والحلق أو التقصير وفق نوع النسك وترتيب الأعمال.',
    'Mina days include the Jamarat, the hady for those required to offer it, and shaving or trimming according to the Hajj type and rite order.',
  ),
  _RitualStep(
    'ifada',
    'طواف الإفاضة والسعي',
    'Tawaf al-Ifadah and Sa‘i',
    'أدِّ طواف الإفاضة والسعي عند وجوبه بحسب نوع النسك وما أديته سابقاً، واستفتِ فيما يخص حالتك.',
    'Perform Tawaf al-Ifadah and Sa‘i when required for your Hajj type and previous rites. Seek guidance for your circumstances.',
  ),
  _RitualStep(
    'tashreeq',
    'أيام التشريق',
    'Days of Tashreeq',
    'أكمل أعمال منى ورمي الجمرات في أيام التشريق وفق الجدول الرسمي والرخص المعتمدة.',
    'Complete the Mina rites and Jamarat during the Days of Tashreeq according to official schedules and valid concessions.',
  ),
  _RitualStep(
    'farewell',
    'طواف الوداع',
    'Farewell Tawaf',
    'عند مغادرة مكة، راجع حكم طواف الوداع بالنسبة لحالتك، ولا تغادر قبل معرفة ما يلزمك.',
    'Before leaving Makkah, confirm whether Farewell Tawaf is required in your circumstances.',
  ),
];

class HajjUmrahGuideScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const HajjUmrahGuideScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<HajjUmrahGuideScreen> createState() => _HajjUmrahGuideScreenState();
}

class _HajjUmrahGuideScreenState extends State<HajjUmrahGuideScreen> {
  PilgrimageType _type = PilgrimageType.umrah;
  Set<String> _completed = {};
  bool _loading = true;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;
  String get _storageKey => 'sakeenah_v4_ritual_${_type.name}_v1';
  List<_RitualStep> get _steps => _type == PilgrimageType.umrah ? _umrahSteps : _hajjSteps;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getStringList(_storageKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _completed = saved.toSet();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _switchType(PilgrimageType type) async {
    if (type == _type) return;
    setState(() {
      _type = type;
      _loading = true;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getStringList(_storageKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _completed = saved.toSet();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(_RitualStep step) async {
    final next = Set<String>.from(_completed);
    if (!next.add(step.id)) next.remove(step.id);
    setState(() => _completed = next);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(_storageKey, next.toList());
    } catch (_) {}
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
    final progress = _steps.isEmpty ? 0.0 : _completed.length / _steps.length;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 23, 22, 35),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              GradientHeader(
                title: _isArabic ? 'المناسك' : 'Pilgrimage',
                subtitle: _isArabic
                    ? 'دليل مراحل العمرة والحج، مع قائمة تحفظ تقدمك.'
                    : 'A step guide to Umrah and Hajj, with a checklist saved on your device.',
                leadingIcon: Icons.auto_awesome_rounded,
              ),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<PilgrimageType>(
                segments: [
                  ButtonSegment(value: PilgrimageType.umrah, label: Text(_isArabic ? 'العمرة' : 'Umrah')),
                  ButtonSegment(value: PilgrimageType.hajj, label: Text(_isArabic ? 'الحج' : 'Hajj')),
                ],
                selected: {_type},
                onSelectionChanged: (value) => _switchType(value.first),
              ),
              const SizedBox(height: 19),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: SectionTitle(
                        title: _isArabic ? 'تقدمك في الدليل' : 'Guide progress',
                        subtitle: _isArabic
                            ? '${_completed.length} من ${_steps.length} مراحل مكتملة'
                            : '${_completed.length} of ${_steps.length} steps completed',
                      ),
                    ),
                    ProgressRing(value: progress, size: 58, strokeWidth: 5),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SectionTitle(
                title: _isArabic ? 'خطوات النسك' : 'Ritual steps',
                subtitle: _isArabic
                    ? 'علّم كل مرحلة بعد إتمامها لحفظ تقدمك.'
                    : 'Mark each step as you complete it to save your progress.',
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else
                ..._steps.asMap().entries.map((entry) => _stepRow(entry.key + 1, entry.value)),
              const SizedBox(height: 17),
              Divider(height: 1, color: p.line),
              const SizedBox(height: 16),
              Text(
                _isArabic
                    ? 'هذا ملخص إرشادي لا يغني عن الدليل الرسمي أو سؤال أهل العلم. تختلف بعض الأحكام وترتيب الأعمال بحسب نوع النسك والحالة.'
                    : 'This is an orientation aid, not a substitute for official guidance or scholarly advice. Some rulings and rite order differ by Hajj type and personal circumstances.',
                style: SakeenahV4Type.meta(p).copyWith(color: p.inkMuted),
              ),
              const SizedBox(height: 13),
              Text(_isArabic ? 'المصادر الرسمية' : 'Official references',
                  style: SakeenahV4Type.meta(p).copyWith(color: p.mineral, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              SelectableText(
                _type == PilgrimageType.umrah
                    ? 'Nusuk — https://www.nusuk.sa/en/coming-for-umrah/how-to-perform-umrah/\nوزارة الحج والعمرة — https://haj.gov.sa/-/media/Project/HAJJ/PDF-and-FILES/umrah-hero-guide/EN-Umrah-Guide.pdf'
                    : 'وزارة الحج والعمرة — دليل الحج: https://haj.gov.sa/en/Awareness-Center/Awareness-Guides',
                style: SakeenahV4Type.meta(p).copyWith(color: p.mineral, fontSize: 10),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _stepRow(int number, _RitualStep step) {
    final p = _palette;
    final done = _completed.contains(step.id);
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
      onTap: () => _toggle(step),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? p.copper : Colors.transparent,
              border: Border.all(color: done ? p.copper : p.line),
            ),
            child: done
                ? Icon(Icons.check_rounded, color: p.canvas, size: 15)
                : Text('$number', style: SakeenahV4Type.meta(p)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isArabic ? step.titleArabic : step.titleEnglish,
                  style: SakeenahV4Type.section(p).copyWith(
                    fontSize: 16,
                    color: done ? p.inkMuted : p.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _isArabic ? step.detailArabic : step.detailEnglish,
                  style: SakeenahV4Type.body(p).copyWith(
                    fontSize: 12,
                    color: p.inkMuted,
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
