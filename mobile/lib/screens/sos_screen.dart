import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/sensor_service.dart';
import '../services/location_service.dart';
import '../services/alert_service.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  Timer? _countdownTimer;
  int _secondsLeft = 5;
  bool _isCountingDown = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startSosTrigger(BuildContext context) {
    setState(() {
      _isCountingDown = true;
      _secondsLeft = 5;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          _countdownTimer?.cancel();
          _isCountingDown = false;
          _triggerActiveEmergency(context);
        }
      });
    });
  }

  void _cancelSOS() {
    _countdownTimer?.cancel();
    setState(() {
      _isCountingDown = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SOS Alert Cancelled'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _triggerActiveEmergency(BuildContext context) async {
    final locationService = Provider.of<LocationService>(context, listen: false);
    final alertService = Provider.of<AlertService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);

    // Get current patient profile to pass health card info to the alert
    final profile = await authService.getPatientProfile();
    if (profile == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not fetch patient profile. SOS aborted.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Get current GPS position
    final pos = await locationService.getCurrentLocation();
    final lat = pos?.latitude ?? 0.0;
    final lng = pos?.longitude ?? 0.0;

    await alertService.triggerSOS(
      triggerType: 'Manual App Press',
      latitude: lat,
      longitude: lng,
      patientProfile: profile,
    );

    // Start location tracking and update live location as patient moves
    locationService.startTracking((lat, lng) {
      alertService.updateLiveLocation(lat, lng);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('CRITICAL ALERT BROADCASTED'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 4),
      ),
    );
  }

  void _resolveEmergency(BuildContext context) async {
    final alertService = Provider.of<AlertService>(context, listen: false);
    final locationService = Provider.of<LocationService>(context, listen: false);

    locationService.stopTracking();
    await alertService.resolveAlert();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Emergency Resolved'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alertService = Provider.of<AlertService>(context);
    final sensorService = Provider.of<SensorService>(context);
    final isSos = alertService.isAlertActive;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AlertX Emergency Dashboard', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: const Color(0xFF131B2E),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Background Glow
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSos ? Colors.red.withOpacity(0.15) : Colors.green.withOpacity(0.05),
                blurRadius: 100,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Status Card
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131B2E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSos ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                        ),
                        child: Icon(
                          isSos ? Icons.warning_amber_rounded : Icons.shield_rounded,
                          color: isSos ? Colors.red : Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isSos ? 'STATUS: EMERGENCY' : 'STATUS: MONITORING ACTIVE',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSos ? 'Location & Profile sharing live' : 'Fall sensors armed & tracking GPS',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Center Pulsing Trigger Button
                GestureDetector(
                  onLongPress: () => isSos ? null : _startSosTrigger(context),
                  child: SizedBox(
                    width: 260,
                    height: 260,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Ripple rings
                        if (!isSos)
                          ...List.generate(3, (index) {
                            return AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, child) {
                                return Container(
                                  width: 140 + (_pulseController.value * 100 * (index + 1) / 3),
                                  height: 140 + (_pulseController.value * 100 * (index + 1) / 3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.red.withOpacity(0.15 * (1 - _pulseController.value)),
                                    border: Border.all(
                                      color: Colors.red.withOpacity(0.3 * (1 - _pulseController.value)),
                                    ),
                                  ),
                                );
                              },
                            );
                          }),
                        
                        // Active SOS pulse
                        if (isSos)
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Container(
                                width: 140 + (_pulseController.value * 120),
                                height: 140 + (_pulseController.value * 120),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.red.withOpacity(0.25 * (1 - _pulseController.value)),
                                ),
                              );
                            },
                          ),

                        // Actual Core Button
                        Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.5),
                                blurRadius: 30,
                                spreadRadius: 5,
                              )
                            ],
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isSos 
                                ? [Colors.red, const Color(0xFF990000)]
                                : [const Color(0xFFFF5252), const Color(0xFFFF1744)],
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'SOS',
                                style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: 2),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isSos ? 'ACTIVE' : 'HOLD TO ALERT',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom sensor card & Actions
                Column(
                  children: [
                    // Sensor Toggle Card
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131B2E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.vibration_rounded, color: Colors.orange),
                              SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Shake-to-Alert', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  SizedBox(height: 2),
                                  Text('Trigger SOS on hard shake', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                          Switch(
                            value: sensorService.shakeEnabled,
                            onChanged: (val) {
                              if (val) {
                                sensorService.enableShakeDetection(() {
                                  _triggerActiveEmergency(context);
                                });
                              } else {
                                sensorService.disableShakeDetection();
                              }
                            },
                            activeColor: Colors.red,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Trigger resolution button if alert is active
                    if (isSos)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                        onPressed: () => _resolveEmergency(context),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('RESOLVE EMERGENCY', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Countdown Overlay
          if (_isCountingDown)
            Container(
              color: Colors.black.withOpacity(0.9),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'EMERGENCY TRIGGERED',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Notifying Caregivers and EMS in...',
                      style: TextStyle(fontSize: 14, color: Colors.orange),
                    ),
                    const SizedBox(height: 40),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 160,
                          height: 160,
                          child: CircularProgressIndicator(
                            value: _secondsLeft / 5,
                            strokeWidth: 10,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
                            backgroundColor: Colors.white.withOpacity(0.05),
                          ),
                        ),
                        Text(
                          '$_secondsLeft',
                          style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 60),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                          side: BorderSide(color: Colors.white.withOpacity(0.1)),
                        ),
                      ),
                      onPressed: _cancelSOS,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('CANCEL SOS', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
