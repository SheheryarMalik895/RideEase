import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';
import '../../app/routes/app_routes.dart';

class WalletHomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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
          title: const Text('Wallet', style: TextStyle(color: Colors.white)),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth =
                constraints.maxWidth < 500 ? constraints.maxWidth * 0.90 : 450;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 30),
                      Center(
                        child: Container(
                          width: cardWidth.toDouble(),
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
                            children: [
                              Text('Wallet Balance',
                                  style: TextStyle(color: Colors.white70)),
                              SizedBox(height: 8),
                              Text(',500',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 32),
                      _WalletTile(
                        width: cardWidth.toDouble(),
                        icon: Icons.add_circle_outline,
                        label: 'Add Money',
                        onTap: () => Get.toNamed(AppRoutes.addMoney),
                      ),
                      _WalletTile(
                        width: cardWidth.toDouble(),
                        icon: Icons.history,
                        label: 'Transaction History',
                        onTap: () => Get.toNamed(AppRoutes.transactionHistory),
                      ),
                      _WalletTile(
                        width: cardWidth.toDouble(),
                        icon: Icons.card_giftcard,
                        label: 'Promo Code',
                        onTap: () => Get.toNamed(AppRoutes.promoCode),
                      ),
                      _WalletTile(
                        width: cardWidth.toDouble(),
                        icon: Icons.credit_card,
                        label: 'Card Management',
                        onTap: () => Get.toNamed(AppRoutes.cardManagement),
                      ),
                      Spacer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  final double width;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _WalletTile({
    required this.width,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: 1.0,
          duration: Duration(milliseconds: 120),
          child: Container(
            width: width,
            margin: EdgeInsets.symmetric(vertical: 10),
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
            child: ListTile(
              leading: Icon(icon, color: const Color.fromARGB(255, 20, 20, 20)),
              title: Text(label,
                  style:
                      TextStyle(color: const Color.fromARGB(255, 20, 20, 20))),
              trailing: Icon(
                Icons.arrow_forward_ios,
                color: const Color.fromARGB(179, 19, 19, 19),
                size: 18,
              ),
              onTap: onTap,
            ),
          ),
        ),
      ),
    );
  }
}
