import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:road_damage_ai/models/saved_detection.dart';
import 'package:road_damage_ai/screens/map_screen.dart';
import 'package:road_damage_ai/screens/settings_screen.dart';
import 'package:road_damage_ai/services/detection_repository.dart';
import 'package:road_damage_ai/services/settings_repository.dart';

class _FakeSettingsRepository implements SettingsRepository {
  int fps = 1;

  @override
  Future<int> getAnalysisFps() async => fps;

  @override
  Future<void> setAnalysisFps(int value) async {
    fps = value;
  }
}

class _FakeDetectionRepository implements DetectionRepository {
  _FakeDetectionRepository(this._items);

  final List<SavedDetection> _items;

  @override
  Future<List<SavedDetection>> getAll() async => _items;

  @override
  Future<void> save(SavedDetection detection) async {
    _items.add(detection);
  }

  @override
  Future<void> delete(int id) async {
    _items.removeWhere((item) => item.id == id);
  }
}

void main() {
  testWidgets('les paramètres affichent 1 FPS par défaut et permettent de le changer', (
    tester,
  ) async {
    final repo = _FakeSettingsRepository();
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(settingsRepository: repo)),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 FPS'), findsOneWidget);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged?.call(4);
    await tester.pump();

    expect(find.text('4 FPS'), findsOneWidget);
    expect(repo.fps, 4);
  });

  testWidgets('la carte affiche les points de la bdd et une popup au clic', (
    tester,
  ) async {
    final repo = _FakeDetectionRepository([
      SavedDetection(
        id: 1,
        label: 'Nid-de-poule',
        latitude: 46.6,
        longitude: 2.4,
        detectedAt: DateTime(2026, 12, 15, 14, 30),
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: MapScreen(detectionRepository: repo)),
    );
    await tester.pump(const Duration(seconds: 1));

    final markerIcon = find.byIcon(Icons.location_on);
    expect(markerIcon, findsOneWidget);

    await tester.tap(markerIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Nid-de-poule'), findsOneWidget);
  });
}
