# RoboPilot UI

Application Flutter front-end de télécommande d'un robot mobile fictif en **simulation 100 % locale** (aucun envoi vers un robot réel).

## Objectif

Mettre en œuvre une architecture Flutter propre et réactive autour d'un état centralisé (`RoboPilotState` / `ChangeNotifier` + `ListenableBuilder`) couvrant la sélection de robots simulés, le pilotage directionnel sécurisé, le réglage de paramètres et la consultation du journal local des commandes.

## Instructions d'exécution

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Présentation des 4 écrans

1. **Accueil / Mes robots** (`lib/screens/home_screen.dart`) : affiche les robots simulés (`RobotCard`), met en évidence le robot sélectionné (`Sélectionné`), signale une batterie faible (`<= 20 %`) et permet d'ouvrir la télécommande via **Piloter** ou d'accéder aux raccourcis **Paramètres** et **Historique**.
2. **Télécommande** (`lib/screens/remote_screen.dart`) : affiche l'état du robot actif (batterie, connexion, vitesse, mode prudent, alerte batterie faible), le pavé directionnel (`DirectionPad` avec `Avancer`, `Reculer`, `Gauche`, `Droite`, `STOP` / `Reprendre`), le réglage de vitesse (`SpeedControlCard`) et le suivi immédiat (`CommandHistoryPanel` : dernière commande + 10 plus récentes).
3. **Paramètres** (`lib/screens/settings_screen.dart`) : formulaire validé (`Form` + `TextEditingController`) pour renommer le robot (`>= 3` caractères), ajuster la vitesse de départ, activer/désactiver le mode prudent, **Enregistrer** ou **Réinitialiser les réglages** depuis `initial_data.dart`.
4. **Historique** (`lib/screens/history_screen.dart`) : liste chronologique des commandes simulées (direction, vitesse, heure, robot), état vide sobre et bouton **Effacer** protégé par une `AlertDialog` de confirmation (`Annuler` / `Confirmer`).

## Données simulées initiales et règles métier

- **Robots initiaux** (`lib/data/initial_data.dart`) :
  - `R01` — *LIMO Mini* : batterie `85 %`, `isConnected: true`, vitesse `30 %`, `safeMode: true`.
  - `R02` — *Rover Test* : batterie `55 %`, `isConnected: false`, vitesse `20 %`, `safeMode: false`.
- **Historique initial** : liste vide (`[]`, conservant au maximum les `10` événements les plus récents en tête).
- **Directions autorisées** : `Avancer`, `Reculer`, `Gauche`, `Droite`, `STOP`.
- **Règles de simulation** (`lib/state/robo_pilot_state.dart`) :
  - Vitesse bornée sur `[0, 100]` % et plafonnée à `40 %` lorsque `safeMode` est actif.
  - Commandes directionnelles bloquées si `isStopped == true` ou si `isConnected == false`.
  - Chaque commande directionnelle valide consomme `1 %` de batterie (bornée à `0 %`), avec alerte visuelle sur Accueil et Télécommande dès `<= 20 %`.

## Répartition des contributions (équipe de 3 à 4 étudiants)

- **Étudiant 1 — Modèles & État métier** : `Robot`, `RobotCommand`, `initial_data.dart`, `RoboPilotState` (règles vitesse, `safeMode`, `STOP`, batterie) et tests unitaires.
- **Étudiant 2 — Accueil & Navigation** : `HomeScreen`, `RobotCard`, `StatusBadge`, configuration des routes dans `main.dart` et tests de sélection/navigation.
- **Étudiant 3 — Télécommande & Journal** : `RemoteScreen`, `DirectionPad`, `SpeedControlCard`, `CommandHistoryPanel` et les 5 scénarios de démonstration.
- **Étudiant 4 — Paramètres, Historique & Documentation** : `SettingsScreen`, `HistoryScreen`, tests de validation/effacement et rédaction du `README.md`.

*(Pour une équipe de 3 étudiants, le rôle 4 est réparti entre les membres : `SettingsScreen` avec l'Étudiant 2, `HistoryScreen` et `README.md` avec l'Étudiant 1 ou 3.)*

## Fiche de soutenance orale (5 à 8 minutes)

| Intervenant (durée) | Classe Dart | Widget | Interaction expliquée | Cas de test présenté |
| :--- | :--- | :--- | :--- | :--- |
| **Étudiant 1** (~1 min 30) | `RoboPilotState` & `Robot` | `ListenableBuilder` (`main.dart`) | Synchronisation de l'état, plafonnement `safeMode` et baisse batterie `-1 %` | Scénario 4 (mode prudent `<= 40 %`) & test batterie `<= 20 %` |
| **Étudiant 2** (~1 min 30) | `initial_data.dart` (`initialRobots`) | `HomeScreen` & `RobotCard` | Sélection de `R01`/`R02` et navigation vers `RemoteScreen` via **Piloter** | Scénario 3 (`R02` déconnecté -> directions désactivées) |
| **Étudiant 3** (~2 min) | `RobotCommand` (`formatTime`, `formatDetails`) | `DirectionPad` & `CommandHistoryPanel` | Appui sur `Avancer`, blocage par `STOP`, reprise via `Reprendre` et `Slider` | Scénarios 1, 2 et 5 (`Avancer 25 %`, `STOP` + `Gauche`, limite `10/12`) |
| **Étudiant 4** (~1 min 30) | `applySelectedRobotSettings` / `resetSelectedRobotSettings` | `SettingsScreen` & `HistoryScreen` | Validation du nom (`>= 3` car.), réinitialisation et `AlertDialog` d'effacement | Rejet nom invalide, enregistrement, et `Annuler`/`Confirmer` sur l'historique |
