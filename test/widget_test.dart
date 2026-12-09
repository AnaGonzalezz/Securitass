import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'package:flutter_skeleton/commons/network_utils.dart';
import 'package:flutter_skeleton/controllers/auth_controller.dart';
import 'package:flutter_skeleton/controllers/navigation_controller.dart';
import 'package:flutter_skeleton/main.dart';
import 'package:flutter_skeleton/services/app_lifecycle_service.dart';

void main() {
  testWidgets('App skeleton renders SplashScreen and navigates',
      (WidgetTester tester) async {
    Get.put(AppLifecycleService());
    Get.put(AuthController());
    Get.put(NavigationController());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => NetworkProvider()),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.text('Proyecto App'), findsOneWidget);

    // Avanzar el temporizador del SplashScreen para evitar timers pendientes.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
