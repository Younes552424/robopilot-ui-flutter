# RoboPilot UI

Application Flutter de télécommande et de supervision pour robot mobile (LIMO Mini / Rover Test), prenant en charge **deux modes** :
- **Mode Simulation (par défaut)** : simulation 100 % locale (aucun trafic ROS 2, planification A* simulée, journal en mémoire).
- **Mode Réel (ROS 2)** : connexion WebSocket vers un pont `rosbridge` (`ws://<robot-ip>:9090`) pour publier les commandes et recevoir les retours du robot.

## Captures d'écran

| Aperçu (Accueil, Console, Voix) | Planificateur A*, Historique & Paramètres |
| :---: | :---: |
| ![Aperçu RoboPilot](docs/screenshots/overview-app.jpg) | ![Planificateur A*](docs/screenshots/planner-showcase.jpg) |

| Contrôleur près du robot | Robot réel (ROS 2) |
| :---: | :---: |
| ![Contrôleur et robot](docs/screenshots/controller-near-robot.jpg) | ![Robot réel](docs/screenshots/real-robot.jpg) |

## Exécution

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Fonctionnalités

### 1. Écrans et navigation
- **Accueil (`/`)** : cartes robots (`LIMO Mini` — `R01`, `Rover Test` — `R02`), état de connexion, batterie (alerte `<= 20 %`), accès rapide à la télécommande, aux paramètres, à l'historique, au planificateur et au profil.
- **Télécommande / Console (`/remote`)** : pavé directionnel (`Avancer`, `Reculer`, `Gauche`, `Droite`) avec maintien continu (150 ms en mode Réel), bouton central `STOP` / `Reprendre`, contrôle de vitesse (`0..100 %`, plafonnée à `40 %` en mode prudent), commandes vocales multilingues (FR, Darija latin/arabe, EN) et historique récent.
- **Paramètres (`/settings`)** : renommage (min. 3 caractères), vitesse de départ, mode prudent, thème clair/sombre, réinitialisation et bascule **Simulation / Réel** (`ws://<robot-ip>:9090`).
- **Historique (`/history`)** : journal chronologique (filtrable par commandes/événements, limité aux 10 commandes les plus récentes) avec confirmation avant effacement.
- **Planificateur A* (`/planner`)** : grille 12×12 avec types de terrain (`grass`, `water`, `forest`, `wall`), pente ajustable par appui long, modes *Plus rapide* et *Meilleure autonomie*, simulation/animation étape par étape via `RoboPilotState.recordCommand`.
- **Profil (`/profile`)** : résumé du profil et statistiques des robots.

### 2. Planificateur A* (Simulation) & Radar LiDAR
- **Planificateur A*** : `lib/services/astar.dart` (Dart pur, grille 12×12, coûts de terrain et pente) + `lib/screens/planner_screen.dart` (respect des invariants `STOP`, déconnexion, mode prudent et limite d'historique).
- **Radar LiDAR** : l'ancienne implémentation radar a été retirée/abandonnée après des régressions ; la supervision s'appuie sur la simulation A* et le pont ROS 2.

### 3. Intégration ROS 2 (Mode Réel)
- **Transport** : WebSocket `ws://<robot-ip>:9090`, messages `std_msgs/msg/String` contenant du JSON (sans champ `type`).
- **App → Robot** :
  - `/robopilot/command` : `{"direction":"Avancer|Reculer|Gauche|Droite|STOP|Reprendre","speed":0-100,"safe_mode":bool}`
  - `/robopilot/goal` : `{"x":m,"y":m,"yaw":rad}` ou `{"cancel":true}`
- **Robot → App** : `/robopilot/scan`, `/robopilot/map`, `/robopilot/pose`, `/robopilot/nav_status`.
- **Sécurité** : `STOP`, `Reprendre` et l'annulation de but restent envoyés même si l'état local est arrêté ou déconnecté ; la mise en pause cycle de vie envoie vitesse `0` + `{"cancel":true}` sans `STOP` réel.

## Règles métier & simulation batterie
- Vitesse bornée dans `[0, 100] %` (max `40 %` en mode prudent).
- Commandes directionnelles bloquées si `isStopped` ou `isConnected == false`.
- Décrémentation de `-1 %` de batterie par commande directionnelle valide (avertissement `<= 20 %`).

## Tests
- `test/astar_test.dart`
- `test/voice_command_parser_test.dart`

## Équipe (ENIAD Berkane — ROC)
- **Anas El Bouzidi** (`anas-el-bouzidi`) — Pont ROS 2 / rosbridge, planificateur A*, commandes vocales multilingues.
- **Younes Ezzaim** (`Younes552424`) — Architecture de base, dépôt, intégration.
- **Tasnime** (`tasnimeelmansuri-collab`) — Contributions UI / tests.
- **Salma** — Contributions équipe.
