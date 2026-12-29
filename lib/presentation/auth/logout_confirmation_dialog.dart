import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../auth/controllers/auth_controller.dart';

class LogoutConfirmationDialog extends StatelessWidget {
  LogoutConfirmationDialog({super.key});

  final AuthController authController = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A1A1A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Logout",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      content: const Text("Are you sure you want to logout?",
          style: TextStyle(color: Colors.white70)),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
        ),
        TextButton(
          onPressed: () async {
            Get.back();
            await authController.logout();
          },
          child:
              const Text("Logout", style: TextStyle(color: Color(0xFFAFFF00))),
        ),
      ],
    );
  }
}
