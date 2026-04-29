import 'package:shared_preferences/shared_preferences.dart';

const _keyDevicePin = 'device_pin';
const _keyDevicePassword = 'device_password';
const _defaultPin = '1234';

class SeguridadService {
  static const String tag = '🔐 SeguridadService';
  // Clave maestra interna (hardcodeada) para acciones críticas (p. ej. borrar ventas).
  // Formato: 4 números + 4 letras.
  static const String masterDeleteCode = '4821LUNA';

  Future<String> obtenerPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDevicePin) ?? _defaultPin;
  }

  Future<String?> obtenerPassword() async {
    final prefs = await SharedPreferences.getInstance();
    final p = prefs.getString(_keyDevicePassword);
    if (p == null) return null;
    final t = p.trim();
    return t.isEmpty ? null : t;
  }

  Future<bool> verificarPin(String pinIngresado) async {
    final pinCorrecto = await obtenerPin();
    final esValido = pinIngresado == pinCorrecto;
    return esValido;
  }

  /// Verifica una credencial: acepta el PIN o una contraseña (si está configurada).
  /// Nota: no puede validar la contraseña real del sistema Android; es una
  /// contraseña interna de la app.
  Future<bool> verificarCredencial(String input) async {
    final v = input.trim();
    if (v.isEmpty) return false;
    if (v.toUpperCase() == masterDeleteCode) return true;
    if (await verificarPin(v)) return true;
    final password = await obtenerPassword();
    if (password == null) return false;
    return v == password;
  }

  Future<bool> tienePinPersonalizado() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyDevicePin);
  }

  Future<void> guardarPin(String nuevoPin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDevicePin, nuevoPin);
  }

  Future<void> guardarPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDevicePassword, password.trim());
  }

  Future<void> resetearPassword() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDevicePassword);
  }

  Future<void> resetearPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDevicePin);
  }
}