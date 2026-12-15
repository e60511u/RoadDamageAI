import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/map_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const RoadDamageApp());
}

class RoadDamageApp extends StatelessWidget {
  const RoadDamageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoadDamage AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const MapScreen(),
    );
  }
}
