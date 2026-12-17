# CLAUDE.md — RoboPilot UI (Flutter)

> Read this file fully before touching any code. It is the project brief + the rules for working on it.
> Sections marked **[FILL]** are things the developer must complete before/while starting.

---

## 1. What this project is

**RoboPilot UI** is a Flutter front-end app that acts as a remote control for **fictional robots**.
It is a school mini-project (ENIAD Berkane, ROC program, Pr. Mohamed Boudchiche). Everything is **simulated locally**: piloting actions only change internal variables and a command log. **No real robot is ever moved.**

- UI language: **French** (all user-facing strings stay in French).
- Code / identifiers / comments: English.
- State management: plain **`setState`** through the existing `ChangeNotifier` in `lib/state/robo_pilot_state.dart` (the course uses it — do NOT introduce Provider/Riverpod/Bloc unless explicitly asked). Any new feature (including chatbot command suggestions) must call the existing `RoboPilotState` methods, never bypass them.

## 2. Current status

A teammate already built the base app (the original spec below). Your job is to **add new features on top of it without breaking it**:

1. A **planificateur de trajet (A*)** — see section 7.
2. **Other features** — see section 8 **[FILL]**.

**First step in every new session:** explore `lib/` and `pubspec.yaml`, then write a short summary of the real structure (files, classes, how navigation and state are done) at the bottom of this file under "Codebase map". Do not assume the structure matches section 3–5 exactly; the teammate's code is the source of truth.

## 3. Original spec (base app — already implemented, must keep working)

### Screens
- **Accueil / Mes robots**: two `Card`s (name, id, battery, fake connection state, button "Piloter"). An indicator shows which robot is selected.
- **Télécommande**: directional pad made of buttons, central visible STOP, speed `Slider`, safe-mode `Switch`, text "Dernière commande", battery indicator, list of the last 10 commands.
- **Paramètres**: form to rename the robot, change its starting speed, choose safe mode; Save button + reset settings.
- **Historique**: chronological list of commands (direction, speed, time), empty state if none, "Effacer" button with confirmation.

### Initial data
| Id | Name | Battery | Connection | Speed | Safe mode |
|----|------|---------|------------|-------|-----------|
| R01 | LIMO Mini | 85 % | Connecté | 30 % | on |
| R02 | Rover Test | 55 % | Déconnecté | 20 % | off |

History starts empty. Allowed directions: `Avancer`, `Reculer`, `Gauche`, `Droite`, `STOP`.

### Models
- `Robot { String id, String name, int battery, bool isConnected, int speed, bool safeMode }`
- `RobotCommand { String robotId, String direction, int speed, DateTime timestamp }`
- Local state: `selectedRobotId`, `isStopped`, `speed`, `safeMode`, `lastCommand`, `List<RobotCommand>`.

### Business rules (INVARIANTS — never break these, including from new features)
- **STOP active or robot disconnected → no new directional command is recorded** and direction buttons are disabled (STOP state is left via a "Reprendre" button; disconnected shows an explicit message).
- Speed is always in **[0, 100]**. In **safe mode**, any requested speed > 40 is clamped to **40**.
- The log keeps **at most 10 commands**, newest first.
- Name validation: not empty, at least 3 characters.
- Everything is simulated: **never display "commande envoyée au robot"** or anything implying a real robot is being driven.
- Optional extension (only if asked): each valid command removes 1 % battery; warning at ≤ 20 %.

### Demo tests that must still pass
1. Pick R01, set 25 %, press Avancer → last command = Avancer at 25 %, one log entry.
2. STOP then press Gauche → no new log line.
3. R02 (Déconnecté) → directional buttons unavailable.
4. Safe mode on + slider to 80 % → applied speed ≤ 40 %.
5. Add 12 commands → only the 10 most recent are visible.

## 4. Deliverables (for context)
Runnable Flutter project with organized `lib/` and valid `pubspec.yaml`; one-page README (goal, how to run, screens, simulated data, team contributions); screenshots + 5–8 min demo; every team member must be able to explain at least one Dart class, one widget, one interaction and one test case. → **Keep new code simple and readable enough for a student to explain.**

## 5. Working rules for Claude Code

- **Minimal diffs on existing files.** The teammate's code works; extend it, don't rewrite or reformat it. New features go in new files where possible.
- Follow the existing folder structure and naming. If `lib/` has `models/`, `screens/`, `widgets/`, `services/`, put new files in the matching folder (create `services/` only if it doesn't exist).
- Keep using the existing `ChangeNotifier` state in `lib/state/robo_pilot_state.dart`. No other state libraries (Provider, Riverpod, Bloc, etc.). Any new feature must call the existing `RoboPilotState` methods, never bypass them.
- Keep `setState` + plain classes. No code generation, no heavy dependencies. Adding `http` (and at most one or two more packages) is fine; tell me before adding anything else.
- Material widgets, consistent with the existing theme (reuse the existing `ThemeData`/colors).
- Null safety, `const` constructors where possible, no unused imports.
- After each feature: run `flutter analyze` and `flutter test` (if tests exist) and fix what you broke. Run `flutter pub get` after editing `pubspec.yaml`.
- Work in small steps; after each step, say what changed and which files were touched.
- Never commit secrets (see section 7.3). Check `.gitignore` before creating any file holding a key.
- If something in the spec/this file contradicts the real code, **stop and ask** instead of guessing.
- Do not delete or rename existing screens, models, or public methods without asking.

## 6. Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run                      # default device
flutter run -d chrome            # quick web check if no emulator
flutter run --dart-define=LLM_API_KEY=xxxx   # see section 7.3
```

## 7. Feature A — Planificateur de trajet (A*)

### 7.1 Goal
Nouvel écran "Planificateur" où l'utilisateur planifie et simule un trajet pour le robot sélectionné sur une grille.

### 7.2 Suggested design
- Grille (par ex. 10×10, constantes faciles à modifier). Taper pour définir le départ, puis le but ; taper d'autres cases pour basculer obstacles ; bouton "Réinitialiser".
- `lib/services/astar.dart` : classe `AStar`, Dart pur sans import Flutter. Entrée : taille de la grille, obstacles, départ, but. Sortie : `List` de cellules, ou vide si aucun chemin. Mouvements 4 directions, heuristique de Manhattan.
- Bouton "Lancer" anime le marqueur du robot le long du chemin, une cellule toutes les ~300 ms (Timer). Chaque étape correspond à Avancer/Reculer/Gauche/Droite et passe par la méthode existante `RoboPilotState.recordCommand`, donc les règles STOP, robot déconnecté, mode prudent et historique 10 commandes s'appliquent toujours et les étapes apparaissent dans l'historique.
- Si STOP est actif ou le robot est déconnecté, afficher un message explicite en français et ne pas bouger. Si aucun chemin n'existe, afficher "Aucun chemin trouvé".
- Tout est simulé : ne jamais afficher "commande envoyée au robot".
- Ajouter des tests unitaires pour `AStar` (chemin droit, chemin contournant un obstacle, aucun chemin, départ == but).
- Point d'entrée : un bouton sur Accueil ou Télécommande naviguant vers la nouvelle route.

## 8. Feature B — Other features to add

### Chatbot ("Assistant RoboPilot") — optionnel, plus tard
Anciennement Feature A. Ne **pas** construire sauf demande explicite de ma part. Garder les notes de conception ci-dessous pour référence.

- `lib/models/chat_message.dart` → `ChatMessage { String role ('user' | 'assistant'), String text, DateTime timestamp }`
- `lib/services/llm_service.dart` → `LlmService` avec `Future<String> sendMessage(List<ChatMessage> history, String systemPrompt)` ; utilise `http` ; lit base URL, modèle et clé via `String.fromEnvironment` (`--dart-define`) ; timeout ~20 s ; messages d'erreur clairs en français.
- `lib/screens/chat_screen.dart` → bulles (utilisateur à droite / assistant à gauche), `TextField` + bouton d'envoi, indicateur de chargement, auto-scroll, état vide avec 2–3 questions exemples, action "Effacer la conversation".
- Entrée : bouton/icône chat dans la barre d'appli Télécommande ou sur Accueil, navigue vers `ChatScreen` en passant le `Robot` sélectionné et le journal de commandes.
- **System prompt** (construit à l'appel) : l'assistant est RoboPilot, répond en français et court ; robots fictifs/simulés ; ne doit jamais prétendre avoir envoyé une commande à un vrai robot ; reçoit le contexte (robot sélectionné, `isStopped`, dernière commande, dernières ≤10 commandes).
- Historique en mémoire uniquement (`List<ChatMessage>` dans l'état de l'écran). Pas de persistance.
- **Optionnel (demander d'abord) :** l'assistant peut *suggérer* une commande (ex. "Avancer à 25 %") affichée comme un bouton ; le tap passe par le même chemin de code que les boutons directionnels normaux, donc toutes les règles de la section 3 s'appliquent. Le LLM ne modifie jamais l'état de l'application directement.
- Clé API transmise à l'exécution avec `--dart-define=LLM_API_KEY=xxxx` — jamais écrite dans ce fichier ni committée.

## 9. Definition of done (per feature)
- Compiles, `flutter analyze` clean.
- All 5 demo tests in section 3 still pass manually (or via tests).
- Feature works on at least one emulator/device; failure paths (no network, no key) don't crash.
- README updated with a short paragraph for the feature + any setup step (API config).
- Short explanation I can give in the demo: which class, which widget, which interaction, which test.

## 10. Codebase map

- Entry point: `lib/main.dart` — `MaterialApp` with named routes `/`, `/remote`, `/settings`, `/history`, `/planner`.
- Navigation: `Navigator.pushNamed` between screens; each screen takes `RoboPilotState state`.
- State lives in: `lib/state/robo_pilot_state.dart` — `RoboPilotState extends ChangeNotifier` with `recordCommand`, `setSpeed`, `setSafeMode`, `resume`, `selectRobot`, etc.
- Commands are recorded in: `RoboPilotState.recordCommand` (`lib/state/robo_pilot_state.dart`); displayed in `lib/widgets/command_history_panel.dart` and `lib/screens/history_screen.dart`.
- 10-item limit: `_pushCommand` inserts newest-first and trims past `maxCommandsHistory = 10` (line ~369).
- Safe-mode clamp: `normalizeSpeed` caps requested speed to 40 when `safeMode` is on (line ~111).
- Allowed directions & STOP constant: `lib/data/initial_data.dart`.
- UI widgets under `lib/widgets/` (robot_card, direction_pad, speed_control_card, status_badge, command_history_panel).
- New feature — Planificateur (A*): `lib/services/astar.dart` (pure Dart `AStar` class + top-level `Cell`), `lib/screens/planner_screen.dart` (12×12 grid with terrain types grass/wall/water/forest, 4 visual themes via `PlannerTheme`, terrain cycling on tap, legend card, Timer animation via `RoboPilotState.recordCommand`), `test/astar_test.dart` (6 unit tests).
- New feature — Commandes vocales multilingues: `lib/services/voice_command_parser.dart` (pure Dart `VoiceCommandParser` + `ParsedVoiceCommand` supporting FR/Darija Latin & Arabic/EN with Levenshtein fuzzy matching, speed regex, safe-mode detection), `RoboPilotState.executeVoiceCommand` (`lib/state/robo_pilot_state.dart`), `lib/widgets/voice_command_panel.dart` integrated into `lib/screens/remote_screen.dart` (`speech_to_text` with simulation fallback + quick chips), `test/voice_command_parser_test.dart` (15 tests).
