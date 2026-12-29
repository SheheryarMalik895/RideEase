import 'package:get/get.dart';
import '../../../domain/repository/auth_repository.dart';
import '../../../app/routes/app_routes.dart';

class ChangePasswordViewModel extends GetxController {
  final AuthRepository _authRepository;
  ChangePasswordViewModel(this._authRepository);

  final RxBool isLoading = false.obs;

  Future<void> changePassword(String newPassword) async {
    if (newPassword.isEmpty) {
      Get.snackbar('Change Password Failed', 'Password cannot be empty');
      return;
    }
    try {
      isLoading.value = true;
      await _authRepository.changePassword(newPassword);
      Get.snackbar('Password Changed', 'Please login again');
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      Get.snackbar('Change Password Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
