import 'dart:convert';
import 'dart:developer';

import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/receipt_config.dart';

/// Servicio para gestionar la impresora térmica y configuración de recibos.
class ImpresoraService {
  static const _keyReceiptConfig = 'receipt_config';
  static const _keyPrinterAddress = 'printer_address';
  static const _keyPrinterName = 'printer_name';
  static const _keyConnectionType = 'printer_connection_type';

  final FlutterThermalPrinter _printer = FlutterThermalPrinter.instance;

  FlutterThermalPrinter get instance => _printer;

  /// Stream de impresoras detectadas (BLE/USB).
  Stream<List<Printer>> get devicesStream => _printer.devicesStream;

  /// Inicia el escaneo de impresoras.
  Future<void> startScan() async {
    log('ImpresoraService.startScan() - iniciando scan');
    // En algunos dispositivos, si Bluetooth está apagado, el escaneo falla.
    // Intentamos encenderlo de forma segura antes de buscar.
    try {
      log('ImpresoraService.startScan() - intentando encender Bluetooth');
      await _printer.turnOnBluetooth();
      log('ImpresoraService.startScan() - Bluetooth encendido/asegurado');
    } catch (_) {
      // Si falla (permisos/botón del sistema), igual intentamos escanear.
      log('ImpresoraService.startScan() - fallo al encender Bluetooth (continuando)', level: 900);
    }

    await _printer.getPrinters(
      refreshDuration: const Duration(seconds: 3),
      connectionTypes: [ConnectionType.BLE, ConnectionType.USB],
    );
    log('ImpresoraService.startScan() - getPrinters llamado (escuchando devicesStream)');
  }

  /// Detiene el escaneo.
  Future<void> stopScan() async {
    log('ImpresoraService.stopScan() - deteniendo scan');
    await _printer.stopScan();
  }

  /// Conecta a una impresora.
  Future<bool> connect(Printer printer) async {
    log(
      'ImpresoraService.connect() - intentando conectar: '
      'name=${printer.name}, address=${printer.address}, type=${printer.connectionType?.name}',
    );
    final ok = await _printer.connect(printer);
    log('ImpresoraService.connect() - resultado: $ok');
    return ok;
  }

  /// Desconecta de una impresora.
  Future<void> disconnect(Printer printer) async {
    log(
      'ImpresoraService.disconnect() - desconectando: '
      'name=${printer.name}, address=${printer.address}, type=${printer.connectionType?.name}',
    );
    await _printer.disconnect(printer);
    log('ImpresoraService.disconnect() - desconectado');
  }

  /// Obtiene la configuración del recibo guardada.
  Future<ReceiptConfig> getReceiptConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_keyReceiptConfig);
    if (json == null) return const ReceiptConfig();
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      log('ImpresoraService.getReceiptConfig() - config cargada');
      return ReceiptConfig.fromJson(map);
    } catch (e) {
      log('ImpresoraService.getReceiptConfig() - error: $e', level: 1000);
      return const ReceiptConfig();
    }
  }

  /// Guarda la configuración del recibo.
  Future<void> saveReceiptConfig(ReceiptConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    log(
      'ImpresoraService.saveReceiptConfig() - guardando: '
      'paper=${config.paperSize.name}, font=${config.fontSize}, '
      'nombre=${config.nombreNegocio}, numInicial=${config.numeroInicialVenta}',
    );
    await prefs.setString(_keyReceiptConfig, jsonEncode(config.toJson()));
  }

  /// Obtiene la impresora guardada (si existe).
  Future<Printer?> getSavedPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    final address = prefs.getString(_keyPrinterAddress);
    final name = prefs.getString(_keyPrinterName);
    final typeStr = prefs.getString(_keyConnectionType);
    if (address == null || name == null) return null;
    ConnectionType? type;
    if (typeStr != null) {
      type = switch (typeStr.toUpperCase()) {
        'BLE' => ConnectionType.BLE,
        'USB' => ConnectionType.USB,
        'NETWORK' => ConnectionType.NETWORK,
        _ => null,
      };
    }
    log(
      'ImpresoraService.getSavedPrinter() - cargada: '
      'name=$name, address=$address, type=${type?.name}',
    );
    return Printer(
      address: address,
      name: name,
      connectionType: type ?? ConnectionType.BLE,
    );
  }

  /// Guarda la impresora seleccionada.
  Future<void> savePrinter(Printer printer) async {
    final prefs = await SharedPreferences.getInstance();
    log(
      'ImpresoraService.savePrinter() - guardando: '
      'name=${printer.name}, address=${printer.address}, type=${printer.connectionType?.name}',
    );
    await prefs.setString(_keyPrinterAddress, printer.address ?? '');
    await prefs.setString(_keyPrinterName, printer.name ?? '');
    await prefs.setString(_keyConnectionType, printer.connectionType?.name ?? 'BLE');
  }

  /// Imprime bytes en la impresora conectada.
  Future<void> printData(Printer printer, List<int> bytes) async {
    log(
      'ImpresoraService.printData() - imprimiendo bytes=${bytes.length} '
      'a name=${printer.name}, address=${printer.address}, type=${printer.connectionType?.name}',
    );
    await _printer.printData(printer, bytes, longData: true);
    log('ImpresoraService.printData() - impresión enviada');
  }
}
