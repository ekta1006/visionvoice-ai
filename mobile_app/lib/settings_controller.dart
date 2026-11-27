import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsController extends ChangeNotifier {
  bool largeText = false;
  bool highContrast = false;
  bool voiceFeedback = true;
  String selectedLanguage = 'English';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    largeText = prefs.getBool('largeText') ?? false;
    highContrast = prefs.getBool('highContrast') ?? false;
    voiceFeedback = prefs.getBool('voiceFeedback') ?? true;
    selectedLanguage = prefs.getString('selectedLanguage') ?? 'English';

    notifyListeners();
  }

  Future<void> setLargeText(bool value) async {
    largeText = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('largeText', value);
  }

  Future<void> setHighContrast(bool value) async {
    highContrast = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('highContrast', value);
  }

  Future<void> setVoiceFeedback(bool value) async {
    voiceFeedback = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voiceFeedback', value);
  }

  Future<void> setLanguage(String value) async {
    selectedLanguage = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedLanguage', value);
  }
}
