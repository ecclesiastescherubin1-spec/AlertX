import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorService extends ChangeNotifier {
  StreamSubscription<AccelerometerEvent>? _accelSub;
  bool _shakeEnabled = false;
  bool _shakeDetected = false;
  Function()? _onShakeCallback;

  static const double _shakeThreshold = 18.0;
  static const int _shakeCooldownMs = 3000;
  int _lastShakeTime = 0;

  bool get shakeEnabled => _shakeEnabled;
  bool get shakeDetected => _shakeDetected;

  void enableShakeDetection(Function() onShake) {
    _onShakeCallback = onShake;
    _shakeEnabled = true;
    _accelSub = accelerometerEventStream().listen(_onAccelEvent);
    notifyListeners();
  }

  void disableShakeDetection() {
    _accelSub?.cancel();
    _accelSub = null;
    _shakeEnabled = false;
    notifyListeners();
  }

  void _onAccelEvent(AccelerometerEvent event) {
    final magnitude = sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    if (magnitude > _shakeThreshold &&
        now - _lastShakeTime > _shakeCooldownMs) {
      _lastShakeTime = now;
      _shakeDetected = true;
      notifyListeners();
      _onShakeCallback?.call();
      Future.delayed(const Duration(seconds: 2), () {
        _shakeDetected = false;
        notifyListeners();
      });
    }
  }

  @override
  void dispose() {
    disableShakeDetection();
    super.dispose();
  }
}
