import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'commons/network_utils.dart';
import 'commons/style.dart';
import 'constants/app_constants.dart';
import 'controllers/auth_controller.dart';
import 'controllers/navigation_controller.dart';
import 'controllers/trip_history_controller.dart';
import 'data/database_context.dart';
import 'screens/auth/login_screen.dart';
import 'screens/onboarding/bottom_nav.dart';
import 'screens/onboarding/splash_screen.dart';
import 'services/app_lifecycle_service.dart';

final GlobalKey<NavigatorState> globalNavigatorKey =
    GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicialización de servicios y capa de datos
  await DatabaseContext.instance.initialize();
  Get.put(AppLifecycleService());
  Get.put(AuthController());
  Get.put(NavigationController());
  Get.put(TripHistoryController());

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NetworkProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final lifecycleService = AppLifecycleService.instance;
    if (state == AppLifecycleState.resumed) {
      lifecycleService.onResumed();
    } else if (state == AppLifecycleState.paused) {
      lifecycleService.onPaused();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      navigatorKey: globalNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      initialRoute: AppConstants.routeSplash,
      getPages: [
        GetPage(
          name: AppConstants.routeSplash,
          page: () => const SplashScreen(),
        ),
        GetPage(
          name: AppConstants.routeAuth,
          page: () => const LoginScreen(),
        ),
        GetPage(
          name: AppConstants.routeHome,
          page: () => const BottomNavHome(initialIndex: 0),
        ),
      ],
    );
  }
}
