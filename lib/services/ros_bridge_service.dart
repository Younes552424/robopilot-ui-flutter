import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Service gérant la connexion ROS 2 via WebSocket (rosbridge).
///
/// Selon le contrat (Section 11) :
/// - Transport : WebSocket à ws://`[robot-ip]`:9090
/// - Format : std_msgs/msg/String avec le champ 'data' contenant un JSON.
/// - Pas de champ 'type' dans les messages.
class RosBridgeService {
  WebSocketChannel? _channel;
  bool _isConnected = false;
  StreamSubscription? _subscription;
  String? _currentHost;
  int? _currentPort;
  String? _lastError;
  int _connectionGeneration = 0;

  String? get currentHost => _currentHost;
  int? get currentPort => _currentPort;
  String? get lastError => _lastError;

  Map<String, dynamic>? _latestScan;
  DateTime? _lastScanTime;

  Map<String, dynamic>? get latestScan => _latestScan;
  bool get isScanOffline {
    if (_lastScanTime == null) return true;
    return DateTime.now().difference(_lastScanTime!) > const Duration(seconds: 2);
  }
  final _scanController = StreamController<Map<String, dynamic>>.broadcast();
  final _mapController = StreamController<Map<String, dynamic>>.broadcast();
  final _poseController = StreamController<Map<String, dynamic>>.broadcast();
  final _navStatusController = StreamController<Map<String, dynamic>>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get scanStream => _scanController.stream;
  Stream<Map<String, dynamic>> get mapStream => _mapController.stream;
  Stream<Map<String, dynamic>> get poseStream => _poseController.stream;
  Stream<Map<String, dynamic>> get navStatusStream => _navStatusController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;

  bool get isConnected => _isConnected;

  /// Topics sur lesquels [publish] peut envoyer des messages, annoncés
  /// à rosbridge dès la connexion (avant toute publication).
  final List<String> advertisedTopics = [];

  void connect(String host, int port) {
    disconnect();

    final cleanHost = host
        .trim()
        .replaceFirst(RegExp(r'^wss?://', caseSensitive: false), '')
        .split('/')
        .first
        .split(':')
        .first;
    if (cleanHost.isEmpty || port <= 0 || port > 65535) {
      _lastError = 'Adresse invalide : $host:$port';
      _handleDisconnect();
      return;
    }

    final generation = ++_connectionGeneration;
    _currentHost = cleanHost;
    _currentPort = port;
    _lastError = null;
    final uri = Uri.parse('ws://$cleanHost:$port');
    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      _subscription = channel.stream.listen(
        (data) => _handleMessage(data),
        onDone: () {
          if (generation == _connectionGeneration) {
            _handleDisconnect();
          }
        },
        onError: (Object error) {
          if (generation == _connectionGeneration) {
            _lastError = error.toString();
            debugPrint('[RosBridge] erreur stream ($uri): $error');
            _handleDisconnect();
          }
        },
      );
      _isConnected = true;
      _connectionController.add(true);

      channel.ready.catchError((Object error) {
        if (generation == _connectionGeneration) {
          _lastError = error.toString();
          debugPrint('[RosBridge] connexion échouée ($uri): $error');
          _handleDisconnect();
        }
      });

      // Annonce les topics avant toute publication (rosbridge nécessite
      // le type de topic pour pouvoir router les messages).
      advertise('/robopilot/command');
      advertise('/robopilot/goal');

      // Auto-subscribe to required topics
      _subscribe('/robopilot/scan');
      _subscribe('/robopilot/map');
      _subscribe('/robopilot/pose');
      _subscribe('/robopilot/nav_status');
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[RosBridge] exception connect ($uri): $e');
      _handleDisconnect();
    }
  }

  /// Annonce un topic auprès de rosbridge avec le type std_msgs/msg/String.
  /// Le topic est toujours enregistré dans [advertisedTopics] (utile aux tests);
  /// le paquet est envoyé sur le WebSocket seulement si la connexion est ouverte.
  void advertise(String topic) {
    advertisedTopics.add(topic);
    if (_channel == null || !_isConnected) return;

    final packet = {
      'op': 'advertise',
      'topic': topic,
      'type': 'std_msgs/msg/String',
    };
    _channel!.sink.add(jsonEncode(packet));
  }

  void disconnect() {
    _connectionGeneration++;
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
    _latestScan = null;
    _lastScanTime = null;
    if (_isConnected) {
      _isConnected = false;
      _connectionController.add(false);
    }
  }

  void _handleDisconnect() {
    _isConnected = false;
    _connectionController.add(false);
    _subscription?.cancel();
    _subscription = null;
    _channel = null;
  }

  void _handleMessage(dynamic data) {
    try {
      final message = jsonDecode(data as String) as Map<String, dynamic>;

      // Standard rosbridge publish op
      if (message['op'] == 'publish') {
        final topic = message['topic'] as String;
        final msg = message['msg'] as Map<String, dynamic>;
        final dataStr = msg['data'] as String;
        final payload = jsonDecode(dataStr) as Map<String, dynamic>;

        switch (topic) {
          case '/robopilot/scan':
            _latestScan = payload;
            _lastScanTime = DateTime.now();
            _scanController.add(payload);
            break;
          case '/robopilot/map':
            _mapController.add(payload);
            break;
          case '/robopilot/pose':
            _poseController.add(payload);
            break;
          case '/robopilot/nav_status':
            _navStatusController.add(payload);
            break;
        }
      }
    } catch (e) {
      // Ignorer les messages malformés
    }
  }

  /// Publie un message sur un topic ROS.
  /// [payload] sera encodé en JSON et placé dans le champ 'data' d'un std_msgs/String.
  void publish(String topic, Map<String, dynamic> payload) {
    if (_channel == null || !_isConnected) return;

    final dataStr = jsonEncode(payload);
    final packet = {
      'op': 'publish',
      'topic': topic,
      'msg': {
        'data': dataStr,
      },
    };

    // Selon la consigne : "No 'type' field in messages"
    _channel!.sink.add(jsonEncode(packet));
  }

  void _subscribe(String topic) {
    if (_channel == null || !_isConnected) return;
    final packet = {
      'op': 'subscribe',
      'topic': topic,
      'type': 'std_msgs/msg/String',
    };
    _channel!.sink.add(jsonEncode(packet));
  }

  /// Pour les tests uniquement : simule un changement d'état de connexion ROS
  /// sans ouvrir de WebSocket. Permet de tester [publish] hors connexion réelle.
  void simulateConnection(bool connected) {
    _isConnected = connected;
    _connectionController.add(connected);
  }

  void dispose() {
    disconnect();
    _scanController.close();
    _mapController.close();
    _poseController.close();
    _navStatusController.close();
    _connectionController.close();
  }
}
