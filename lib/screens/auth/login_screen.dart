import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../commons/style.dart';
import '../../constants/app_constants.dart';
import '../../constants/colors.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/extensions.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';

/// Pantalla de inicio de sesión con validación de formulario y estilo EVA.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final authController = Get.find<AuthController>();
    final success = await authController.login(
      username: _usernameController.text,
      password: _passwordController.text,
    );

    if (success) {
      Get.offAllNamed(AppConstants.routeHome);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credenciales inválidas. Intenta nuevamente.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: containerBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: secondaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.layers_rounded,
                      color: primaryColor,
                      size: 44,
                    ),
                  ),
                ),
                16.height,
                Text(
                  'Bienvenido',
                  textAlign: TextAlign.center,
                  style: AppTypography.headline2(),
                ),
                6.height,
                Text(
                  'Inicia sesión para continuar en ${AppConstants.appName}',
                  textAlign: TextAlign.center,
                  style: AppTypography.body(color: grey, size: 14),
                ),
                28.height,
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          controller: _usernameController,
                          label: 'Usuario',
                          hint: 'Ingresa tu usuario',
                          prefixIcon: Icons.person_outline_rounded,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'El usuario es requerido';
                            }
                            return null;
                          },
                        ),
                        16.height,
                        AppTextField(
                          controller: _passwordController,
                          label: 'Contraseña',
                          hint: 'Ingresa tu contraseña',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: grey,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'La contraseña es requerida';
                            }
                            return null;
                          },
                        ),
                        24.height,
                        Obx(() => AppButton(
                              text: 'Iniciar sesión',
                              loadingText: 'Ingresando...',
                              isLoading: authController.isLoading.value,
                              onTap: _handleLogin,
                            )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
