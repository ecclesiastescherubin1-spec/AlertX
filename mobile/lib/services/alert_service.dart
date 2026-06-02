import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

enum AlertStatus { idle, active, acknowledged, resolved }

class AlertService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AlertStatus _status = AlertStatus.idle;
  String? _activeAlertId;
  bool _isSending = false;

  AlertStatus get status => _status;
  String? get activeAlertId => _activeAlertId;
  bool get isSending => _isSending;
  bool get isAlertActive => _status == AlertStatus.active;

  // Trigger SOS alert — writes to Firestore + RTDB simultaneously
  Future<void> triggerSOS({
    required String triggerType, // 'manual', 'shake', 'fall'
    required double latitude,
    required double longitude,
    required Map<String, dynamic> patientProfile,
  }) async {
    if (_isSending) return;
    _isSending = true;
    notifyListeners();

    try {
      final uid = _auth.currentUser!.uid;
      final alertRef = _db.collection('alerts').doc();
      _activeAlertId = alertRef.id;

      final alertData = {
        'alertId': alertRef.id,
        'patientId': uid,
        'patientName': patientProfile['name'] ?? 'Unknown',
        'bloodType': patientProfile['bloodType'] ?? 'Unknown',
        'conditions': patientProfile['conditions'] ?? '',
        'allergies': patientProfile['allergies'] ?? '',
        'medications': patientProfile['medications'] ?? '',
        'phone': patientProfile['phone'] ?? '',
        'latitude': latitude,
        'longitude': longitude,
        'triggerType': triggerType,
        'status': 'active',
        'timestamp': FieldValue.serverTimestamp(),
      };

      // Write to Firestore (persistent record)
      await alertRef.set(alertData);

      // Write to Realtime DB (live tracking)
      await _rtdb.ref('live_alerts/$uid').set({
        'alertId': alertRef.id,
        'latitude': latitude,
        'longitude': longitude,
        'status': 'active',
        'timestamp': ServerValue.timestamp,
      });

      // Link alert to patient's profile
      await _db.collection('patients').doc(uid).update({
        'activeAlertId': alertRef.id,
        'lastAlertAt': FieldValue.serverTimestamp(),
      });

      _status = AlertStatus.active;
    } catch (e) {
      debugPrint('Error triggering SOS: $e');
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  // Update live GPS location during active alert
  Future<void> updateLiveLocation(double lat, double lng) async {
    if (!isAlertActive) return;
    final uid = _auth.currentUser!.uid;
    await _rtdb.ref('live_alerts/$uid').update({
      'latitude': lat,
      'longitude': lng,
      'lastUpdated': ServerValue.timestamp,
    });
    // Also update Firestore alert record
    if (_activeAlertId != null) {
      await _db.collection('alerts').doc(_activeAlertId).update({
        'latitude': lat,
        'longitude': lng,
      });
    }
  }

  // Cancel / resolve an alert
  Future<void> resolveAlert() async {
    if (_activeAlertId == null) return;
    final uid = _auth.currentUser!.uid;

    await _db.collection('alerts').doc(_activeAlertId).update({
      'status': 'resolved',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    await _rtdb.ref('live_alerts/$uid').remove();
    await _db.collection('patients').doc(uid).update({
      'activeAlertId': FieldValue.delete(),
    });

    _status = AlertStatus.resolved;
    _activeAlertId = null;
    notifyListeners();

    // Auto-reset to idle after 3 seconds
    await Future.delayed(const Duration(seconds: 3));
    _status = AlertStatus.idle;
    notifyListeners();
  }

  // Stream of alerts for a specific patient (caregiver use)
  Stream<QuerySnapshot> watchPatientAlerts(String patientId) {
    return _db
        .collection('alerts')
        .where('patientId', isEqualTo: patientId)
        .where('status', isEqualTo: 'active')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Acknowledge alert (caregiver side)
  Future<void> acknowledgeAlert(String alertId) async {
    await _db.collection('alerts').doc(alertId).update({
      'status': 'acknowledged',
      'acknowledgedAt': FieldValue.serverTimestamp(),
      'acknowledgedBy': _auth.currentUser!.uid,
    });
  }

  // Alert history
  Future<List<Map<String, dynamic>>> getAlertHistory() async {
    final uid = _auth.currentUser!.uid;
    final snap = await _db
        .collection('alerts')
        .where('patientId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(20)
        .get();
    return snap.docs.map((d) => d.data()).toList();
  }
}
