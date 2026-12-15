# RoadDamage AI — application mobile

Application Flutter (Android + iOS) de détection de dommages routiers.
Cette première version met en place la carte, la géolocalisation, l'accès à
l'appareil photo et la navigation. Le modèle YOLO sera branché dans un second
temps.

## Fonctionnalités

- Carte OpenStreetMap centrée sur la position de l'utilisateur.
- Bouton **Filtres** : ouvre un panneau vide, prêt à accueillir les filtres.
- Bouton **Scanner** : ouvre l'appareil photo et renvoie la photo prise.
- Bouton **Paramètres** : ouvre une page vide.
- Bouton de recentrage sur la position.

## Lancer le projet

Prérequis : Flutter 3.50+, Android Studio (ou Xcode sur macOS).

```powershell
flutter pub get
flutter run
```

## Permissions

- **Localisation** : centrer la carte sur l'utilisateur.
- **Appareil photo** : scanner un dommage routier.

Les demandes sont faites au moment de l'utilisation. Les descriptions iOS sont
dans `ios/Runner/Info.plist` et les permissions Android dans
`android/app/src/main/AndroidManifest.xml`.

## Structure

```text
lib/
  main.dart                    Point d'entrée et thème de l'app
  screens/
    map_screen.dart            Carte, géolocalisation et barre d'actions
    camera_screen.dart         Aperçu caméra et capture
    settings_screen.dart       Page paramètres (vide)
  services/
    location_service.dart      Permission et flux de position
  widgets/
    bottom_action_bar.dart     Barre Filtres / Scanner / Paramètres
  theme/
    app_theme.dart             Couleurs et thème Material 3
```

## Prochaines étapes

- Brancher le modèle YOLOv8 (`models/best.pt` → export TFLite) sur les photos.
- Remplir le panneau de filtres (type de dommage, date, gravité).
- Historique des signalements et envoi vers une base de données.
