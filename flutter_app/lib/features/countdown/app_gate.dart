import 'dart:async';

import 'package:flutter/material.dart';

import 'data/ramadan_date_service.dart';
import 'presentation/countdown_screen.dart';
import 'presentation/transition_scene.dart';
import '../ramadan_home/ramadan_home.dart';

enum AppGateStage {
  loading,
  countdown,
  transition,
  home,
}

class AppGate extends StatefulWidget {
  final RamadanDateService dateService;
  final Widget ramadanHome;
  final DateTime Function() clock;
  final Duration transitionDuration;
  final bool isArabic;
  final Color? destinationBackgroundColor;
  final Color? destinationSurfaceColor;
  final Color? destinationTextColor;
  final Color? destinationAccentColor;
  final bool developerModeEnabled;

  const AppGate({
    super.key,
    required this.dateService,
    required this.ramadanHome,
    this.clock = DateTime.now,
    this.transitionDuration = const Duration(seconds: 4),
    this.isArabic = true,
    this.destinationBackgroundColor,
    this.destinationSurfaceColor,
    this.destinationTextColor,
    this.destinationAccentColor,
    this.developerModeEnabled = false,
  });

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  AppGateStage _stage = AppGateStage.loading;
  DateTime? _startDate;
  DateTime? _developerPreviewDate;
  Timer? _clockTimer;
  bool _evaluating = false;
  bool _developerPreviewActive = false;

  DateTime? get _effectiveStartDate => _developerPreviewDate ?? _startDate;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    DateTime startDate;
    try {
      startDate = await widget.dateService.loadStartDate();
    } catch (_) {
      startDate = RamadanDateService.defaultStartDate;
    }
    if (!mounted) return;

    setState(() {
      _startDate = startDate;
      _stage = AppGateStage.countdown;
    });

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(_evaluateStage());
    });
    await _evaluateStage();
  }

  Future<void> _evaluateStage() async {
    if (!mounted ||
        _stage != AppGateStage.countdown ||
        _evaluating ||
        _effectiveStartDate == null) {
      return;
    }
    if (widget.clock().isBefore(_effectiveStartDate!)) return;

    _evaluating = true;
    try {
      final alreadySeen = await widget.dateService.hasSeenTransition();
      if (!mounted) return;

      if (alreadySeen) {
        _clockTimer?.cancel();
        setState(() => _stage = AppGateStage.home);
        return;
      }

      if (!_developerPreviewActive) {
        await widget.dateService.markTransitionSeen();
      }
      if (!mounted) return;

      _clockTimer?.cancel();
      setState(() => _stage = AppGateStage.transition);
    } finally {
      _evaluating = false;
    }
  }

  void _activateDeveloperPreview() {
    if (!widget.developerModeEnabled || _stage != AppGateStage.countdown) {
      return;
    }

    setState(() {
      _developerPreviewActive = true;
      _developerPreviewDate =
          widget.clock().add(const Duration(seconds: 15));
    });
  }

  void _finishTransition() {
    if (!mounted || _stage != AppGateStage.transition) return;
    setState(() => _stage = AppGateStage.home);
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case AppGateStage.loading:
        return const _GateLoadingView();
      case AppGateStage.countdown:
        return CountdownScreen(
          key: const ValueKey<String>('ramadan-countdown'),
          startDate: _effectiveStartDate ?? RamadanDateService.defaultStartDate,
          clock: widget.clock,
          isArabic: widget.isArabic,
          onDeveloperPreview: widget.developerModeEnabled
              ? _activateDeveloperPreview
              : null,
        );
      case AppGateStage.transition:
        return TransitionScene(
          key: const ValueKey<String>('ramadan-transition'),
          duration: widget.transitionDuration,
          isArabic: widget.isArabic,
          destinationBackgroundColor: widget.destinationBackgroundColor,
          destinationSurfaceColor: widget.destinationSurfaceColor,
          destinationTextColor: widget.destinationTextColor,
          destinationAccentColor: widget.destinationAccentColor,
          onFinished: _finishTransition,
        );
      case AppGateStage.home:
        return RamadanHome(
          child: widget.ramadanHome,
          ramadanStartDate: _effectiveStartDate ?? RamadanDateService.defaultStartDate,
        );
    }
  }
}

class _GateLoadingView extends StatelessWidget {
  const _GateLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF071126),
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xFFE6B655),
          strokeWidth: 2,
        ),
      ),
    );
  }
}
