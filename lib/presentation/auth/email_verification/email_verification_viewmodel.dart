import 'package:get/get.dart';
import '../../../domain/repository/auth_repository.dart';
import '../../../app/routes/app_routes.dart';

class EmailVerificationViewModel extends GetxController {
  final AuthRepository _authRepository;
  EmailVerificationViewModel(this._authRepository);

  final RxBool isLoading = false.obs;

  Future<void> resendEmailVerification() async {
    try {
      isLoading.value = true;
      await _authRepository.verifyEmail();
      Get.snackbar('Verification Email Sent', 'Check your inbox');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try {
      isLoading.value = true;
      await _authRepository.logout();
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      Get.snackbar('Logout Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
