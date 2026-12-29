import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/auth/auth_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import 'auth_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = Get.find<AuthController>();
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      _auth.signIn(_email.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: AuthScaffold(
        title: 'Welcome back',
        subtitle: 'Sign in to book your next ride.',
        footerText: 'New to RideEase?',
        footerAction: 'Create account',
        onFooter: () => Get.toNamed(AppRoutes.signup),
        children: [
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
            hint: 'Your password',
            controller: _password,
            onSubmitted: (_) => _submit(),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter your password' : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Get.toNamed(AppRoutes.forgotPassword,
                  arguments: _email.text.trim()),
              child: Text('Forgot password?',
                  style: TextStyle(color: context.colors.sub)),
            ),
          ),
          const SizedBox(height: 6),
          Obx(() => PillButton(
              label: 'Sign in',
              loading: _auth.isLoading.value,
              onTap: _submit)),
          const SizedBox(height: 12),
          Obx(() => PillButton(
                label: 'Continue with Google',
                icon: Icons.g_mobiledata_rounded,
                color: context.colors.chip,
                textColor: context.colors.text,
                onTap: _auth.isLoading.value ? null : _auth.signInWithGoogle,
              )),
        ],
      ),
    );
  }
}
