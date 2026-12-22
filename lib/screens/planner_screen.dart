import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../services/astar.dart';
import '../state/robo_pilot_state.dart';
import '../widgets/status_badge.dart';

/// Taille de la grille du planificateur (facile à modifier).
const int plannerGridSize = 12;

/// Nombre de murs aléatoires générés par défaut sur la carte.
const int randomWallCount = 35;

/// Délai entre deux étapes de l'animation (millisecondes).
const int plannerStepDelayMs = 300;

/// Thème visuel de la carte du planificateur.
class PlannerTheme {
  final Color grass;
  final Color wall;
  final Color water;
  final Color forest;
  final Color start;
  final Color goal;
  final Color robot;
  final Color path;

  const PlannerTheme({
    required this.grass,
    required this.wall,
    required this.water,
    required this.forest,
    required this.start,
    required this.goal,
    required this.robot,
    required this.path,
  });

  static const PlannerTheme defaultTheme = PlannerTheme(
    grass: Color(0xFFF3F4F6),
    wall: Color(0xFF4B5563),
    water: Color(0xFF3B82F6),
    forest: Color(0xFF10B981),
    start: Color(0xFF22C55E),
    goal: Color(0xFFEF4444),
    robot: Color(0xFF6366F1),
    path: Color(0xFF6366F1),
  );

  static const PlannerTheme forestTheme = PlannerTheme(
    grass: Color(0xFFDCFCE7),
    wall: Color(0xFF1E293B),
    water: Color(0xFF14B8A6),
    forest: Color(0xFF059669),
    start: Color(0xFF16A34A),
    goal: Color(0xFFDC2626),
    robot: Color(0xFF7C3AED),
    path: Color(0xFF7C3AED),
  );

  static const PlannerTheme desertTheme = PlannerTheme(
    grass: Color(0xFFFEF3C7),
    wall: Color(0xFF78350F),
    water: Color(0xFF0891B2),
    forest: Color(0xFFB45309),
    start: Color(0xFF16A34A),
    goal: Color(0xFFDC2626),
    robot: Color(0xFF9333EA),
    path: Color(0xFF9333EA),
  );

  static const PlannerTheme nightTheme = PlannerTheme(
    grass: Color(0xFF0F172A),
    wall: Color(0xFF334155),
    water: Color(0xFF0EA5E9),
    forest: Color(0xFF10B981),
    start: Color(0xFF22C55E),
    goal: Color(0xFFEF4444),
    robot: Color(0xFF818CF8),
    path: Color(0xFF818CF8),
  );

  /// Tous les thèmes disponibles, pour le sélecteur d'interface.
  static List<PlannerTheme> get all => [
    defaultTheme,
    forestTheme,
    desertTheme,
    nightTheme,
  ];

  String get label {
    if (this == defaultTheme) return 'Classique';
    if (this == forestTheme) return 'Forêt';
    if (this == desertTheme) return 'Désert';
    if (this == nightTheme) return 'Nuit';
    return 'Thème';
  }
}

/// Données d'une cellule de la grille.
class _GridCell {
  final Cell cell;
  final TileProperties tile;

  const _GridCell(this.cell, this.tile);
}

/// Écran de planification et de simulation de trajet (A*) pour le robot sélectionné.
///
/// Tout est simulé : le trajet ne fait qu'enregistrer des commandes locales
/// via `RoboPilotState.recordCommand`, aucun robot réel n'est piloté.
///
/// Chaque case a un type de terrain (herbe / mur / eau / forêt) et une pente
/// qui influencent le coût du trajet. A* propose plusieurs trajets, classés
/// du plus rapide au plus économe en autonomie ; l'utilisateur en choisit un
/// avant de le lancer.
class PlannerScreen extends StatefulWidget {
  /// État partagé de la simulation RoboPilot UI.
  final RoboPilotState state;

  /// Crée l'écran [PlannerScreen].
  const PlannerScreen({super.key, required this.state});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final AStar _astar = const AStar();
  PlannerTheme _theme = PlannerTheme.defaultTheme;

  Cell? _start;
  Cell? _goal;

  /// Cases personnalisées (clé = cellule, valeur = propriétés : type + pente).
  /// Une case absente de la map est de l'herbe plate par défaut.
  final Map<Cell, TileProperties> _tiles = {};
  List<Cell> _path = [];
  List<PathSuggestion> _suggestions = [];
  PathSuggestion? _selectedSuggestion;
  Cell? _robotPos;
  bool _isAnimating = false;
  String? _statusMessage;
  Timer? _animationTimer;
  int _stepIndex = 0;

  @override
  void initState() {
    super.initState();
    _generateRandomMap();
    _statusMessage = 'Carte générée. Définissez le départ et le but.';
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    super.dispose();
  }

  /// Remet la grille à son état initial et annule toute animation en cours.
  void _reset() {
    _animationTimer?.cancel();
    setState(() {
      _generateRandomMap(); // On génère d'abord
      _start = null;
      _goal = null;
      // On ne vide pas _tiles ici car _generateRandomMap s'en occupe
      _path = [];
      _suggestions = [];
      _selectedSuggestion = null;
      _robotPos = null;
      _isAnimating = false;
      _stepIndex = 0;
      _statusMessage = 'Carte réinitialisée. Définissez le départ et le but.';
    });
  }

  /// Génère une carte aléatoire avec murs, eaux, forêts et quelques pentes
  /// (évitant les bords).
  void _generateRandomMap() {
    _tiles.clear();
    final random = Random();

    // Murs (infranchissables, gris).
    for (int i = 0; i < randomWallCount; i++) {
      final row = random.nextInt(plannerGridSize);
      final col = random.nextInt(plannerGridSize);
      if (_isBorder(row, col)) continue;
      _tiles[Cell(row, col)] = const TileProperties(terrain: TerrainType.wall);
    }

    // Zones d'eau (traversables mais lentes et gourmandes).
    for (int i = 0; i < 8; i++) {
      final row = random.nextInt(plannerGridSize);
      final col = random.nextInt(plannerGridSize);
      if (_isBorder(row, col)) continue;
      _tiles[Cell(row, col)] = const TileProperties(terrain: TerrainType.water);
    }

    // Zones de forêt (traversables mais lentes et gourmandes).
    for (int i = 0; i < 8; i++) {
      final row = random.nextInt(plannerGridSize);
      final col = random.nextInt(plannerGridSize);
      if (_isBorder(row, col)) continue;
      _tiles[Cell(row, col)] = const TileProperties(
        terrain: TerrainType.forest,
      );
    }

    // Augmentation du nombre de pentes pour différencier rapidité et autonomie.
    // On en place environ 25 sur la carte.
    for (int i = 0; i < 25; i++) {
      final row = random.nextInt(plannerGridSize);
      final col = random.nextInt(plannerGridSize);
      if (_isBorder(row, col)) continue;
      final cell = Cell(row, col);
      final existing = _tiles[cell];

      // On peut ajouter une pente sur l'herbe, l'eau ou la forêt (pas sur les murs).
      if (existing != null && existing.terrain == TerrainType.wall) continue;

      final terrain = existing?.terrain ?? TerrainType.grass;
      _tiles[cell] = TileProperties(
        terrain: terrain,
        slope: [0.5, 1.0, 1.5][random.nextInt(3)],
      );
    }
  }

  bool _isBorder(int row, int col) =>
      row == 0 ||
      row == plannerGridSize - 1 ||
      col == 0 ||
      col == plannerGridSize - 1;

  /// Gère un appui sur une cellule de la grille.
  ///
  /// Premier appui = départ, second = but, ensuite on fait circuler le type
  /// de terrain : herbe → mur → eau → forêt → herbe (la pente est conservée).
  void _onCellTapped(int row, int col) {
    if (_isAnimating) return;
    final cell = Cell(row, col);
    if (_start == null) {
      setState(() {
        _start = cell;
        _tiles.remove(cell);
        _statusMessage = 'Départ défini. Définissez maintenant le but.';
      });
    } else if (_goal == null && cell != _start) {
      setState(() {
        _goal = cell;
        _tiles.remove(cell);
        _statusMessage =
            'But défini. Personnalisez les cases, puis calculez les trajets.';
      });
    } else if (cell != _start && cell != _goal) {
      setState(() {
        final current =
            _tiles[cell] ?? const TileProperties(terrain: TerrainType.grass);
        final next = TerrainType
            .values[(current.terrain.index + 1) % TerrainType.values.length];
        _tiles[cell] = TileProperties(terrain: next, slope: current.slope);
        // On réinitialise les trajets si on modifie la carte.
        _suggestions = [];
        _selectedSuggestion = null;
        _path = [];
      });
    }
  }

  /// Gère un appui long sur une cellule : fait varier sa pente
  /// (0 → 0.5 → 1.0 → 1.5 → 2.0 → 0). Une pente raide coûte plus en temps
  /// et consomme davantage d'énergie.
  void _onCellLongPressed(int row, int col) {
    if (_isAnimating) return;
    final cell = Cell(row, col);
    if (cell == _start || cell == _goal) return;
    setState(() {
      final current =
          _tiles[cell] ?? const TileProperties(terrain: TerrainType.grass);
      final slopes = const [0.0, 0.5, 1.0, 1.5, 2.0];
      final idx = slopes.indexOf(current.slope);
      final nextSlope = slopes[(idx + 1) % slopes.length];
      _tiles[cell] = TileProperties(terrain: current.terrain, slope: nextSlope);
      // On réinitialise les trajets si on modifie la carte.
      _suggestions = [];
      _selectedSuggestion = null;
      _path = [];
    });
  }

  /// Calcule plusieurs trajets avec A* (plus rapide / meilleure autonomie).
  void _calculatePaths() {
    if (_start == null || _goal == null) {
      setState(() {
        _statusMessage = 'Définissez le départ et le but avant de calculer.';
      });
      return;
    }

    final tiles = Map<Cell, TileProperties>.from(_tiles);
    tiles[_start!] = const TileProperties(terrain: TerrainType.grass);
    tiles[_goal!] = const TileProperties(terrain: TerrainType.grass);

    final suggestions = _astar.findPaths(
      gridSize: plannerGridSize,
      tiles: tiles,
      start: _start!,
      goal: _goal!,
    );

    setState(() {
      _suggestions = suggestions;
      _selectedSuggestion = null;
      _path = [];
      _robotPos = null;
      if (suggestions.isEmpty) {
        _statusMessage = 'Aucun chemin trouvé.';
      } else {
        _statusMessage =
            '${suggestions.length} trajet(s) trouvé(s). Choisissez-en un à lancer.';
      }
    });
  }

  /// Choisit un trajet suggéré et le prépare pour l'exécution.
  void _selectSuggestion(PathSuggestion suggestion) {
    setState(() {
      _selectedSuggestion = suggestion;
      _path = suggestion.cells;
      _robotPos = _start;
      _stepIndex = 0;
      _statusMessage =
          'Trajet choisi : ${suggestion.label}. Appuyez sur Lancer.';
    });
  }

  /// Lance l'animation du trajet choisi, cellule par cellule.
  void _launch() {
    final cells = _selectedSuggestion?.cells;
    if (cells == null || cells.isEmpty) {
      setState(() {
        _statusMessage =
            'Aucun trajet choisi. Calculez et sélectionnez un trajet.';
      });
      return;
    }

    if (!widget.state.canRecordDirectionalCommand) {
      setState(() {
        if (widget.state.isStopped) {
          _statusMessage = 'Impossible de lancer : arrêt local actif. Appuyez sur Reprendre.';
        } else {
          _statusMessage = 'Impossible de lancer : le robot est déconnecté.';
        }
      });
      return;
    }

    setState(() {
      _path = cells;
      _robotPos = _start;
      _isAnimating = true;
      _stepIndex = 0;
      _statusMessage = 'Trajet lancé : animation en cours…';
    });

    _animationTimer = Timer.periodic(
      Duration(milliseconds: plannerStepDelayMs),
      (timer) {
        if (!mounted) return;
        if (_stepIndex >= _path.length - 1) {
          timer.cancel();
          setState(() {
            _isAnimating = false;
            _statusMessage = 'Trajet terminé.';
          });
          return;
        }

        final from = _path[_stepIndex];
        final to = _path[_stepIndex + 1];
        final direction = _directionBetween(from, to);

        final recorded = widget.state.recordCommand(direction);
        if (!recorded) {
          // Bloqué en cours d'animation (arrêt ou déconnexion).
          timer.cancel();
          setState(() {
            _isAnimating = false;
          });
          return;
        }

        setState(() {
          _stepIndex++;
          _robotPos = to;
        });
      },
    );
  }

  /// Traduit un déplacement d'une cellule à l'autre en direction de simulation.
  String _directionBetween(Cell from, Cell to) {
    if (to.row < from.row) return 'Avancer';
    if (to.row > from.row) return 'Reculer';
    if (to.col < from.col) return 'Gauche';
    if (to.col > from.col) return 'Droite';
    return 'STOP';
  }

  Color _cellColor(TileProperties tile) {
    switch (tile.terrain) {
      case TerrainType.grass:
        return _theme.grass;
      case TerrainType.wall:
        return _theme.wall;
      case TerrainType.water:
        return _theme.water;
      case TerrainType.forest:
        return _theme.forest;
    }
  }

  IconData _cellIcon(_GridCell gridCell, Cell cell) {
    if (_start == cell) return Icons.play_circle_outline;
    if (_goal == cell) return Icons.location_on;
    if (_robotPos == cell) return Icons.smart_toy_outlined;
    switch (gridCell.tile.terrain) {
      case TerrainType.grass:
        return _path.contains(cell) ? Icons.circle : Icons.circle_outlined;
      case TerrainType.wall:
        return Icons.block;
      case TerrainType.water:
        return Icons.water_drop;
      case TerrainType.forest:
        return Icons.nature;
    }
  }

  Color _cellIconColor(_GridCell gridCell, Cell cell) {
    if (_start == cell) return _theme.start.withValues(alpha: 0.9);
    if (_goal == cell) return _theme.goal.withValues(alpha: 0.9);
    if (_robotPos == cell) return _theme.robot;
    switch (gridCell.tile.terrain) {
      case TerrainType.grass:
        return _path.contains(cell)
            ? _theme.path.withValues(alpha: 0.5)
            : const Color(0xFFE5E7EB);
      case TerrainType.wall:
        return const Color(0xFF9CA3AF);
      case TerrainType.water:
        return const Color(0xFF93C5FD);
      case TerrainType.forest:
        return const Color(0xFF86EFAC);
    }
  }

  bool _isCellElevated(Cell cell) =>
      _start == cell || _goal == cell || _robotPos == cell;

  Widget _buildGrid(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cellSize = (MediaQuery.of(context).size.width - 64) / plannerGridSize;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(plannerGridSize, (row) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(plannerGridSize, (col) {
            final cell = Cell(row, col);
            final tile =
                _tiles[cell] ??
                const TileProperties(terrain: TerrainType.grass);
            final gridCell = _GridCell(cell, tile);
            final elevated = _isCellElevated(cell);
            final onPath =
                _path.contains(cell) &&
                cell != _start &&
                cell != _goal &&
                cell != _robotPos;

            return GestureDetector(
              onTap: _isAnimating ? null : () => _onCellTapped(row, col),
              onLongPress: _isAnimating
                  ? null
                  : () => _onCellLongPressed(row, col),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: cellSize.clamp(28.0, 56.0),
                    height: cellSize.clamp(28.0, 56.0),
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: _cellColor(tile),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                        width: 1,
                      ),
                      boxShadow: elevated
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Icon(
                        _cellIcon(gridCell, cell),
                        size: 18,
                        color: _cellIconColor(gridCell, cell),
                      ),
                    ),
                  ),
                  // Indicateur de pente sur les cases en pente.
                  if (tile.slope > 0)
                    Positioned(
                      top: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '↗${tile.slope.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 7,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  // Point sur le trajet choisi.
                  if (onPath)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.center,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _theme.path.withValues(alpha: 0.8),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        );
      }),
    );
  }

  Widget _buildLegend(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Légende de la carte',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _legendItem(Icons.grass, 'Herbe (bon marché)', _theme.grass),
                _legendItem(Icons.block, 'Mur (infranchissable)', _theme.wall),
                _legendItem(
                  Icons.water_drop,
                  'Eau (lente, coûteuse)',
                  _theme.water,
                ),
                _legendItem(
                  Icons.nature,
                  'Forêt (lente, coûteuse)',
                  _theme.forest,
                ),
                _legendItem(
                  Icons.arrow_upward,
                  'Pente (↗ + coût)',
                  Colors.amber,
                ),
                _legendItem(Icons.play_circle_outline, 'Départ', _theme.start),
                _legendItem(Icons.location_on, 'But', _theme.goal),
                _legendItem(
                  Icons.smart_toy_outlined,
                  'Position du robot',
                  _theme.robot,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Appuyez sur une case pour faire circuler son terrain. Appuyez longuement pour changer sa pente.',
              style: textTheme.bodySmall?.copyWith(
                color: textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFF9CA3AF), width: 0.5),
          ),
          child: Center(child: Icon(icon, size: 12, color: Colors.white)),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  /// Affiche les cartes de trajets suggérés (plus rapide → meilleure autonomie).
  Widget _buildSuggestions(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (_suggestions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Trajets suggérés',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _suggestions.map((suggestion) {
            final selected = _selectedSuggestion == suggestion;
            return _SuggestionCard(
              suggestion: suggestion,
              selected: selected,
              onSelected: selected ? null : () => _selectSuggestion(suggestion),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final robot = widget.state.selectedRobot;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planificateur'),
        actions: [
          PopupMenuButton<PlannerTheme>(
            tooltip: 'Thème de la carte',
            icon: const Icon(Icons.palette_outlined),
            onSelected: (theme) {
              setState(() {
                _theme = theme;
                _statusMessage = 'Thème appliqué : ${theme.label}.';
              });
            },
            itemBuilder: (context) {
              return PlannerTheme.all.map((theme) {
                return PopupMenuItem<PlannerTheme>(
                  value: theme,
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: theme.grass,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(theme.label),
                    ],
                  ),
                );
              }).toList();
            },
          ),
          IconButton(
            tooltip: 'Réinitialiser',
            icon: const Icon(Icons.refresh),
            onPressed: _isAnimating ? null : _reset,
          ),
          IconButton(
            tooltip: 'Carte aléatoire',
            icon: const Icon(Icons.shuffle),
            onPressed: _isAnimating
                ? null
                : () {
                    _generateRandomMap();
                    setState(() {
                      _start = null;
                      _goal = null;
                      _tiles.clear();
                      _path = [];
                      _suggestions = [];
                      _selectedSuggestion = null;
                      _robotPos = null;
                      _stepIndex = 0;
                      _statusMessage = 'Nouvelle carte aléatoire. Définissez le départ et le but.';
                    });
                  },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Planificateur de trajet (A*)',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Robot : ${robot.name} (${robot.id})',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        StatusBadge(
                          label: robot.isConnected ? 'Connecté' : 'Déconnecté',
                          icon: robot.isConnected ? Icons.wifi : Icons.wifi_off,
                          color: robot.isConnected
                              ? Colors.green.shade700
                              : Colors.grey.shade700,
                        ),
                        StatusBadge(
                          label: widget.state.isStopped
                              ? 'Arrêt local : Actif'
                              : 'Arrêt local : Inactif',
                          icon: widget.state.isStopped
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          color: widget.state.isStopped
                              ? Colors.red.shade700
                              : Colors.green.shade700,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildLegend(context),
            const SizedBox(height: 16),
            Text(
              'Grille $plannerGridSize×$plannerGridSize — appuyez pour définir le départ, puis le but ; appuyez sur d’autres cases pour faire circuler : herbe → mur → eau → forêt → herbe. Appuyez longuement pour régler la pente.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Center(child: _buildGrid(context)),
            const SizedBox(height: 16),
            if (_statusMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_statusMessage!, style: textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _buildSuggestions(context),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnimating ? null : _reset,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réinitialiser'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnimating ? null : _calculatePaths,
                    icon: const Icon(Icons.calculate),
                    label: const Text('Calculer les trajets'),
                  ),
                ),
              ],
            ),
            if (_selectedSuggestion != null) ...[
              const SizedBox(height: 12),
              Card(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.flag, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Trajet sélectionné : ${_selectedSuggestion!.label}',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _selectedSuggestion!.detail,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isAnimating ? null : _launch,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(
                      _selectedSuggestion == null
                          ? 'Lancer'
                          : 'Lancer le trajet choisi',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Chaque étape du trajet enregistre une commande locale (Avancer / Reculer / Gauche / Droite) dans l’historique. Les règles d’arrêt, de déconnexion et de mode prudent s’appliquent.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte présentant un trajet suggéré (plus rapide ou meilleure autonomie).
class _SuggestionCard extends StatelessWidget {
  final PathSuggestion suggestion;
  final bool selected;
  final VoidCallback? onSelected;

  const _SuggestionCard({
    required this.suggestion,
    required this.selected,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isFastest = suggestion.label.contains('rapide');

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onSelected,
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer.withValues(alpha: 0.5)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  isFastest ? Icons.flash_on : Icons.battery_saver,
                  size: 16,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    suggestion.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, size: 16, color: Colors.green),
              ],
            ),
            const SizedBox(height: 6),
            Text(suggestion.detail, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                selected ? 'Choisi' : 'Choisir',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: onSelected == null
                      ? colorScheme.onSurface.withValues(alpha: 0.4)
                      : colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
