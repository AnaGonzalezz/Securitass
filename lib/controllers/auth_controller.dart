import 'package:get/get.dart';

import '../helpers/storage_helper.dart';
import '../models/user_model.dart';

/// Controlador de autenticación y sesión de usuario.
class AuthController extends GetxController {
  final RxBool isLoading = false.obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    if (username.trim().isEmpty || password.trim().isEmpty) {
      return false;
    }

    isLoading.value = true;
    await Future<void>.delayed(const Duration(milliseconds: 500));

    currentUser.value = UserModel(
      id: '1',
      name: username.trim(),
      email: '${username.trim().toLowerCase()}@ejemplo.com',
      role: 'Administrador',
    );
    await StorageHelper.saveSession(userName: username.trim());

    isLoading.value = false;
    return true;
  }

  Future<void> logout() async {
    currentUser.value = null;
    await StorageHelper.clearSession();
  }
}
