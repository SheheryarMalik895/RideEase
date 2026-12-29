import 'package:flutter/material.dart';

/// The app icon, optionally with the name next to it.
class BrandLogo extends StatelessWidget {
  final double size;
  final bool withName;

  const BrandLogo({super.key, this.size = 44, this.withName = false});

  @override
  Widget build(BuildContext context) {
    final mark = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.asset('assets/images/logo.png',
          width: size, height: size, semanticLabel: 'RideEase logo'),
    );
    if (!withName) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        const Text('RideEase',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
