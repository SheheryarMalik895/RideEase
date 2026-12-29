import 'package:flutter/material.dart';
import '../../app/app_theme.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;
  final Alignment begin;
  final Alignment end;

  const GradientBackground({
    Key? key,
    required this.child,
    this.begin = Alignment.topLeft,
    this.end = Alignment.bottomRight,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: begin,
          end: end,
          colors: isDark
              ? [AppTheme.tertiary, AppTheme.secondary, AppTheme.primary]
              : [AppTheme.primary, AppTheme.secondary, AppTheme.tertiary],
        ),
      ),
      child: child,
    );
  }
}
