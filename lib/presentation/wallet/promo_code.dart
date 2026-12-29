import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import 'controllers/wallet_controller.dart';

class PromoCodeScreen extends StatefulWidget {
  const PromoCodeScreen({super.key});

  @override
  State<PromoCodeScreen> createState() => _PromoCodeScreenState();
}

class _PromoCodeScreenState extends State<PromoCodeScreen> {
  final _wallet = Get.find<WalletController>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _redeem(String code) async {
    FocusScope.of(context).unfocus();
    if (await _wallet.redeem(code) && mounted) _code.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Promo codes',
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabeledField(
                label: 'Have a code?',
                hint: 'Type it here',
                icon: Icons.confirmation_number_outlined,
                controller: _code,
                capitalization: TextCapitalization.characters,
                onSubmitted: _redeem,
              ),
              const SizedBox(height: 14),
              Obx(() => PillButton(
                  label: 'Redeem',
                  loading: _wallet.isLoading.value,
                  onTap: () => _redeem(_code.text))),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeader('Available for you'),
        const SizedBox(height: 10),
        Obx(() {
          _wallet.transactions.length; // rebuild after a code is used
          return Column(
            children: [
              for (final offer in WalletController.offers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _OfferCard(
                    offer: offer,
                    used: _wallet.isRedeemed(offer.code),
                    onTap: () => _redeem(offer.code),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  final PromoOffer offer;
  final bool used;
  final VoidCallback onTap;

  const _OfferCard(
      {required this.offer, required this.used, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = used ? context.colors.sub : Colors.black;
    return AppCard(
      color: used ? context.colors.card : AppTheme.yellow,
      onTap: used ? null : onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Money.pkr(offer.amount),
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w600, color: fg)),
                Text(offer.description,
                    style: TextStyle(fontSize: 13, color: fg)),
                const SizedBox(height: 6),
                Text(offer.code,
                    style: TextStyle(
                        fontSize: 13,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                        color: fg)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: ShapeDecoration(
                color: used ? context.colors.chip : Colors.black,
                shape: const StadiumBorder()),
            child: Text(used ? 'Used' : 'Redeem',
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: used ? context.colors.sub : Colors.white)),
          ),
        ],
      ),
    );
  }
}
