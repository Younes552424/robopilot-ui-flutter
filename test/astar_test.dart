import 'package:flutter_test/flutter_test.dart';

import 'package:robopilot_ui/services/astar.dart';

void main() {
  group('AStar', () {
    final astar = const AStar();

    test('chemin droit sans obstacle', () {
      final path = astar.findPath(
        gridSize: 10,
        obstacles: {},
        start: Cell(0, 0),
        goal: Cell(0, 4),
      );

      expect(path, isNotEmpty);
      expect(path.first, equals(Cell(0, 0)));
      expect(path.last, equals(Cell(0, 4)));
      expect(path.length, equals(5));
      // Toutes les cellules sont sur la ligne 0, colonnes 0..4.
      for (int i = 0; i < path.length; i++) {
        expect(path[i], equals(Cell(0, i)));
      }
    });

    test('chemin contournant un obstacle', () {
      final path = astar.findPath(
        gridSize: 10,
        obstacles: {Cell(0, 1)},
        start: Cell(0, 0),
        goal: Cell(0, 2),
      );

      expect(path, isNotEmpty);
      expect(path.first, equals(Cell(0, 0)));
      expect(path.last, equals(Cell(0, 2)));
      // Aucune cellule du chemin ne doit être un obstacle.
      for (final cell in path) {
        expect(cell, isNot(equals(Cell(0, 1))));
      }
      // Les étapes consécutives doivent être adjacentes (4 directions).
      for (int i = 0; i < path.length - 1; i++) {
        final dRow = (path[i + 1].row - path[i].row).abs();
        final dCol = (path[i + 1].col - path[i].col).abs();
        expect(dRow + dCol, equals(1));
      }
    });

    test('aucun chemin quand le but est encerclé', () {
      final path = astar.findPath(
        gridSize: 10,
        obstacles: {
          Cell(0, 1),
          Cell(0, 3),
          Cell(1, 2),
        },
        start: Cell(0, 0),
        goal: Cell(0, 2),
      );

      expect(path, isEmpty);
    });

    test('départ égal au but retourne une seule cellule', () {
      final path = astar.findPath(
        gridSize: 10,
        obstacles: {},
        start: Cell(5, 5),
        goal: Cell(5, 5),
      );

      expect(path, equals([Cell(5, 5)]));
    });

    test('départ ou but hors des limites retourne vide', () {
      expect(
        astar.findPath(
          gridSize: 10,
          obstacles: {},
          start: Cell(-1, 0),
          goal: Cell(0, 0),
        ),
        isEmpty,
      );
      expect(
        astar.findPath(
          gridSize: 10,
          obstacles: {},
          start: Cell(0, 0),
          goal: Cell(10, 10),
        ),
        isEmpty,
      );
    });

    test('départ ou but sur un obstacle retourne vide', () {
      expect(
        astar.findPath(
          gridSize: 10,
          obstacles: {Cell(0, 0)},
          start: Cell(0, 0),
          goal: Cell(0, 4),
        ),
        isEmpty,
      );
      expect(
        astar.findPath(
          gridSize: 10,
          obstacles: {Cell(0, 4)},
          start: Cell(0, 0),
          goal: Cell(0, 4),
        ),
        isEmpty,
      );
    });
  });
}