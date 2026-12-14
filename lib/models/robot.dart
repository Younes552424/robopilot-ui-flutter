/// Modèle représentant un robot mobile fictif dans la simulation locale RoboPilot UI.
class Robot {
  /// Identifiant unique du robot (ex. `R01`).
  final String id;

  /// Nom lisible du robot affiché dans l'interface.
  final String name;

  /// Niveau de batterie simulé en pourcentage (`0` à `100`).
  final int battery;

  /// Indique si le robot simulé est actuellement connecté dans l'interface.
  final bool isConnected;

  /// Vitesse mémorisée du robot en pourcentage (`0` à `100`).
  final int speed;

  /// Indique si le mode prudent (plafonnement de vitesse) est activé.
  final bool safeMode;

  /// Crée une instance immuable de [Robot].
  const Robot({
    required this.id,
    required this.name,
    required this.battery,
    required this.isConnected,
    required this.speed,
    required this.safeMode,
  });

  /// Retourne une copie de ce [Robot] avec les champs souhaités mis à jour.
  Robot copyWith({
    String? id,
    String? name,
    int? battery,
    bool? isConnected,
    int? speed,
    bool? safeMode,
  }) {
    return Robot(
      id: id ?? this.id,
      name: name ?? this.name,
      battery: battery ?? this.battery,
      isConnected: isConnected ?? this.isConnected,
      speed: speed ?? this.speed,
      safeMode: safeMode ?? this.safeMode,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Robot &&
        other.id == id &&
        other.name == name &&
        other.battery == battery &&
        other.isConnected == isConnected &&
        other.speed == speed &&
        other.safeMode == safeMode;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        battery,
        isConnected,
        speed,
        safeMode,
      );

  @override
  String toString() {
    final connectionLabel = isConnected ? 'connecté' : 'déconnecté';
    final safeLabel = safeMode ? 'actif' : 'inactif';
    return 'Robot(id: $id, name: "$name", battery: $battery%, '
        'statut: $connectionLabel, speed: $speed%, safeMode: $safeLabel)';
  }
}
