import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';
import '../widgets/robopilot_bottom_nav.dart';

class HistoryScreen extends StatefulWidget {
  final RoboPilotState state;

  const HistoryScreen({super.key, required this.state});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _filter = 0; // 0 = Tout, 1 = Commandes, 2 = Événements

  Future<void> _confirmClearHistory() async {
    if (AppLiveStore.instance.history.isEmpty) {
      playUiFeedback(alert: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('L’historique est déjà vide.')),
      );
      return;
    }

    playUiFeedback();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Effacer l’historique ?'),
        content: const Text(
          'Toutes les commandes et événements enregistrés seront supprimés définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              playUiFeedback();
              Navigator.pop(ctx, false);
            },
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              playUiFeedback(alert: true);
              Navigator.pop(ctx, true);
            },
            child: const Text('Effacer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      AppLiveStore.instance.clearHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Historique effacé.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = ['Tout', 'Commandes', 'Événements'];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: AppLiveStore.instance,
      builder: (context, _) {
        final entries = AppLiveStore.instance.history.where((e) {
          if (_filter == 1) return e.category == 'command';
          if (_filter == 2) return e.category == 'event';
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: const Icon(Icons.history_rounded),
            title: const Text('Historique'),
            actions: [
              IconButton(
                tooltip: 'Effacer l’historique',
                onPressed: _confirmClearHistory,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: List.generate(labels.length, (i) {
                    final selected = _filter == i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () {
                          playUiFeedback();
                          setState(() => _filter = i);
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? (isDark
                                      ? AppColors.accentBlue
                                      : AppColors.navy)
                                : (isDark
                                      ? AppColors.darkSoft
                                      : AppColors.softBlue),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : (isDark ? Colors.white : AppColors.navy),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'Aucune action enregistrée.\nUtilisez la télécommande ou la voix pour voir l’historique en temps réel (heure du Maroc).',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final item = entries[index];
                          final iconColor =
                              item.color ??
                              (isDark ? Colors.white : AppColors.navy);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: isDark ? null : AppColors.softShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: iconColor.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    item.icon,
                                    color: iconColor,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.subtitle} · ${item.moroccoDate}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  item.moroccoTime,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accentBlue,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          bottomNavigationBar: const RoboPilotBottomNav(currentIndex: 1),
        );
      },
    );
  }
}
