part of 'adhkar_tasbih_screen.dart';

extension _AdhkarTasbihPersonalActions on _AdhkarTasbihScreenState {
  Future<void> _loadPersonalDhikrs() async {
    try {
      final rows = await AndroidNativeBridge.getCustomDhikrs();
      if (!mounted) return;
      _updateTasbihState(() {
        _customDhikrs = rows;
        _customDhikrsLoading = false;
      });
    } catch (_) {
      if (mounted) _updateTasbihState(() => _customDhikrsLoading = false);
    }
  }

  Future<void> _loadDhikrBookmarks() async {
    try {
      final rows = await AndroidNativeBridge.getDhikrBookmarks();
      if (!mounted) return;
      _updateTasbihState(() => _dhikrBookmarks = rows);
    } catch (_) {}
  }

  Set<String> get _favoriteDhikrIds => _dhikrBookmarks
      .map((item) => item['referenceId']?.toString() ?? '')
      .where((id) => id.isNotEmpty)
      .toSet();

  Future<void> _openAddCustomDhikrDialog() async {
    final textController = TextEditingController();
    final sourceController = TextEditingController();
    final targetController = TextEditingController(text: '33');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isArabic ? 'إضافة ذكر شخصي' : 'Add a personal dhikr'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                maxLength: 400,
                maxLines: 3,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'نص الذكر' : 'Dhikr text',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sourceController,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'ملاحظة أو مصدر (اختياري)' : 'Note or source (optional)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'الهدف' : 'Target',
                  helperText: widget.isArabic ? 'من 1 إلى 10000' : 'From 1 to 10,000',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(widget.isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(widget.isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    final text = textController.text.trim();
    final source = sourceController.text.trim();
    final target = int.tryParse(targetController.text.trim());
    textController.dispose();
    sourceController.dispose();
    targetController.dispose();
    if (confirmed != true) return;
    if (text.isEmpty || text.length > 400 || source.length > 200 || target == null || target < 1 || target > 10000) {
      _showMessage(widget.isArabic ? 'تحقق من النص والهدف (1–10000).' : 'Check the text and target (1–10,000).');
      return;
    }
    _updateTasbihState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.addCustomDhikr(
        arabicText: text,
        sourceNote: source,
        targetCount: target,
      );
      if (mounted) _updateTasbihState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر حفظ الذكر الشخصي.' : 'Could not save this personal dhikr.');
    } finally {
      if (mounted) _updateTasbihState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _incrementPersonalDhikr(Map<String, dynamic> dhikr) async {
    if (_customDhikrsSaving) return;
    final current = (dhikr['currentCount'] as num?)?.toInt() ?? 0;
    final target = (dhikr['targetCount'] as num?)?.toInt() ?? 33;
    if (widget.smartHapticsEnabled) {
      unawaited(_triggerHaptic((current + 1) % target == 0 ? 'TARGET_COMPLETED' : 'SINGLE_TICK'));
    }
    _updateTasbihState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.incrementCustomDhikr(dhikr['id'].toString());
      if (mounted) _updateTasbihState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تحديث عدّاد الذكر.' : 'Could not update this dhikr counter.');
    } finally {
      if (mounted) _updateTasbihState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _deletePersonalDhikr(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isArabic ? 'حذف الذكر؟' : 'Delete this dhikr?'),
        content: Text(widget.isArabic ? 'سيُحذف الذكر وعدّاده من هذا الجهاز.' : 'This dhikr and its counter will be deleted from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(widget.isArabic ? 'إلغاء' : 'Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(widget.isArabic ? 'حذف' : 'Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    _updateTasbihState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.deleteCustomDhikr(id);
      if (mounted) _updateTasbihState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر حذف الذكر.' : 'Could not delete this dhikr.');
    } finally {
      if (mounted) _updateTasbihState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _toggleDhikrBookmark(OfflineDhikr dhikr) async {
    if (_customDhikrsSaving) return;
    Map<String, dynamic>? existing;
    for (final item in _dhikrBookmarks) {
      if (item['referenceId']?.toString() == dhikr.id) {
        existing = item;
        break;
      }
    }
    _updateTasbihState(() => _customDhikrsSaving = true);
    try {
      final rows = existing == null
          ? await AndroidNativeBridge.addDhikrBookmark(
              referenceId: dhikr.id,
              title: dhikr.titleAr,
              subtitle: dhikr.arabicText,
            )
          : await AndroidNativeBridge.deleteDhikrBookmark(existing['id'].toString());
      if (mounted) _updateTasbihState(() => _dhikrBookmarks = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تحديث المفضلة.' : 'Could not update saved adhkar.');
    } finally {
      if (mounted) _updateTasbihState(() => _customDhikrsSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleTasbihTap() {
    if (widget.smartHapticsEnabled) {
      final nextCount = widget.tasbihCount + 1;
      final kind = nextCount % _target == 0
          ? 'TARGET_COMPLETED'
          : nextCount % 33 == 0
              ? 'MILESTONE_33'
              : 'SINGLE_TICK';
      unawaited(_triggerHaptic(kind));
    }
    _updateTasbihState(() => _rippleSeed++);
    widget.onIncrementTasbih();
  }

  Future<void> _triggerHaptic(String kind) async {
    try {
      final handled = await AndroidNativeBridge.triggerTasbihHapticPulse(kind);
      if (!handled) await HapticFeedback.lightImpact();
    } catch (_) {
      await HapticFeedback.lightImpact();
    }
  }


}
