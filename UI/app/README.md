# RoadDamage AI — application mobile

Application Flutter (Android + iOS) de détection de dommages routiers en temps
réel avec géolocalisation et sauvegarde locale.

## Fonctionnalités

- Carte OpenStreetMap centrée sur la position de l'utilisateur avec marqueurs des dommages enregistrés.
- Bouton **Filtres** : filtrage par type de dommage et par date (toutes, avant/après une date).
- Bouton **Scanner** : aperçu caméra avec inférence TFLite (`assets/models/best.tflite`), résumé de fin de session et sauvegarde SQLite des détections validées.
- Bouton **Paramètres** : réglage de la fréquence d'analyse (FPS).
- Popup de détail sur chaque marqueur (date, copie des coordonnées GPS, suppression).
- Bouton de recentrage sur la position.

## Lancer le projet

Prérequis : Flutter 3.50+, Android Studio (ou Xcode sur macOS).

```powershell
flutter pub get
flutter run
```

## Permissions

- **Localisation** : centrer la carte sur l'utilisateur et géolocaliser les détections.
- **Appareil photo** : analyser la route en direct.

Les demandes sont faites au moment de l'utilisation. Les descriptions iOS sont
dans `ios/Runner/Info.plist` et les permissions Android dans
`android/app/src/main/AndroidManifest.xml`.

## Structure

```text
lib/
  main.dart                       Point d'entrée et thème de l'app
  models/
    detection_filter.dart         Critères de filtrage des détections
    detection_result.dart         Résultat brut retourné par le modèle
    saved_detection.dart          Détection persistée en base locale
  screens/
    map_screen.dart               Carte, marqueurs, géolocalisation et actions
    camera_screen.dart            Scan vidéo en direct et résumé
    settings_screen.dart          Réglage de la fréquence d'analyse (FPS)
  services/
    damage_detector.dart          Inférence YOLOv8 via TFLite (Isolate)
    detection_recorder.dart       Sauvegarde des détections validées
    detection_repository.dart     Persistance SQLite locale
    location_service.dart         Permissions et flux GPS
    settings_repository.dart      Préférences locales (SharedPreferences)
  widgets/
    bottom_action_bar.dart        Barre Filtres / Scanner / Paramètres
    detection_info_dialog.dart    Détail d'un marqueur sur la carte
    detection_overlay.dart        Boîtes de détection sur la caméra
    filter_bottom_sheet.dart      Panneau de filtres
    scan_summary_dialog.dart      Résumé de fin de session de scan
  theme/
    app_theme.dart                Couleurs et thème Material 3
    damage_style.dart             Couleurs par type de dommage
```
