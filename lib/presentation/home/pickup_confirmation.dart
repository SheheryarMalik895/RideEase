import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/app_theme.dart';
import '../../app/routes/app_routes.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/neon_button.dart';

class PickupConfirmationScreen extends StatelessWidget {
  const PickupConfirmationScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final pickup = Get.arguments ?? 'Midtown 7th Avenue';

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(
        children: [
          // 1. Dark Map Canvas
          Positioned.fill(
            child: CustomPaint(
              painter: _PickupMapPainter(),
            ),
          ),

          // 2. Top Bar with back button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDark.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: AppTheme.cardBorder, width: 1),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Center Pin Callout
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.primaryLime, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryLime.withOpacity(0.3),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: const Text(
                    "Pickup Here",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.primaryLime,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryLime.withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person_pin_circle_rounded,
                    color: Colors.black,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 50),
              ],
            ),
          ),

          // 4. Bottom Confirmation Sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassCard(
              borderRadius: 28,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              backgroundColor: AppTheme.bgDark.withOpacity(0.95),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    "Confirm Pickup Location",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Location Details Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.cardBorder, width: 1),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLime.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.my_location_rounded,
                            color: AppTheme.primaryLime,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Point A (Pickup)",
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pickup.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Confirm Button
                  NeonButton(
                    label: "Set Pickup & Select Ride",
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () => Get.toNamed(AppRoutes.rideTypeSelection),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickupMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF0C1017);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final roadPaint = Paint()
      ..color = const Color(0xFF1B2332)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;

    final roadPaintSecondary = Paint()
      ..color = const Color(0xFF141B26)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (double i = 0; i < size.height; i += 50) {
      canvas.drawLine(
          Offset(0, i), Offset(size.width, i + 10), roadPaintSecondary);
    }
    for (double i = 0; i < size.width; i += 60) {
      canvas.drawLine(
          Offset(i, 0), Offset(i + 20, size.height), roadPaintSecondary);
    }

    canvas.drawLine(
      Offset(0, size.height * 0.48),
      Offset(size.width, size.height * 0.48),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
