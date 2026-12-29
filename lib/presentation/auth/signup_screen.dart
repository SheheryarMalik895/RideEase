import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/modules/auth/auth_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import 'auth_scaffold.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _auth = Get.find<AuthController>();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      _auth.signUp(_name.text, _email.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: AuthScaffold(
        title: 'Create account',
        subtitle: 'It takes less than a minute.',
        footerText: 'Already have an account?',
        footerAction: 'Sign in',
        onFooter: () => Navigator.of(context).canPop()
            ? Navigator.of(context).pop()
            : Get.offAllNamed(AppRoutes.login),
        children: [
          LabeledField(
            label: 'Full name',
            hint: 'Your name',
            icon: Icons.person_outline_rounded,
            controller: _name,
            action: TextInputAction.next,
            capitalization: TextCapitalization.words,
            autofill: const [AutofillHints.name],
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Enter your name' : null,
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Email',
            hint: 'you@example.com',
            icon: Icons.mail_outline_rounded,
            controller: _email,
            keyboard: TextInputType.emailAddress,
            action: TextInputAction.next,
            autofill: const [AutofillHints.email],
            validator: validateEmail,
          ),
          const SizedBox(height: 16),
          PasswordField(
            label: 'Password',
            hint: 'At least 6 characters',
            controller: _password,
            action: TextInputAction.next,
            autofill: AutofillHints.newPassword,
            validator: (v) => (v ?? '').trim().length < 6
                ? 'Use at least 6 characters'
                : null,
          ),
          const SizedBox(height: 16),
          PasswordField(
            label: 'Confirm password',
            hint: 'Type it again',
            controller: _confirm,
            autofill: AutofillHints.newPassword,
            onSubmitted: (_) => _submit(),
            validator: (v) => (v ?? '').trim() != _password.text.trim()
                ? 'Passwords do not match'
                : null,
          ),
          const SizedBox(height: 22),
          Obx(() => PillButton(
              label: 'Create account',
              loading: _auth.isLoading.value,
              onTap: _submit)),
        ],
      ),
    );
  }
}
