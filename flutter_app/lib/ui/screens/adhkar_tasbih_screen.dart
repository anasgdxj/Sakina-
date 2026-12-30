import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/dhikr_sphere.dart';
import '../widgets/sanctuary_dock_clearance.dart';

part 'adhkar_tasbih_overlay.dart';
part 'adhkar_tasbih_personal.dart';
part 'adhkar_tasbih_view.dart';

class AdhkarTasbihScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int tasbihCount;
  final bool smartHapticsEnabled;
  final VoidCallback onIncrementTasbih;
  final VoidCallback onResetTasbih;

  const AdhkarTasbihScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.tasbihCount,
    required this.smartHapticsEnabled,
    required this.onIncrementTasbih,
    required this.onResetTasbih,
  });

  @override
  State<AdhkarTasbihScreen> createState() => _AdhkarTasbihScreenState();
}

class _AdhkarTasbihScreenState extends State<AdhkarTasbihScreen> {
  String _selectedCategory = 'ALL';
  int _target = 33;
  int _rippleSeed = 0;
  bool _customDhikrsLoading = true;
  bool _customDhikrsSaving = false;
  bool _showFavoritesOnly = false;
  List<Map<String, dynamic>> _customDhikrs = const [];
  List<Map<String, dynamic>> _dhikrBookmarks = const [];
  bool _overlaySettingsLoading = true;
  bool _overlaySettingsSaving = false;
  bool _overlayRunning = false;
  bool _overlayPermissionGranted = false;
  bool _overlayPlusActive = false;
  List<Map<String, dynamic>> _overlayStyles = const [];
  Map<String, dynamic> _overlaySettings = <String, dynamic>{
    'selectedStyleId': 1,
    'opacity': 0.92,
    'fontSizeSp': 15.0,
    'autoDismissSeconds': 6,
    'repeatIntervalSeconds': 30,
    'hapticEnabled': true,
  };

  @override
  void initState() {
    super.initState();
    _loadPersonalDhikrs();
    _loadDhikrBookmarks();
    _loadFloatingAdhkar();
  }

  void _updateTasbihState(VoidCallback update) {
    if (!mounted) return;
    setState(update);
  }

  @override
  Widget build(BuildContext context) => _buildAdhkarTasbihScreen(context);
}
