
import 'package:material_ui/material_ui.dart';

import '../models/robot.dart';
import '../state/robo_pilot_state.dart';

class ProfileScreen extends StatefulWidget {
  final RoboPilotState state;

  const ProfileScreen({
    super.key,
    required this.state,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _userName = 'Salma Khattab';
  String _email = 'salma@example.com';

  bool _darkMode = true;
  bool _notifications = true;
  String _language = 'Français';

  RoboPilotState get state => widget.state;

  static const Color blue = Color(0xFF087BFF);
  static const Color cyan = Color(0xFF20CFFF);
  static const Color background = Color(0xFF050D20);
  static const Color panel = Color(0xFF10244A);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF123C78),
      ),
    );
  }

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _userName);
    final emailController = TextEditingController(text: _email);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text('Modifier mes informations'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom complet',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Adresse e-mail',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final email = emailController.text.trim();

                if (name.length < 3 ||
                    !email.contains('@') ||
                    !email.contains('.')) {
                  _showMessage('Veuillez vérifier les informations.');
                  return;
                }

                setState(() {
                  _userName = name;
                  _email = email;
                });

                Navigator.pop(dialogContext);
                _showMessage('Informations modifiées localement.');
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
  }

  Future<void> _editEmail() async {
    final controller = TextEditingController(text: _email);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text('Modifier mon e-mail'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Nouvelle adresse e-mail',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final email = controller.text.trim();

                if (!email.contains('@') || !email.contains('.')) {
                  _showMessage('Adresse e-mail invalide.');
                  return;
                }

                setState(() => _email = email);

                Navigator.pop(dialogContext);
                _showMessage('E-mail modifié localement.');
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  Future<void> _addRobot() async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text('Ajouter un robot'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nom du robot',
              hintText: 'Exemple : Robot mobile',
              prefixIcon: Icon(Icons.smart_toy_outlined),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton.icon(
              onPressed: () {
                try {
                  state.addRobot(controller.text);

                  Navigator.pop(dialogContext);

                  _showMessage('Robot ajouté avec succès.');
                } catch (e) {
                  _showMessage(e.toString().replaceFirst('Invalid argument: ', ''));
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Ajouter'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  Future<void> _renameRobot(Robot robot) async {
    final controller = TextEditingController(text: robot.name);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text('Renommer le robot'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Nouveau nom',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  state.renameRobot(robot.id, controller.text);

                  Navigator.pop(dialogContext);
                  _showMessage('Nom du robot modifié.');
                } catch (e) {
                  _showMessage(e.toString());
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  Future<void> _deleteRobot(Robot robot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text('Supprimer ce robot ?'),
          content: Text(
            'Voulez-vous supprimer ${robot.name} (${robot.id}) ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final removed = state.removeRobot(robot.id);

      if (removed) {
        _showMessage('Robot supprimé.');
      } else {
        _showMessage('Il faut conserver au moins un robot.');
      }
    }
  }

  void _manageRobots() {
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final robots = state.robots;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.65,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mes robots',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${robots.length} robot(s) enregistré(s)',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 15),
                      Expanded(
                        child: ListView.builder(
                          itemCount: robots.length,
                          itemBuilder: (context, index) {
                            final robot = robots[index];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF172F55),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFF087BFF),
                                  child: Icon(
                                    Icons.smart_toy,
                                    color: Colors.white,
                                  ),
                                ),
                                title: Text(robot.name),
                                subtitle: Text(
                                  '${robot.id} • Batterie ${robot.battery}%',
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'rename') {
                                      _renameRobot(robot);
                                    } else if (value == 'delete') {
                                      _deleteRobot(robot);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'rename',
                                      child: Text('Renommer'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Supprimer'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _addRobot();
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Ajouter un robot'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'RoboPilot',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(
        Icons.smart_toy,
        color: cyan,
        size: 40,
      ),
      children: const [
        Text(
          'RoboPilot est une interface de simulation permettant '
          'de consulter et de contrôler des robots fictifs localement.',
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: cyan,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1C3D6D)),
      ),
      child: ListTile(
        leading: Icon(icon, color: cyan),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                ),
              ),
        trailing: trailing ??
            const Icon(
              Icons.chevron_right,
              color: Colors.white54,
            ),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        title: const Text(
          'Mon profil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 25),
            children: [
              // EN-TETE PROFIL
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF123F85),
                      Color(0xFF0A1C3D),
                    ],
                  ),
                  border: Border.all(color: blue),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundColor: Color(0xFF087BFF),
                      child: Icon(
                        Icons.person,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _userName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Utilisateur RoboPilot',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            children: [
                              Icon(
                                Icons.circle,
                                color: Colors.greenAccent,
                                size: 9,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Actif',
                                style: TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle('MON COMPTE'),

              _menuTile(
                icon: Icons.person_outline,
                title: 'Modifier mes informations',
                subtitle: _email,
                onTap: _editProfile,
              ),

              _menuTile(
                icon: Icons.email_outlined,
                title: 'Modifier mon e-mail',
                onTap: _editEmail,
              ),

              _sectionTitle('GESTION DE MES ROBOTS'),

              _menuTile(
                icon: Icons.smart_toy_outlined,
                title: 'Mes robots enregistrés',
                subtitle: 'Consulter les robots de la simulation',
                trailing: Text(
                  '${state.robots.length}',
                  style: const TextStyle(
                    color: cyan,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                onTap: _manageRobots,
              ),

              _menuTile(
                icon: Icons.add_circle_outline,
                title: 'Ajouter un robot',
                onTap: _addRobot,
              ),

              _menuTile(
                icon: Icons.settings_outlined,
                title: 'Gérer mes robots',
                onTap: _manageRobots,
              ),

              _sectionTitle('PRÉFÉRENCES'),

              Container(
                margin: const EdgeInsets.only(bottom: 9),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  secondary: const Icon(Icons.dark_mode, color: cyan),
                  title: const Text('Thème sombre'),
                  value: _darkMode,
                  activeThumbColor: cyan,
                  onChanged: (value) {
                    setState(() => _darkMode = value);
                    _showMessage(
                      'Préférence de thème modifiée pour cette page.',
                    );
                  },
                ),
              ),

              Container(
                margin: const EdgeInsets.only(bottom: 9),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  secondary: const Icon(
                    Icons.notifications_outlined,
                    color: cyan,
                  ),
                  title: const Text('Notifications'),
                  value: _notifications,
                  activeThumbColor: cyan,
                  onChanged: (value) {
                    setState(() => _notifications = value);
                  },
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.language, color: cyan),
                    const SizedBox(width: 14),
                    const Expanded(child: Text('Langue')),
                    DropdownButton<String>(
                      value: _language,
                      dropdownColor: panel,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                          value: 'Français',
                          child: Text('Français'),
                        ),
                        DropdownMenuItem(
                          value: 'English',
                          child: Text('English'),
                        ),
                        DropdownMenuItem(
                          value: 'العربية',
                          child: Text('العربية'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _language = value);
                        }
                      },
                    ),
                  ],
                ),
              ),

              _sectionTitle('À PROPOS'),

              _menuTile(
                icon: Icons.info_outline,
                title: 'À propos de RoboPilot',
                onTap: _showAbout,
              ),

              const SizedBox(height: 15),

              OutlinedButton.icon(
                onPressed: () {
                  _showMessage(
                    'La déconnexion sera disponible avec un système de compte.',
                  );
                },
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                label: const Text(
                  'Déconnexion',
                  style: TextStyle(color: Colors.redAccent),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
