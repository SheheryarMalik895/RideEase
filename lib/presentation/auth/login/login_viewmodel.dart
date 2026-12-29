import 'package:get/get.dart';
import '../../../domain/entities/app_user.dart';
import '../../../domain/repository/auth_repository.dart';
import '../../../app/routes/app_routes.dart';

class LoginViewModel extends GetxController {
  final AuthRepository _authRepository;
  LoginViewModel(this._authRepository);

  final RxBool isLoading = false.obs;
  final Rxn<AppUser> currentUser = Rxn<AppUser>();

  @override
  void onInit() {
    currentUser.bindStream(_authRepository.authStateChanges);
    super.onInit();
  }

  Future<void> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      Get.snackbar('Login Failed', 'Email and password cannot be empty');
      return;
    }
    try {
      isLoading.value = true;
      final credential = await _authRepository.login(email, password);
      if (credential.user != null) {
        if (credential.user!.emailVerified) {
          Get.offAllNamed(AppRoutes.home);
        } else {
          Get.offAllNamed(AppRoutes.login);
        }
      }
    } catch (e) {
      Get.snackbar('Login Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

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
