import 'settings_controller.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EmergencyAssistanceScreen extends StatefulWidget {
  const EmergencyAssistanceScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<EmergencyAssistanceScreen> createState() =>
      _EmergencyAssistanceScreenState();
}

class _EmergencyAssistanceScreenState
    extends State<EmergencyAssistanceScreen> {
  static const String storageKey = 'emergency_contacts';

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  List<Map<String, String>> contacts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadContacts();
  }

  Future<void> loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);

    if (!mounted) return;

    setState(() {
      if (saved != null) {
        try {
          final decoded = jsonDecode(saved) as List;
          contacts = decoded.map((item) {
            final data = Map<String, dynamic>.from(item as Map);
            return {
              'name': data['name'].toString(),
              'phone': data['phone'].toString(),
            };
          }).toList();
        } catch (_) {
          contacts = [];
        }
      }
      loading = false;
    });
  }

  Future<void> saveContacts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(contacts));
  }

  Future<void> addContact() async {
    nameController.clear();
    phoneController.clear();

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Emergency Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Contact name',
              ),
            ),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty ||
                  phoneController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (added == true && mounted) {
      setState(() {
        contacts.add({
          'name': nameController.text.trim(),
          'phone': phoneController.text.trim(),
        });
      });

      await saveContacts();
    }
  }

  Future<void> removeContact(int index) async {
    setState(() {
      contacts.removeAt(index);
    });
    await saveContacts();
  }

  Future<void> simulateSOS() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('SOS Simulation'),
        content: const Text(
          'This is only a demonstration. '
          'No emergency message or call will be sent. '
          'Continue with the simulation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Run Demo'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'SOS DEMO COMPLETE — No real alert was sent.',
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Assistance'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(
                  Icons.health_and_safety,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Emergency Assistance',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Demo mode: This screen does not contact '
                  'emergency services or send messages.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: simulateSOS,
                  icon: const Icon(Icons.warning_amber),
                  label: const Text('SOS — DEMO ONLY'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(18),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Emergency Contacts',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: addContact,
                      icon: const Icon(Icons.person_add),
                      tooltip: 'Add contact',
                    ),
                  ],
                ),
                if (contacts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No emergency contacts saved yet.'),
                  ),
                ...contacts.asMap().entries.map((entry) {
                  final index = entry.key;
                  final contact = entry.value;

                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.contact_phone),
                      title: Text(contact['name'] ?? ''),
                      subtitle: Text(contact['phone'] ?? ''),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remove contact',
                        onPressed: () => removeContact(index),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 24),
                const Text(
                  'Safety Information',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'If you are in immediate danger, '
                      'contact your local emergency services '
                      'using your phone.\n\n'
                      'Move to a safer location if possible '
                      'and inform a trusted person.',
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
