import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

class ArabicRecitationService {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _ampSub;
  Timer? _hesitationTimer;

  bool _isListening = false;
  int _revealedCount = 0;
  int _totalTargetWords = 0;
  DateTime _lastPulse = DateTime.fromMillisecondsSinceEpoch(0);
  int _syllableHits = 0;
  double _noiseFloor = -50.0;
  int _calibrationSamples = 0;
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
  String get lastRecognizedText => '';
  int get revealedCount => _revealedCount;
  Set<int> get promptedWordIndices => _promptedWordIndices;

  void _resetHesitationTimer() {
    _hesitationTimer?.cancel();
    if (!_isListening || _revealedCount >= _totalTargetWords) return;

    _hesitationTimer = Timer(const Duration(seconds: 5), () {
      if (!_isListening || _revealedCount >= _totalTargetWords) return;
      _promptedWordIndices.add(_revealedCount);
      _revealedCount++;
      final done = _revealedCount >= _totalTargetWords;
      onWordProgress(_revealedCount, Set.from(_promptedWordIndices), done);
      if (done) {
        stopListening();
      } else {
        _resetHesitationTimer();
      }
    });
  }

  Future<void> startWordByWordListening({
    required List<String> targetWords,
  }) async {
    await stopListening();

    if (!await _recorder.hasPermission()) {
      onError('Autorisation microphone refusée.');
      return;
    }

    final wordsToRecite = targetWords.length > 1
        ? targetWords.sublist(0, targetWords.length - 1)
        : targetWords;

    _totalTargetWords = wordsToRecite.length;
    _revealedCount = 0;
    _syllableHits = 0;
    _noiseFloor = -50.0;
    _calibrationSamples = 0;
    _promptedWordIndices.clear();
    _isListening = true;
    onStateChanged();
    _resetHesitationTimer();

    final tempPath =
        '${Directory.systemTemp.path}/qalun_live_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1),
      path: tempPath,
    );

    _ampSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .listen((amp) {
      if (!_isListening || _revealedCount >= _totalTargetWords) return;

      if (_calibrationSamples < 3) {
        _noiseFloor = amp.current.clamp(-60.0, -25.0);
        _calibrationSamples++;
        return;
      }

      final threshold = (_noiseFloor + 6.0).clamp(-45.0, -18.0);
      if (amp.current < threshold) return;

      final now = DateTime.now();
      if (now.difference(_lastPulse).inMilliseconds < 380) return;

      _lastPulse = now;
      _syllableHits++;
      _resetHesitationTimer();

      final nextCount = (_syllableHits / 2).ceil().clamp(0, _totalTargetWords);
      if (nextCount > _revealedCount) {
        _revealedCount = nextCount;
        final done = _revealedCount >= _totalTargetWords;
        onWordProgress(_revealedCount, Set.from(_promptedWordIndices), done);
        if (done) stopListening();
      }
    });
  }

  Future<void> stopListening() async {
    _hesitationTimer?.cancel();
    await _ampSub?.cancel();
    _ampSub = null;
    if (await _recorder.isRecording()) {
      final path = await _recorder.stop();
      if (path != null) {
        final f = File(path);
        if (await f.exists()) await f.delete();
      }
    }
    _isListening = false;
    onStateChanged();
  }

  void dispose() {
    _hesitationTimer?.cancel();
    _ampSub?.cancel();
    _recorder.dispose();
  }
}
