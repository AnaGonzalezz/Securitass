import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Servicio global encargado de coordinar eventos de ciclo de vida y sincronización.
class AppLifecycleService extends GetxService {
  static AppLifecycleService get instance => Get.find<AppLifecycleService>();

  final RxBool isAppActive = true.obs;

  void onResumed() {
    isAppActive.value = true;
    debugPrint('App resumed');
  }

  void onPaused() {
    isAppActive.value = false;
    debugPrint('App paused');
  }
}
