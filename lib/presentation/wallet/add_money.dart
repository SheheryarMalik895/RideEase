import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../core/data/catalog.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import 'controllers/wallet_controller.dart';

class AddMoneyScreen extends StatefulWidget {
  const AddMoneyScreen({super.key});

  @override
  State<AddMoneyScreen> createState() => _AddMoneyScreenState();
}

class _AddMoneyScreenState extends State<AddMoneyScreen> {
  static const _quick = [500, 1000, 2500, 5000];
  static const _min = 100, _max = 50000;

  final _wallet = Get.find<WalletController>();
  final _amount = TextEditingController(text: '1000');
  String _method = Catalog.topUpMethods.first;

  int get _value => int.tryParse(_amount.text) ?? 0;
  bool get _valid => _value >= _min && _value <= _max;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final done = await _wallet.topUp(_value.toDouble(), _method);
    if (done && mounted) goBack(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPage(
      title: 'Top up wallet',
      footer: Obx(() => PillButton(
            label: _valid ? 'Add ${Money.pkr(_value)}' : 'Enter an amount',
            loading: _wallet.isLoading.value,
            onTap: _valid ? _submit : null,
          )),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Amount in rupees',
                  style: TextStyle(fontSize: 13, color: c.sub)),
              TextField(
                controller: _amount,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style:
                    const TextStyle(fontSize: 36, fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  filled: false,
                  hintText: '0',
                  contentPadding: EdgeInsets.symmetric(vertical: 6),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
              Text('Between ${Money.pkr(_min)} and ${Money.pkr(_max)}',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: _valid || _amount.text.isEmpty
                          ? c.sub
                          : AppTheme.danger)),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final a in _quick) ...[
                    if (a != _quick.first) const SizedBox(width: 8),
                    Expanded(
                      child: ChoicePill(
                          label: '$a',
                          selected: _value == a,
                          onTap: () => setState(() => _amount.text = '$a')),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader('Top up from'),
              const SizedBox(height: 4),
              for (final m in Catalog.topUpMethods)
                ListRow(
                  icon: Icons.account_balance_outlined,
                  title: m,
                  onTap: () => setState(() => _method = m),
                  trailing: Icon(
                    m == _method
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: m == _method ? AppTheme.purple : c.sub,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Test mode: no payment provider is connected yet, so no real money is charged.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: c.sub),
        ),
      ],
    );
  }
}
