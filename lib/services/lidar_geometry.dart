import 'dart:math' as math;

/// Calcule l'angle en radians sur le canvas pour un bin LiDAR donné (0 à n-1).
///
/// Contrat (Section 11) :
/// - `bins[0]` est tout droit devant (haut du canvas, -pi/2).
/// - Les bins tournent dans le sens antihoraire (counter-clockwise).
/// - Bin 9 = 90° à gauche (-pi/2 + 9 * 10° = 0° ou à gauche selon le repère).
///   Vérifions : 0° = droite en trigo standard. Haut = -pi/2 (270°).
///   Sens antihoraire : bin 0 = -pi/2 (haut).
///   Bin 9 = -pi/2 + 9 * (2pi/36) = -pi/2 + pi/2 = 0° (droite en trigo... attente !).
///   Le prompt précise explicitement :
///   "bin 9 must be drawn on the LEFT of the screen, bin 18 at the bottom, bin 27 on the RIGHT."
///   Regardons le repère écran :
///   - Haut (0) = devant (bins[0])
///   - Gauche (9) = -90° / pi gauche
///   - Bas (18) = derrière (+pi / -pi)
///   - Droite (27) = +90° (droite)
///   Donc l'angle par rapport au haut (en sens antihoraire ou horaire selon le repère canvas) :
///   Angle en radians depuis le haut (où 0 = haut, et l'angle augmente dans le sens antihoraire) :
///   angleFromTop = - (binIndex * (2 * pi / n))
///   Testons avec n = 36 (10° par bin) :
///   - bin 0: 0 * 10° = 0 (haut)
///   - bin 9: 9 * 10° = 90° antihoraire depuis le haut -> à gauche !
///   - bin 18: 18 * 10° = 180° -> en bas !
///   - bin 27: 27 * 10° = 270° (ou -90°) -> à droite !
///   C'est exactement ce que demande la consigne : bin 9 à gauche, bin 18 en bas, bin 27 à droite.
double binToCanvasAngle(int binIndex, int totalBins) {
  if (totalBins <= 0) return 0;
  final fraction = binIndex / totalBins;
  // En partant du haut (-pi/2) et tournant dans le sens antihoraire (- fraction * 2 * pi)
  return -math.pi / 2 - (fraction * 2 * math.pi);
}
