import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/repositories/auth_repository_impl.dart';
import '../../../domain/repository/auth_repository.dart';
import 'reset_password_viewmodel.dart';

class ResetPasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<FirebaseAuth>(() => FirebaseAuth.instance);
    Get.lazyPut<FirebaseAuthService>(() => FirebaseAuthService(Get.find()));
    Get.lazyPut<AuthRepository>(() => AuthRepositoryImpl(Get.find()));
    Get.lazyPut<ResetPasswordViewModel>(
        () => ResetPasswordViewModel(Get.find()));
  }
}
