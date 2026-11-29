import 'settings_controller.dart';
import 'ui_translations.dart';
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
        title: Text(uiT('Add Emergency Contact', widget.settings)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: uiT('Contact name', widget.settings),
              ),
            ),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: uiT('Phone number', widget.settings),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(uiT('Cancel', widget.settings)),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty ||
                  phoneController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            child: Text(uiT('Save', widget.settings)),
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
        title: Text(uiT('SOS Simulation', widget.settings)),
        content: Text(
          uiT('This is only a demonstration. No emergency message or call will be sent. Continue with the simulation?', widget.settings),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(uiT('Cancel', widget.settings)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(uiT('Run Demo', widget.settings)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(uiT('SOS DEMO COMPLETE — No real alert was sent.', widget.settings)),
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
        title: Text(uiT('Emergency Assistance', widget.settings)),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(
                  Icons.health_and_safety,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 12),
                Text(uiT('Emergency Assistance', widget.settings),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  uiT('Demo mode: This screen does not contact emergency services or send messages.', widget.settings),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: simulateSOS,
                  icon: const Icon(Icons.warning_amber),
                  label: Text(uiT('SOS — DEMO ONLY', widget.settings)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(18),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: Text(uiT('Emergency Contacts', widget.settings),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: addContact,
                      icon: const Icon(Icons.person_add),
                      tooltip: uiT('Add contact', widget.settings),
                    ),
                  ],
                ),
                if (contacts.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(uiT('No emergency contacts saved yet.', widget.settings)),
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
                        tooltip: uiT('Remove contact', widget.settings),
                        onPressed: () => removeContact(index),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 24),
                Text(uiT('Safety Information', widget.settings),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      uiT('If you are in immediate danger, contact your local emergency services using your phone.\n\nMove to a safer location if possible and inform a trusted person.', widget.settings),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
