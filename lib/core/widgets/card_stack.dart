import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// The hero of the design: a yellow card peeking out behind a purple card
/// whose corner is cut away to make room for a black pill button.
class CardStack extends StatelessWidget {
  final Widget backLeading;
  final String backText;
  final Widget front;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;
  final VoidCallback? onBackTap;

  const CardStack({
    super.key,
    required this.backLeading,
    required this.backText,
    required this.front,
    required this.actionLabel,
    required this.onAction,
    this.actionIcon = Icons.add_rounded,
    this.onBackTap,
  });

  static const double _peek = 46;
  static const double _notchWidth = 142;
  static const double _notchHeight = 54;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          bottom: 80,
          child: GestureDetector(
            onTap: onBackTap,
            child: Container(
              alignment: Alignment.topCenter,
              decoration: BoxDecoration(
                  color: AppTheme.yellow,
                  borderRadius: BorderRadius.circular(24)),
              child: SizedBox(
                height: _peek,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      backLeading,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          backText,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 13,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: _peek),
          child: ClipPath(
            clipper: const _NotchClipper(_notchWidth, _notchHeight),
            child: Container(
              width: double.infinity,
              color: AppTheme.purple,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white), child: front),
            ),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          width: _notchWidth - 6,
          height: _notchHeight - 6,
          child: Material(
            color: context.colors.ink,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: Icon(actionIcon, color: Colors.black, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(actionLabel,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotchClipper extends CustomClipper<Path> {
  final double notchWidth;
  final double notchHeight;

  const _NotchClipper(this.notchWidth, this.notchHeight);

  @override
  Path getClip(Size s) {
    const r = Radius.circular(24);
    final n = Radius.circular(notchHeight / 2 - 3);
    final left = s.width - notchWidth;
    final top = s.height - notchHeight;
    return Path()
      ..moveTo(0, r.y)
      ..arcToPoint(Offset(r.x, 0), radius: r)
      ..lineTo(s.width - r.x, 0)
      ..arcToPoint(Offset(s.width, r.y), radius: r)
      ..lineTo(s.width, top - n.y)
      ..arcToPoint(Offset(s.width - n.x, top), radius: n)
      ..lineTo(left + n.x, top)
      ..arcToPoint(Offset(left, top + n.y), radius: n, clockwise: false)
      ..lineTo(left, s.height - n.y)
      ..arcToPoint(Offset(left - n.x, s.height), radius: n)
      ..lineTo(r.x, s.height)
      ..arcToPoint(Offset(0, s.height - r.y), radius: r)
      ..close();
  }

  @override
  bool shouldReclip(_NotchClipper old) =>
      old.notchWidth != notchWidth || old.notchHeight != notchHeight;
}
