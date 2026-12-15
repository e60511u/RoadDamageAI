import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:road_damage_ai/widgets/bottom_action_bar.dart';

void main() {
  testWidgets('la barre d’actions déclenche les trois callbacks', (
    tester,
  ) async {
    var filters = 0;
    var camera = 0;
    var settings = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BottomActionBar(
            onFiltersTap: () => filters++,
            onCameraTap: () => camera++,
            onSettingsTap: () => settings++,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Filtres'));
    await tester.tap(find.text('Scanner'));
    await tester.tap(find.byTooltip('Paramètres'));

    expect(filters, 1);
    expect(camera, 1);
    expect(settings, 1);
  });
}
