import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../viewmodels/email_verification_viewmodel.dart';

class EmailVerificationView extends StatelessWidget {
  EmailVerificationView({super.key});

  final EmailVerificationViewModel viewModel =
      Get.find<EmailVerificationViewModel>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E0E0E),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(26.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFAFFF00),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "RE",
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "RideEase",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              const Text(
                "Check your email",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "We've sent you a verification link.\n"
                "Verify your email to continue.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 40),
              Obx(
                () => ElevatedButton(
                  onPressed: viewModel.isLoading.value
                      ? null
                      : () {
                          viewModel.resendEmailVerification();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFAFFF00),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: viewModel.isLoading.value
                      ? const CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2)
                      : const Text(
                          "Resend Verification Email",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () {
                  viewModel.logout();
                },
                child: const Text(
                  "Logout",
                  style: TextStyle(
                    color: Color(0xFFAFFF00),
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
