/// Modèle représentant une commande simulée enregistrée localement pour un robot.
class RobotCommand {
  /// Identifiant du robot concerné par cette commande locale.
  final String robotId;

  /// Direction ou action enregistrée (ex. `Avancer`, `Reculer`, `STOP`).
  final String direction;

  /// Vitesse effective retenue au moment de l'enregistrement (`0` à `100`).
  final int speed;

  /// Horodatage local de l'enregistrement de la commande.
  final DateTime timestamp;

  /// Crée une instance immuable de [RobotCommand].
  const RobotCommand({
    required this.robotId,
    required this.direction,
    required this.speed,
    required this.timestamp,
  });

  /// Formate l'heure de la commande sous forme lisible `HH:mm:ss`.
  String formatTime() {
    final hours = timestamp.hour.toString().padLeft(2, '0');
    final minutes = timestamp.minute.toString().padLeft(2, '0');
    final seconds = timestamp.second.toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  /// Formate la commande complète pour affichage dans le journal local.
  String formatDetails() {
    return '[${formatTime()}] $robotId • $direction (vitesse $speed %)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RobotCommand &&
        other.robotId == robotId &&
        other.direction == direction &&
        other.speed == speed &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => Object.hash(robotId, direction, speed, timestamp);

  @override
  String toString() => formatDetails();
}
