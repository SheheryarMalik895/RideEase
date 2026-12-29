import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';

class PaymentMethodScreen extends StatelessWidget {
  final List<Map<String, dynamic>> paymentMethods = [
    {'icon': Icons.credit_card, 'title': 'Credit / Debit Card'},
    {'icon': Icons.attach_money, 'title': 'Cash'},
    {'icon': Icons.wallet, 'title': 'Wallet'},
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Select Payment Method", style: theme.textTheme.titleLarge),
        backgroundColor: theme.colorScheme.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF009688), Color(0xFF4DB6AC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double cardWidth = constraints.maxWidth * 0.90;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 30),
                      ...paymentMethods.map(
                        (method) => _AnimatedPaymentCard(
                          width: cardWidth,
                          icon: method['icon'],
                          title: method['title'],
                          onTap: () {
                            Get.toNamed(AppRoutes.paymentSuccess);
                          },
                        ),
                      ),
                      _AnimatedPaymentCard(
                        width: cardWidth,
                        icon: Icons.add,
                        title: "Add New Method",
                        onTap: () {
                          Get.snackbar("Coming Soon", "Feature coming soon");
                        },
                      ),
                      SizedBox(height: constraints.maxHeight * 0.10),
                      _AnimatedContinueButton(
                        width: cardWidth,
                        label: "Proceed to Payment",
                        onPressed: () => Get.toNamed(AppRoutes.paymentSuccess),
                      ),
                      const SizedBox(height: 30),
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

class _AnimatedPaymentCard extends StatefulWidget {
  final double width;
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _AnimatedPaymentCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  State<_AnimatedPaymentCard> createState() => _AnimatedPaymentCardState();
}

class _AnimatedPaymentCardState extends State<_AnimatedPaymentCard> {
  double scale = 1.0;

  void _tapDown(_) => setState(() => scale = 0.94);
  void _tapCancel() => setState(() => scale = 1.0);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTapDown: _tapDown,
        onTapCancel: _tapCancel,
        onTapUp: (d) {
          setState(() => scale = 1.0);
          Future.delayed(
              const Duration(milliseconds: 100), () => widget.onTap());
        },
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 140),
          child: Container(
            width: widget.width,
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.20 * 255),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(widget.icon, color: Colors.white, size: 26),
                const SizedBox(width: 16),
                Text(
                  widget.title,
                  style: const TextStyle(
                    color: Color.fromARGB(255, 17, 17, 17),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF009688), Color(0xFF4DB6AC)],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
