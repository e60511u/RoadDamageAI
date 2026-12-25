import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:road_damage_ai/screens/map_screen.dart';
import 'package:road_damage_ai/screens/settings_screen.dart';

void main() {
  testWidgets('la carte ouvre le popup filtres et la page paramètres', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Scanner'), findsOneWidget);
    expect(find.byTooltip('Filtres'), findsOneWidget);
    expect(find.byTooltip('Paramètres'), findsOneWidget);

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.byTooltip('Paramètres'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Paramètres'), findsOneWidget);
  });
}
