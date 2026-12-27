import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';
import '../widgets/wave_background.dart';

class VoiceCommandScreen extends StatefulWidget {
  final RoboPilotState state;

  const VoiceCommandScreen({super.key, required this.state});

  @override
  State<VoiceCommandScreen> createState() => _VoiceCommandScreenState();
}

class _VoiceCommandScreenState extends State<VoiceCommandScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isListening = false;
  bool _isAvailable = false;
  String _statusText = 'Appuyez sur le micro pour parler';
  String _recognizedWords = '';
  String _lastCommand = '';

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _isListening = false;
            if (_recognizedWords.isEmpty) {
              _statusText = 'Aucune commande détectée. Réessayez.';
            }
          });
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _statusText = 'Erreur micro : ${error.errorMsg}';
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _isAvailable = available;
      if (!available) {
        _statusText = 'Reconnaissance vocale indisponible sur cet appareil.';
      }
    });

    if (available) {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    if (!_isAvailable) {
      await _initSpeech();
      return;
    }

    setState(() {
      _isListening = true;
      _recognizedWords = '';
      _lastCommand = '';
      _statusText = 'Écoute en cours...';
    });

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: 'fr_FR',
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (result) {
        if (!mounted) return;
        final text = result.recognizedWords.trim();
        setState(() => _recognizedWords = text);

        if (result.finalResult && text.isNotEmpty) {
          _executeCommand(text);
        }
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (!mounted) return;
    setState(() => _isListening = false);
  }

  void _executeCommand(String spokenText) {
    final lower = spokenText.toLowerCase();
    String? mapped;

    if (lower.contains('avanc') ||
        lower.contains('forward') ||
        lower.contains('go')) {
      mapped = 'Avancer';
    } else if (lower.contains('recul') || lower.contains('back')) {
      mapped = 'Reculer';
    } else if (lower.contains('gauch') || lower.contains('left')) {
      mapped = 'Gauche';
    } else if (lower.contains('droit') || lower.contains('right')) {
      mapped = 'Droite';
    } else if (lower.contains('reprend')) {
      mapped = 'Reprendre';
    } else if (lower.contains('stop') || lower.contains('arr')) {
      mapped = 'STOP';
    }

    if (mapped != null) {
      widget.state.executeVoiceCommand(mapped);
      AppLiveStore.instance.logCommand(mapped, source: 'Voix');
      final isStoppedBlock =
          widget.state.isStopped && mapped != 'STOP' && mapped != 'Reprendre';
      setState(() {
        _lastCommand = mapped!;
        _statusText = isStoppedBlock
            ? 'Arrêt actif : dites ou appuyez sur "Reprendre"'
            : (widget.state.isRealMode && !widget.state.rosConnected
                ? 'ROS 2 déconnecté (${widget.state.rosHost}:${widget.state.rosPort})'
                : 'Commande exécutée : $mapped');
      });
    } else {
      setState(() {
        _statusText =
            'Commande non reconnue. Essayez "Avancer", "Gauche", "Stop" ou "Reprendre".';
      });
    }
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Voice Command')),
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomWave(height: 110),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _isListening ? _stopListening : _startListening,
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      color: AppColors.softBlue.withValues(
                        alpha: _isListening ? 0.65 : 0.35,
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 175,
                      height: 175,
                      decoration: BoxDecoration(
                        color: AppColors.haloBlue.withValues(
                          alpha: _isListening ? 0.85 : 0.5,
                        ),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 118,
                        height: 118,
                        decoration: BoxDecoration(
                          color: _isListening
                              ? AppColors.navy
                              : AppColors.surface,
                          shape: BoxShape.circle,
                          boxShadow: AppColors.softShadow,
                        ),
                        child: Icon(
                          _isListening
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                          size: 54,
                          color: _isListening ? Colors.white : AppColors.navy,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Icon(
                  Icons.graphic_eq_rounded,
                  size: 50,
                  color: _isListening
                      ? AppColors.accentBlue
                      : AppColors.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _recognizedWords.isNotEmpty ? '"$_recognizedWords"' : 'Dites : "Avancer", "Reculer", "Gauche", "Droite" ou "Stop"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_lastCommand.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.online.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Exécuté : $_lastCommand',
                      style: const TextStyle(
                        color: AppColors.online,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _stopListening();
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    label: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
