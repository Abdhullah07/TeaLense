import 'package:flutter/material.dart';

/// Makes a list row tappable with a visible ripple, even when the row sits
/// inside a white container.
class TapRow extends StatelessWidget {
  const TapRow({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: child),
    );
  }
}
