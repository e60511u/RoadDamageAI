import 'package:material_ui/material_ui.dart';

/// Page de paramètres (volontairement vide pour l'instant).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: const SizedBox.expand(),
    );
  }
}
