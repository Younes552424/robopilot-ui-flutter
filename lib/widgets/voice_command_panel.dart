import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/voice_command_parser.dart';
import 'status_badge.dart';

/// Panneau de commandes vocales multilingues (Français, Darija, Anglais)
/// intégré à l'écran Télécommande, avec écoute micro (`speech_to_text`)
/// et mode simulation rapide sans micro.
class VoiceCommandPanel extends StatefulWidget {
  /// Callback appelé pour interpréter et exécuter localement une transcription.
  final ParsedVoiceCommand Function(String transcript) onExecuteVoiceCommand;

  /// Instance optionnelle de [SpeechToText] (utile pour les tests).
  final SpeechToText? speechToText;

  /// Crée le widget [VoiceCommandPanel].
  const VoiceCommandPanel({
    super.key,
    required this.onExecuteVoiceCommand,
    this.speechToText,
  });

  @override
  State<VoiceCommandPanel> createState() => _VoiceCommandPanelState();
}

class _VoiceCommandPanelState extends State<VoiceCommandPanel> {
  static const List<String> _quickExamples = <String>[
    'zid l9odam',
    'avancer 25%',
    'wqef',
    'kmmel',
    'دور ليمن',
    'safe mode off',
  ];

  final TextEditingController _controller = TextEditingController();

  SpeechToText? _speech;
  bool _speechInitialized = false;
  bool _isListening = false;
  bool _micUnavailable = false;
  String _listeningStatus = 'Prêt (micro ou simulation locale)';
  String _lastTranscript = '';
  ParsedVoiceCommand? _lastParsed;

  @override
  void dispose() {
    if (_speechInitialized && (_speech?.isListening ?? false)) {
      try {
        _speech?.cancel();
      } catch (_) {
        // Ignore les erreurs de fermeture du plugin si non supporté sur la cible.
      }
    }
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
      return;
    }
    await _startListening();
  }

  Future<void> _startListening() async {
    final speech = widget.speechToText ?? (_speech ??= SpeechToText());
    _speech = speech;

    try {
      if (!_speechInitialized) {
        final available = await speech.initialize(
          onStatus: _handleSpeechStatus,
          onError: (error) {
            if (!mounted) return;
            setState(() {
              _isListening = false;
              _listeningStatus =
                  'Reconnaissance vocale interrompue (${error.errorMsg}) — simulation disponible.';
            });
          },
        );
        _speechInitialized = available;
        if (!available) {
          if (!mounted) return;
          setState(() {
            _micUnavailable = true;
            _isListening = false;
            _listeningStatus =
                'Permission micro refusée ou plugin indisponible : mode simulation actif.';
          });
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        _micUnavailable = false;
        _isListening = true;
        _listeningStatus = 'Écoute en cours… parlez en FR, Darija ou EN';
      });

      await speech.listen(
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.confirmation,
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords;
          setState(() {
            _lastTranscript = words;
            _controller.text = words;
          });
          if (result.finalResult) {
            setState(() {
              _isListening = false;
              _listeningStatus = 'Phrase captée — interprétation locale terminée.';
            });
            _submitTranscript(words);
          }
        },
      );
    } on MissingPluginException {
      _fallbackToSimulation(
        'Plugin micro indisponible sur cette cible : utilisez le mode simulation.',
      );
    } on PlatformException {
      _fallbackToSimulation(
        'Accès micro indisponible : utilisez le champ de simulation ci-dessous.',
      );
    } catch (_) {
      _fallbackToSimulation(
        'Micro non disponible : bascule propre en mode simulation.',
      );
    }
  }

  Future<void> _stopListening() async {
    try {
      await _speech?.stop();
    } catch (_) {
      // Fallback silencieux si le plugin ne supporte pas l'arrêt.
    }
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _listeningStatus = 'Écoute arrêtée.';
    });
  }

  void _handleSpeechStatus(String status) {
    if (!mounted) return;
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      setState(() {
        _isListening = false;
        if (_lastTranscript.isEmpty) {
          _listeningStatus = 'Écoute terminée.';
        }
      });
    }
  }

  void _fallbackToSimulation(String message) {
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _micUnavailable = true;
      _listeningStatus = message;
    });
  }

  void _submitTranscript(String rawText) {
    final transcript = rawText.trim();
    if (transcript.isEmpty) {
      final parsed = widget.onExecuteVoiceCommand('');
      setState(() {
        _lastTranscript = '';
        _lastParsed = parsed;
      });
      return;
    }

    final parsed = widget.onExecuteVoiceCommand(transcript);
    setState(() {
      _lastTranscript = transcript;
      _lastParsed = parsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final statusColor = _isListening
        ? Colors.red.shade700
        : (_micUnavailable ? Colors.orange.shade800 : colorScheme.primary);

    return Card(
      key: const ValueKey<String>('voice-command-panel'),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Commandes vocales (FR / Darija / EN)',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Interprétation 100 % locale (micro ou saisie simulée)',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const ValueKey<String>('voice-mic-button'),
                  onPressed: _toggleListening,
                  style: FilledButton.styleFrom(
                    backgroundColor: _isListening
                        ? colorScheme.error
                        : colorScheme.primary,
                    foregroundColor: _isListening
                        ? colorScheme.onError
                        : colorScheme.onPrimary,
                  ),
                  icon: Icon(
                    _isListening || _micUnavailable
                        ? Icons.mic_off
                        : Icons.mic,
                  ),
                  label: Text(_isListening ? 'Arrêter' : 'Micro'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              key: const ValueKey<String>('voice-status-box'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: _isListening
                            ? 'Écoute active'
                            : (_micUnavailable ? 'Mode simulation' : 'Prêt'),
                        icon: _isListening
                            ? Icons.graphic_eq
                            : (_micUnavailable
                                ? Icons.mic_off
                                : Icons.hearing_outlined),
                        color: statusColor,
                      ),
                      if (_lastParsed != null && _lastParsed!.isRecognized)
                        StatusBadge(
                          label:
                              'Confiance ${(_lastParsed!.confidence * 100).round()} %',
                          icon: Icons.verified_outlined,
                          color: Colors.teal.shade700,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _listeningStatus,
                    key: const ValueKey<String>('voice-listening-status'),
                    style: textTheme.bodySmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Dernière phrase : '
                    '${_lastTranscript.isEmpty ? "aucune" : '"$_lastTranscript"'}',
                    key: const ValueKey<String>('voice-last-transcript'),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Interprétation : '
                    '${_lastParsed == null ? "en attente" : _lastParsed!.formatInterpretation()}',
                    key: const ValueKey<String>('voice-interpretation'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: _lastParsed != null && !_lastParsed!.isRecognized
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('voice-transcript-input'),
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _submitTranscript,
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      labelText: 'Simuler une phrase vocale',
                      hintText: 'Ex : zid l9odam, avancer 25%, wqef…',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.tonalIcon(
                  key: const ValueKey<String>('voice-simulate-button'),
                  onPressed: () => _submitTranscript(_controller.text),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Simuler'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final example in _quickExamples)
                  ActionChip(
                    key: ValueKey<String>('voice-chip-$example'),
                    label: Text(example),
                    onPressed: () {
                      _controller.text = example;
                      _submitTranscript(example);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
