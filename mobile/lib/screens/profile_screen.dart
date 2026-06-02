import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Model data
  String _name = '';
  int _age = 30;
  String _bloodGroup = 'O+';
  String _conditions = '';
  String _allergies = '';
  String _medications = '';
  String _syncCode = '';
  String _phone = '';

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  void _fetchProfile() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final profile = await authService.getPatientProfile();
    if (profile != null && mounted) {
      setState(() {
        _name = profile['name'] ?? '';
        _age = profile['age'] ?? 30;
        _bloodGroup = profile['bloodType'] ?? 'O+';
        _conditions = profile['conditions'] ?? '';
        _allergies = profile['allergies'] ?? '';
        _medications = profile['medications'] ?? '';
        _syncCode = profile['syncCode'] ?? '';
        _phone = profile['phone'] ?? '';
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      
      setState(() => _isLoading = true);
      final authService = Provider.of<AuthService>(context, listen: false);
      
      try {
        await authService.updateProfile({
          'name': _name,
          'age': _age,
          'bloodType': _bloodGroup,
          'conditions': _conditions,
          'allergies': _allergies,
          'medications': _medications,
          'phone': _phone,
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Medical ID Saved Successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Health ID', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: const Color(0xFF131B2E),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Premium Digital Health ID Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B2640), Color(0xFF10182B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('EMERGENCY HEALTH CARD', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text('AlertX Medical System', style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        ],
                      ),
                      Icon(Icons.favorite_rounded, color: Colors.red.withOpacity(0.8), size: 28),
                    ],
                  ),
                  const Divider(height: 32, color: Colors.white10),
                  
                  // Grid details
                  Table(
                    columnWidths: const {
                      0: FlexColumnWidth(1.2),
                      1: FlexColumnWidth(0.8),
                    },
                    children: [
                      TableRow(
                        children: [
                          _buildCardCell('PATIENT NAME', _name),
                          _buildCardCell('BLOOD TYPE', _bloodGroup, isBlood: true),
                        ],
                      ),
                      const TableRow(children: [SizedBox(height: 14), SizedBox(height: 14)]),
                      TableRow(
                        children: [
                          _buildCardCell('PHONE NUMBER', _phone),
                          _buildCardCell('SYNC CODE', _syncCode, isCode: true),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildCardCellFullWidth('CHRONIC CONDITIONS', _conditions.isEmpty ? 'None' : _conditions),
                  const SizedBox(height: 12),
                  _buildCardCellFullWidth('SEVERE ALLERGIES', _allergies.isEmpty ? 'None' : _allergies),
                  const SizedBox(height: 12),
                  _buildCardCellFullWidth('CURRENT MEDICATIONS', _medications.isEmpty ? 'None' : _medications),
                ],
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Edit profile form
            Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF131B2E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.edit_note_rounded, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Edit Patient Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 24, color: Colors.white10),
                    
                    // Name Field
                    TextFormField(
                      initialValue: _name,
                      decoration: const InputDecoration(
                        labelText: 'FULL NAME',
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Please enter name' : null,
                      onSaved: (value) => _name = value!,
                    ),
                    const SizedBox(height: 16),

                    // Phone Field
                    TextFormField(
                      initialValue: _phone,
                      decoration: const InputDecoration(
                        labelText: 'PHONE NUMBER',
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) => value == null || value.isEmpty ? 'Please enter phone' : null,
                      onSaved: (value) => _phone = value!,
                    ),
                    const SizedBox(height: 16),

                    // Age / Blood Row
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: '$_age',
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'AGE',
                            ),
                            validator: (value) => value == null || value.isEmpty ? 'Please enter age' : null,
                            onSaved: (value) => _age = int.parse(value!),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _bloodGroup,
                            decoration: const InputDecoration(
                              labelText: 'BLOOD GROUP',
                            ),
                            items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                                .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                                .toList(),
                            onChanged: (val) => setState(() => _bloodGroup = val!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Conditions
                    TextFormField(
                      initialValue: _conditions,
                      decoration: const InputDecoration(
                        labelText: 'CHRONIC CONDITIONS',
                      ),
                      onSaved: (value) => _conditions = value ?? '',
                    ),
                    const SizedBox(height: 16),

                    // Allergies
                    TextFormField(
                      initialValue: _allergies,
                      decoration: const InputDecoration(
                        labelText: 'SEVERE ALLERGIES',
                      ),
                      onSaved: (value) => _allergies = value ?? '',
                    ),
                    const SizedBox(height: 16),

                    // Medications
                    TextFormField(
                      initialValue: _medications,
                      decoration: const InputDecoration(
                        labelText: 'CURRENT MEDICATIONS',
                      ),
                      onSaved: (value) => _medications = value ?? '',
                    ),
                    
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _saveProfile,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('SAVE HEALTH CARD', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardCell(String label, String value, {bool isBlood = false, bool isCode = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: isBlood ? 20 : 14,
            fontWeight: FontWeight.bold,
            color: isBlood ? Colors.red : (isCode ? Colors.blue : Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildCardCellFullWidth(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
        ),
      ],
    );
  }
}
