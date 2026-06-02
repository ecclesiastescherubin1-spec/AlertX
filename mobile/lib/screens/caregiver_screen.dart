import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/auth_service.dart';
import '../services/alert_service.dart';
import '../services/location_service.dart';
import 'login_screen.dart';

class CaregiverScreen extends StatefulWidget {
  const CaregiverScreen({super.key});

  @override
  State<CaregiverScreen> createState() => _CaregiverScreenState();
}

class _CaregiverScreenState extends State<CaregiverScreen> {
  final _codeController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  
  bool _isLoading = false;
  Map<String, dynamic>? _selectedPatient;
  Map<String, dynamic>? _activeAlert;
  
  // Streams references
  StreamSubscription<DocumentSnapshot>? _patientSub;
  StreamSubscription<DatabaseEvent>? _rtdbSub;
  
  double _patientLat = 0.0;
  double _patientLng = 0.0;

  @override
  void dispose() {
    _patientSub?.cancel();
    _rtdbSub?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _linkPatient() async {
    if (_codeController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);

    final authService = Provider.of<AuthService>(context, listen: false);
    final error = await authService.linkCaregiverByCode(_codeController.text.trim());
    
    setState(() => _isLoading = false);

    if (error != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else {
      _codeController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Successfully linked patient!'), backgroundColor: Colors.green),
      );
    }
  }

  void _selectPatient(Map<String, dynamic> patient) {
    _patientSub?.cancel();
    _rtdbSub?.cancel();
    
    setState(() {
      _selectedPatient = patient;
      _activeAlert = null;
      _patientLat = 0.0;
      _patientLng = 0.0;
    });

    // Listen to patient's Firestore document for activeAlertId
    _patientSub = _firestore
        .collection('patients')
        .doc(patient['uid'])
        .snapshots()
        .listen((docSnap) {
      if (!mounted) return;
      if (docSnap.exists) {
        final data = docSnap.data();
        final alertId = data?['activeAlertId'];
        
        if (alertId != null) {
          // Fetch alert details
          _firestore.collection('alerts').doc(alertId).get().then((alertSnap) {
            if (alertSnap.exists && mounted) {
              setState(() {
                _activeAlert = alertSnap.data();
              });
            }
          });
          
          // Listen to Realtime DB for live coordinates
          _rtdbSub = _rtdb
              .ref('live_alerts/${patient['uid']}')
              .onValue
              .listen((event) {
            if (!mounted) return;
            final val = event.snapshot.value as Map?;
            if (val != null) {
              setState(() {
                _patientLat = double.tryParse(val['latitude']?.toString() ?? '') ?? 0.0;
                _patientLng = double.tryParse(val['longitude']?.toString() ?? '') ?? 0.0;
              });
            }
          });
        } else {
          // Alert resolved
          setState(() {
            _activeAlert = null;
            _patientLat = 0.0;
            _patientLng = 0.0;
          });
          _rtdbSub?.cancel();
        }
      }
    });
  }

  void _dispatchEms() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('EMS Dispatch Request Sent! Calling emergency services...'),
        backgroundColor: Colors.red,
      ),
    );
    launchUrl(Uri.parse('tel:911'));
  }

  void _resolveAlert() async {
    if (_activeAlert == null) return;
    final alertService = Provider.of<AlertService>(context, listen: false);
    
    setState(() => _isLoading = true);
    await alertService.acknowledgeAlert(_activeAlert!['alertId']);
    
    // Resolve in Firestore/RTDB
    await _firestore.collection('alerts').doc(_activeAlert!['alertId']).update({
      'status': 'resolved',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    
    final patientId = _selectedPatient?['uid'];
    if (patientId != null) {
      await _rtdb.ref('live_alerts/$patientId').remove();
      await _firestore.collection('patients').doc(patientId).update({
        'activeAlertId': FieldValue.delete(),
      });
    }

    setState(() {
      _activeAlert = null;
      _isLoading = false;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alert marked resolved.'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentUserId = authService.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiver Monitor Desk', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: const Color(0xFF131B2E),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.red),
            onPressed: () async {
              await authService.logout();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('caregivers').doc(currentUserId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return _buildNoCaregiverView();
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final List<dynamic> linkedUids = data?['linkedPatients'] ?? [];

          if (linkedUids.isEmpty) {
            return _buildSetupView();
          }

          return _buildDashboardWithPatients(linkedUids);
        },
      ),
    );
  }

  Widget _buildNoCaregiverView() {
    return const Center(
      child: Text('Error: Caregiver account profile not found in Firestore.'),
    );
  }

  Widget _buildSetupView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: const Color(0xFF131B2E),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monitor_heart_rounded, size: 64, color: Colors.blue),
              const SizedBox(height: 16),
              const Text(
                'Caregiver Link Configuration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the patient\'s 6-character Sync Code generated from their mobile app to link and track their health status.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'ENTER SYNC CODE',
                  prefixIcon: Icon(Icons.key),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isLoading ? null : _linkPatient,
                  child: _isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('ESTABLISH MONITOR BRIDGE', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardWithPatients(List<dynamic> patientUids) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('patients')
          .where('uid', whereIn: patientUids)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final patientsDocs = snap.data?.docs ?? [];
        
        return Column(
          children: [
            // List of linked patients horizontally or in a dropdown
            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              color: const Color(0xFF131B2E),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: patientsDocs.length + 1,
                itemBuilder: (context, idx) {
                  if (idx == patientsDocs.length) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: ActionChip(
                        backgroundColor: Colors.blue.withOpacity(0.2),
                        avatar: const Icon(Icons.add, color: Colors.blue, size: 16),
                        label: const Text('Link Another', style: TextStyle(color: Colors.blue)),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              backgroundColor: const Color(0xFF131B2E),
                              title: const Text('Link Patient'),
                              content: TextField(
                                controller: _codeController,
                                decoration: const InputDecoration(labelText: 'Sync Code'),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () {
                                    _linkPatient();
                                    Navigator.pop(context);
                                  },
                                  child: const Text('Link'),
                                )
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  }

                  final pData = patientsDocs[idx].data() as Map<String, dynamic>;
                  final isSelected = _selectedPatient?['uid'] == pData['uid'];
                  final hasActiveAlert = pData['activeAlertId'] != null;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) _selectPatient(pData);
                      },
                      selectedColor: hasActiveAlert ? Colors.red : Colors.blue,
                      backgroundColor: const Color(0xFF1E293B),
                      label: Row(
                        children: [
                          if (hasActiveAlert) ...[
                            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                          ],
                          Text(pData['name'] ?? 'Patient', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            
            Expanded(
              child: _selectedPatient == null
                ? const Center(child: Text('Select a patient above to start monitoring.'))
                : _buildPatientMonitorView(),
            )
          ],
        );
      },
    );
  }

  Widget _buildPatientMonitorView() {
    final patient = _selectedPatient!;
    final alertActive = _activeAlert != null;
    
    // Fallback coordinates if live coordinates not yet streamed
    final lat = _patientLat != 0.0 ? _patientLat : (alertActive ? (_activeAlert!['latitude'] ?? 37.7749) : 37.7749);
    final lng = _patientLng != 0.0 ? _patientLng : (alertActive ? (_activeAlert!['longitude'] ?? -122.4194) : -122.4194);
    
    final patientLatLng = LatLng(lat, lng);

    return Stack(
      children: [
        Column(
          children: [
            // Map area
            Expanded(
              flex: 3,
              child: Container(
                color: const Color(0xFF1E293B),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: patientLatLng,
                    initialZoom: 15.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                      subdomains: const ['a', 'b', 'c', 'd'],
                    ),
                    
                    if (alertActive)
                      MarkerLayer(
                        markers: [
                          Marker(
                            width: 50.0,
                            height: 50.0,
                            point: patientLatLng,
                            child: const Icon(
                              Icons.person_pin_circle_rounded,
                              color: Colors.red,
                              size: 45,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            // Health Details Panel
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF131B2E),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Patient Medical Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
                      const Divider(height: 16, color: Colors.white10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildDetailItem('Blood Group', patient['bloodType'] ?? 'Unknown', isRed: true),
                          _buildDetailItem('Phone Number', patient['phone'] ?? 'N/A', isRed: false),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildDetailItemFull('Chronic Conditions', patient['conditions'] ?? 'None'),
                      const SizedBox(height: 10),
                      _buildDetailItemFull('Severe Allergies', patient['allergies'] ?? 'None'),
                      const SizedBox(height: 10),
                      _buildDetailItemFull('Current Medications', patient['medications'] ?? 'None'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        // Incoming Alert Overlay Dialog
        if (alertActive)
          Container(
            color: Colors.black.withOpacity(0.92),
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 72, color: Colors.red),
                  const SizedBox(height: 8),
                  const Text('CRITICAL SOS INCOMING', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.red)),
                  const SizedBox(height: 4),
                  Text('Triggered via: ${_activeAlert?['triggerType'] ?? 'Unknown'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 30),
                  Text(patient['name'] ?? 'Patient', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 14),

                  // Health profile detail card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E0F0F),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildDetailItem('Blood Group', patient['bloodType'] ?? 'Unknown', isRed: true),
                            _buildDetailItem('Phone', patient['phone'] ?? 'N/A', isRed: false),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildDetailItemFull('Conditions', patient['conditions'] ?? 'None'),
                        const SizedBox(height: 8),
                        _buildDetailItemFull('Allergies', patient['allergies'] ?? 'None'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                  
                  // Action buttons
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _dispatchEms,
                    icon: const Icon(Icons.local_shipping_rounded),
                    label: const Text('DISPATCH EMS SERVICES', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.white.withOpacity(0.1)),
                      ),
                    ),
                    onPressed: _resolveAlert,
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('MARK ALERT RESOLVED', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDetailItem(String label, String val, {required bool isRed}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(val, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isRed ? Colors.red : Colors.white)),
      ],
    );
  }

  Widget _buildDetailItemFull(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
      ],
    );
  }
}
