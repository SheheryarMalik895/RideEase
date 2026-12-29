import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_theme.dart';
import '../../app/modules/auth/auth_controller.dart';
import '../../app/modules/profile/profile_controller.dart';
import '../../app/theme_controller.dart';
import '../../core/widgets/app_widgets.dart';
import '../wallet/controllers/wallet_controller.dart';

void showSettingsSheet() {
  final theme = Get.find<ThemeController>();
  final wallet = Get.find<WalletController>();
  final auth = Get.find<AuthController>();
  final email = Get.find<ProfileController>().email;

  Widget label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      );

  showAppSheet<void>(
    title: 'Settings',
    builder: (context) => Obx(() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label('Appearance'),
            Row(
              children: [
                for (final (mode, name) in const [
                  (ThemeMode.system, 'System'),
                  (ThemeMode.light, 'Light'),
                  (ThemeMode.dark, 'Dark'),
                ]) ...[
                  if (mode != ThemeMode.system) const SizedBox(width: 8),
                  Expanded(
                    child: ChoicePill(
                        label: name,
                        selected: theme.mode.value == mode,
                        onTap: () => theme.setMode(mode)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            label('Show amounts in'),
            Row(
              children: [
                Expanded(
                  child: ChoicePill(
                      label: 'Rupees',
                      selected: !wallet.showUsd.value,
                      onTap: () => wallet.showUsd.value = false),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoicePill(
                      label: 'US dollars',
                      selected: wallet.showUsd.value,
                      onTap: () => wallet.showUsd.value = true),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ListRow(
              icon: Icons.lock_reset_rounded,
              title: 'Change password',
              subtitle: 'We email you a secure link',
              onTap: () async {
                Navigator.of(context).pop();
                if (await auth.sendPasswordReset(email.value)) {
                  toast('Link sent', 'Check ${email.value}.');
                }
              },
            ),
          ],
        )),
  );
}

void showEmergencySheet() {
  showAppSheet<void>(
      title: 'Emergency contact', builder: (_) => const _EmergencyForm());
}

void showEditProfileSheet() {
  showAppSheet<void>(title: 'Edit profile', builder: (_) => const _EditForm());
}

void showPhotoSheet() {
  final profile = Get.find<ProfileController>();
  if (kIsWeb) {
    profile.changePhoto(ImageSource.gallery);
    return;
  }
  showAppSheet<void>(
    title: 'Profile photo',
    builder: (context) {
      void pick(ImageSource source) {
        Navigator.of(context).pop();
        profile.changePhoto(source);
      }

      return Column(
        children: [
          ListRow(
              icon: Icons.photo_camera_outlined,
              title: 'Take a photo',
              onTap: () => pick(ImageSource.camera)),
          ListRow(
              icon: Icons.photo_library_outlined,
              title: 'Choose from gallery',
              onTap: () => pick(ImageSource.gallery)),
        ],
      );
    },
  );
}

Future<void> confirmSignOut() async {
  final sure = await confirmSheet(
      title: 'Sign out?',
      message: 'You will need your password to sign in again.',
      confirmLabel: 'Sign out');
  if (sure) Get.find<AuthController>().signOut();
}

String? _phoneError(String? value, {bool required = false}) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return required ? 'Enter a phone number' : null;
  return RegExp(r'^\+?[0-9][0-9 \-]{8,16}$').hasMatch(v)
      ? null
      : 'This number does not look right';
}

class _EmergencyForm extends StatefulWidget {
  const _EmergencyForm();

  @override
  State<_EmergencyForm> createState() => _EmergencyFormState();
}

class _EmergencyFormState extends State<_EmergencyForm> {
  final _profile = Get.find<ProfileController>();
  final _form = GlobalKey<FormState>();
  late final _number =
      TextEditingController(text: _profile.emergencyContact.value);

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (await _profile.saveEmergencyContact(_number.text) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Shown under Safety during a trip so you can reach them fast.',
              style: TextStyle(fontSize: 13.5, color: context.colors.sub)),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Phone number',
            hint: '+92 300 0000000',
            icon: Icons.phone_outlined,
            controller: _number,
            keyboard: TextInputType.phone,
            validator: (v) => _phoneError(v, required: true),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 20),
          Obx(() => PillButton(
              label: 'Save contact',
              loading: _profile.isLoading.value,
              onTap: _save)),
        ],
      ),
    );
  }
}

class _EditForm extends StatefulWidget {
  const _EditForm();

  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  final _profile = Get.find<ProfileController>();
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _profile.name.value);
  late final _phone = TextEditingController(text: _profile.phone.value);
  late final _city = TextEditingController(text: _profile.city.value);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final saved = await _profile.saveProfile(
        name: _name.text, phone: _phone.text, city: _city.text);
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: 'Full name',
            icon: Icons.person_outline_rounded,
            controller: _name,
            capitalization: TextCapitalization.words,
            action: TextInputAction.next,
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Enter your name' : null,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Phone number',
            hint: '+92 300 0000000',
            icon: Icons.phone_outlined,
            controller: _phone,
            keyboard: TextInputType.phone,
            action: TextInputAction.next,
            validator: _phoneError,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'City',
            hint: 'Sahiwal',
            icon: Icons.location_city_rounded,
            controller: _city,
            capitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 20),
          Obx(() => PillButton(
              label: 'Save profile',
              loading: _profile.isLoading.value,
              onTap: _save)),
        ],
      ),
    );
  }
}
