import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';

class CardManagementScreen extends StatefulWidget {
  @override
  State<CardManagementScreen> createState() => _CardManagementScreenState();
}

class _CardManagementScreenState extends State<CardManagementScreen> {
  final List<Map<String, String>> cards = [
    {'number': '**** **** **** 1234', 'holder': 'John Doe', 'expiry': '12/27'},
    {
      'number': '**** **** **** 5678',
      'holder': 'Jane Smith',
      'expiry': '08/26'
    },
  ];

  void _showAddCardDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.deepPurple,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Add New Card', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Card Number',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                TextField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Expiry',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                TextField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'CVV',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  obscureText: true,
                ),
                TextField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Card Holder Name',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                SizedBox(height: 24),
                _AnimatedContinueButton(
                  width: 220,
                  label: "Save",
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back,
                color: const Color.fromARGB(255, 29, 29, 29)),
            onPressed: () => Get.back(),
          ),
          title: const Text('Card Management',
              style: TextStyle(color: Color.fromARGB(255, 18, 17, 17))),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth < 500
                ? constraints.maxWidth * 0.90
                : 450.0;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...cards.map((card) => Center(
                            child: Container(
                              width: cardWidth,
                              margin: EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color:
                                    Colors.white.withValues(alpha: 0.18 * 255),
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
                                leading: Icon(Icons.credit_card,
                                    color:
                                        const Color.fromARGB(255, 22, 21, 21)),
                                title: Text(card['number']!,
                                    style: TextStyle(
                                        color: const Color.fromARGB(
                                            255, 14, 14, 14))),
                                subtitle: Text(
                                  '${card['holder']} • Exp: ${card['expiry']}',
                                  style: TextStyle(
                                      color: const Color.fromARGB(
                                          179, 22, 22, 22)),
                                ),
                              ),
                            ),
                          )),
                      SizedBox(height: 32),
                      Center(
                        child: _AnimatedContinueButton(
                          width: cardWidth,
                          label: "Add New Card",
                          onPressed: _showAddCardDialog,
                        ),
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
