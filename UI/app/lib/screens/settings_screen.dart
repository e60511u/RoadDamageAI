import 'package:material_ui/material_ui.dart';

import '../services/settings_repository.dart';

/// Page de paramètres de l'application.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.settingsRepository});

  final SettingsRepository? settingsRepository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsRepository _settingsRepository;
  int _fps = SharedPrefsSettingsRepository.defaultAnalysisFps;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _settingsRepository =
        widget.settingsRepository ?? SharedPrefsSettingsRepository();
    _loadFps();
  }

  Future<void> _loadFps() async {
    final fps = await _settingsRepository.getAnalysisFps();
    if (!mounted) return;
    setState(() {
      _fps = fps;
      _loading = false;
    });
  }

  Future<void> _updateFps(int fps) async {
    setState(() => _fps = fps);
    await _settingsRepository.setAnalysisFps(fps);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Fréquence d’analyse (FPS)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '$_fps FPS',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Nombre d’images envoyées au modèle chaque seconde.',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: _fps.toDouble(),
                          min: SharedPrefsSettingsRepository.minAnalysisFps
                              .toDouble(),
                          max: SharedPrefsSettingsRepository.maxAnalysisFps
                              .toDouble(),
                          divisions:
                              SharedPrefsSettingsRepository.maxAnalysisFps -
                              SharedPrefsSettingsRepository.minAnalysisFps,
                          label: '$_fps FPS',
                          onChanged: (value) => _updateFps(value.round()),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
