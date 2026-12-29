import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

/// Pickup and drop-off, one above the other.
class RouteSummary extends StatelessWidget {
  final String pickup;
  final String dropoff;

  const RouteSummary({super.key, required this.pickup, required this.dropoff});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListRow(
            icon: Icons.my_location_rounded, title: pickup, subtitle: 'Pickup'),
        ListRow(
            icon: Icons.flag_rounded,
            title: dropoff,
            subtitle: 'Drop-off',
            iconColor: AppTheme.purple),
      ],
    );
  }
}

class AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const AmountRow(this.label, this.value, {super.key, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55),
              child: Text(label,
                  style: strong
                      ? const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)
                      : TextStyle(fontSize: 14, color: context.colors.sub)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: strong ? 20 : 14,
                      fontWeight: strong ? FontWeight.w600 : FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number with its meaning underneath.
class Fact extends StatelessWidget {
  final String value;
  final String label;

  const Fact(this.value, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          Text(label,
              style: TextStyle(fontSize: 12.5, color: context.colors.sub)),
        ],
      ),
    );
  }
}

class CaptainHeader extends StatelessWidget {
  final String name;
  final String details;
  final double rating;

  const CaptainHeader(
      {super.key,
      required this.name,
      required this.details,
      required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Avatar(name: name, size: 54),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
              Text(details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: context.colors.sub)),
            ],
          ),
        ),
        if (rating > 0) ...[
          const Icon(Icons.star_rounded, color: AppTheme.yellow, size: 20),
          const SizedBox(width: 3),
          Text(rating.toStringAsFixed(1),
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }
}

/// Map on top, details in a sheet below. Used by the captain and trip screens.
class MapSheetLayout extends StatelessWidget {
  final Widget map;
  final Widget sheet;
  final Widget? topRight;

  const MapSheetLayout(
      {super.key, required this.map, required this.sheet, this.topRight});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: map),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RoundButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Back',
                            onTap: () => goBack(context)),
                        const Spacer(),
                        if (topRight != null) topRight!,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: context.colors.bg,
            constraints: BoxConstraints(maxHeight: height * 0.62),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: sheet),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
