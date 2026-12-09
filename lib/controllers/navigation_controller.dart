import 'package:get/get.dart';

/// Controlador encargado de la navegación principal (BottomNavigationBar).
class NavigationController extends GetxController {
  final RxInt selectedIndex = 0.obs;

  void changeTab(int index) {
    selectedIndex.value = index;
  }
}
