import 'package:get/get.dart';
import '../../../domain/repository/auth_repository.dart';
import '../../../app/routes/app_routes.dart';

class SignupViewModel extends GetxController {
  final AuthRepository _authRepository;
  SignupViewModel(this._authRepository);

  final RxBool isLoading = false.obs;

  Future<void> register(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      Get.snackbar('Register Failed', 'Email and password cannot be empty');
      return;
    }
    try {
      isLoading.value = true;
      final credential = await _authRepository.register(email, password);
      if (credential.user != null) {
        await _authRepository.verifyEmail();
        Get.offAllNamed(AppRoutes.login);
      }
    } catch (e) {
      Get.snackbar('Register Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
