# RoadDamageAI

Détection automatique de dommages routiers avec un modèle YOLOv8n entraîné sur
RDD2022, intégré dans une application mobile Flutter.

## Structure du dépôt

| Dossier                | Contenu                                                      |
| ---------------------- | ------------------------------------------------------------ |
| [`reports/`](reports/) | Rapports du projet (PDF)                                     |
| [`UI/`](UI/)           | Application mobile Flutter (branche `UI`)                    |
| [`model/`](model/)     | Entraînement et test du modèle YOLOv8n (branche `model`)     |

`UI/` et `model/` regroupent le code de l'application et du modèle (issus à l'origine des branches du même nom).

## État du projet

Le modèle n'est **pas la version finale**. Ce n'est pas non plus le premier
modèle entraîné : les premiers essais utilisaient des datasets plus petits et
moins de classes (par exemple les nids-de-poule uniquement). Il s'agit du modèle
**le plus abouti à ce jour**, avec le plus grand nombre de classes et un dataset
beaucoup plus volumineux (RDD2022). Il sera amélioré par la suite et intégré
dans l'application Flutter.

## Classes détectées

- fissure longitudinale
- fissure transversale
- fissure en faïençage (alligator)
- autre dommage
- nid-de-poule

## Dataset

RDD2022 : _A multi-national image dataset for automatic Road Damage Detection_
(https://arxiv.org/abs/2209.08538). Le dataset n'est pas inclus dans ce dépôt en
raison de sa taille.

## Démarrage rapide

- Tester le modèle :
  ```powershell
  cd model
  pip install ultralytics
  python test.py
  ```
- Lancer l'application :
  ```powershell
  cd UI/app
  flutter pub get
  flutter run
  ```

Voir le README de chaque dossier pour plus de détails.
