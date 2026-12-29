import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/widgets/gradient_background.dart';

class AddPaymentMethodScreen extends StatelessWidget {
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
          title: const Text('Add New Payment Method',
              style: TextStyle(color: Colors.white)),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PaymentOption(
                icon: Icons.credit_card,
                label: 'Add Credit / Debit Card',
                onTap: () => Get.to(() => _AddCardForm()),
              ),
              const SizedBox(height: 16),
              _PaymentOption(
                icon: Icons.account_balance_wallet,
                label: 'Add UPI / Wallet',
                onTap: () =>
                    Get.to(() => _DummyScreen(title: 'Add UPI / Wallet')),
              ),
              const SizedBox(height: 16),
              _PaymentOption(
                icon: Icons.payment,
                label: 'Add Paypal',
                onTap: () => Get.to(() => _DummyScreen(title: 'Add Paypal')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PaymentOption(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withValues(alpha: 0.1 * 255),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(icon, color: Colors.white),
        title: Text(label, style: TextStyle(color: Colors.white)),
        onTap: onTap,
      ),
    );
  }
}

class _DummyScreen extends StatelessWidget {
  final String title;
  const _DummyScreen({required this.title});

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
          title: Text(title, style: TextStyle(color: Colors.white)),
        ),
        body: Center(
          child: Text('Coming Soon...',
              style: TextStyle(color: Colors.white, fontSize: 24)),
        ),
      ),
    );
  }
}

class _AddCardForm extends StatefulWidget {
  @override
  State<_AddCardForm> createState() => _AddCardFormState();
}

class _AddCardFormState extends State<_AddCardForm> {
  final _formKey = GlobalKey<FormState>();
  String cardNumber = '';
  String expiryDate = '';
  String cvv = '';
  String cardholderName = '';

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
          title: const Text('Add Credit / Debit Card',
              style: TextStyle(color: Colors.white)),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                TextFormField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Card Number',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white54)),
                  ),
                  keyboardType: TextInputType.number,
                  onSaved: (val) => cardNumber = val ?? '',
                  validator: (val) => val != null && val.length >= 16
                      ? null
                      : 'Enter valid card number',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Expiry Date',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white54)),
                  ),
                  keyboardType: TextInputType.datetime,
                  onSaved: (val) => expiryDate = val ?? '',
                  validator: (val) => val != null && val.isNotEmpty
                      ? null
                      : 'Enter expiry date',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'CVV',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white54)),
                  ),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  onSaved: (val) => cvv = val ?? '',
                  validator: (val) =>
                      val != null && val.length == 3 ? null : 'Enter valid CVV',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Cardholder Name',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white54)),
                  ),
                  onSaved: (val) => cardholderName = val ?? '',
                  validator: (val) => val != null && val.isNotEmpty
                      ? null
                      : 'Enter cardholder name',
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.deepPurple,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      _formKey.currentState?.save();
                      Get.back();
                    }
                  },
                  child: const Text('Save Method'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
