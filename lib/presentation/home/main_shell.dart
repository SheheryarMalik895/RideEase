import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/location_controller.dart';
import '../activity/activity_tab.dart';
import '../profile/profile_screen.dart';
import '../wallet/wallet_home.dart';
import 'controllers/home_controller.dart';
import 'home_tab.dart';

/// Four tabs under the floating pill navigation.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  @override
  void initState() {
    super.initState();
    // Asks for location once the rider is in, so the pickup is already right.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => Get.find<LocationController>().start());
  }

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.account_balance_wallet_outlined, 'Wallet'),
    (Icons.bar_chart_rounded, 'Activity'),
    (Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final home = Get.find<HomeController>();
    return Obx(() {
      final index = home.tab.value;
      return PopScope(
        canPop: index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) home.tab.value = 0;
        },
        child: Scaffold(
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: IndexedStack(
                  index: index,
                  children: const [
                    HomeTab(),
                    WalletTab(),
                    ActivityTab(),
                    ProfileTab(),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(color: const Color(0xFF2A2A2A)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 18,
                          offset: Offset(0, 6)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        _NavItem(
                          icon: _items[i].$1,
                          label: _items[i].$2,
                          selected: i == index,
                          onTap: () => home.tab.value = i,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 48,
            constraints: const BoxConstraints(minWidth: 48),
            padding: EdgeInsets.symmetric(horizontal: selected ? 18 : 0),
            decoration: BoxDecoration(
              color: selected ? Colors.white : const Color(0xFF262626),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: selected ? 20 : 48,
                  child: Icon(icon,
                      size: 20, color: selected ? Colors.black : Colors.white),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Text(label,
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.2),
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Space at the end of a tab so the floating bar never covers content.
const double kNavClearance = 110;
