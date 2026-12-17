# RoboPilot UI

Application Flutter front-end de télécommande d'un robot mobile fictif en **simulation 100 % locale** (aucun envoi vers un robot réel).

## Objectif principal

Créer une interface de commande claire, sécurisée et réactive pour un robot mobile fictif (`LIMO Mini` et `Rover Test`), reposant sur un état local centralisé (`RoboPilotState` / `ChangeNotifier` + `ListenableBuilder`) qui modifie uniquement des variables internes et un journal de commandes en mémoire.

## Instructions d'exécution

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Fonctionnalités ajoutées

### 1. Écrans et navigation
- **Accueil / Mes robots** (`lib/screens/home_screen.dart`) : affichage des robots sous forme de `RobotCard` (nom, identifiant, batterie, connexion simulée, vitesse, mode prudent), badge/mise en évidence du robot sélectionné, alerte batterie faible (`<= 20 %`), bouton **Piloter** ouvrant la télécommande (`/remote`) et raccourcis vers **Paramètres** (`/settings`) et **Historique** (`/history`).
- **Télécommande** (`lib/screens/remote_screen.dart`) : en-tête du robot actif, pavé directionnel (`DirectionPad` : `Avancer`, `Reculer`, `Gauche`, `Droite`) avec bouton central `STOP` / `Reprendre`, réglage de vitesse (`SpeedControlCard` avec `Slider` sur `0..100 %` et `Switch` mode prudent), panneau de **commandes vocales multilingues** (`VoiceCommandPanel` : Français, Darija en écriture latine/arabe et Anglais, bouton micro `speech_to_text` avec repli automatique en mode simulation locale via champ texte et puces d'exemples) et suivi immédiat (`CommandHistoryPanel` : dernière commande + 10 commandes les plus récentes).
- **Paramètres** (`lib/screens/settings_screen.dart`) : sélection du robot, formulaire validé (`Form` + `TextEditingController`) exigeant un nom non vide d'au moins `3` caractères, réglage de la vitesse de départ et du mode prudent, bouton **Enregistrer** et **Réinitialiser les réglages** depuis `initial_data.dart`.
- **Historique** (`lib/screens/history_screen.dart`) : journal chronologique des commandes (direction, vitesse, heure, robot), état vide sobre lorsque la liste est vide et bouton **Effacer** protégé par une `AlertDialog` de confirmation (`Annuler` / `Confirmer`).

### 2. Données initiales, règles métier et simulation de batterie
- **Robots initiaux** (`lib/data/initial_data.dart`) :
  - `R01` — *LIMO Mini* : batterie `85 %`, `isConnected: true`, vitesse `30 %`, `safeMode: true`.
  - `R02` — *Rover Test* : batterie `55 %`, `isConnected: false`, vitesse `20 %`, `safeMode: false`.
- **Historique et directions** : historique initial vide (`[]`, limité aux `10` entrées les plus récentes) ; directions autorisées : `Avancer`, `Reculer`, `Gauche`, `Droite`, `STOP`.
- **Règles de fonctionnement et extension batterie** (`lib/state/robo_pilot_state.dart`) :
  - Vitesse bornée dans `[0, 100] %` et plafonnée à `40 %` lorsque le mode prudent (`safeMode`) est actif.
  - Blocage de l'enregistrement des commandes directionnelles lorsque `isStopped == true` ou `isConnected == false`, avec message d'état explicite et sans mention d'envoi réel au robot.
  - Décrémentation de `-1 %` de batterie (bornée à `0 %`) après chaque commande directionnelle valide et affichage d'un avertissement dès `<= 20 %`.
