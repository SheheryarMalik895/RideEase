import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/brand_logo.dart';

/// Shared frame of the login, sign-up and password pages.
class AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final String footerText;
  final String footerAction;
  final VoidCallback onFooter;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.footerText,
    required this.footerAction,
    required this.onFooter,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                Row(
                  children: [
                    if (Navigator.of(context).canPop()) ...[
                      RoundButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).pop()),
                      const SizedBox(width: 14),
                    ],
                    const Flexible(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: BrandLogo(withName: true)),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                Text(title,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 14, color: c.sub)),
                const SizedBox(height: 24),
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(footerText,
                        style: TextStyle(fontSize: 13.5, color: c.sub)),
                    TextButton(
                      onPressed: onFooter,
                      child: Text(footerAction,
                          style: TextStyle(
                              color: c.text, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Enter your email';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : 'This email does not look right';
}

class PasswordField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?) validator;
  final TextInputAction action;
  final ValueChanged<String>? onSubmitted;
  final String autofill;

  const PasswordField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.validator,
    this.action = TextInputAction.done,
    this.onSubmitted,
    this.autofill = AutofillHints.password,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: widget.label,
      hint: widget.hint,
      controller: widget.controller,
      validator: widget.validator,
      icon: Icons.lock_outline_rounded,
      obscure: _hidden,
      action: widget.action,
      onSubmitted: widget.onSubmitted,
      autofill: [widget.autofill],
      suffix: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        icon: Icon(
            _hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            size: 20),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    );
  }
}
