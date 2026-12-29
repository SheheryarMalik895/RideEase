import 'package:get/get.dart';
import '../../../domain/repository/auth_repository.dart';

class ResetPasswordViewModel extends GetxController {
  final AuthRepository _authRepository;
  ResetPasswordViewModel(this._authRepository);

  final RxBool isLoading = false.obs;

  Future<void> sendResetEmail(String email) async {
    if (email.isEmpty) {
      Get.snackbar('Reset Failed', 'Email cannot be empty');
      return;
    }
    try {
      isLoading.value = true;
      await _authRepository.resetPassword(email);
      Get.snackbar(
          'Reset Email Sent', 'Check your inbox for reset instructions');
    } catch (e) {
      Get.snackbar('Reset Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
