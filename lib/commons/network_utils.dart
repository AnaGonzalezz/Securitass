import 'package:flutter/foundation.dart';

/// Provider encargado de exponer el estado de conectividad a la UI.
class NetworkProvider extends ChangeNotifier {
  bool _isConnected = true;
  bool _isCheckingConnection = false;

  bool get isConnected => _isConnected;
  bool get isCheckingConnection => _isCheckingConnection;

  /// Simula o ejecuta una verificación manual de conectividad.
  Future<void> forceConnectivityCheck() async {
    _isCheckingConnection = true;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 300));

    _isConnected = true;
    _isCheckingConnection = false;
    notifyListeners();
  }

  void setConnected(bool value) {
    if (_isConnected == value) return;
    _isConnected = value;
    notifyListeners();
  }
}
