import 'package:flutter/material.dart';

class RamadanHome extends StatelessWidget {
  final Widget child;

  const RamadanHome({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'الرئيسية الرمضانية',
      child: KeyedSubtree(
        key: const ValueKey<String>('ramadan-home'),
        child: child,
      ),
    );
  }
}
