import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/captain/captain_controller.dart';
import '../../app/modules/profile/profile_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../home/main_shell.dart';
import 'profile_sheets.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Get.find<ProfileController>();
    final c = context.colors;
    String orAdd(String value) => value.isEmpty ? 'Not added yet' : value;

    return Obx(() => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, kNavClearance),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Profile',
                      style:
                          TextStyle(fontSize: 27, fontWeight: FontWeight.w600)),
                ),
                RoundButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Settings',
                    onTap: showSettingsSheet),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              color: AppTheme.purple,
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Change photo',
                    child: GestureDetector(
                      onTap: p.isLoading.value ? null : showPhotoSheet,
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2)),
                            child: Avatar(
                                name: p.displayName,
                                photoUrl: p.photoUrl.value,
                                size: 68),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: IconCircle(
                                p.isLoading.value
                                    ? Icons.hourglass_top_rounded
                                    : Icons.photo_camera_rounded,
                                size: 26,
                                color: AppTheme.yellow,
                                iconColor: Colors.black),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w600)),
                        Text(p.email.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(
                            '${p.rides.length} ${p.rides.length == 1 ? 'ride' : 'rides'} completed',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader('Your details',
                      action: 'Edit', onAction: showEditProfileSheet),
                  ListRow(
                      icon: Icons.phone_outlined,
                      title: orAdd(p.phone.value),
                      subtitle: 'Phone',
                      onTap: showEditProfileSheet),
                  ListRow(
                      icon: Icons.location_city_rounded,
                      title: orAdd(p.city.value),
                      subtitle: 'City',
                      onTap: showEditProfileSheet),
                  ListRow(
                      icon: Icons.emergency_outlined,
                      title: orAdd(p.emergencyContact.value),
                      subtitle: 'Emergency contact',
                      onTap: showEmergencySheet),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
              child: Column(
                children: [
                  ListRow(
                      icon: Icons.drive_eta_rounded,
                      title: 'Drive with RideEase',
                      subtitle: Get.find<CaptainController>().isOnline.value
                          ? 'You are online'
                          : 'Go online and take ride requests',
                      trailing: Icon(Icons.chevron_right_rounded, color: c.sub),
                      onTap: () => Get.toNamed(AppRoutes.captain)),
                  ListRow(
                      icon: Icons.credit_card_rounded,
                      title: 'Cards',
                      trailing: Icon(Icons.chevron_right_rounded, color: c.sub),
                      onTap: () => Get.toNamed(AppRoutes.cardManagement)),
                  ListRow(
                      icon: Icons.confirmation_number_outlined,
                      title: 'Promo codes',
                      trailing: Icon(Icons.chevron_right_rounded, color: c.sub),
                      onTap: () => Get.toNamed(AppRoutes.promoCode)),
                  ListRow(
                      icon: Icons.tune_rounded,
                      title: 'Settings',
                      trailing: Icon(Icons.chevron_right_rounded, color: c.sub),
                      onTap: showSettingsSheet),
                  const ListRow(
                      icon: Icons.logout_rounded,
                      iconColor: AppTheme.danger,
                      title: 'Sign out',
                      onTap: confirmSignOut),
                ],
              ),
            ),
          ],
        ));
  }
}
