import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Servicio que emite el estado de conectividad en tiempo real.
/// Expone un [Stream] y el estado actual.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _controller =
      StreamController<bool>.broadcast();

  bool _tieneConexion = false;
  bool get tieneConexion => _tieneConexion;

  Stream<bool> get onConnectivityChanged => _controller.stream;

  ConnectivityService() {
    _init();
  }

  Future<void> _init() async {
    final results = await _connectivity.checkConnectivity();
    _tieneConexion = _estaConectado(results);

    _connectivity.onConnectivityChanged.listen((results) {
      final conectado = _estaConectado(results);
      if (conectado != _tieneConexion) {
        _tieneConexion = conectado;
        _controller.add(_tieneConexion);
      }
    });
  }

  bool _estaConectado(List<ConnectivityResult> results) =>
      results.isNotEmpty &&
      results.any((r) =>
          r != ConnectivityResult.none && r != ConnectivityResult.bluetooth);

  Future<bool> verificar() async {
    final results = await _connectivity.checkConnectivity();
    _tieneConexion = _estaConectado(results);
    return _tieneConexion;
  }

  void dispose() {
    _controller.close();
  }
}
