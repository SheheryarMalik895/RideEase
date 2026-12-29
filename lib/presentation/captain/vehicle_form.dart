import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/captain/captain_controller.dart';
import '../../app/modules/profile/profile_controller.dart';
import '../../core/data/catalog.dart';
import '../../core/widgets/app_widgets.dart';
import '../profile/profile_sheets.dart';

/// First step to become a captain, and later the place to change the vehicle.
class VehicleForm extends StatefulWidget {
  const VehicleForm({super.key});

  @override
  State<VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<VehicleForm> {
  final _captain = Get.find<CaptainController>();
  final _phone = Get.find<ProfileController>().phone;
  final _form = GlobalKey<FormState>();
  late final CaptainVehicle? _old = _captain.vehicle.value;
  late String _type = _old?.type ?? Catalog.rideTypes[1].name;
  late final _name = TextEditingController(text: _old?.name);
  late final _plate = TextEditingController(text: _old?.plate);
  late final _color = TextEditingController(text: _old?.color);

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    _color.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_phone.value.isEmpty) {
      toast('Add your phone number',
          'Riders call you and send Easypaisa or JazzCash to it.',
          error: true);
      showEditProfileSheet();
      return;
    }
    final saved = await _captain.saveVehicle(CaptainVehicle(
        type: _type, name: _name.text, plate: _plate.text, color: _color.text));
    // The first time, the captain screen swaps this form out by itself.
    if (saved && _old != null && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    String? needed(String? v, String what) =>
        (v ?? '').trim().length < 2 ? 'Enter $what' : null;

    return AppPage(
      title: _old == null ? 'Become a captain' : 'Your vehicle',
      subtitle: 'Riders see this when you accept a ride',
      footer: Obx(() => PillButton(
          label: _old == null ? 'Continue' : 'Save changes',
          loading: _captain.busy.value,
          onTap: _save)),
      children: [
        Form(
          key: _form,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Vehicle type',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                for (var i = 0; i < Catalog.rideTypes.length; i += 2) ...[
                  Row(
                    children: [
                      for (final t in Catalog.rideTypes.skip(i).take(2)) ...[
                        if (t != Catalog.rideTypes[i]) const SizedBox(width: 8),
                        Expanded(
                          child: ChoicePill(
                              label: t.name,
                              selected: t.name == _type,
                              onTap: () => setState(() => _type = t.name)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 40,
                  decoration: InputDecoration(
                      fillColor: context.colors.bg,
                      counterText: '',
                      labelText: 'Make and model',
                      hintText: 'Suzuki Alto'),
                  validator: (v) => needed(v, 'the make and model'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _plate,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 12,
                  decoration: InputDecoration(
                      fillColor: context.colors.bg,
                      counterText: '',
                      labelText: 'Number plate',
                      hintText: 'SLM-1234'),
                  validator: (v) => needed(v, 'the number plate'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _color,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 20,
                  decoration: InputDecoration(
                      fillColor: context.colors.bg,
                      counterText: '',
                      labelText: 'Colour',
                      hintText: 'White'),
                  validator: (v) => needed(v, 'the colour'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
