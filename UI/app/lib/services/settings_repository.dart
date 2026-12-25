import 'package:shared_preferences/shared_preferences.dart';

/// Contrat d'accès aux paramètres de l'application.
abstract interface class SettingsRepository {
  Future<int> getAnalysisFps();
  Future<void> setAnalysisFps(int fps);
}

/// Implémentation locale basée sur `SharedPreferences`.
class SharedPrefsSettingsRepository implements SettingsRepository {
  static const int defaultAnalysisFps = 1;
  static const int minAnalysisFps = 1;
  static const int maxAnalysisFps = 10;
  static const String _fpsKey = 'analysis_fps';

  @override
  Future<int> getAnalysisFps() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_fpsKey) ?? defaultAnalysisFps;
    return value.clamp(minAnalysisFps, maxAnalysisFps);
  }

  @override
  Future<void> setAnalysisFps(int fps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_fpsKey, fps.clamp(minAnalysisFps, maxAnalysisFps));
  }
}
