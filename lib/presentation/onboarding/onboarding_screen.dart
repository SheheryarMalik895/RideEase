import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme_controller.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/card_stack.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  static const _titles = [
    'Your ride, one tap away',
    'Know the fare first',
    'Follow every turn',
  ];
  static const _texts = [
    'Pick a destination and get a captain near you.',
    'See the full price before you book. Pay by cash, wallet or mobile account.',
    'Watch your trip on the map and keep an emergency contact close.',
  ];

  void _finish() {
    Get.find<ThemeController>().finishOnboarding();
    Get.offAllNamed(AppRoutes.login);
  }

  void _next() {
    if (_index == _titles.length - 1) return _finish();
    _pages.nextPage(
        duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _titles.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: BrandLogo(withName: true)),
                        ),
                      ),
                      if (!last)
                        TextButton(
                          onPressed: _finish,
                          child: Text('Skip',
                              style: TextStyle(color: context.colors.sub)),
                        ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: _titles.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (_, i) => Center(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              _Art(i),
                              const SizedBox(height: 40),
                              Text(_titles[i],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 26,
                                      height: 1.25,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 10),
                              Text(_texts[i],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 14.5,
                                      height: 1.5,
                                      color: context.colors.sub)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _titles.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? AppTheme.purple
                                : context.colors.sub.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: PillButton(
                        label: last ? 'Get started' : 'Next', onTap: _next),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small previews of the real interface instead of stock artwork.
class _Art extends StatelessWidget {
  final int page;

  const _Art(this.page);

  @override
  Widget build(BuildContext context) {
    switch (page) {
      case 0:
        return IgnorePointer(
          child: CardStack(
            backLeading: const Icon(Icons.location_on_rounded,
                color: Colors.black, size: 20),
            backText: 'Sadar Bazar',
            actionLabel: 'Ride',
            actionIcon: Icons.north_east_rounded,
            onAction: () {},
            front: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Going to', style: TextStyle(fontSize: 13)),
                Text('High Street',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
                SizedBox(height: 18),
                Icon(Icons.directions_car_filled_rounded,
                    color: Colors.white, size: 40),
              ],
            ),
          ),
        );
      case 1:
        return const AppCard(
          child: Column(
            children: [
              ListRow(
                  icon: Icons.two_wheeler_rounded,
                  title: 'Moto',
                  subtitle: '1 seat',
                  value: 'Rs. 130'),
              ListRow(
                  icon: Icons.local_taxi_rounded,
                  title: 'Mini',
                  subtitle: '4 seats',
                  value: 'Rs. 230'),
              ListRow(
                  icon: Icons.directions_car_filled_rounded,
                  title: 'Comfort',
                  subtitle: '4 seats',
                  value: 'Rs. 310'),
            ],
          ),
        );
      default:
        return AppCard(
          child: Column(
            children: [
              const ListRow(
                  icon: Icons.my_location_rounded,
                  title: 'Farid Town',
                  subtitle: 'Pickup'),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                      value: 0.6,
                      minHeight: 10,
                      backgroundColor: context.colors.chip),
                ),
              ),
              const ListRow(
                  icon: Icons.flag_rounded,
                  title: 'Railway Station',
                  subtitle: 'Arriving in 6 min',
                  iconColor: AppTheme.purple),
            ],
          ),
        );
    }
  }
}
