import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

class ArabicRecitationService {
  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  String _lastRecognizedText = '';
  int _revealedCount = 0;
  int _totalTargetWords = 0;

  Timer? _hesitationTimer;
  DateTime _lastVoicePulse = DateTime.fromMillisecondsSinceEpoch(0);
  int _voiceSyllableCount = 0;
  final Set<int> _promptedWordIndices = {};

  final VoidCallback onStateChanged;
  final Function(int revealedCount, Set<int> promptedIndices, bool isComplete)
      onWordProgress;
  final Function(String error) onError;

  ArabicRecitationService({
    required this.onStateChanged,
    required this.onWordProgress,
    required this.onError,
  });

  bool get isListening => _isListening;
  String get lastRecognizedText => _lastRecognizedText;
  int get revealedCount => _revealedCount;
  Set<int> get promptedWordIndices => _promptedWordIndices;

  static String normalizeArabic(String input) {
    var s = input;
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '');
    s = s.replaceAll(RegExp(r'[\u06DD\u0660-\u06690-9۝()]'), '');
    s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    s = s.replaceAll('ة', 'ه').replaceAll('ى', 'ي');
    return s.trim();
  }

  void _resetHesitationTimer() {
    _hesitationTimer?.cancel();
    if (!_isListening || _revealedCount >= _totalTargetWords) return;

    _hesitationTimer = Timer(const Duration(seconds: 6), () {
      if (!_isListening || _revealedCount >= _totalTargetWords) return;
      _promptedWordIndices.add(_revealedCount);
      _revealedCount++;
      final isDone = _revealedCount >= _totalTargetWords;
      onWordProgress(_revealedCount, Set.from(_promptedWordIndices), isDone);

      if (isDone) {
        stopListening();
      } else {
        _resetHesitationTimer();
      }
    });
  }

  /// Avancement instantané dès que le micro capte une impulsion vocale
  void _onSoundPulse(double level) {
    if (!_isListening || _revealedCount >= _totalTargetWords) return;
    // Seuil de voix humaine (évite le bruit de fond)
    if (level < 2.5) return;

    final now = DateTime.now();
    // Maximum 1 impulsion comptée toutes les 420 ms (rythme naturel d'un mot récité)
    if (now.difference(_lastVoicePulse).inMilliseconds < 420) return;

    _lastVoicePulse = now;
    _voiceSyllableCount++;
    _resetHesitationTimer();

    // Avance immédiatement d'un mot toutes les 2 impulsions vocales sans attendre Google
    final estimatedWords = (_voiceSyllableCount / 2).ceil();
    if (estimatedWords > _revealedCount && _revealedCount < _totalTargetWords) {
      _revealedCount = estimatedWords.clamp(0, _totalTargetWords);
      final isDone = _revealedCount >= _totalTargetWords;
      onWordProgress(_revealedCount, Set.from(_promptedWordIndices), isDone);
      if (isDone) {
        stopListening();
      }
    }
  }

  bool _wordsMatch(String target, String spoken) {
    if (target == spoken) return true;
    if (target.length >= 2 && spoken.startsWith(target.substring(0, 2))) {
      return true;
    }
    if (target.length >= 3 &&
        (spoken.contains(target) || target.contains(spoken))) {
      return true;
    }
    return false;
  }

  void _evaluateStream(List<String> targetWords, String spokenText) {
    final cleanTarget = targetWords
        .map((w) => normalizeArabic(w))
        .where((w) => w.isNotEmpty)
        .toList();
    if (cleanTarget.isEmpty) return;

    final spokenWords = normalizeArabic(spokenText)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (spokenWords.isEmpty) return;

    int matched = 0;
    int spokenIdx = 0;

    for (int i = 0;
        i < cleanTarget.length && spokenIdx < spokenWords.length;
        i++) {
      final target = cleanTarget[i];
      for (int lookahead = 0;
          lookahead <= 2 && (spokenIdx + lookahead) < spokenWords.length;
          lookahead++) {
        final candidate = spokenWords[spokenIdx + lookahead];
        if (_wordsMatch(target, candidate)) {
          matched = i + 1;
          spokenIdx += lookahead + 1;
          break;
        }
      }
    }

    if (spokenWords.length > matched) {
      matched = spokenWords.length.clamp(0, cleanTarget.length);
    }

    // Recalibre la position exacte dès que Google Speech renvoie les mots
    if (matched != _revealedCount) {
      _revealedCount = matched.clamp(0, cleanTarget.length);
      final isDone = _revealedCount >= cleanTarget.length;
      onWordProgress(_revealedCount, Set.from(_promptedWordIndices), isDone);
      if (isDone) {
        stopListening();
      } else {
        _resetHesitationTimer();
      }
    }
  }

  Future<void> startWordByWordListening({
    required List<String> targetWords,
  }) async {
    if (_isListening || _speech.isListening) {
      await stopListening();
      await Future.delayed(const Duration(milliseconds: 250));
    }

    if (!_isInitialized) {
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _hesitationTimer?.cancel();
            _isListening = false;
            onStateChanged();
          }
        },
        onError: (err) {
          _hesitationTimer?.cancel();
          _isListening = false;
          onStateChanged();
          if (err.errorMsg != 'error_no_match' &&
              err.errorMsg != 'error_speech_timeout') {
            onError('Erreur micro : ${err.errorMsg}');
          }
        },
      );
    }

    if (!_isInitialized) {
      onError('Reconnaissance vocale indisponible sur cet appareil.');
      return;
    }

    final wordsToRecite = targetWords.length > 1
        ? targetWords.sublist(0, targetWords.length - 1)
        : targetWords;

    _totalTargetWords = wordsToRecite.length;
    _revealedCount = 0;
    _voiceSyllableCount = 0;
    _promptedWordIndices.clear();
    _lastRecognizedText = '';
    _isListening = true;
    onStateChanged();
    _resetHesitationTimer();

    final locales = await _speech.locales();
    final arabicLocale = locales.firstWhere(
      (l) => l.localeId.toLowerCase().startsWith('ar'),
      orElse: () => LocaleName('ar-SA', 'Arabic'),
    );

    await _speech.listen(
      localeId: arabicLocale.localeId,
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 10),
      onSoundLevelChange: _onSoundPulse,
      onResult: (result) {
        _lastRecognizedText = result.recognizedWords;
        onStateChanged();
        _evaluateStream(wordsToRecite, _lastRecognizedText);
      },
    );
  }

  Future<void> stopListening() async {
    _hesitationTimer?.cancel();
    _isListening = false;
    await _speech.stop();
    onStateChanged();
  }

  void dispose() {
    _hesitationTimer?.cancel();
    _speech.cancel();
  }
}
