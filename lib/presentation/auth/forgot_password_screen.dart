import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/auth/auth_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import 'auth_scaffold.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _auth = Get.find<AuthController>();
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(
      text: Get.arguments is String ? Get.arguments as String : '');
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final sent = await _auth.sendPasswordReset(_email.text);
    if (sent && mounted) setState(() => _sent = true);
  }

  void _toLogin() => Navigator.of(context).canPop()
      ? Navigator.of(context).pop()
      : Get.offAllNamed(AppRoutes.login);

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: AuthScaffold(
        title: _sent ? 'Check your email' : 'Forgot password?',
        subtitle: _sent
            ? 'The reset link is on its way.'
            : 'We will email you a link to set a new one.',
        footerText: 'Remember it now?',
        footerAction: 'Sign in',
        onFooter: _toLogin,
        children: _sent
            ? [
                const Center(
                  child: IconCircle(Icons.mark_email_read_rounded,
                      size: 72,
                      color: AppTheme.yellow,
                      iconColor: Colors.black),
                ),
                const SizedBox(height: 16),
                Text(
                  'If ${_email.text.trim()} has an account, the link arrives in a minute. Look in spam too.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14, height: 1.5, color: context.colors.sub),
                ),
                const SizedBox(height: 22),
                PillButton(label: 'Back to sign in', onTap: _toLogin),
                const SizedBox(height: 10),
                PillButton.quiet(context,
                    label: 'Send again',
                    onTap: () => setState(() => _sent = false)),
              ]
            : [
                LabeledField(
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: Icons.mail_outline_rounded,
                  controller: _email,
                  keyboard: TextInputType.emailAddress,
                  validator: validateEmail,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 22),
                Obx(() => PillButton(
                    label: 'Send reset link',
                    loading: _auth.isLoading.value,
                    onTap: _submit)),
              ],
      ),
    );
  }
}
