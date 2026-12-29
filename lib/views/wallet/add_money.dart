import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';

class AddMoneyScreen extends StatefulWidget {
  @override
  State<AddMoneyScreen> createState() => _AddMoneyScreenState();
}

class _AddMoneyScreenState extends State<AddMoneyScreen> {
  final TextEditingController _amountController = TextEditingController();
  String selectedMethod = 'Credit Card';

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
          title: const Text('Add Money', style: TextStyle(color: Colors.white)),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Enter Amount', style: TextStyle(color: Colors.white70)),
              SizedBox(height: 8),
              TextField(
                controller: _amountController,
                style: TextStyle(color: Colors.white),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'Amount',
                  hintStyle: TextStyle(color: Colors.white38),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white54)),
                ),
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _QuickAmountButton(
                      amount: '100',
                      onTap: () => _amountController.text = '100'),
                  _QuickAmountButton(
                      amount: '200',
                      onTap: () => _amountController.text = '200'),
                  _QuickAmountButton(
                      amount: '500',
                      onTap: () => _amountController.text = '500'),
                ],
              ),
              SizedBox(height: 24),
              Text('Select Payment Method',
                  style: TextStyle(color: Colors.white70)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedMethod,
                dropdownColor: Colors.deepPurple,
                decoration: InputDecoration(
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white54)),
                ),
                style: TextStyle(color: Colors.white),
                items: ['Credit Card', 'UPI', 'Wallet']
                    .map((method) => DropdownMenuItem(
                          value: method,
                          child: Text(method,
                              style: TextStyle(color: Colors.white)),
                        ))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    selectedMethod = val ?? 'Credit Card';
                  });
                },
              ),
              SizedBox(height: 32),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.deepPurple,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {},
                child: const Text('Add Money Now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAmountButton extends StatelessWidget {
  final String amount;
  final VoidCallback onTap;
  const _QuickAmountButton({required this.amount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.2 * 255),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      child: Text('₹$amount'),
    );
  }
}
