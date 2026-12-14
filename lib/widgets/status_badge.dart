import 'package:material_ui/material_ui.dart';

/// Pastille visuelle réutilisable pour afficher un état ou une information synthétique.
class StatusBadge extends StatelessWidget {
  /// Texte affiché dans la pastille.
  final String label;

  /// Icône optionnelle affichée devant le texte.
  final IconData? icon;

  /// Couleur principale de la pastille (texte, icône et bordure légère).
  final Color color;

  /// Crée une pastille [StatusBadge].
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
