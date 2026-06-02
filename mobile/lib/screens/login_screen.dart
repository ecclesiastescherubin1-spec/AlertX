import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'patient_dashboard.dart';
import 'caregiver_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  
  bool _isSignUp = false;
  String _role = 'patient'; // 'patient' or 'caregiver'
  
  // Input fields
  String _name = '';
  String _email = '';
  String _password = '';
  String _phone = '';
  String _bloodType = 'O+';
  String _conditions = '';
  String _allergies = '';
  String _medications = '';

  bool _isLoading = false;

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);
    final authService = Provider.of<AuthService>(context, listen: false);

    String? error;
    if (_isSignUp) {
      if (_role == 'patient') {
        error = await authService.registerPatient(
          name: _name,
          email: _email,
          password: _password,
          phone: _phone,
          bloodType: _bloodType,
          conditions: _conditions,
          allergies: _allergies,
          medications: _medications,
        );
      } else {
        error = await authService.registerCaregiver(
          name: _name,
          email: _email,
          password: _password,
        );
      }
    } else {
      error = await authService.login(_email, _password);
    }

    setState(() => _isLoading = false);

    if (error != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      if (!mounted) return;
      // Navigate based on logged in user's profile
      final user = authService.currentUser;
      if (user != null) {
        if (_isSignUp) {
          if (_role == 'patient') {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const PatientDashboard()),
            );
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const CaregiverScreen()),
            );
          }
        } else {
          // If login, fetch patient profile to check if it exists
          final profile = await authService.getPatientProfile();
          if (!mounted) return;
          if (profile != null) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const PatientDashboard()),
            );
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const CaregiverScreen()),
            );
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Glows
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE53935).withOpacity(0.08),
                blurRadius: 100,
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF007AFF).withOpacity(0.06),
                blurRadius: 100,
              ),
            ),
          ),
          
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icon Logo
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFE53935).withOpacity(0.1),
                        border: Border.all(color: const Color(0xFFE53935).withOpacity(0.3)),
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xFFE53935),
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isSignUp ? 'Create AlertX Account' : 'Welcome to AlertX',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isSignUp 
                        ? 'Sign up to protect yourself and your loved ones'
                        : 'Sign in to access emergency assistance dashboard',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Card Container
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131B2E),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Signup Role selector
                          if (_isSignUp) ...[
                            const Text(
                              'I AM A:',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ChoiceChip(
                                    label: const Center(
                                      child: Text('PATIENT', style: TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                    selected: _role == 'patient',
                                    onSelected: (val) {
                                      if (val) setState(() => _role = 'patient');
                                    },
                                    selectedColor: const Color(0xFFE53935),
                                    backgroundColor: const Color(0xFF1E293B),
                                    labelStyle: TextStyle(
                                      color: _role == 'patient' ? Colors.white : Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ChoiceChip(
                                    label: const Center(
                                      child: Text('CAREGIVER', style: TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                    selected: _role == 'caregiver',
                                    onSelected: (val) {
                                      if (val) setState(() => _role = 'caregiver');
                                    },
                                    selectedColor: const Color(0xFF007AFF),
                                    backgroundColor: const Color(0xFF1E293B),
                                    labelStyle: TextStyle(
                                      color: _role == 'caregiver' ? Colors.white : Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24, color: Colors.white10),
                          ],

                          if (_isSignUp) ...[
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'FULL NAME',
                                prefixIcon: Icon(Icons.person),
                              ),
                              validator: (val) => val == null || val.isEmpty ? 'Enter name' : null,
                              onSaved: (val) => _name = val!,
                            ),
                            const SizedBox(height: 16),
                          ],

                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'EMAIL ADDRESS',
                              prefixIcon: Icon(Icons.email),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (val) => val == null || !val.contains('@') ? 'Enter valid email' : null,
                            onSaved: (val) => _email = val!,
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'PASSWORD',
                              prefixIcon: Icon(Icons.lock),
                            ),
                            obscureText: true,
                            validator: (val) => val == null || val.length < 6 ? 'Password too short (min 6 chars)' : null,
                            onSaved: (val) => _password = val!,
                          ),
                          const SizedBox(height: 16),

                          // Additional fields for Patient Signup
                          if (_isSignUp && _role == 'patient') ...[
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'PHONE NUMBER',
                                prefixIcon: Icon(Icons.phone),
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (val) => val == null || val.isEmpty ? 'Enter phone' : null,
                              onSaved: (val) => _phone = val!,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: _bloodType,
                              decoration: const InputDecoration(
                                labelText: 'BLOOD GROUP',
                                prefixIcon: Icon(Icons.bloodtype),
                              ),
                              items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                                  .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                                  .toList(),
                              onChanged: (val) => setState(() => _bloodType = val!),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'CHRONIC CONDITIONS',
                                prefixIcon: Icon(Icons.monitor_heart),
                              ),
                              onSaved: (val) => _conditions = val ?? '',
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'SEVERE ALLERGIES',
                                prefixIcon: Icon(Icons.warning),
                              ),
                              onSaved: (val) => _allergies = val ?? '',
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'CURRENT MEDICATIONS',
                                prefixIcon: Icon(Icons.medication),
                              ),
                              onSaved: (val) => _medications = val ?? '',
                            ),
                            const SizedBox(height: 16),
                          ],

                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _role == 'patient' ? const Color(0xFFE53935) : const Color(0xFF007AFF),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: _isLoading ? null : _submit,
                              child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(
                                    _isSignUp ? 'CREATE ACCOUNT' : 'LOGIN',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Toggle Mode Button
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isSignUp = !_isSignUp;
                        });
                      },
                      child: Text(
                        _isSignUp 
                          ? 'Already have an account? Sign In'
                          : 'Don\'t have an account? Create One',
                        style: TextStyle(
                          color: _role == 'patient' ? const Color(0xFFFF6B6B) : const Color(0xFF007AFF),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
