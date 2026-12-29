import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import 'controllers/card_controller.dart';

class CardManagementScreen extends StatelessWidget {
  const CardManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CardController>();
    return Obx(() {
      final cards = controller.cards.toList();
      return AppPage(
        title: 'Your cards',
        footer: PillButton(
          label: 'Add card',
          icon: Icons.add_rounded,
          loading: controller.isLoading.value,
          onTap: () => showAppSheet<void>(
              title: 'Add card', builder: (_) => const _AddCardForm()),
        ),
        children: [
          if (cards.isEmpty)
            const AppCard(
              child: EmptyState(
                  icon: Icons.credit_card_rounded,
                  title: 'No cards saved',
                  message: 'Only the last four digits are ever stored.'),
            ),
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _BankCard(card, controller: controller),
            ),
        ],
      );
    });
  }
}

class _BankCard extends StatelessWidget {
  final CardModel card;
  final CardController controller;

  const _BankCard(this.card, {required this.controller});

  @override
  Widget build(BuildContext context) {
    final bg = card.isPrimary ? AppTheme.purple : AppTheme.yellow;
    final fg = card.isPrimary ? Colors.white : Colors.black;
    TextStyle style(double size, [FontWeight w = FontWeight.w400]) =>
        TextStyle(fontSize: size, color: fg, fontWeight: w);

    return AppCard(
      color: bg,
      padding: const EdgeInsets.fromLTRB(20, 12, 10, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    card.isPrimary ? '${card.type}  •  Primary' : card.type,
                    style: style(15, FontWeight.w600)),
              ),
              PopupMenuButton<String>(
                tooltip: 'Card options',
                icon: Icon(Icons.more_horiz_rounded, color: fg),
                color: context.colors.card,
                onSelected: (value) async {
                  if (value == 'primary') {
                    controller.setPrimary(card);
                  } else if (await confirmSheet(
                      title: 'Remove this card?',
                      message: '${card.type} ending in ${card.lastFour}',
                      confirmLabel: 'Remove card')) {
                    controller.deleteCard(card);
                  }
                },
                itemBuilder: (_) => [
                  if (!card.isPrimary)
                    const PopupMenuItem(
                        value: 'primary', child: Text('Make primary')),
                  const PopupMenuItem(value: 'delete', child: Text('Remove')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(card.number,
                style: style(20, FontWeight.w500).copyWith(letterSpacing: 1.5)),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Name', style: style(11)),
                    Text(card.holder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style(14)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Exp. date', style: style(11)),
                  Text(card.expiry, style: style(14)),
                ],
              ),
              const SizedBox(width: 10),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddCardForm extends StatefulWidget {
  const _AddCardForm();

  @override
  State<_AddCardForm> createState() => _AddCardFormState();
}

class _AddCardFormState extends State<_AddCardForm> {
  final _controller = Get.find<CardController>();
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _holder = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _holder.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final added = await _controller.addCard(
        number: _number.text, holder: _holder.text, expiry: _expiry.text);
    if (added && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field('Card number', '1234 5678 9012 3456', _number,
              CardController.validateNumber,
              digits: true, formatter: _GroupFormatter(4, ' ', 19)),
          const SizedBox(height: 14),
          _field('Expiry date', 'MM/YY', _expiry, CardController.validateExpiry,
              digits: true, formatter: _GroupFormatter(2, '/', 4)),
          const SizedBox(height: 14),
          _field('Name on card', 'As printed on the card', _holder,
              (v) => (v ?? '').trim().length < 2 ? 'Enter the name' : null),
          const SizedBox(height: 12),
          Text('We save the last four digits only, never the full number.',
              style: TextStyle(fontSize: 12.5, color: context.colors.sub)),
          const SizedBox(height: 18),
          Obx(() => PillButton(
              label: 'Save card',
              loading: _controller.isLoading.value,
              onTap: _submit)),
        ],
      ),
    );
  }

  Widget _field(String label, String hint, TextEditingController controller,
      String? Function(String?) validator,
      {bool digits = false, TextInputFormatter? formatter}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: digits ? TextInputType.number : TextInputType.name,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [if (formatter != null) formatter],
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

/// Keeps digits only and puts a separator after every [group] of them.
class _GroupFormatter extends TextInputFormatter {
  final int group;
  final String separator;
  final int maxDigits;

  _GroupFormatter(this.group, this.separator, this.maxDigits);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % group == 0) out.write(separator);
      out.write(digits[i]);
    }
    return TextEditingValue(
        text: '$out', selection: TextSelection.collapsed(offset: out.length));
  }
}
