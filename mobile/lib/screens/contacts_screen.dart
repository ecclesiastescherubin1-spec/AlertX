import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<Map<String, String>> _contacts = [];

  final _nameController = TextEditingController();
  final _relationController = TextEditingController();
  final _phoneController = TextEditingController();
  
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  void _loadContacts() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final profile = await authService.getPatientProfile();
    if (profile != null && mounted) {
      final List<dynamic>? rawContacts = profile['contacts'];
      if (rawContacts != null) {
        setState(() {
          _contacts = rawContacts.map((c) => {
            'name': (c['name'] ?? '').toString(),
            'relation': (c['relation'] ?? '').toString(),
            'phone': (c['phone'] ?? '').toString(),
          }).toList();
        });
      }
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _addContact() async {
    if (_nameController.text.isNotEmpty &&
        _relationController.text.isNotEmpty &&
        _phoneController.text.isNotEmpty) {
      
      setState(() {
        _contacts.add({
          'name': _nameController.text,
          'relation': _relationController.text,
          'phone': _phoneController.text,
        });
      });

      _nameController.clear();
      _relationController.clear();
      _phoneController.clear();

      await _saveContactsToFirestore();
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact Added Successfully')),
      );
    }
  }

  void _deleteContact(int index) async {
    setState(() {
      _contacts.removeAt(index);
    });

    await _saveContactsToFirestore();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact Removed')),
    );
  }

  Future<void> _saveContactsToFirestore() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    try {
      await authService.updateProfile({
        'contacts': _contacts,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error syncing contacts: $e'),
          backgroundColor: Colors.red,
        ),
      );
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
        title: const Text('Emergency Contacts', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: const Color(0xFF131B2E),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sync status card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF007AFF), Color(0xFF131B2E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blue.withOpacity(0.2)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.wifi_tethering_rounded, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Caregiver Real-time Bridge', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Caregivers enter your Sync Code on their device to track your active status and GPS location in real time during emergency events.',
                    style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            // Subtitle
            const Row(
              children: [
                Icon(Icons.supervised_user_circle_rounded, color: Colors.red),
                SizedBox(width: 8),
                Text('Registered Caregivers', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),

            // Contacts list
            _contacts.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        'No emergency contacts added yet.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _contacts.length,
                    itemBuilder: (context, index) {
                      final contact = _contacts[index];
                      return Card(
                        color: const Color(0xFF131B2E),
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.white.withOpacity(0.06)),
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF1E293B),
                            child: Icon(Icons.person_pin_rounded, color: Colors.grey),
                          ),
                          title: Text(contact['name']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('${contact['relation']} • ${contact['phone']}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                          trailing: IconButton(
                            icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.grey),
                            onPressed: () => _deleteContact(index),
                          ),
                        ),
                      );
                    },
                  ),
            
            const SizedBox(height: 24),
            
            // Add Contact Form
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF131B2E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Add Emergency Contact', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const Divider(height: 20, color: Colors.white10),
                  
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'CONTACT NAME',
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _relationController,
                          decoration: const InputDecoration(
                            labelText: 'RELATIONSHIP',
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'PHONE NUMBER',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _addContact,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('ADD CONTACT', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
