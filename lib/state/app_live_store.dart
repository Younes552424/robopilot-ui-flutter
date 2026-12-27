import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

class LiveHistoryEntry {
  final String title;
  final String subtitle;
  final String category; // 'command' ou 'event'
  final String iconKey;
  final int? colorValue;
  final String moroccoDate;
  final String moroccoTime;

  const LiveHistoryEntry({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.iconKey,
    this.colorValue,
    required this.moroccoDate,
    required this.moroccoTime,
  });

  IconData get icon {
    switch (iconKey) {
      case 'up':
        return Icons.arrow_upward_rounded;
      case 'down':
        return Icons.arrow_downward_rounded;
      case 'left':
        return Icons.arrow_back_rounded;
      case 'right':
        return Icons.arrow_forward_rounded;
      case 'stop':
        return Icons.stop_rounded;
      case 'wifi':
        return Icons.wifi_rounded;
      case 'wifi_off':
        return Icons.wifi_off_rounded;
      case 'route':
        return Icons.route_rounded;
      case 'mic':
        return Icons.mic_rounded;
      case 'notif':
        return Icons.notifications_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Color? get color => colorValue != null ? Color(colorValue!) : null;

  Map<String, dynamic> toJson() => {
    'title': title,
    'subtitle': subtitle,
    'category': category,
    'iconKey': iconKey,
    'colorValue': colorValue,
    'moroccoDate': moroccoDate,
    'moroccoTime': moroccoTime,
  };

  factory LiveHistoryEntry.fromJson(Map<String, dynamic> json) {
    return LiveHistoryEntry(
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      category: json['category'] as String? ?? 'command',
      iconKey: json['iconKey'] as String? ?? 'history',
      colorValue: json['colorValue'] as int?,
      moroccoDate: json['moroccoDate'] as String? ?? '',
      moroccoTime: json['moroccoTime'] as String? ?? '',
    );
  }
}

class LiveNotificationEntry {
  final String title;
  final String body;
  final String time;
  final String iconKey;
  final int? colorValue;
  final bool read;

  const LiveNotificationEntry({
    required this.title,
    required this.body,
    required this.time,
    this.iconKey = 'notif',
    this.colorValue,
    this.read = false,
  });

  String get message => body;
  String get moroccoTime => time;
  Color get color =>
      colorValue != null ? Color(colorValue!) : AppColors.accentBlue;

  IconData get icon {
    switch (iconKey) {
      case 'wifi':
        return Icons.wifi_rounded;
      case 'wifi_off':
        return Icons.wifi_off_rounded;
      case 'stop':
        return Icons.stop_rounded;
      case 'route':
        return Icons.route_rounded;
      case 'battery':
        return Icons.battery_alert_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  LiveNotificationEntry copyWith({bool? read}) => LiveNotificationEntry(
    title: title,
    body: body,
    time: time,
    iconKey: iconKey,
    colorValue: colorValue,
    read: read ?? this.read,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'time': time,
    'iconKey': iconKey,
    'colorValue': colorValue,
    'read': read,
  };

  factory LiveNotificationEntry.fromJson(Map<String, dynamic> json) {
    return LiveNotificationEntry(
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      time: json['time'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'notif',
      colorValue: json['colorValue'] as int?,
      read: json['read'] as bool? ?? false,
    );
  }
}

class AppLiveStore extends ChangeNotifier {
  AppLiveStore._();
  static final AppLiveStore instance = AppLiveStore._();

  static const String _kHistoryKey = 'robopilot_history';
  static const String _kNotifsKey = 'robopilot_notifications';
  static const String _kConnectedKey = 'robopilot_connected';
  static const String _kBatteryKey = 'robopilot_battery';

  bool _isConnected = true;
  int _battery = 100;
  final List<LiveHistoryEntry> _history = [];
  final List<LiveNotificationEntry> _notifications = [];

  bool get isConnected => _isConnected;
  int get battery => _battery;
  List<LiveHistoryEntry> get history => List.unmodifiable(_history);
  List<LiveNotificationEntry> get notifications =>
      List.unmodifiable(_notifications);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _isConnected = prefs.getBool(_kConnectedKey) ?? true;
    _battery = (prefs.getInt(_kBatteryKey) ?? 100).clamp(0, 100);

    final rawHistory = prefs.getString(_kHistoryKey);
    if (rawHistory != null && rawHistory.isNotEmpty) {
      final decoded = jsonDecode(rawHistory) as List<dynamic>;
      _history
        ..clear()
        ..addAll(
          decoded.map(
            (e) => LiveHistoryEntry.fromJson(e as Map<String, dynamic>),
          ),
        );
    }

    final rawNotifs = prefs.getString(_kNotifsKey);
    if (rawNotifs != null && rawNotifs.isNotEmpty) {
      final decoded = jsonDecode(rawNotifs) as List<dynamic>;
      _notifications
        ..clear()
        ..addAll(
          decoded.map(
            (e) => LiveNotificationEntry.fromJson(e as Map<String, dynamic>),
          ),
        );
    }

    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kConnectedKey, _isConnected);
    await prefs.setInt(_kBatteryKey, _battery);
    await prefs.setString(
      _kHistoryKey,
      jsonEncode(_history.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _kNotifsKey,
      jsonEncode(_notifications.map((e) => e.toJson()).toList()),
    );
  }

  (String, String) _moroccoNow() {
    final now = DateTime.now().toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    final date = '${two(now.day)}/${two(now.month)}/${now.year}';
    final time = '${two(now.hour)}:${two(now.minute)}';
    return (date, time);
  }

  String _iconKeyForCommand(String command) {
    final lower = command.toLowerCase();
    if (lower.contains('avancer')) return 'up';
    if (lower.contains('reculer')) return 'down';
    if (lower.contains('gauche')) return 'left';
    if (lower.contains('droite')) return 'right';
    if (lower.contains('stop')) return 'stop';
    if (lower.contains('trajectoire')) return 'route';
    return 'history';
  }

  void setBattery(int value) {
    _battery = value.clamp(0, 100);
    notifyListeners();
    _save();
  }

  void setConnected(bool value, {String? robotName}) {
    _isConnected = value;
    final (date, time) = _moroccoNow();
    final name = robotName ?? 'Robot';

    _history.insert(
      0,
      LiveHistoryEntry(
        title: value ? 'Robot connecté' : 'Robot déconnecté',
        subtitle: name,
        category: 'event',
        iconKey: value ? 'wifi' : 'wifi_off',
        colorValue: (value ? AppColors.online : AppColors.warning).toARGB32(),
        moroccoDate: date,
        moroccoTime: time,
      ),
    );

    _notifications.insert(
      0,
      LiveNotificationEntry(
        title: value ? 'Connexion établie' : 'Connexion interrompue',
        body: value
            ? '$name est prêt à recevoir des commandes.'
            : '$name a été déconnecté.',
        time: '$date · $time',
        iconKey: value ? 'wifi' : 'wifi_off',
        colorValue: (value ? AppColors.online : AppColors.warning).toARGB32(),
      ),
    );

    notifyListeners();
    _save();
  }

  void logCommand(String command, {required String source}) {
    final (date, time) = _moroccoNow();
    final isStop = command.toUpperCase() == 'STOP';

    if (!isStop && _battery > 0) {
      _battery = (_battery - 1).clamp(0, 100);
      if (_battery == 20 || _battery == 10 || _battery == 5) {
        _notifications.insert(
          0,
          LiveNotificationEntry(
            title: 'Batterie faible ($_battery%)',
            body: 'Pensez à recharger votre robot prochainement.',
            time: '$date · $time',
            iconKey: 'battery',
            colorValue: AppColors.warning.toARGB32(),
          ),
        );
      }
    }

    _history.insert(
      0,
      LiveHistoryEntry(
        title: command,
        subtitle: 'Source : $source',
        category: 'command',
        iconKey: _iconKeyForCommand(command),
        colorValue: (isStop ? AppColors.danger : AppColors.accentBlue)
            .toARGB32(),
        moroccoDate: date,
        moroccoTime: time,
      ),
    );

    notifyListeners();
    _save();
  }

  void addNotification(
    String title,
    String body, {
    String iconKey = 'notif',
    Color? color,
  }) {
    final (date, time) = _moroccoNow();
    _notifications.insert(
      0,
      LiveNotificationEntry(
        title: title,
        body: body,
        time: '$date · $time',
        iconKey: iconKey,
        colorValue: (color ?? AppColors.accentBlue).toARGB32(),
      ),
    );
    notifyListeners();
    _save();
  }

  void markAllNotificationsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(read: true);
    }
    notifyListeners();
    _save();
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
    _save();
  }

  void clearHistory() {
    _history.clear();
    notifyListeners();
    _save();
  }
}
