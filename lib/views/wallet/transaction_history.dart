import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';

class TransactionHistoryScreen extends StatelessWidget {
  final List<Map<String, String>> transactions = [
    {
      'date': '2025-11-01',
      'amount': '₹500',
      'type': 'Credit',
      'status': 'Success'
    },
    {
      'date': '2025-10-28',
      'amount': '₹200',
      'type': 'Debit',
      'status': 'Success'
    },
    {
      'date': '2025-10-20',
      'amount': '₹100',
      'type': 'Credit',
      'status': 'Failed'
    },
    {
      'date': '2025-10-15',
      'amount': '₹300',
      'type': 'Debit',
      'status': 'Success'
    },
  ];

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
          title: const Text('Transaction History',
              style: TextStyle(color: Colors.white)),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth =
                constraints.maxWidth < 500 ? constraints.maxWidth * 0.90 : 450;
            return ListView.builder(
              padding: EdgeInsets.symmetric(
                  vertical: 30,
                  horizontal: (constraints.maxWidth - cardWidth) / 2),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final tx = transactions[index];
                return Container(
                  width: cardWidth.toDouble(),
                  margin: EdgeInsets.symmetric(vertical: 8),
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
                    title: Text('${tx['type']} - ${tx['amount']}',
                        style: TextStyle(color: Colors.white)),
                    subtitle: Text('${tx['date']} • Status: ${tx['status']}',
                        style: TextStyle(color: Colors.white70)),
                    trailing: Text(tx['type']!,
                        style: TextStyle(
                            color: tx['type'] == 'Credit'
                                ? Colors.greenAccent
                                : Colors.redAccent)),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
