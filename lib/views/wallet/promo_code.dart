import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';
import '../../app/routes/app_routes.dart';

class PromoCodeScreen extends StatefulWidget {
  @override
  State<PromoCodeScreen> createState() => _PromoCodeScreenState();
}

class _PromoCodeScreenState extends State<PromoCodeScreen> {
  final TextEditingController _promoController = TextEditingController();
  final List<String> promoCodes = [
    'RIDE100',
    'SAVE50',
    'WALLET20',
    'FIRSTTRIP'
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth =
            constraints.maxWidth < 500 ? constraints.maxWidth * 0.90 : 450.0;
        return GradientBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Get.back(),
              ),
              title: const Text('Promo Code',
                  style: TextStyle(color: Colors.white)),
            ),
            body: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 30),
                      Center(
                        child: Container(
                          width: cardWidth,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18 * 255),
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _promoController,
                                style: TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  labelText: 'Enter Promo Code',
                                  labelStyle: TextStyle(color: Colors.white70),
                                  enabledBorder: UnderlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.white54)),
                                ),
                              ),
                              SizedBox(height: 16),
                              _AnimatedContinueButton(
                                width: cardWidth,
                                label: "Apply",
                                onPressed: () =>
                                    Get.toNamed(AppRoutes.paymentSuccess),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 32),
                      Text('Available Promo Codes',
                          style: TextStyle(color: Colors.white70)),
                      SizedBox(height: 8),
                      ...promoCodes.map((code) => Center(
                            child: Container(
                              width: cardWidth,
                              margin: EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                color:
                                    Colors.white.withValues(alpha: 0.18 * 255),
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                title: Text(code,
                                    style: TextStyle(color: Colors.white)),
                                trailing: Icon(Icons.check,
                                    color: Colors.greenAccent),
                                onTap: () =>
                                    Get.toNamed(AppRoutes.paymentSuccess),
                              ),
                            ),
                          )),
                      Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedContinueButton extends StatelessWidget {
  final double width;
  final String label;
  final VoidCallback onPressed;

  const _AnimatedContinueButton({
    required this.width,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedScale(
          scale: 1.0,
          duration: Duration(milliseconds: 150),
          child: Container(
            width: width,
            padding: EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF009688), Color(0xFF4DB6AC)],
              ),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
