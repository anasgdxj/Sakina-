import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';

class KhushuExperiencePanel extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const KhushuExperiencePanel({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<KhushuExperiencePanel> createState() => _KhushuExperiencePanelState();
}

class _KhushuExperiencePanelState extends State<KhushuExperiencePanel>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const List<Map<String, String>> _verses = [
    {
      'reference': 'الرعد: 28',
      'text': 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
      'reflection': 'اجعل الذكر باباً للسكينة وحضور القلب.'
    },
    {
      'reference': 'الشرح: 5–6',
      'text': 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
      'reflection': 'تذكّر سعة رحمة الله مع الشدة.'
    },
    {
      'reference': 'البقرة: 152',
      'text': 'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
      'reflection': 'استحضر معنى الذكر والشكر في هذه اللحظة.'
    },
    {
      'reference': 'طه: 14',
      'text': 'إِنَّنِي أَنَا اللَّهُ لَا إِلَٰهَ إِلَّا أَنَا فَاعْبُدْنِي وَأَقِمِ الصَّلَاةَ لِذِكْرِي',
      'reflection': 'استحضر الغاية من العبادة وإقامة الصلاة.'
    },
    {
      'reference': 'الإسراء: 109',
      'text': 'وَيَخِرُّونَ لِلْأَذْقَانِ يَبْكُونَ وَيَزِيدُهُمْ خُشُوعًا',
      'reflection': 'اقرأ بتأنٍّ وتدبّر، بعيداً عن الاستعجال.'
    },
  ];

  late final AnimationController _breathingController;
  late final Animation<double> _breathingScale;
  Timer? _ticker;
  StreamSubscription<Map<String, dynamic>>? _ambientSubscription;

  int _durationMinutes = 5;
  int _remainingSeconds = 300;
  int _completedSessions = 0;
  int _verseIndex = 0;
  DateTime? _deadline;
  bool _active = false;
  bool _paused = false;
  bool _autoMuteAtEnd = true;
  bool _ambientMuted = true;
  bool _ambientPlaying = false;
  String _soundscape = 'DAWN_BREEZE';
  double _dimming = 0.12;
  bool _busy = false;
  bool _dndSupported = true;
  bool _dndPermissionGranted = false;
  bool _dndEnabled = false;
  bool _dndBusy = false;

  bool get _isAr => widget.isArabic;
  bool get _isOpenEnded => _durationMinutes == 0;
  bool get _isRunning => _active && !_paused;
  String get _clock {
    if (_isOpenEnded && _active) return '∞';
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _breathingScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.72, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 4,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 2),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.72).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 6,
      ),
    ]).animate(_breathingController);
    unawaited(_refreshDndStatus());
    _ambientSubscription = AndroidNativeBridge.observeAmbientSoundState().listen((state) {
      if (!mounted) return;
      setState(() {
        _ambientMuted = state['isMuted'] != false;
        _ambientPlaying = state['isPlaying'] == true;
        _soundscape = state['soundscape']?.toString() ?? _soundscape;
      });
    });
    unawaited(_restoreSession());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _ambientSubscription?.cancel();
    _breathingController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
      unawaited(_refreshDndStatus());
    }
  }

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> _restoreSession() async {
    try {
      final prefs = await _prefs;
      if (!mounted) return;
      final minutes = prefs.getInt('khushu_v2_duration_minutes') ?? 5;
      final deadlineMs = prefs.getInt('khushu_v2_deadline_ms');
      final remaining = prefs.getInt('khushu_v2_remaining_seconds') ?? 300;
      final active = prefs.getBool('khushu_v2_active') ?? false;
      final paused = prefs.getBool('khushu_v2_paused') ?? false;
      setState(() {
        _durationMinutes = [0, 5, 10, 15, 30].contains(minutes) ? minutes : 5;
        _remainingSeconds = remaining.clamp(0, 1800);
        _completedSessions = prefs.getInt('khushu_v2_completed_sessions') ?? 0;
        _autoMuteAtEnd = prefs.getBool('khushu_v2_auto_mute') ?? true;
        _dimming = (prefs.getDouble('khushu_v2_dimming') ?? 0.12).clamp(0.0, 0.65);
        _active = active;
        _paused = paused;
        _deadline = deadlineMs == null ? null : DateTime.fromMillisecondsSinceEpoch(deadlineMs);
      });
      if (_active && !_paused && !_isOpenEnded) {
        _tick();
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      }
    } catch (_) {
      // The focus panel remains usable with defaults when local preferences are unavailable.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await _prefs;
      await prefs.setInt('khushu_v2_duration_minutes', _durationMinutes);
      await prefs.setInt('khushu_v2_remaining_seconds', _remainingSeconds);
      await prefs.setBool('khushu_v2_active', _active);
      await prefs.setBool('khushu_v2_paused', _paused);
      await prefs.setBool('khushu_v2_auto_mute', _autoMuteAtEnd);
      await prefs.setDouble('khushu_v2_dimming', _dimming);
      if (_deadline != null) {
        await prefs.setInt('khushu_v2_deadline_ms', _deadline!.millisecondsSinceEpoch);
      } else {
        await prefs.remove('khushu_v2_deadline_ms');
      }
      await prefs.setInt('khushu_v2_completed_sessions', _completedSessions);
    } catch (_) {}
  }

  Future<void> _refreshDndStatus() async {
    try {
      final status = await AndroidNativeBridge.getKhushuDndStatus();
      if (!mounted) return;
      setState(() {
        _dndSupported = status['supported'] == true;
        _dndPermissionGranted = status['permissionGranted'] == true;
        _dndEnabled = status['enabled'] == true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _dndSupported = false;
        _dndPermissionGranted = false;
        _dndEnabled = false;
      });
    }
  }

  Future<void> _setDndEnabled(bool enabled) async {
    if (_dndBusy) return;
    setState(() => _dndBusy = true);
    try {
      final result = await AndroidNativeBridge.setKhushuDndEnabled(enabled);
      if (!mounted) return;
      if (result['status'] == 'permission_required') {
        await AndroidNativeBridge.openKhushuDndSettings();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_isAr
                ? 'امنح سكينة صلاحية عدم الإزعاج من إعدادات أندرويد، ثم عد إلى التطبيق.'
                : 'Grant Sakeenah Do Not Disturb access in Android settings, then return to the app.')),
          );
        }
      } else if (result['status'] == 'unsupported') {
        setState(() => _dndSupported = false);
      }
      await _refreshDndStatus();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isAr
              ? 'تعذّر تغيير وضع عدم الإزعاج.'
              : 'Could not change Do Not Disturb mode.')),
        );
      }
    } finally {
      if (mounted) setState(() => _dndBusy = false);
    }
  }

  Future<void> _openDndSettings() async {
    try {
      await AndroidNativeBridge.openKhushuDndSettings();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isAr
              ? 'تعذّر فتح إعدادات عدم الإزعاج.'
              : 'Could not open Do Not Disturb settings.')),
        );
      }
    }
  }

  Future<void> _selectDuration(int minutes) async {
    if (_active || ![0, 5, 10, 15, 30].contains(minutes)) return;
    setState(() {
      _durationMinutes = minutes;
      _remainingSeconds = minutes * 60;
    });
    await _persist();
  }

  Future<void> _startOrResume() async {
    if (_busy) return;
    setState(() => _busy = true);
    if (_active && _paused) {
      setState(() {
        _paused = false;
        _deadline = _isOpenEnded
            ? null
            : DateTime.now().add(Duration(seconds: _remainingSeconds));
      });
    } else if (!_active) {
      setState(() {
        _active = true;
        _paused = false;
        _remainingSeconds = _durationMinutes * 60;
        _deadline = _isOpenEnded
            ? null
            : DateTime.now().add(Duration(minutes: _durationMinutes));
      });
    }
    await _persist();
    _ticker?.cancel();
    if (_active && !_paused && !_isOpenEnded) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pause() async {
    if (!_active || _paused) return;
    if (!_isOpenEnded && _deadline != null) {
      _remainingSeconds = _deadline!.difference(DateTime.now()).inSeconds.clamp(0, 1800);
    }
    _ticker?.cancel();
    _ticker = null;
    setState(() {
      _paused = true;
      _deadline = null;
    });
    await _persist();
  }

  Future<void> _stop({bool completed = false}) async {
    _ticker?.cancel();
    _ticker = null;
    setState(() {
      _active = false;
      _paused = false;
      _deadline = null;
      _remainingSeconds = _durationMinutes * 60;
      if (completed) _completedSessions += 1;
    });
    await _persist();
    if (completed && _autoMuteAtEnd && !_ambientMuted) {
      try {
        await AndroidNativeBridge.toggleAmbientSound();
      } catch (_) {}
    }
  }

  void _tick() {
    if (!_active || _paused || _isOpenEnded || _deadline == null || !mounted) return;
    final remaining = _deadline!.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      unawaited(_stop(completed: true));
    } else {
      setState(() => _remainingSeconds = remaining);
      unawaited(_persist());
    }
  }

  Future<void> _toggleAmbient() async {
    try {
      if (_ambientMuted || !_ambientPlaying) {
        // setAmbientSoundscape() already unmutes and starts the selected soundscape.
        // Toggling again here would immediately mute it and make the control appear broken.
        await AndroidNativeBridge.setAmbientSoundscape(_soundscape);
      } else {
        await AndroidNativeBridge.toggleAmbientSound();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isAr ? 'تعذّر تشغيل الصوت الهادئ.' : 'Ambient sound could not be started.')),
        );
      }
    }
  }

  Future<void> _setSoundscape(String soundscape) async {
    setState(() => _soundscape = soundscape);
    try {
      await AndroidNativeBridge.setAmbientSoundscape(soundscape);
    } catch (_) {}
  }

  Future<void> _setAutoMute(bool value) async {
    setState(() => _autoMuteAtEnd = value);
    await _persist();
  }

  Future<void> _setDimming(double value) async {
    setState(() => _dimming = value);
    await _persist();
  }

  Future<void> _shareVerse() async {
    final verse = _verses[_verseIndex];
    try {
      await AndroidNativeBridge.shareLocalNoteOrFile(
        title: _isAr ? 'آية للتدبر — سكينة' : 'Verse for reflection — Sakeenah',
        content: '${verse['text']}\n(${verse['reference']})',
      );
    } catch (_) {}
  }

  void _changeVerse(int delta) {
    setState(() => _verseIndex = (_verseIndex + delta + _verses.length) % _verses.length);
  }

  Widget _panel({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final p = widget.palette;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: p.ink, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.4)),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final verse = _verses[_verseIndex];
    final phase = _breathingController.value < 0.34
        ? (_isAr ? 'شهيق هادئ' : 'Inhale')
        : (_breathingController.value < 0.5
            ? (_isAr ? 'احتفاظ لطيف' : 'Hold')
            : (_isAr ? 'زفير بطيء' : 'Exhale'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          title: _isAr ? 'محراب السكينة' : 'Mihrab of stillness',
          subtitle: _isAr
              ? 'تنفّس بهدوء، واختر وقتاً للتدبر. المؤقت اختياري ولا يستبدل مواقيت الصلاة.'
              : 'Breathe gently and set aside time for reflection. This timer does not replace prayer reminders.',
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _breathingScale,
                builder: (context, child) => Transform.scale(
                  scale: _breathingScale.value,
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.terracottaSoft,
                      border: Border.all(color: p.terracotta.withValues(alpha: 0.65), width: 1.5),
                      boxShadow: [
                        BoxShadow(color: p.terracotta.withValues(alpha: _dimming * 0.35), blurRadius: 24, spreadRadius: 3),
                      ],
                    ),
                    child: Icon(Icons.self_improvement_rounded, size: 42, color: p.terracotta),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(phase, style: TextStyle(color: p.terracotta, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                alignment: WrapAlignment.center,
                children: [0, 5, 10, 15, 30].map((minutes) => ChoiceChip(
                  label: Text(minutes == 0 ? (_isAr ? 'مفتوح' : 'Open') : (_isAr ? '${minutes} د' : '${minutes} min')),
                  selected: _durationMinutes == minutes,
                  onSelected: _active ? null : (_) => _selectDuration(minutes),
                  selectedColor: p.celestialSoft,
                  side: BorderSide(color: _durationMinutes == minutes ? p.celestial : p.hairline),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                  labelStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 10.8),
                )).toList(),
              ),
              if (_isRunning)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    _isAr ? 'جلسة الخشوع نشطة' : 'Focus session active',
                    style: TextStyle(color: p.terracotta, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              const SizedBox(height: 13),
              Text(
                _isOpenEnded && _active ? '∞' : _clock,
                style: TextStyle(color: p.terracotta, fontSize: 42, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
              Text(
                _isAr ? 'جلسات مكتملة: $_completedSessions' : 'Completed sessions: $_completedSessions',
                style: TextStyle(color: p.inkMuted, fontSize: 11),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy || (_active && !_paused) ? null : _startOrResume,
                    icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.self_improvement_rounded),
                    label: Text(_paused ? (_isAr ? 'متابعة' : 'Resume') : (_isAr ? 'بدء الجلسة' : 'Start session')),
                  ),
                  if (_active && !_paused)
                    OutlinedButton.icon(
                      onPressed: _pause,
                      icon: const Icon(Icons.pause_rounded),
                      label: Text(_isAr ? 'إيقاف مؤقت' : 'Pause'),
                    ),
                  if (_active)
                    OutlinedButton.icon(
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_rounded),
                      label: Text(_isAr ? 'إنهاء' : 'End'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(_isAr ? 'تعتيم الخلفية' : 'Screen dimming',
                        style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
                  ),
                  Text('${(_dimming * 100).round()}%', style: TextStyle(color: p.terracotta, fontSize: 11.5)),
                ],
              ),
              Slider(
                value: _dimming,
                min: 0,
                max: 0.65,
                onChanged: (v) => setState(() => _dimming = v),
                onChangeEnd: _setDimming,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _panel(
          title: _isAr ? 'آية للتدبر' : 'Verse for reflection',
          subtitle: verse['reference']!,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                verse['text']!,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(color: p.ink, fontSize: 22, height: 1.9, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(verse['reflection']!, textAlign: TextAlign.center,
                  style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(onPressed: () => _changeVerse(-1), icon: Icon(Icons.chevron_left_rounded, color: p.ink)),
                  const Spacer(),
                  IconButton(onPressed: _shareVerse, icon: Icon(Icons.share_outlined, color: p.terracotta)),
                  const Spacer(),
                  IconButton(onPressed: () => _changeVerse(1), icon: Icon(Icons.chevron_right_rounded, color: p.ink)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _panel(
          title: _isAr ? 'الأصوات الهادئة' : 'Ambient sound',
          subtitle: _isAr ? 'أصوات محلية اختيارية، ويمكن كتمها تلقائياً عند انتهاء المؤقت.' : 'Optional local soundscapes, with auto-mute when a timed session ends.',
          child: Column(
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: const [
                  ('DAWN_BREEZE', 'نسيم الفجر', 'Dawn'),
                  ('TRANQUIL_WATER', 'خرير السكينة', 'Water'),
                  ('SACRED_HARMONIC', 'رنين السكون', 'Harmony'),
                ].map((item) => ChoiceChip(
                  label: Text(_isAr ? item.$2 : item.$3),
                  selected: _soundscape == item.$1,
                  onSelected: (_) => _setSoundscape(item.$1),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                  labelStyle: TextStyle(color: p.ink, fontSize: 11, fontWeight: FontWeight.w700),
                )).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _ambientPlaying ? (_isAr ? 'الصوت يعمل' : 'Playing') : (_isAr ? 'الصوت متوقف' : 'Stopped'),
                      style: TextStyle(color: p.inkMuted, fontSize: 11.5),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _toggleAmbient,
                    icon: Icon(_ambientMuted ? Icons.play_arrow_rounded : Icons.volume_off_rounded),
                    label: Text(_ambientMuted ? (_isAr ? 'تشغيل' : 'Play') : (_isAr ? 'كتم' : 'Mute')),
                  ),
                ],
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _autoMuteAtEnd,
                onChanged: _setAutoMute,
                title: Text(_isAr ? 'كتم الصوت عند انتهاء الجلسة' : 'Mute sound when the session ends',
                    style: TextStyle(color: p.ink, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _panel(
          title: _isAr ? 'وضع التركيز وعدم الإزعاج' : 'Focus and Do Not Disturb',
          subtitle: _isAr
              ? 'اختياري بالكامل. يستخدم وضع الأولوية، ويحفظ إعدادك السابق لاستعادته عند الإيقاف.'
              : 'Entirely optional. Uses Priority mode and remembers your previous filter for restoration.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_dndSupported)
                Text(
                  _isAr ? 'هذه الميزة غير مدعومة على هذا الإصدار من أندرويد.' : 'This feature is not supported on this Android version.',
                  style: TextStyle(color: p.inkMuted, fontSize: 11.5),
                )
              else ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _dndEnabled,
                  onChanged: _dndBusy || !_dndPermissionGranted ? null : _setDndEnabled,
                  title: Text(
                    _isAr ? 'تفعيل وضع الأولوية' : 'Enable Priority mode',
                    style: TextStyle(color: p.ink, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _isAr ? 'قد يقيّد بعض الإشعارات وفق إعدادات جهازك.' : 'May limit some notifications according to your device settings.',
                    style: TextStyle(color: p.inkMuted, fontSize: 10.5),
                  ),
                ),
                if (!_dndPermissionGranted)
                  OutlinedButton.icon(
                    onPressed: _dndBusy ? null : _openDndSettings,
                    icon: const Icon(Icons.notifications_off_outlined),
                    label: Text(_isAr ? 'منح صلاحية عدم الإزعاج' : 'Grant Do Not Disturb access'),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
