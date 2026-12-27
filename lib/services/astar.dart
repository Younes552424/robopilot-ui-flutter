/// Pure Dart implementation of the A* pathfinding algorithm.
///
/// No Flutter imports. Grid-based, 4-directional movement, Manhattan
/// heuristic. Supports per-tile cost (terrain type + slope/pente) and returns
/// multiple path suggestions ranked by different criteria (fastest, best
/// autonomy).
class AStar {
  const AStar();

  /// 4-directional moves: up, right, down, left.
  static const List<(int, int)> _moves = [
    (-1, 0),
    (0, 1),
    (1, 0),
    (0, -1),
  ];

  /// Find a single path from [start] to [goal] on a [gridSize]x[gridSize]
  /// grid, avoiding cells listed in [obstacles]. All traversable cells have
  /// the same unit cost.
  ///
  /// Kept for backward compatibility with existing tests.
  List<Cell> findPath({
    required int gridSize,
    required Set<Cell> obstacles,
    required Cell start,
    required Cell goal,
  }) {
    if (!inBounds(start, gridSize) || !inBounds(goal, gridSize)) {
      return const [];
    }
    if (obstacles.contains(start) || obstacles.contains(goal)) {
      return const [];
    }
    if (start == goal) {
      return [start];
    }

    final Map<Cell, int> gScoreMap = {start: 0};
    final Map<Cell, int> fScoreMap = {start: _manhattan(start, goal)};
    final Set<Cell> closedSet = {};
    final Map<Cell, Cell?> cameFrom = {};
    final List<Cell> openSet = [start];

    while (openSet.isNotEmpty) {
      openSet.sort((a, b) {
        final fa = fScoreMap[a] ?? _manhattan(a, goal);
        final fb = fScoreMap[b] ?? _manhattan(b, goal);
        if (fa != fb) return fa - fb;
        return (gScoreMap[a] ?? 0) - (gScoreMap[b] ?? 0);
      });
      final current = openSet.removeAt(0);

      if (current == goal) {
        return _reconstructPath(cameFrom, current);
      }

      closedSet.add(current);

      for (final (dr, dc) in _moves) {
        final neighbor = Cell(current.row + dr, current.col + dc);
        if (!inBounds(neighbor, gridSize)) continue;
        if (obstacles.contains(neighbor)) continue;
        if (closedSet.contains(neighbor)) continue;

        final tentativeG = gScoreMap[current]! + 1;

        if (!openSet.contains(neighbor) ||
            tentativeG < (gScoreMap[neighbor]!)) {
          cameFrom[neighbor] = current;
          gScoreMap[neighbor] = tentativeG;
          fScoreMap[neighbor] = tentativeG + _manhattan(neighbor, goal);
          if (!openSet.contains(neighbor)) {
            openSet.add(neighbor);
          }
        }
      }
    }

    return const [];
  }

  /// Find multiple path suggestions from [start] to [goal], ranked from
  /// fastest to best autonomy.
  ///
  /// [tiles] maps each cell to its [TileProperties] (terrain + slope).
  /// Cells absent from [tiles] default to flat grass.
  List<PathSuggestion> findPaths({
    required int gridSize,
    required Map<Cell, TileProperties> tiles,
    required Cell start,
    required Cell goal,
  }) {
    if (!inBounds(start, gridSize) || !inBounds(goal, gridSize)) {
      return const [];
    }
    final startTile = _tileAt(tiles, start);
    final goalTile = _tileAt(tiles, goal);
    if (!startTile.isTraversable || !goalTile.isTraversable) {
      return const [];
    }
    if (start == goal) {
      return [
        PathSuggestion(
          cells: [start],
          label: 'Déjà sur place',
          estimatedSeconds: 0,
          estimatedEnergyPercent: 0,
        ),
      ];
    }

    final suggestions = <PathSuggestion>[];

    // Fastest: minimize time cost.
    final fastest = _search(
      gridSize: gridSize,
      tiles: tiles,
      start: start,
      goal: goal,
      minimizeEnergy: false,
    );
    if (fastest != null) {
      suggestions.add(_buildSuggestion(fastest, 'Plus rapide', tiles));
    }

    // Best autonomy: minimize energy cost (weights slope heavily).
    final autonomy = _search(
      gridSize: gridSize,
      tiles: tiles,
      start: start,
      goal: goal,
      minimizeEnergy: true,
    );
    if (autonomy != null) {
      // Always add the autonomy suggestion, even if it's the same cells,
      // so the user can see the option. We mark it with a different icon.
      suggestions.add(
        _buildSuggestion(autonomy, 'Meilleure autonomie', tiles),
      );
    }

    suggestions.sort((a, b) => a.estimatedSeconds.compareTo(b.estimatedSeconds));
    return suggestions;
  }

  TileProperties _tileAt(Map<Cell, TileProperties> tiles, Cell cell) =>
      tiles[cell] ?? const TileProperties(terrain: TerrainType.grass);

  PathSuggestion _buildSuggestion(
    List<Cell> cells,
    String label,
    Map<Cell, TileProperties> tiles,
  ) {
    double seconds = 0;
    double energy = 0;
    for (final cell in cells.skip(1)) {
      final tile = _tileAt(tiles, cell);
      seconds += tile.timeCost();
      energy += tile.energyCost();
    }
    return PathSuggestion(
      cells: cells,
      label: label,
      estimatedSeconds: seconds,
      estimatedEnergyPercent: energy,
    );
  }

  List<Cell>? _search({
    required int gridSize,
    required Map<Cell, TileProperties> tiles,
    required Cell start,
    required Cell goal,
    required bool minimizeEnergy,
  }) {
    final gScore = <Cell, double>{start: 0.0};
    final fScore = <Cell, double>{start: _manhattan(start, goal).toDouble()};
    final closedSet = <Cell>{};
    final cameFrom = <Cell, Cell?>{};
    final openSet = <Cell>[start];

    double costOf(Cell cell) {
      final tile = _tileAt(tiles, cell);
      if (!tile.isTraversable) return double.infinity;
      return minimizeEnergy ? tile.energyCost() : tile.timeCost();
    }

    while (openSet.isNotEmpty) {
      openSet.sort((a, b) {
        final fa = fScore[a] ?? _manhattan(a, goal).toDouble();
        final fb = fScore[b] ?? _manhattan(b, goal).toDouble();
        if (fa != fb) return fa.compareTo(fb);
        return (gScore[a] ?? 0).compareTo(gScore[b] ?? 0);
      });
      final current = openSet.removeAt(0);

      if (current == goal) {
        return _reconstructPath(cameFrom, current);
      }

      closedSet.add(current);

      for (final (dr, dc) in _moves) {
        final neighbor = Cell(current.row + dr, current.col + dc);
        if (!inBounds(neighbor, gridSize)) continue;
        if (closedSet.contains(neighbor)) continue;
        final stepCost = costOf(neighbor);
        if (stepCost == double.infinity) continue;

        final tentativeG = (gScore[current] ?? 0.0) + stepCost;
        if (tentativeG < (gScore[neighbor] ?? double.infinity)) {
          cameFrom[neighbor] = current;
          gScore[neighbor] = tentativeG;
          fScore[neighbor] =
              tentativeG + _manhattan(neighbor, goal).toDouble();
          if (!openSet.contains(neighbor)) {
            openSet.add(neighbor);
          }
        }
      }
    }

    return null;
  }

  bool inBounds(Cell cell, int gridSize) =>
      cell.row >= 0 && cell.row < gridSize && cell.col >= 0 && cell.col < gridSize;

  int _manhattan(Cell a, Cell b) =>
      (a.row - b.row).abs() + (a.col - b.col).abs();

  List<Cell> _reconstructPath(Map<Cell, Cell?> cameFrom, Cell current) {
    final path = <Cell>[];
    Cell? node = current;
    while (node != null) {
      path.add(node);
      node = cameFrom[node];
    }
    return path.reversed.toList();
  }
}

/// Type de terrain d'une case de la grille.
enum TerrainType { grass, wall, water, forest }

/// Propriétés d'une case : type de terrain et pente (slope).
///
/// [slope] vaut 0.0 sur une surface plane et augmente avec la raideur.
/// Une pente plus raide coûte plus en temps et consomme davantage d'énergie.
class TileProperties {
  final TerrainType terrain;
  final double slope;

  const TileProperties({
    required this.terrain,
    this.slope = 0.0,
  });

  /// Cette case est-elle franchissable (pas un mur) ?
  bool get isTraversable => terrain != TerrainType.wall;

  /// Coût temps simulé pour entrer dans cette case (secondes).
  double timeCost() {
    double base;
    switch (terrain) {
      case TerrainType.grass:
        base = 1.0;
      case TerrainType.water:
        base = 1.5;
      case TerrainType.forest:
        base = 1.2;
      case TerrainType.wall:
        return double.infinity;
    }
    return base * (1.0 + slope * 0.4);
  }

  /// Coût énergie simulé pour entrer dans cette case (% batterie).
  ///
  /// La pente pèse plus lourd que pour le temps : monter une pente raide
  /// consomme davantage de batterie.
  double energyCost() {
    double base;
    switch (terrain) {
      case TerrainType.grass:
        base = 1.0;
      case TerrainType.water:
        base = 1.3;
      case TerrainType.forest:
        base = 1.1;
      case TerrainType.wall:
        return double.infinity;
    }
    return base * (1.0 + slope * 0.9);
  }
}

/// Une suggestion de trajet calculée par A*.
class PathSuggestion {
  final List<Cell> cells;
  final String label;
  final int steps;
  final double estimatedSeconds;
  final double estimatedEnergyPercent;

  PathSuggestion({
    required this.cells,
    required this.label,
    required this.estimatedSeconds,
    required this.estimatedEnergyPercent,
  }) : steps = cells.length - 1;

  /// Résumé lisible affiché sur la carte de suggestion.
  String get detail =>
      '$steps étapes • ${estimatedSeconds.toStringAsFixed(0)} s • '
      '${estimatedEnergyPercent.toStringAsFixed(0)} % batterie';
}

/// Une cellule de la grille identifiée par sa ligne et sa colonne.
class Cell {
  final int row;
  final int col;

  Cell(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      other is Cell && row == other.row && col == other.col;

  @override
  int get hashCode => row.hashCode ^ col.hashCode;
}
