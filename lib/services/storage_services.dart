import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  Future<void> saveSettings(
      {required bool isMirror,
      required String iso,
      required String aperture}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('setting_mirror', isMirror);
    await prefs.setString('setting_iso', iso);
    await prefs.setString('setting_aperture', aperture);
  }

  Future<Map<String, dynamic>> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'setting_mirror': prefs.getBool('setting_mirror') ?? false,
      'setting_iso': prefs.getString('setting_iso') ?? 'Auto',
      'setting_aperture': prefs.getString('setting_aperture') ?? 'f/2.8',
    };
  }
}
