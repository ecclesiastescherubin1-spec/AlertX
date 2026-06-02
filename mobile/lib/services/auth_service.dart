import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register patient with email & password
  Future<String?> registerPatient({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String bloodType,
    required String conditions,
    required String allergies,
    required String medications,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _auth.currentUser!.updateDisplayName(name);

      // Save health profile to Firestore
      await _db.collection('patients').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'bloodType': bloodType,
        'conditions': conditions,
        'allergies': allergies,
        'medications': medications,
        'role': 'patient',
        'syncCode': _generateSyncCode(cred.user!.uid),
        'createdAt': FieldValue.serverTimestamp(),
      });

      notifyListeners();
      return null; // success
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // Register caregiver
  Future<String?> registerCaregiver({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _auth.currentUser!.updateDisplayName(name);
      await _db.collection('caregivers').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'name': name,
        'email': email,
        'role': 'caregiver',
        'linkedPatients': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // Login
  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Get patient profile from Firestore
  Future<Map<String, dynamic>?> getPatientProfile() async {
    if (currentUser == null) return null;
    final doc = await _db.collection('patients').doc(currentUser!.uid).get();
    return doc.data();
  }

  // Update patient profile
  Future<void> updateProfile(Map<String, dynamic> data) async {
    if (currentUser == null) return;
    await _db.collection('patients').doc(currentUser!.uid).update(data);
  }

  // Link caregiver to patient via sync code
  Future<String?> linkCaregiverByCode(String syncCode) async {
    try {
      final query = await _db
          .collection('patients')
          .where('syncCode', isEqualTo: syncCode.toUpperCase())
          .limit(1)
          .get();

      if (query.docs.isEmpty) return 'Invalid sync code. Patient not found.';

      final patientId = query.docs.first.id;
      await _db.collection('caregivers').doc(currentUser!.uid).update({
        'linkedPatients': FieldValue.arrayUnion([patientId]),
      });
      return null; // success
    } catch (e) {
      return e.toString();
    }
  }

  String _generateSyncCode(String uid) {
    return uid.substring(0, 6).toUpperCase();
  }
}
