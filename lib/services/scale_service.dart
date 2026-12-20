import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// One shared connection to the ESP32 scale. Any screen can read the weight
// or send a tare; screens call addListener to be told when the weight changes.
class ScaleService extends ChangeNotifier {
  double grams = 0;
  bool isStable = false;
  bool isConnected = false;
  String? error;

  BluetoothCharacteristic? _weightChar;

  Future<void> connect() async {
    if (isConnected) return;
    error = null;
    notifyListeners();
    try {
      await FlutterBluePlus.startScan(
        withNames: ['ESP32-Scale'],
        timeout: const Duration(seconds: 5),
      );
      await Future.delayed(const Duration(seconds: 5));
      if (FlutterBluePlus.lastScanResults.isEmpty) {
        error = 'Scale not found. Is it switched on?';
        notifyListeners();
        return;
      }

      final device = FlutterBluePlus.lastScanResults.first.device;
      await device.connect(license: License.nonprofit);
      device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          isConnected = false;
          notifyListeners();
        }
      });

      final services = await device.discoverServices();
      final service = services.firstWhere(
        (s) => s.uuid == Guid('12345678-1234-1234-1234-1234567890ab'),
      );
      final weightChar = service.characteristics.firstWhere(
        (c) => c.uuid == Guid('abcd1234-5678-90ab-cdef-1234567890ab'),
      );
      await weightChar.setNotifyValue(true);
      weightChar.lastValueStream.listen(_onReading);

      _weightChar = weightChar;
      isConnected = true;
      notifyListeners();
    } catch (e) {
      error = 'Could not connect. Turn on Bluetooth and try again.';
      notifyListeners();
    }
  }

  // "1486.0,1" -> grams = 1486.0, isStable = true
  void _onReading(List<int> bytes) {
    final parts = String.fromCharCodes(bytes).split(',');
    if (parts.length < 2) return;
    final value = double.tryParse(parts[0]);
    if (value == null) return;
    grams = value;
    isStable = parts[1].trim() == '1';
    notifyListeners();
  }

  Future<void> tare() async {
    if (isDemo) {
      setDemoWeight(0);
      return;
    }
    await _weightChar?.write('t'.codeUnits);
  }

  // ---- Demo mode: a pretend scale for building and testing without hardware ----
  bool isDemo = false;
  Timer? _settleTimer;

  // Leave demo mode and try the real scale again.
  void stopDemo() {
    _settleTimer?.cancel();
    isDemo = false;
    isConnected = false;
    grams = 0;
    isStable = false;
    notifyListeners();
    connect();
  }

  void startDemo() {
    isDemo = true;
    isConnected = true;
    error = null;
    setDemoWeight(0);
  }

  // Like a real scale: the reading is "settling" for a moment, then stable.
  void setDemoWeight(double value) {
    grams = value;
    isStable = false;
    notifyListeners();
    _settleTimer?.cancel();
    _settleTimer = Timer(const Duration(milliseconds: 800), () {
      isStable = true;
      notifyListeners();
    });
  }
}

// The single shared scale for the whole app.
final scale = ScaleService();
